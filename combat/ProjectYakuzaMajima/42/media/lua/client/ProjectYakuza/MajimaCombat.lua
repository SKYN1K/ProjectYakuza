require "ProjectYakuza/Runtime"
require "ProjectYakuza/Quicksteps"
require "ProjectYakuza/MultiHit"
require "ProjectYakuza/ChargedHeavy"
local PY = ProjectYakuza
local C = {jobs = setmetatable({}, {__mode = "k"}), pending = setmetatable({}, {__mode = "k"})}
PY.MajimaCombat = C
local function now() return getTimestampMs() end
local function down(id) return PY.Bindings and PY.Bindings.down and PY.Bindings.down(id) or false end
local function owned(p, style, move)
    return p and p:isLocalPlayer() and style and style.id == "majima.mad_dog"
        and style.weaponProfile == "knife" and move and move.majimaReach
end
function C.trace(p, event, move)
    if p.getModData and p:getModData().ProjectYakuzaDiagnostics then
        print("[MajimaFlow] " .. event .. " " .. (move and move.nodeValue or ""))
    end
end
function C.restore(p)
    local job = C.jobs[p]
    if not job then return end
    local item = job.item
    item:setMaxRange(job.range)
    item:setMinRange(job.minimum)
    item:setMinAngle(job.angle)
    item:setMaxHitCount(job.hitCount)
    if job.hitSound ~= nil then item:setZombieHitSound(job.hitSound) end
    p:setVariable("MajimaLungeProgress", "")
    C.jobs[p] = nil
end
function C.begin(p, style, move)
    C.restore(p)
    if not owned(p, style, move) then return end
    local item = p:getPrimaryHandItem()
    if not item or not PY.Weapons.matches(p, item) then return end
    local facing = p:getForwardDirection()
    local fx, fy = facing:getX(), facing:getY()
    local length = math.sqrt(fx * fx + fy * fy)
    if length < .001 then return end
    local job = {item = item, move = move, stamp = PY.stateFor(p).multiHitToken,
        range = item:getMaxRange(), minimum = item:getMinRange(), angle = item:getMinAngle(),
        hitCount = item:getMaxHitCount(),
        hitSound = item:getZombieHitSound(),
        fx = fx / length, fy = fy / length, moved = 0, blocked = false,
        lightDown = down("light"), stepDown = down("quickstep"), blockDown = down("block")}
    C.jobs[p] = job
    item:setMaxRange(move.majimaReach)
    item:setMinRange(0)
    item:setMinAngle(move.majimaCone)
    item:setMaxHitCount(move.majimaTargets or 1)
    if move.kick and PY.MajimaSounds and PY.MajimaSounds.kickImpact then
        item:setZombieHitSound(PY.MajimaSounds.kickImpact)
    end
    p:setVariable("MajimaLungeProgress", "0")
    p:setVariable("MajimaRecoveryReady", "")
    p:setVariable("MajimaAutoHandoffReady", "")
    if move.majimaNextFinisher and not move.majimaAutoHandoff then
        local s = PY.stateFor(p)
        s.queuedDouble, s.queuedDoubleVariant = true, move.majimaNextFinisher
    end
    C.trace(p, "native swing", move)
end
function C.clear(p)
    C.restore(p)
    C.pending[p] = nil
end
function C.release(p, job, intent)
    if job.releasing then return end
    local s = PY.stateFor(p)
    job.releasing = true
    s.queued, s.queuedFinisher, s.queuedDouble, s.queuedDoubleVariant, s.queuedWeaponHeavy = 0, nil, nil, nil, nil
    s.recoveryReleased = true
    intent.item, intent.stamp, intent.expires = job.item, job.stamp, now() + 600
    C.pending[p] = intent
    p:setMeleeDelay(0)
    p:setPerformingAttackAnimation(false)
    p:reportEvent("ActiveAnimFinishing")
    C.trace(p, "post-contact release " .. intent.kind, job.move)
