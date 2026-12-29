require "ProjectYakuza/Runtime"
require "ProjectYakuza/CombatMusic"
require "ProjectYakuza/UIAudio"
require "ProjectYakuza/KaraokeAudio"
require "ProjectYakuza/KaraokeInput"
require "ProjectYakuza/KaraokeStage"
require "ProjectYakuza/KaraokeSongs"
require "ProjectYakuza/KaraokeRhythm"
require "ProjectYakuza/KaraokeCutaway"
require "ProjectYakuza/KaraokeScenes"
require "ProjectYakuza/KaraokeAudience"
require "ProjectYakuza/KaraokeUI"
require "TimedActions/ISBaseTimedAction"

local PY = ProjectYakuza
local stage, songs, rhythm = PY.KaraokeStage, PY.KaraokeSongs, PY.KaraokeRhythm
local scenes, ui, combat = PY.KaraokeScenes, PY.KaraokeUI, PY.CombatMusic
local cutaway = PY.KaraokeCutaway
local hitAudio = PY.KaraokeAudio
local input = PY.KaraokeInput
local K = {}
PY.Karaoke = K

local function prefs(player)
    local data = player:getModData()
    local settings = data.PYKaraoke or {}
    settings.best = settings.best or {}
    settings.delay = math.min(300, math.max(-300, tonumber(settings.delay) or 0))
    if not songs[settings.selection] then settings.selection = 1 end
    if settings.difficulty ~= 2 then settings.difficulty = 1 end
    data.PYKaraoke = settings
    return settings
end

local function toast(p, message)
    if message and p and not p:isDead() then HaloTextHelper.addText(p, message) end
end

local function stopSound(s)
    if s.handle then
        s.emitter:stopSoundLocal(s.handle)
        s.emitter:tick()
        s.handle = nil
    end
    if s.musicVolume then
        local volume = s.musicVolume
        if getCore():getOptionMusicVolume() ~= s.optionVolume then
            volume = getCore():getOptionMusicVolume()/10
        end
        getSoundManager():setMusicVolume(volume)
        s.musicVolume = nil
    end
    if s.blocked then
        if combat.blockedOwner == s.player then combat.blockedOwner = s.prevBlocked end
        s.blocked = nil
    end
end

local function finishPerformance(s)
    hitAudio.stop(s)
    s.previewEnd = nil
    PY.KaraokeAudience.stop()
    cutaway.stop()
    scenes.stop()
    if s.standHidden then
        pcall(PY.KaraokeSets.showStand, s.stage, true)
        s.standHidden = nil
    end
    if ui.restoreHud then ui.restoreHud(s) end
    stopSound(s)
    local action = s.action
    s.action = nil
    if action and action.action then action:forceComplete() end
end

function K.close()
    local s = K.session
    if not s then return end
    input.detach(s,K)
    K.session = nil
    s.player:setBlockMovement(s.wasBlocked)
    s.panel:removeFromUIManager()
    finishPerformance(s)
end

function K.resume()
    local s = K.session
    if not s or not isGamePaused() then return end
    s.lastTick = getTimestampMs()
    setGameSpeed(1)
end

-- A vanilla timed action controls only the singer's posture and visible hands.
-- The original equipped items, survivor position and style stay untouched.
local Perform = ISBaseTimedAction:derive("PYKaraokePerform")
function Perform:isValid()
    return K.session == self.session and self.session.action == self
end
function Perform:isUsingTimeout() return false end
function Perform:start()
    self:setOverrideHandModels(nil, nil)
    self.pose = "PYK_Sway"
    self:setActionAnim(self.pose)
end
function Perform:update()
    local s = self.session
    if not self:isValid() then return end
    local beat = (s.elapsed - s.song.offsetMs) / s.chart.beat
    local pose, prop, secondary = cutaway.pose()
    if not pose then
        if beat < 0 then pose = "PYK_Yes"
        elseif s.chart.holding or beat % 8 < 5 then pose = "PYK_Vocal"
        elseif beat % 16 >= 14 then pose = "PYK_Yes"
        else pose = "PYK_Sway" end
        prop = pose=="PYK_Vocal" and "PYK_Microphone" or "PYK_MicrophoneIdle"
    end
    if self.prop ~= prop or self.secondary ~= secondary then
        if prop or secondary then self:setOverrideHandModelsString(prop, secondary)
        else self:setOverrideHandModels(nil, nil) end
        self.prop, self.secondary = prop, secondary
    end
    if self.pose ~= pose then self:setActionAnim(pose); self.pose = pose end
end
function Perform:stop()
    ISBaseTimedAction.stop(self)
    if self:isValid() then self.session.action=nil; K.close() end
