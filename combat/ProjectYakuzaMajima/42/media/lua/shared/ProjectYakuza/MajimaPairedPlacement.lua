require "ProjectYakuza/HeatRushRules"
require "ProjectYakuza/MajimaMadDogHeatPaths"

local PY, R = ProjectYakuza, ProjectYakuza.HeatRushRules
if PY.MajimaPairedPlacement then return PY.MajimaPairedPlacement end
local M = {motionId = "majima_mad_dog_dosu_gorou", entrySeconds = 10 / 30, maximumEntry = .75,
    groundTargets = setmetatable({}, {__mode = "k"}), grounding = setmetatable({}, {__mode = "k"}),
    releasedPhases = setmetatable({}, {__mode = "k"})}
PY.MajimaPairedPlacement = M
PY.PairedMotions[M.motionId].victimFacing = {forward = -.6119161888436422, right = -.7909226117839039}
local point, placement = R.point, R.placement
local fields = {"majimaEntryActorX", "majimaEntryActorY", "majimaEntryVictimX", "majimaEntryVictimY"}
local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end
function M.action(action)
    return action and action.motionId == M.motionId
end
function M.job(job)
    local motion = job and job.motion
    return job and (M.action(job.move) or motion and motion.actorAnimation == "Majima_MadDog_HeatDosuGorou"
        and motion.targetAnimation == "Majima_MadDog_HeatDosuGorouVictim")
end
function M.fade(time)
    local t = math.max(0, math.min(1, time / M.entrySeconds))
    return 1 - t * t * (3 - 2 * t)
end
function M.valid(entry)
    if type(entry) ~= "table" then return false end
    for i = 1, 4 do if not finite(entry[i]) then return false end end
    local limit = M.maximumEntry * M.maximumEntry + .0000001
    return entry[1] * entry[1] + entry[2] * entry[2] <= limit
        and entry[3] * entry[3] + entry[4] * entry[4] <= limit
end
function M.packet(job, packet)
    if not M.job(job) or not M.valid(job.majimaEntry) then return end
    packet.majimaSmooth = 1
    for i, field in ipairs(fields) do packet[field] = job.majimaEntry[i] end
end
function M.attachPacket(job, packet)
    if not M.job(job) or type(packet) ~= "table" or packet.majimaSmooth ~= 1 then return false end
    local entry = {}
    for i, field in ipairs(fields) do entry[i] = packet[field] end
    if not M.valid(entry) then return false end
    job.majimaEntry = entry
    return true
end
function M.prepare(job, p, z, time)
    if not M.job(job) or not p or not z then return false end
    time = time or 0
    local fade = M.fade(time)
    if fade < .05 then job.majimaEntry = {0, 0, 0, 0}; return true end
    local ax, ay = point(job, job.motion.actor, time)
    local vx, vy = point(job, job.motion.victim, time)
    local entry = {(p:getX() - ax) / fade, (p:getY() - ay) / fade,
        (z:getX() - vx) / fade, (z:getY() - vy) / fade}
    if not M.valid(entry) then return false end
    job.majimaEntry = entry
    return true
end
function R.point(job, path, time)
    local x, y = point(job, path, time)
    if not M.job(job) then return x, y end
    if not job.majimaEntry then M.attachPacket(job, job) end
    local entry = job.majimaEntry
    if not M.valid(entry) then return x, y end
    local offset = path == job.motion.actor and 0 or path == job.motion.victim and 2 or nil
    if offset then local fade = M.fade(time); return x + entry[offset + 1] * fade, y + entry[offset + 2] * fade end
    return x, y
end
function R.placement(p, z, action)
    if not M.action(action) then return placement(p, z, action) end
    local facing = p:getForwardDirection()
    local fx, fy = facing:getX(), facing:getY()
    local length = math.sqrt(fx * fx + fy * fy)
    if length < .001 then return end
    fx, fy = fx / length, fy / length
    local motion, duration = R.motion(action), R.durationFor(action)
    local best, score
    -- Retain the framework's nine candidate origins, facing, target distance,
    -- wall clearance and complete actor/victim path checks.
    for _, offset in ipairs({{0, 0}, {-.7, 0}, {0, .7}, {0, -.7}, {.7, 0}, {-.7, .7}, {-.7, -.7}, {.7, .7}, {.7, -.7}}) do
        local job = {x = p:getX() + fx * offset[1] + fy * offset[2],
            y = p:getY() + fy * offset[1] - fx * offset[2], fx = fx, fy = fy,
            motion = motion, duration = duration}
        local vx, vy = point(job, motion.victim, 0)
        if (vx - z:getX()) ^ 2 + (vy - z:getY()) ^ 2 <= 2.25
                and M.prepare(job, p, z) and R.clearance(p, job) and R.space(p, job)
                and PY.NetworkProtocol.path(z, vx, vy) then
            local entry = job.majimaEntry
            local distance = entry[1] ^ 2 + entry[2] ^ 2 + entry[3] ^ 2 + entry[4] ^ 2
            if not score or distance < score then best, score = job, distance end
        end
    end
    return best
end
function M.resync(actor)
    if not actor or actor:isDead() then return end
    local x, y = actor:getX(), actor:getY()
    actor:setX(x); actor:setY(y); actor:setNextX(x); actor:setNextY(y)
    if actor.setLastX then actor:setLastX(x); actor:setLastY(y) end
    if actor.setCurrentSquareFromPosition then actor:setCurrentSquareFromPosition() end
    if actor.setMovingSquareNow then actor:setMovingSquareNow() end
