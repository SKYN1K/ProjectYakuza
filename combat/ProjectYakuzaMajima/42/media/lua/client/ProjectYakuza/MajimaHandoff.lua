require "ProjectYakuza/Runtime"
require "ProjectYakuza/MajimaGears"
require "ProjectYakuza/AttackEffects"

-- A native swing leaves the melee child before the next swing has blended in.
-- Keep the outgoing clip under that child during this gap. The aim nodes are
-- visual only: no extra attack events, movement locks, damage or input.
local PY = ProjectYakuza
if PY.MajimaHandoff then return end
local M = {}
PY.MajimaHandoff = M
local pending = setmetatable({}, {__mode = "k"})
local function clear(p)
    if not pending[p] then return end
    pending[p] = nil
    p:setVariable("MajimaComboSource", "")
    p:clearVariable("MajimaComboPhase")
end
local function identity(p, layer, slot)
    if p.dbgGetAnimTrack then return p:dbgGetAnimTrack(layer, slot) end
    return layer * 16 + slot
end
local function matches(p, at, name)
    return at and p:dbgGetAnimTrackName(at.layer, at.slot) == name and
        (not at.track or at.track == identity(p, at.layer, at.slot))
end

-- Never feed the scalar-driven root clock back into the real attack. A
-- matching child can change slots when a previous attack finishes fading.
function M.source(p, move, at)
    if not move.majimaCombo then return PY.AttackEffects.findTrack(p, move.animation, at) end
    if at and at.layer > 0 and matches(p, at, move.animation) then
        return p:dbgGetAnimTrackTime(at.layer, at.slot), p:dbgGetAnimTrackWeight(at.layer, at.slot), at
    end
    local best, weight, time
    local playback = PY.stateFor(p).nativePlayback
    local key = playback and playback.move == move and playback.key
    for layer = 1, 7 do
        for slot = 0, 15 do
            local name = p:dbgGetAnimTrackName(layer, slot)
            if not name or name == "" then break end
            if name == move.animation then
                local track = identity(p, layer, slot)
                local w = p:dbgGetAnimTrackWeight(layer, slot)
                if (not key or key == track) and (not weight or w > weight) then
                    best = {layer=layer, slot=slot, track=track}
                    weight, time = w, p:dbgGetAnimTrackTime(layer, slot)
                end
            end
        end
    end
    if best then return time, weight, best end
    -- Root-only melee has no aiming layer beneath it to host a second pose.
    if not pending[p] then return PY.AttackEffects.findTrack(p, move.animation) end
end

local function publish(p, link, time)
    time = math.min(link.length, time)
    if link.time and time <= link.time then return end
    link.previous, link.time = link.time or time, time
    p:setVariable("MajimaComboPhase", time / link.length)
end
local function rootReady(p, link, snapshot)
    for slot = 0, 15 do
        local name = p:dbgGetAnimTrackName(0, slot)
        if not name or name == "" then break end
        if name == link.move.animation then
            local track = identity(p, 0, slot)
            local weight = p:dbgGetAnimTrackWeight(0, slot)
            if snapshot then
                if weight > 0 then link.excluded[track] = true end
            elseif not link.excluded[track] and weight >= .99999 then
                -- Native playback can consume the preceding publication.
                local time = p:dbgGetAnimTrackTime(0, slot)
                if time + .0005 >= link.previous and time <= link.time + .0005 then return true end
            end
        end
    end
    return false
end
local function queued(s)
    return s.queued > 0 or s.queuedFinisher or s.queuedDouble
end

