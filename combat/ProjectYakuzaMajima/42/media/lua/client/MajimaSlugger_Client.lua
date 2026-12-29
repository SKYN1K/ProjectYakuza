require "MajimaSlugger_Style"
require "ProjectYakuza/MajimaSluggerBatEquipmentClient"
require "ProjectYakuza/MajimaGears"
require "ProjectYakuza/MajimaSluggerPresentation"

-- One finisher input carries the entire source sequence. Each new stage
-- still passes the framework's ordinary hit marker and server chain checks.
local PY = ProjectYakuza
local function queueStage(player, style, move)
    if not player or not player:isLocalPlayer() or not move or not move.sluggerNext then return end
    if not style or style.id ~= "majima.slugger" or style.weaponProfile ~= "bat" then return end
    local state = PY.stateFor(player)
    if state.finisherMove == move and PY.FinisherChains.next(style, move) == move.sluggerNext then
        state.queuedDouble = true
        state.queuedDoubleVariant = move.sluggerNext
    end
end
PY.on("attackCommitted", queueStage)

-- Map the source Action_1 thrust and counter to the rebindable Grab key.
-- A successful guard opens a short counter window after the guard releases.
local counters = setmetatable({}, {__mode = "k"})
PY.on("guardHit", function(player)
    local style = PY.getPlayerStyle(player)
    if style and style.id == "majima.slugger" and style.weaponProfile == "bat" then
        counters[player] = getTimestampMs() + 1100
    end
end)
PY.on("styleChanged", function(player) counters[player] = nil end)
PY.on("guardBroken", function(player) counters[player] = nil end)
PY.registerStyleInputHandler("majima.slugger", function(player, input)
    -- If AttemptAttack committed synchronously, the core finished consuming
    -- the previous queue after our callback. Re-arm the next active stage.
    local state = PY.stateFor(player)
    local move = state.active and state.finisherMove
    if move and move.sluggerNext and not state.queuedDouble then
        queueStage(player, PY.getPlayerStyle(player), move)
    end
    local pressed = PY.Bindings.pressed(player, "grab")
    if not pressed or not input.aiming or not PY.Defense.ready(player) or not PY.Sandbox.enabled("Grabs") then return false end
    local style = PY.getPlayerStyle(player)
    if style.weaponProfile ~= "bat" then return false end
    local canCounter = (counters[player] or 0) > getTimestampMs() and PY.MajimaGears.gear(player) == 3
    local variant = canCounter and "counter" or "thrust"
    local ok = PY.requestAction(player, "finisher", variant)
    if ok then counters[player] = nil end
    return ok
end)