end
function Perform:perform()
    ISBaseTimedAction.perform(self)
    if self:isValid() then self.session.action=nil; K.close() end
end

local function warm(s)
    if PY.AudioWarmup then PY.AudioWarmup.queue(songs[s.prefs.selection].sound, true) end
end

function K.open(p, target)
    if K.session then return false, "Already at the mic." end
    if not p or isClient() or isServer() or getNumActivePlayers() ~= 1 then
        return false, "Karaoke needs one local player."
    end
    target = target or stage.nearby(p)
    if not target then return false, "Stand within three tiles of a karaoke stage." end
    if PY.isBusy(p) or p:isBlockMovement() or p:isAiming() or p:isAsleep()
        or p:isOnFloor() or p:isKnockedDown() or p:getVehicle() then
        return false, "Finish your current action before singing."
    end
    if not stage.atMic(p, target) then return stage.approach(p, target, K.open) end
    local s = {player=p, stage=target, prefs=prefs(p), phase="choose", wasBlocked=p:isBlockMovement(),
               health=p:getBodyDamage():getOverallBodyHealth()}
    s.panel = ui.show(s, K)
    K.session = s
    input.attach(s,K)
    p:setBlockMovement(true)
    p:faceLocationF(target.x, target.y+0.7)
    warm(s)
    hitAudio.menu(s, "open")
    return true
end