function M.prepare(p, style, s)
    if not s.active or s.groundMove or s.recoveryReleased or not queued(s) or not p:isAiming()
            or not p.dbgGetAnimTrackName then return true end
    local move = s.finisherMove or s.activeLightMove
    if not move or not move.majimaCombo or p:GetVariable("ProjectYakuzaClipStarted") ~= move.nodeValue then return true end
    if s.finisherMove then
        if not s.queuedDouble or not move.doubleAt then return true end
        -- Optional Mad Dog slashes need a confirmed hit and enough Heat.
        if move.majimaRecoveryAt and not move.majimaNextFinisher and
                p:GetVariable("ProjectYakuzaDoubleReady") ~= move.nodeValue then return true end
    end
    local link = pending[p]
    if link and link.token ~= s.multiHitToken then return false end
    local time, weight, at = M.source(p, move, link and link.at)
    if not time or at.layer == 0 then return true end
    local length = move.duration * move.speed
    if time >= length - .00001 then return true end
    if weight < .99999 then return false end
    local now = getTimestampMs()
    if not link then
        if s.majimaMirrorSkipped == s.multiHitToken then return true end
        link = {style=style.id, token=s.multiHitToken, move=move, length=length,
            speed=tonumber(p:GetVariable("MajimaComboSpeed")) or move.speed, excluded={},
            deadline=s.startedAt + move.duration * 1000 + 1200, requested=now}
        pending[p] = link
        rootReady(p, link, true)
    end
    link.at, link.updated = at, now
    publish(p, link, time)
    p:setVariable("MajimaComboSource", move.animation)
    if rootReady(p, link) then return true end
    -- An incompatible aim graph must not swallow a correctly buffered link.
    if now - link.requested > 260 then
        s.majimaMirrorSkipped = s.multiHitToken
        clear(p)
        return true
    end
    return false
end

local function update(p)
    local link = pending[p]
    if not link then return end
    local now = getTimestampMs()
    if isGamePaused() then link.paused = link.paused or now; return end
    if link.paused then
        local pause = now - link.paused
        link.deadline, link.updated, link.requested = link.deadline + pause, link.updated + pause, link.requested + pause
        link.paused = nil
    end
    local s, style = PY.stateFor(p), PY.getPlayerStyle(p)
    if now > link.deadline or not style or style.id ~= link.style or not PY.isEquipped(p)
            or p:isDead() or not p:isAiming() or p:isAimAtFloor() or p:isKnockedDown() or p:isOnFloor()
            or p:isClimbing() or p:getVehicle() or (p:getHitReaction() or "") ~= "" then return clear(p) end
    if s.active and s.multiHitToken ~= link.token then
        local move = s.finisherMove or s.activeLightMove
        if not move or not move.majimaCombo then return clear(p) end
        local _, weight = M.source(p, move)
        if weight and weight >= .99999 then return clear(p) end
    elseif not s.starting and not queued(s) then
        return clear(p)
    elseif s.active and not s.recoveryReleased then
        return
    end
    local age = matches(p, link.at, link.move.animation) and p:dbgGetAnimTrackTime(link.at.layer, link.at.slot)
    publish(p, link, age or link.time + (now - link.updated) * link.speed / 1000)
    link.updated = now
end
for _, event in ipairs({"styleChanged", "comboExpired", "comboCancelled"}) do PY.on(event, clear) end
PY.on("actionCancelled", function(c) clear(c.player) end)
-- The framework retains the previous Heavy branch during combo recovery.
-- Leave real follow-ups available, but a completed terminal stage must let
-- the next press start a fresh Heavy instead of targeting an exhausted chain.
PY.on("finisherFinished", function(p, step, move)
    if not move or not move.majimaCombo then return end
    local s, style = PY.stateFor(p), PY.getPlayerStyle(p)
    if s.queuedDouble or not PY.MajimaGears.owns(style) or PY.FinisherChains.next(style, move) then return end
    s.finisherBranch, s.finisherFinishedAt, s.finisherExtreme, s.finisherReverse = nil, nil, nil, nil
    s.finisherSequence, s.finisherStage = nil, nil
end)
Events.OnPlayerUpdate.Add(update)
local function clearAll()
    for p in pairs(pending) do clear(p) end
end
Events.OnSave.Add(clearAll)
Events.OnMainMenuEnter.Add(clearAll)
