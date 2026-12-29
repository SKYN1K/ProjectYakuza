require "MajimaBreaker_Style"
require "ProjectYakuza/FinisherChains"

local PY = ProjectYakuza
local buffered = setmetatable({}, {__mode = "k"})

-- The idle and aim groups are selected on each client, including observers.
-- NetworkClient stores the remote player's synchronized Heat on that player.
local fastStance = setmetatable({}, {__mode = "k"})
Events.OnPlayerUpdate.Add(function(player)
    if not player or player:GetVariable("ProjectYakuzaStyle") ~= "majima.breaker" then return end
    local gear = PY.MajimaGears
    local fast = gear and gear.gear(player) == 3 or false
    if fastStance[player] ~= fast then
        player:setVariable("MajimaBreakerFastStance", fast)
        fastStance[player] = fast
    end
end)

-- A joined spin and freeze use two different property.bin rows. The shared
-- gear handler covers the strike. Sample only the appended freeze segment
-- here, and skip it if the final strike itself belongs to the freeze row.
local function freezeHeat(player, state, move)
    local G, H, F = PY.MajimaGears, PY.Heat, PY.AttackEffects
    if not move.breakerFreezeSource or not G or not G.rateDelta or not F or not player.dbgGetAnimTrackName
        or not H or H.isExtreme(player) then return end
    local row = PY.MajimaProperties[move.breakerFreezeSource]
    if not row or not row.rates then return end
    local age, _, slot = PY.MajimaHandoff.source(player, move, state.breakerTrack)
    if not age then return end
    state.breakerTrack = slot
    local frame = math.min(age * 30, move.breakerFreezeEnd) - move.breakerFreezeAt
    local prior = state.breakerFreezeFrame or 0
    if frame <= prior then return end
    state.breakerFreezeFrame = frame
    local delta = G.rateDelta(row, prior, frame)
    if delta ~= 0 then
        PY.setHeat(player, PY.getHeat(player) + delta)
        if H.states[player] then H.states[player].lastAction = getTimestampMs() end
    end
end

-- Each spin contact is one native swing. Only queue the next verified stage.
-- The framework owns the contact marker, transition, interruption and MP proof.
PY.registerStyleInputHandler("majima.breaker", function(player, input)
    local s = PY.stateFor(player)
    local move = s.finisherMove
    if not input.aiming then buffered[player] = nil return false end
    if not s.active or not move or not move.afterLight then return false end
    if not move.breakerAuto and not move.breakerFreeze then return false end
    if move.breakerFreeze then freezeHeat(player, s, move) end
    local style = PY.getPlayerStyle(player)
    local nextKey = PY.FinisherChains.next(style, move)
    if not nextKey then return false end
    if move.breakerAuto and not move.breakerFollow and input.heavyPressed then
        buffered[player] = move.afterLight
    end
    if move.breakerAuto or (move.breakerFreeze and buffered[player] == move.afterLight) then
        if move.breakerFreeze then buffered[player] = nil end
        s.queuedDouble = true
        s.queuedDoubleVariant = nextKey
    end
    return false
end)

PY.on("attackCommitted", function(player, style, move)
    -- B42's handoff lock is for one transition. Once the next swing starts
    -- its native BlockMovement takes over. Restore the original movement
    -- flag before another link can record the previous lock as its baseline.
    if style and style.id == "majima.breaker" and move and move.double and move.afterLight then
        PY.releaseFinisherHandoff(player)
    end
    if not style or style.id ~= "majima.breaker" or not move or not move.afterLight or move.breakerFollow then
        buffered[player] = nil
    elseif not move.double then
        -- A second press can arrive while the first Heavy is still buffered.
        local s = PY.stateFor(player)
        buffered[player] = s.queuedDouble and move.afterLight or nil
    end
end)
PY.on("comboCancelled", function(player) buffered[player] = nil end)