end
function C.flush(p)
    local ticket = C.pending[p]
    if not ticket then return end
    local style, s = PY.getPlayerStyle(p), PY.stateFor(p)
    if now() > ticket.expires or not style or style.id ~= "majima.mad_dog"
            or style.weaponProfile ~= "knife" or p:getPrimaryHandItem() ~= ticket.item
            or p:isDead() or p:isOnFloor() or p:isKnockedDown() or p:isClimbing()
            or p:getVehicle() or not p:isAiming() or (p:getHitReaction() or "") ~= "" then
        C.pending[p] = nil; return
    end
    -- A normal mouse attack may already have started. Never add a second swing.
    if s.active and s.multiHitToken ~= ticket.stamp then C.pending[p] = nil; return end
    if s.active or s.starting or PY.activeActions[p] or p:isAttackStarted()
            or p:isPerformingAttackAnimation() or p:getCurrentStateName() == "SwipeStatePlayer" then return end
    C.pending[p] = nil
    if ticket.kind == "finisher" then
        local ok, reason = PY.requestAction(p, "finisher", ticket.variant)
        C.trace(p, "native follow " .. tostring(ok) .. " " .. tostring(reason))
        if not ok and (reason == "native_attack_busy" or reason == "busy" or reason == "native_attack_rejected") then C.pending[p] = ticket end
        return
    end
    PY.resetPlayer(p, "majima_post_contact_recovery", true)
    if ticket.kind == "light" then
        s = PY.stateFor(p)
        s.pressSerial = (s.pressSerial or 0) + 1
        s.lastDown, s.starting, s.startRequestedAt = down("light"), true, now()
        PY.attemptAttack(p)
        if not s.active and not p:isAttackStarted() then s.starting = false end
    elseif ticket.kind == "quickstep" then
        PY.requestAction(p, "quickstep", ticket.direction, ticket.target)
    elseif ticket.kind == "block" then
        PY.requestAction(p, "block")
    end
end
function C.recovery(p, job)
    if job.releasing or not PY.Bindings then return end
    local s = PY.stateFor(p)
    if s.recoveryReleased then return end
    local light, step, block = down("light"), down("quickstep"), down("block")
    if step and not job.stepDown then
        local dx, dy = PY.Quicksteps.movement()
        if dx == 0 and dy == 0 then dx, dy = -job.fx, -job.fy end
        local direction, x, y = PY.Quicksteps.direction(job.fx, job.fy, dx, dy)
        if direction then job.intent = {kind = "quickstep", direction = direction,
            target = {dx = x, dy = y, shove = true}, at = now()} end
    elseif block and not job.blockDown then job.intent = {kind = "block", at = now()}
    elseif light and not job.lightDown then job.intent = {kind = "light", at = now()} end
    job.lightDown, job.stepDown, job.blockDown = light, step, block
    local ready = p:GetVariable("MajimaRecoveryReady") == job.move.nodeValue
    local auto = p:GetVariable("MajimaAutoHandoffReady") == job.move.nodeValue
    if job.intent and now() - job.intent.at > 250 then job.intent = nil end
    -- Retain the native contact marker requirement: recovery never cancels damage wind-up.
    if p:GetVariable("ProjectYakuzaHitMarker") ~= job.move.nodeValue then return end
    -- Keep deliberate guard and dodge cancels. Extra Light taps or held
    -- movement must not replace a committed sweep, blade or paid repeat.
    if s.queuedDouble and (not job.intent or job.intent.kind == "light") and
            (job.move.majimaNextFinisher or p:GetVariable("ProjectYakuzaDoubleReady") == job.move.nodeValue) then return end
    if (ready or auto) and job.intent then C.release(p, job, job.intent); return end
    if auto and job.move.majimaAutoHandoff and job.move.majimaNextFinisher then
        C.release(p, job, {kind = "finisher", variant = job.move.majimaNextFinisher}); return
    end
    if ready and not job.move.majimaNextFinisher and not job.move.runningAttack then
        local dx, dy = PY.Quicksteps.movement()
        if dx ~= 0 or dy ~= 0 then C.release(p, job, {kind = "movement"}) end
    end
end
function C.update(p)
    if isGamePaused and isGamePaused() then return end
    C.flush(p)
    local job = C.jobs[p]
    if not job then return end
    local s, style = PY.stateFor(p), PY.getPlayerStyle(p)
    if not owned(p, style, job.move) or not s.active or s.multiHitToken ~= job.stamp
            or p:getPrimaryHandItem() ~= job.item or p:isDead() or p:isOnFloor()
            or p:isKnockedDown() or p:isClimbing() or p:getVehicle()
            or (p:getHitReaction() or "") ~= "" then C.restore(p); return end
    if s.finisherMove and (job.move.majimaRecoveryAt or job.move.majimaAutoHandoff) then C.recovery(p, job) end
    if job.releasing then return end
    if job.blocked or job.move.runningAttack then return end
    local progress = math.max(0, math.min(1, tonumber(p:GetVariable("MajimaLungeProgress")) or 0))
    local advance = job.move.majimaAdvance or 0
    local amount = math.min(.06, math.max(0, math.abs(advance) * progress - job.moved))
    if amount <= 0 then return end
    local direction = advance < 0 and -1 or 1
    local dx, dy = job.fx * amount * direction, job.fy * amount * direction
    if PY.Quicksteps.canMove(p, dx, dy) then
        p:moveUnmodded(dx, dy)
        job.moved = job.moved + amount
    else job.blocked = true end
