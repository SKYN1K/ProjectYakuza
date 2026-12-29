require "ProjectYakuza/Runtime"
require "Majima_Style"

local PY = ProjectYakuza
local styleId = "majima.mad_dog"
local tickets = setmetatable({}, {__mode = "k"})
local handoffs = setmetatable({}, {__mode = "k"})
local function clear(p) tickets[p], handoffs[p] = nil, nil end

-- Each contact unlocks just one specific branch and stage. The framework resets
-- its swing state before consuming a buffered Heavy, so keep the proof separately.
PY.on("combatHit", function(p, victim, item, damage)
    if not victim or type(damage) ~= "number" or damage <= 0 or not p:isLocalPlayer() then return end
    local style = PY.getPlayerStyle(p)
    if not style or style.id ~= styleId or style.weaponProfile ~= "knife" then return end
    local s = PY.stateFor(p)
    if not s.active or not s.finisherMove or item ~= p:getPrimaryHandItem() then return end
    local key = PY.FinisherChains.next(style, s.finisherMove)
    local move = key and style.actions.finisher.variants[key]
    if move and move.majimaRepeat then
        tickets[p] = {variant = key, item = item, stamp = s.multiHitToken, move = move}
    end
end)
PY.on("attackCommitted", function(p, style, move, stamp)
    clear(p)
    -- B42 can emit OnWeaponSwing inside requestAction. In that case the
    -- framework clears the old queue *after* the sweep queued its blade.
    if style.id == styleId and style.weaponProfile == "knife" and move.double
            and move.majimaNextFinisher and not move.majimaAutoHandoff then
        handoffs[p] = {stamp = stamp, key = move.majimaNextFinisher}
    end
end)
for _, event in ipairs({"comboCancelled", "comboExpired", "styleChanged"}) do
    PY.on(event, clear)
end
PY.on("actionCancelled", function(c) clear(c.player) end)
local function clearAll()
    tickets = setmetatable({}, {__mode = "k"})
    handoffs = setmetatable({}, {__mode = "k"})
end
Events.OnMainMenuEnter.Add(clearAll)
Events.OnSave.Add(clearAll)

local native = PY.getActionHandler(styleId, "finisher")
local handler = {}
for k, v in pairs(native) do handler[k] = v end
function handler.canStart(c)
    if c.action.majimaRepeat then
        local p, ticket = c.player, tickets[c.player]
        if not ticket or ticket.variant ~= c.variant or ticket.item ~= p:getPrimaryHandItem()
                or c.style.weaponProfile ~= "knife" or not PY.Heat.enabled(p)
                or p:isDead() or p:isKnockedDown() or p:isOnFloor() or (p:getHitReaction() or "") ~= "" then
            return false, "majima_previous_hit_required"
        end
    end
    return native.canStart(c)
end
PY.registerStyleActionHandler(styleId, "finisher", handler)

-- The normal Heavy input path owns the queue. Authorize a short recovery only
-- after a hit and a fresh tap. Leaving the button alone ends the regular move.
local function update(p)
    local ticket, pending = tickets[p], handoffs[p]
    if (not ticket and not pending) or isGamePaused() then return end
    local s = PY.stateFor(p)
    if pending then
        handoffs[p] = nil
        if s.active and s.multiHitToken == pending.stamp and not s.queuedDouble
                and not s.recoveryReleased and p:isAiming() then
            s.queuedDouble, s.queuedDoubleVariant = true, pending.key
        end
    end
    if not ticket then return end
    if not s.active or s.recoveryReleased or s.multiHitToken ~= ticket.stamp
            or not s.queuedDouble or s.queuedDoubleVariant ~= ticket.variant then return end
    local move = s.finisherMove
    if not move or p:GetVariable("MajimaRecoveryReady") ~= move.nodeValue
            or p:GetVariable("ProjectYakuzaHitMarker") ~= move.nodeValue
            or p:getPrimaryHandItem() ~= ticket.item
            or not PY.HeatRules.canAfford(PY.getHeat(p), ticket.move.heatCost) then return end
    p:setVariable("ProjectYakuzaDoubleReady", move.nodeValue)
    PY.tryRecoveryCancel(p, PY.getPlayerStyle(p), s)
end
Events.OnPlayerUpdate.Add(update)
