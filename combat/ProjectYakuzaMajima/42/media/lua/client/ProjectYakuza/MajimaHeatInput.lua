require "Majima_Style"
require "ProjectYakuza/HeatRush"

local PY = ProjectYakuza
if PY.MajimaHeatInput then return PY.MajimaHeatInput end
local H, R = PY.HeatRush, PY.HeatRushRules
local N = {}
PY.MajimaHeatInput = N
local function now() return getTimestampMs() end
local function owned(p, style)
    return p and p:isLocalPlayer() and style and style.id == "majima.mad_dog"
        and style.weaponProfile == "knife"
end
function N.trace(p, message)
    if p:getModData().ProjectYakuzaDiagnostics then print("[MajimaHeat] " .. message) end
end
local function affordable(p, style, action)
    return R.weaponAllowed(p, style, action) and PY.HeatRules.canAfford(PY.actionHeat(p, action),
        (action.heatStocks or 0) * PY.Heat.stockSize(p))
end

-- Workshop 1.2.15 registers this handler only on Dragon of Dojima. Later
-- framework versions register it globally. Reuse its real paired action in both.
local originalHandler = assert(PY.getActionHandler("majima.mad_dog", "heatAction")
    or PY.getActionHandler("dragon_of_dojima", "heatAction"), "Project Yakuza Heat Action handler missing")
local handler = {}
for key, value in pairs(originalHandler) do handler[key] = value end
handler.canStart = function(c)
    if not owned(c.player, c.style) or not c.action.weaponHeat then return originalHandler.canStart(c) end
    local p, ticket = c.player, c.target
    if not p:isAiming() or p:isDead() or p:isOnFloor() or p:isKnockedDown() or p:getVehicle()
            or p:isClimbing() or (p:getHitReaction() or "") ~= "" or not ticket
            or isClient() and not ticket.granted or not R.validFor(p, ticket.z, c.action) then return false, "not_ready" end
    if not R.weaponAllowed(p, c.style, c.action) or not R.noCombo(PY.stateFor(p), c.style, now()) then return false, "neutral_aim_required" end
    if p:hasTimedActions() or p:isAttackStarted() or p:isPerformingAttackAnimation() then return false, "native_attack_busy" end
    local pose = ticket.granted or ticket.pose
    if not pose then pose = R.placement(p, ticket.z, c.action); ticket.pose = pose end
    if pose then pose.motion = R.motion(c.action); pose.duration = R.durationFor(c.action) end
    return pose ~= nil and R.space(p, pose) and R.clearance(p, {
        x = pose.x, y = pose.y, fx = pose.fx, fy = pose.fy,
        motion = R.motion(c.action), duration = R.durationFor(c.action)}), "blocked_space"
end
PY.registerStyleActionHandler("majima.mad_dog", "heatAction", handler)

local weaponReady = H.weaponReady
H.weaponReady = function(p, s, style)
    if not owned(p, style) then return weaponReady(p, s, style) end
    -- Native aiming also supports the game's aim key and click-to-aim mods.
    if not PY.Sandbox.actionAllowed(style, "heatAction") or not PY.isEquipped(p)
            or (PY.HeatActions.remaining and PY.HeatActions.remaining(p)>0)
            or not p:isAiming() or p:isDead() or p:isOnFloor() or p:isKnockedDown()
            or p:getVehicle() or p:isClimbing() or (p:getHitReaction() or "") ~= ""
            or PY.activeActions[p] or H.tickets[p] or not R.noCombo(s, style, now()) then return end
    local action = style.actions.heatAction
    if not affordable(p, style, action) or p:hasTimedActions() or p:isAttackStarted()
            or p:isPerformingAttackAnimation() then return end
    return action
end

local input = H.input
H.input = function(p, s, style)
    local ticket = H.tickets[p]
    if not owned(p, style) or not ticket or not ticket.weapon or ticket.ground then return input(p, s, style) end
    local action = style.actions.heatAction
    if not p:isAiming() or p:isDead() or p:isOnFloor() or p:isKnockedDown() or p:isClimbing()
            or p:getVehicle() or not affordable(p, style, action) or not R.noCombo(s, style, now())
            or now() > ticket.expires + (ticket.sent and 1000 or 0) or not R.validFor(p, ticket.z, action) then
        N.trace(p, "ticket no longer eligible"); H.discard(p, ticket); return false
    end
    if PY.Bindings.down("light") and not s.lastDown then ticket.pressed = true end
    if not ticket.pressed then return false end
    s.queued = 0
    -- A short native recoil or readiness transition may finish inside the
    -- existing ticket window. Wait for it; never clear or override that state.
    if (p:getHitReaction() or "") ~= "" or PY.activeActions[p] or p:hasTimedActions()
            or p:isAttackStarted() or p:isPerformingAttackAnimation() then return true end
    if isClient() and PY.Network then
        local answer = H.answer
        if answer and answer.p == p then
            H.answer = nil
            if answer.z ~= ticket.z:getOnlineID() or (answer.targetKind or "zombie") ~= R.targetKind(ticket.z)
                    or answer.request ~= ticket.request then return true end
            ticket.granted = answer
        end
        if not ticket.granted then
            if not ticket.sent and now() >= (ticket.retryAt or 0) then
                ticket.sent = now(); H.requestSerial = (H.requestSerial or 0) + 1; ticket.request = H.requestSerial
                PY.Network.capture(p, true)
                PY.Network.send(p, "heatRushBegin", {zombie = ticket.z:getOnlineID(),
                    targetKind = R.targetKind(ticket.z), request = ticket.request, weaponHeat = true, groundHeat = false})
            end
            if ticket.sent and now() - ticket.sent > 1000 then H.discard(p, ticket) end
            return true
        end
    end
    H.tickets[p] = nil
    local ok, reason = PY.requestAction(p, "heatAction", nil, ticket)
    N.trace(p, "request " .. tostring(ok) .. " " .. tostring(reason))
    if not ok and (reason == "native_attack_busy" or reason == "busy") then H.tickets[p] = ticket; return true end
    if not ok and ticket.granted and PY.Network then PY.Network.send(p, "heatRushEnd", {action = ticket.granted.action}) end
    return true
end

local weaponInput = H.weaponInput
H.weaponInput = function(p, s, style, pressed)
    if not owned(p, style) or not pressed then return weaponInput(p, s, style, pressed) end
    local preview = H.previews[p]
    if weaponInput(p, s, style, pressed) then return true end
    -- Keep a pressed, still-valid visible prompt through a brief recoil. A new
    -- target or placement is never accepted from an expired cached prompt.
    local action = style.actions.heatAction
    if preview and preview.z and preview.style == style and preview.item == p:getPrimaryHandItem()
            and (not PY.HeatActions.remaining or PY.HeatActions.remaining(p)<=0)
            and now() <= preview.next + 100 and p:isAiming() and not p:isDead()
            and not p:isOnFloor() and not p:isKnockedDown() and not p:isClimbing() and not p:getVehicle()
            and not PY.activeActions[p] and R.noCombo(s, style, now()) and affordable(p, style, action)
            and R.validFor(p, preview.z, action) and R.placement(p, preview.z, action) then
        H.tickets[p] = {z = preview.z, pressed = true, weapon = true, expires = now() + 350}
        N.trace(p, "buffered visible prompt")
        return H.input(p, s, style)
    end
    return false
end

if PY.MajimaCombat then
    PY.MajimaCombat.hasHeatIntent = function(p) return H.tickets[p] ~= nil end
end
return N