end
PY.on("attackCommitted", C.begin)
for _, event in ipairs({"lightAttackFinished", "finisherFinished", "groundAttackFinished",
        "quickstepAttackFinished", "runningAttackFinished", "chargedHeavyFinished"}) do PY.on(event, C.restore) end
PY.on("comboCancelled", C.clear)
PY.on("styleChanged", C.clear)
Events.OnPlayerUpdate.Add(C.update)
local function clear()
    for p in pairs(C.jobs) do C.restore(p) end
    C.pending = setmetatable({}, {__mode = "k"})
end
Events.OnMainMenuEnter.Add(clear)
Events.OnSave.Add(clear)

-- Preserve the ordinary framework's visibility, walls, floor and seen-victim
-- checks; narrow its additional-target search only for these authored moves.
require "ProjectYakuza/MajimaHitVolumes"
local volumes = PY.MajimaHitVolumes
local originalOrigin = PY.MultiHit.origin
PY.MultiHit.origin = function(p, range)
    local origin = originalOrigin(p, range)
    if origin and C.jobs[p] and p.getLookAngleRadians then
        -- B42 checks native melee against the animated look direction,
        -- including torso twist while turning.
        local angle = p:getLookAngleRadians()
        origin.fx, origin.fy = math.cos(angle), math.sin(angle)
    end
    return origin
end
local originalTargets = PY.MultiHit.targets
PY.MultiHit.targets = function(p, origin, ground, seen, limit)
    local style = PY.getPlayerStyle(p)
    local s = PY.stateFor(p)
    local move = s.groundMove or s.finisherMove or s.activeLightMove
    if not owned(p, style, move) then return originalTargets(p, origin, ground, seen, limit) end
    local remaining = move.majimaTargets or 1
    for _ in pairs(seen) do remaining = remaining - 1 end
    remaining = math.min(limit, remaining)
    if remaining <= 0 or (move.majimaTargets or 1) <= 1 then return {} end
    local o = {}; for k, v in pairs(origin) do o[k] = v end
    o.range = math.min(o.range, move.majimaReach) + volumes.bodyRadius
    local result, visited = {}, {}
    local function collect(fx, fy)
        o.fx, o.fy = fx, fy
        for _, entry in ipairs(originalTargets(p, o, ground, seen, 64)) do
            local z = entry.victim
            local dx, dy = z:getX() - o.x, z:getY() - o.y
            if not seen[z] and not visited[z] and volumes.touches(move,dx,dy,origin.fx,origin.fy) then
                visited[z] = true
                result[#result+1] = entry
            end
        end
    end
    collect(origin.fx, origin.fy)
    if move.majimaCone < .75 then
        -- The framework searches a 120-degree sector. Cover the two wings
        -- of a wide sweep, with the same floor, visibility and wall tests.
        collect(-origin.fy, origin.fx)
        collect(origin.fy, -origin.fx)
    end
    table.sort(result, function(a,b) return a.distance < b.distance end)
    while #result > remaining do table.remove(result) end
    return result
end

-- A heavy tap intentionally branches from the current light. A buffered extra
-- light click must not silently move it to the next finisher branch.
local originalQueueFinisher = PY.queueFinisher
PY.queueFinisher = function(p)
    local style, s = PY.getPlayerStyle(p), PY.stateFor(p)
    if owned(p, style, s.activeLightMove) and s.active and not s.finisherMove then s.queued = 0 end
    return originalQueueFinisher(p)
end

-- Neutral heavy still uses the framework's tap/hold charge gesture. In a light
-- chain there are no Mad Dog charge branches, so a press means finish now.
local originalChargeInput = PY.ChargedHeavy.input
PY.ChargedHeavy.input = function(p, held, pressed, s, style)
    local light = s.activeLightMove or (style and style.lightAttacks and style.lightAttacks[s.step or 0])
    local lightWindow = s.active or (s.finishedAt and now() - s.finishedAt <= (style and style.comboResetMs or 600))
    if pressed and owned(p, style, light) and lightWindow and (s.step or 0) > 0 and not s.finisherBranch
            and not s.finisherMove and not s.pendingFinisher and not s.groundMove
            and not PY.activeActions[p] then
        if C.hasHeatIntent and C.hasHeatIntent(p) then return true end
        if PY.HeatRush and PY.HeatRush.tickets and PY.HeatRush.tickets[p] then return true end
        PY.ChargedHeavy.gestures[p], PY.ChargedHeavy.pending[p] = nil, nil
        PY.queueFinisher(p)
        return true
    end
    return originalChargeInput(p, held, pressed, s, style)
end