end
function M.exitYaw(time)
    local t = math.max(0, math.min(1, ((time or 0) * 30 - 260) / 30))
    return math.rad(127.72818522842545) * t * t * t * (10 + t * (-15 + 6 * t))
end
function M.applyFacing(job, time)
    if not M.job(job) or not job.z or job.z:isDead() then return end
    -- The victim clip applies the opposite local-root rotation over its tail.
    -- Their rendered product stays exact, while native facing reaches its
    -- floor direction before cleanup instead of rotating a stale pose at exit.
    local yaw = M.exitYaw(time)
    local c, s = math.cos(yaw), math.sin(yaw)
    job.z:setTargetAndCurrentDirection(job.fx * c - job.fy * s, job.fy * c + job.fx * s)
end
function M.finishNativeReaction(z)
    -- ActionContext is an opaque Java object in native Kahlua. Use the exposed
    -- character event API and matching completion-only floor selectors instead.
    if not z or not M.grounding[z] then return end
    local ok, state = pcall(function() return z:getCurrentActionContextStateName() end)
    if ok and state == "hitreaction-onfloor" then z:reportEvent("ActiveAnimFinishing")
    elseif not ok and M.grounding[z].ticks >= 2 then z:reportEvent("ActiveAnimFinishing")
    elseif not ok or state ~= "onground" then z:setHitReaction("Floor") end
end
function M.holdFinalPhase(z)
    z:setVariable("ProjectYakuzaHeatVictimPhase", 1)
    M.releasedPhases[z] = getTimestampMs() + 250
end
function M.armCompletion(z)
    local old = M.groundTargets[z]
    M.groundTargets[z] = true
    if z and R.targetKind(z) == "zombie" then
        M.grounding[z] = {ticks = 0, health = z:getHealth()}
        z:setVariable("MajimaHeatGrounding", true)
        M.finishNativeReaction(z)
    end
    return old
end
function M.restoreCompletion(z, old)
    M.finishNativeReaction(z)
    if M.grounding[z] then M.grounding[z].health = z:getHealth() end
    M.groundTargets[z] = old
end
local ground = R.ground
function R.ground(z, fx, fy)
    if not M.groundTargets[z] then
        if z then z:clearVariable("MajimaHeatProne") end
        return ground(z, fx, fy)
    end
    if not z or z:isDead() then return end
    if fx and fy then z:setTargetAndCurrentDirection(fx, fy) end
    z:setVariable("MajimaHeatProne", true)
    z:setKnockedDown(true); z:setFallOnFront(true)
    if R.targetKind(z) == "zombie" then
        -- R.restore releases the recorded paired latch afterward. Unlocking
        -- this scoped state change lets the first native floor entry happen
        -- before pending lethal damage/corpse creation, too.
        if z.setStateMachineLocked then z:setStateMachineLocked(false) end
        if z.setOnFloor then z:setOnFloor(true) end
        z:setHitReaction("")
        if z.setStaggerBack then z:setStaggerBack(false) end
        if z.setHitForce then z:setHitForce(0) end
        if ZombieOnGroundState and z.changeState then z:changeState(ZombieOnGroundState.instance()) end
        M.finishNativeReaction(z)
    end
end
function M.clearProne(actor)
    local untilTime = M.releasedPhases[actor]
    if untilTime and getTimestampMs() >= untilTime then
        actor:clearVariable("ProjectYakuzaHeatVictimPhase")
        M.releasedPhases[actor] = nil
    end
    local grounding = M.grounding[actor]
    if grounding then
        grounding.ticks = grounding.ticks + 1
        local reaction = actor:getHitReaction() or ""
        local ok, state = pcall(function() return actor:getCurrentActionContextStateName() end)
        if not actor:isOnFloor() or ok and state == "onground"
                or actor:getHealth() < grounding.health
                or reaction ~= "" and reaction ~= "ProjectYakuzaHeatRushVictim" and reaction ~= "Floor" or grounding.ticks > 6 then
            actor:clearVariable("MajimaHeatGrounding")
            M.grounding[actor] = nil
        else M.finishNativeReaction(actor) end
    end
    local value = actor:GetVariable("MajimaHeatProne")
    if value ~= "true" and value ~= true then return end
    if actor:isDead() and not M.grounding[actor] and not M.releasedPhases[actor]
            or not actor:isOnFloor() and not actor:isKnockedDown() then actor:clearVariable("MajimaHeatProne") end
end
if Events.OnZombieUpdate then Events.OnZombieUpdate.Add(M.clearProne) end
if Events.OnPlayerUpdate then Events.OnPlayerUpdate.Add(M.clearProne) end
local function clearGrounding()
    for actor in pairs(M.grounding) do actor:clearVariable("MajimaHeatGrounding") end
    for actor in pairs(M.releasedPhases) do actor:clearVariable("ProjectYakuzaHeatVictimPhase") end
    M.grounding = setmetatable({}, {__mode = "k"})
    M.releasedPhases = setmetatable({}, {__mode = "k"})
end
Events.OnSave.Add(clearGrounding)
Events.OnMainMenuEnter.Add(clearGrounding)
return M
