require "Majima_Style"
require "ProjectYakuza/Quicksteps"
require "ProjectYakuza/Defense"

local PY = ProjectYakuza
local Q, D = PY.Quicksteps, PY.Defense
local controls = {stepRechargeMs = 3000}
PY.MajimaStyleControls = controls
local function madDog(style)
    return style and style.id == "majima.mad_dog" and style.weaponProfile == "knife"
end

local function stepHistory(player)
    local data = player:getModData()
    local history = data.MajimaQuickstepTimes
    if not history then history = {}; data.MajimaQuickstepTimes = history end
    local now = getTimestampMs()
    for i = #history, 1, -1 do
        local stamp = history[i]
        if type(stamp) ~= "number" or stamp > now or now - stamp >= controls.stepRechargeMs then
            table.remove(history, i)
        end
    end
    return history, now
end
local quota, spend, recovery = Q.quota, Q.spend, Q.recovery
Q.quota = function(player)
    if not madDog(PY.getPlayerStyle(player)) then return quota(player) end
    local history, now = stepHistory(player)
    return math.max(0, Q.limit - #history), #history >= Q.limit and history[1] + controls.stepRechargeMs - now or 0
end
Q.spend = function(player)
    if not madDog(PY.getPlayerStyle(player)) then return spend(player) end
    local history, now = stepHistory(player)
    if #history >= Q.limit then return false end
    history[#history + 1] = now
    return true
end
Q.recovery = function(player)
    if not madDog(PY.getPlayerStyle(player)) then return recovery(player) end
    local history, now = stepHistory(player)
    local remaining = history[1] and history[1] + controls.stepRechargeMs - now or 0
    local gap = math.max(0, (Q.nextAllowed[player:getPlayerNum()] or 0) - now)
    return math.max(0, Q.limit - #history), remaining, gap
end
function controls.drawCooldowns(panel, player)
    local available, remaining, gap = Q.recovery(player)
    local fractions = {}
    for i = 1, Q.limit do
        fractions[i] = i <= available and 1 or (i == available + 1 and 1 - remaining / controls.stepRechargeMs or 0)
    end
    local wait = remaining > 0 and remaining or gap
    local label = wait > 0 and string.format("%.1fs", wait/1000) or "READY"
    local bottom = panel:drawCooldownRow("QUICKSTEP", label, panel.cooldownY, fractions,
        available > 0 and gap == 0, available .. " / " .. Q.limit)
    panel:setHeight(bottom + 4 * panel.factor)
end

-- Use the same Grab / Throw edge and readiness rules as the other styles.
-- Mad Dog's Circle action is a sweep, upgraded to a dagger spin at third gear.
local defenseUpdate = D.update
D.update = function(player)
    local prior = D.input[player]
    local wasDown = prior and prior.g
    local handled = defenseUpdate(player)
    local current = D.input[player]
    if handled or wasDown or not current or not current.g then return handled end
    local style = PY.getPlayerStyle(player)
    if not madDog(style) or not D.ready(player) or not PY.Sandbox.enabled("Grabs") then return handled end
    local thirdGear = PY.Heat.enabled(player) and PY.MajimaGears.gear(player) == 3
    return PY.requestAction(player, "finisher", thirdGear and "frenzy" or "grab_kick")
end

-- Accept the original heavy follow-up as well as Project Yakuza's light input.
PY.on("actionStarted", function(context)
    if context.kind == "quickstep" and madDog(context.style) then
        context.majimaHeavyDown = PY.Bindings.down("finisher")
    end
end)
local pollAttack = Q.pollAttack
Q.pollAttack = function(player, context)
    pollAttack(player, context)
    if not madDog(context.style) then return end
    local down = PY.Bindings.down("finisher")
    local action = context.timedAction
    if down and not context.majimaHeavyDown and player:isAiming() and not action.cleaned and not context.attackIssued then
        action.attackRequested = true
    end
    context.majimaHeavyDown = down
end

-- The native controller requests a linear fraction of its move distance each
-- tick. Match the displacement of the current original GMT frame, keeping the
-- native .08-tile collision checks, position replication and action lifecycle.
local updateStep = Q.Action.update
Q.Action.update = function(self)
    local context, player = self.context, self.character
    local move = context.action
    local curve = move.majimaTravel
    if not curve or not player.dbgGetAnimTrackName then return updateStep(self) end
    local phase = PY.AttackEffects.findTrack(player, move.animation, self.track)
    if not phase or phase <= 0 then return updateStep(self) end
    local fraction = math.min(1, phase / (move.duration * move.speed))
    local frame = fraction * (#curve - 1)
    local index = math.floor(frame) + 1
    local authored = curve[index] + ((curve[index + 1] or curve[index]) - curve[index]) * (frame - index + 1)
    local linear = math.min(1, fraction / .6)
    local view = self.majimaDistanceView
    if not view then
        view = {}
        for key, value in pairs(move) do view[key] = value end
        self.majimaDistanceView = view
    end
    local travelledBeforeRetry = self.progressBase or 0
    view.distance = travelledBeforeRetry + (move.distance - travelledBeforeRetry) * authored / linear
    context.action = view
    local ok, err = pcall(updateStep, self)
    context.action = move
    if not ok then error(err) end
end