function K.select(index, difficulty, delay)
    local s = K.session
    if not s or s.phase ~= "choose" then return end
    local settings = s.prefs
    if index then
        -- Kahlua uses signed remainder for negative operands.
        settings.selection = ((index-1) % #songs + #songs) % #songs + 1
        warm(s)
    end
    if difficulty then settings.difficulty = difficulty end
    if delay then settings.delay = math.min(300, math.max(-300, delay)) end
    hitAudio.menu(s, "cursor")
end

function K.play(preview)
    local s = K.session
    if not s or s.phase ~= "choose" then return end
    if ISTimedActionQueue.isPlayerDoingAction(s.player) or PY.isBusy(s.player) then
        toast(s.player, "Finish your current action before singing.")
        return
    end
    s.player:faceLocationF(s.stage.x, s.stage.y+0.7)
    s.song = songs[s.prefs.selection]
    s.lines, s.line = nil, 0
    s.chart = rhythm.new(s.song, s.prefs.difficulty)
    s.inputSources = {}
    hitAudio.bind(s)
    s.elapsed = -4 * s.chart.beat
    if preview then
        s.elapsed, s.previewEnd = cutaway.previewWindow(s.song)
        if not s.previewEnd then return end
    else
        s.lines = PY.karaokeLyrics(s.song)
    end
    s.phase, s.lastTick = "perform", getTimestampMs()
    local action = ISBaseTimedAction.new(Perform, s.player)
    action.session, action.useProgressBar = s, false
    action.stopOnWalk, action.stopOnRun = false, false
    s.action = action
    if not ISTimedActionQueue.add(action) then
        K.close()
        toast(s.player, "Cannot start karaoke right now.")
        return
    end
    s.prevBlocked, s.blocked = combat.blockedOwner, true
    if combat.sound then combat.stop() end
    combat.blockedOwner = s.player
    local ok, err = pcall(PY.KaraokeAudience.start, s.player, s.stage)
    if not ok then
        print("[ProjectYakuzaKaraoke] Could not start audience: " .. tostring(err))
        K.close()
        return
    end
    cutaway.start(s)
    if PY.KaraokeSets.showStand then
        s.standHidden = pcall(PY.KaraokeSets.showStand, s.stage, false)
    end
    if ui.hideHud then ui.hideHud(s) end
    scenes.start(s.player, s.stage, s.song)
    hitAudio.menu(s, "confirm")
end

local function startSound(s)
    if not s.emitter then
        s.emitter = FMODSoundEmitter.new()
        getSoundManager():unregisterEmitter(s.emitter)
        s.emitter:setPlayRemoteEvents(false)
    end
    local id = s.emitter:playSoundImpl(s.song.sound, false, nil)
    if not id or id == 0 then return false end
    s.handle = id
    s.musicVolume, s.optionVolume = getSoundManager():getMusicVolume(), getCore():getOptionMusicVolume()
    getSoundManager():setMusicVolume(0)
    s.emitter:set3D(id, false)
    s.emitter:setVolume(id, PY.SoundSettings and PY.SoundSettings.musicLevel() or 0.36)
    s.emitter:tick()
    s.elapsed, s.lastTick = 0, getTimestampMs()
    return true
end

local function showResult(s)
    finishPerformance(s)
    s.player:setBlockMovement(s.wasBlocked)
    local key = s.song.sound .. "_" .. s.prefs.difficulty
    local best = s.prefs.best[key] or 0
    s.newBest = s.chart.score > best
    s.prefs.best[key] = math.max(best, s.chart.score)
    s.phase = "result"
    hitAudio.menu(s, "result")
end

function K.back()
    local s = K.session
    if not s then return end
    hitAudio.menu(s, "cancel")
    if s.phase == "choose" then K.close(); return end
    finishPerformance(s)
    s.player:setBlockMovement(true)
    s.phase, s.chart = "choose", nil
    s.panel.pressed = {}
end

function K.input(lane, pressed, source)
    local s = K.session
    if not s or s.phase ~= "perform" or not s.handle or s.previewEnd then return end
    if pressed and isGamePaused() then return end
    source = source or "keyboard"
    s.inputSources = s.inputSources or {}
    local held = s.inputSources[lane] or {}
    s.inputSources[lane] = held
    if pressed then
        if held[source] then return end
        local already = false
        for _ in pairs(held) do already = true; break end
        held[source] = true
        if already then return end
    else
        held[source] = nil
        for _ in pairs(held) do return end
    end
    local t = s.elapsed - s.prefs.delay
    if not isGamePaused() then t = t + math.max(0, getTimestampMs() - s.lastTick) end
    if pressed and not isGamePaused() then rhythm.press(s.chart,t,lane)
    elseif not pressed then rhythm.release(s.chart,t,lane) end
    hitAudio.sync(s)
end

local function update(s)
    local p, now = s.player, getTimestampMs()
    input.update(s,K)
    if K.session ~= s then return end
    if isGamePaused() then
        hitAudio.sync(s)
        s.lastTick=now
        -- Some game states skip key events for panels when simulation stops.
        -- Keep a second escape path even if the panel never sees onKeyPress.
        if GameKeyboard and GameKeyboard.isKeyPressed and not getCore():isDoingTextEntry() then
            if GameKeyboard.isKeyPressed(Keyboard.KEY_ESCAPE) then
                GameKeyboard.eatKeyPress(Keyboard.KEY_ESCAPE)
                K.close()
                return
            elseif GameKeyboard.isKeyPressed(Keyboard.KEY_RETURN) then
                GameKeyboard.eatKeyPress(Keyboard.KEY_RETURN)
                K.resume()
                return
            end
        end
        if s.phase=="perform" then
            cutaway.paused(s.elapsed)
            scenes.update(s.elapsed)
        end
        return
    end
    local hit = p:getHitReaction()
    local health = p:getBodyDamage():getOverallBodyHealth()
    if p:isDead() or p:isKnockedDown() or p:isOnFloor() or p:isAsleep() or p:isAiming()
        or health < s.health - 0.5 or PY.isBusy(p) or (hit and hit ~= "")
        or not stage.atMic(p, s.stage) then K.close(); return end
    s.health = math.max(s.health, health)
    if s.phase ~= "perform" then return end
    if not ISTimedActionQueue.hasAction(s.action) then K.close(); return end
    PY.KaraokeAudience.update()
    s.elapsed = s.elapsed + math.max(0, now - s.lastTick)
    s.lastTick = now
    if s.previewEnd then
        if s.elapsed >= s.previewEnd then K.back(); return end
        cutaway.update(s.elapsed)
        scenes.update(s.elapsed)
        return
    end
    if s.elapsed >= 0 and not s.handle then
        if not startSound(s) then
            K.back()
            toast(p, "Could not play this song. Check the local music library.")
            return
        end
    elseif s.handle then
        s.emitter:tick()
        if s.elapsed > 300 and s.elapsed < s.song.endMs - 500 and not s.emitter:isPlaying(s.handle) then
            K.back()
            toast(p, "Playback stopped. Check the local music library.")
            return
        end
    end
    cutaway.update(s.elapsed)
    scenes.update(s.elapsed)
    if s.lines then
        while s.lines[s.line+1] and s.lines[s.line+1].ms <= s.elapsed-s.prefs.delay do s.line = s.line+1 end
    end
    rhythm.update(s.chart, s.elapsed - s.prefs.delay)
    hitAudio.sync(s)
    if s.elapsed >= s.song.endMs then showResult(s) end
end

Events.OnTickEvenPaused.Add(function()
    if not K.session then return end
    local ok, err = pcall(update, K.session)
    if not ok then
        print("[ProjectYakuzaKaraoke] Performance interrupted: " .. tostring(err))
        K.close()
    end
end)
Events.OnPlayerDeath.Add(function(p) if K.session and K.session.player == p then K.close() end end)
Events.OnMainMenuEnter.Add(K.close)
Events.OnSave.Add(K.close)
