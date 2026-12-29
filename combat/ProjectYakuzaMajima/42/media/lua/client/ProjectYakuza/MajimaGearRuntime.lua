require "ProjectYakuza/Runtime"
require "ProjectYakuza/MajimaGears"
require "ProjectYakuza/AttackEffects"
require "ProjectYakuza/MajimaHandoff"

local PY = ProjectYakuza
local G, H = PY.MajimaGears, PY.Heat
if G.runtime then return end
G.runtime = true
local data = G.data

-- Owner and observer both receive the framework's validated playback rate.
-- Only combo nodes read this second variable. Steps, charges, non-combo
-- strikes and Heat scenes keep their own clocks.
local playback = H.playback
function H.playback(p, extreme, factor)
    playback(p, extreme, factor)
    local style = PY.getPlayerStyle(p)
    if G.owns(style) then
        local rate = tonumber(p:GetVariable("ProjectYakuzaCombatSpeed")) or style.attackSpeed
        p:setVariable("MajimaComboSpeed", rate * G.comboSpeed)
    end
end

-- The native attack event precedes the observer packet. Latch gear here so
-- crossing a threshold mid-swing never changes the playback rate on observers.
local swing = H.onSwing
function H.onSwing(p, move, heatAction)
    swing(p, move, heatAction)
    local style = PY.getPlayerStyle(p)
    if not G.owns(style) then return end
    local h, gear = H.states[p], G.gear(p)
    h.majimaGear, h.majimaMove = gear, move
    h.majimaTrack, h.majimaLastFrame = nil, nil
    if style.id == "majima.breaker" and move and move.majimaSource then
        local rates = move.afterLight and data.breakerFinisher or data.breaker
        h.attackHeatSpeed = rates[gear] / data.breaker[1]
        H.playback(p, h.extreme, h.attackHeatSpeed)
    end
end

local hit = H.onHit
function H.onHit(p, victim, damage, combo)
    local move = combo and (combo.groundMove or combo.finisherMove or combo.activeLightMove)
    local contact = G.hit(move)
    if not contact or not G.owns(PY.getPlayerStyle(p)) then return hit(p,victim,damage,combo) end
    if not combo.active or not victim or not instanceof(victim,"IsoZombie")
            or type(damage) ~= "number" or damage <= 0 or H.isExtreme(p) then return end
    combo.heatVictims = combo.heatVictims or setmetatable({}, {__mode="k"})
    if combo.heatVictims[victim] then return end
    combo.heatVictims[victim] = true
    local h = H.states[p]
    if h then h.lastAction = getTimestampMs() end
    local gain = contact[4] * data.gainRatio
    if gain > 0 then PY.setHeat(p, PY.getHeat(p) + G.points(gain)) end
end

-- Y0 distinguishes light, medium and heavy incoming hits. B42's damage
-- callback exposes injury magnitude instead. Preserve all core exclusions.
local damage = H.onDamage
local excluded = {BLEEDING=true, HUNGRY=true, THIRST=true, SICKNESS=true, POISON=true}
function G.damage(p, kind, value)
    if not p or not instanceof(p,"IsoPlayer") or not p:isLocalPlayer() or
            not G.owns(PY.getPlayerStyle(p)) then return damage(p,kind,value) end
    if excluded[kind] or not PY.isEquipped(p) then return end
    local amount = tonumber(value) or 0
    if amount <= 0 then return end
    local severity = (p:isKnockedDown() or p:isOnFloor() or amount >= 10) and 3 or (amount >= 3 and 2 or 1)
    H.lose(p, G.points(data.loss[severity] * data.lossRatio))
end
Events.OnPlayerGetDamage.Remove(damage)
Events.OnPlayerGetDamage.Add(G.damage)

-- Use the clip's actual clock, not the wall clock. Only the authoritative
-- owner may advance a chain and the framework still requires its hit marker.
local cancel = PY.tryRecoveryCancel
function PY.tryRecoveryCancel(p, style, s)
    if not G.owns(style) then return cancel(p, style, s) end
    if isGamePaused() then return false end
    local ready = PY.MajimaHandoff.prepare(p, style, s)
    local move = s.activeLightMove
    local row = move and PY.MajimaProperties[move.majimaSource]
    local h = H.states[p]
    if s.active and not s.finisherMove and not s.groundMove and row and row.chain
            and h and h.majimaMove == move and p.dbgGetAnimTrackName and
            p:GetVariable("ProjectYakuzaHitMarker") == move.nodeValue then
        local age, _, slot = PY.MajimaHandoff.source(p, move, h.majimaTrack)
        h.majimaTrack = slot
        if age then
            if age * 30 + .00001 < row.chain[h.majimaGear] then return false end
            p:setVariable("ProjectYakuzaChainReady", move.nodeValue)
        end
    end
    if not ready then return false end
    -- The API 3 handoff is one link long. Preserve the pre-combo movement
    -- flag when Slugger or Mad Dog steps straight into a third or later link.
    local prior = PY.finisherHandoffs and PY.finisherHandoffs[p]
    local released = cancel(p,style,s)
    if released and prior then
        local current = PY.finisherHandoffs[p]
        if current and current ~= prior then current.oldIgnore = prior.oldIgnore end
    end
    return released
end

-- Event 29 is a signed per-frame Heat rate. Only integrate the part of its
-- interval actually played. Cut stages specify their original offset.
function G.rateDelta(row, from, to)
    local raw = 0
    for _, rate in ipairs(row.rates) do
        raw = raw + math.max(0, math.min(to,rate[2]) - math.max(from,rate[1])) * rate[3]
    end
    return G.points(raw)
end
function G.updateRates(p)
    if not p or not p:isLocalPlayer() or not p.dbgGetAnimTrackName then return end
    local h = H.states[p]
    -- A long paired scene is active combat, even after the initial debit.
    local action = PY.activeActions and PY.activeActions[p]
    if h and action and action.action and action.action.majimaScene then
        h.lastAction = getTimestampMs()
        return
    end
    local move = h and h.majimaMove
    local row = move and PY.MajimaProperties[move.majimaSource]
    if not row or not row.rates or move.majimaRepeat or H.isExtreme(p) or p:isDead() then return end
    local s = PY.stateFor(p)
    if not s.active or (s.groundMove or s.finisherMove or s.activeLightMove) ~= move then return end
    local age, _, slot = PY.MajimaHandoff.source(p, move, h.majimaTrack)
    if not age then return end
    h.majimaTrack = slot
    local start = move.majimaStartFrame or 0
    local at = age * 30 + start
    local prior = h.majimaLastFrame or start
    if at <= prior then return end
    h.majimaLastFrame = at
    local delta = G.rateDelta(row,prior,at)
    if delta ~= 0 then
        PY.setHeat(p,PY.getHeat(p) + delta)
        h.lastAction = getTimestampMs()
    end
end
Events.OnPlayerUpdate.Add(G.updateRates)
return G
