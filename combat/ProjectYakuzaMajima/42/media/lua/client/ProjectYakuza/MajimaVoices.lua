require "ProjectYakuza/CombatVoices"
require "ProjectYakuza/MajimaSounds"
local PY=ProjectYakuza
if PY.MajimaVoices then return end
local V=PY.CombatVoices
local C=PY.CombatVoiceLines
local F={states=setmetatable({}, {__mode="k"})}
PY.MajimaVoices=F
local originalPlay=V.play
local originalQueue=V.queue
local attackSounds={
    ["majima.mad_dog"]=PY.MajimaVoiceSounds.CombatSpecialMove,
    ["majima.thug"]="ProjectYakuza_Majima_ThugAttack",
    ["majima.slugger"]="ProjectYakuza_Majima_SluggerAttack",
    ["majima.breaker"]="ProjectYakuza_Majima_BreakerAttack",
}
-- Use each style's own attack clips for heavier moves. Light punches use the
-- shorter, common attack_s clips between quick hits.
local styleAttacks={
    CombatSpecialMove=true, CombatDoubleFinisher=true, CombatLaunchAttack=true,
    CombatRunningAttack=true, CombatRunningHeavyAttack=true, CombatQuickstepAttack=true,
    CombatCounterAttack=true, CombatHeavyAttack=true, CombatFinisher=true,
}
local extraSounds={
    CombatStanceEntry="ProjectYakuza_Majima_StanceEntry",
    CombatCrouchedTaunt=PY.MajimaVoiceSounds.CombatTaunt,
    CombatGuardHit=PY.MajimaVoiceSounds.CombatGettingHit,
    CombatExtremeHeatActivation=PY.MajimaVoiceSounds.CombatChargedAttack,
}
function F.mix()
    local level=PY.SoundSettings and PY.SoundSettings.voiceLevel()or 1
    if F.voiceMix==level then return end
    local complete=true
    for key in pairs(PY.MajimaHeatVoiceKeys)do
        local name=PY.MajimaHeatSounds[key]
        local sound=name and GameSounds and GameSounds.getSound(name)
        if sound then sound:setUserVolume(level)else complete=false end
    end
    if complete then F.voiceMix=level end
end
local function state(p)
    local s=F.states[p]
    if not s then s={lines={}};F.states[p]=s end
    return s
end
function F.style(p)
    local style=p and PY.getPlayerStyle(p)
    return style and attackSounds[style.id] and style or nil
end
function F.sceneOwns(p)
    local context=PY.activeActions and PY.activeActions[p]
    return context and context.action and context.action.cmnAudio==true or false
end
function F.route(p,id)
    if not F.style(p)then return false end
    if not V.ready()then return true end
    local descriptor=p:getDescriptor()
    local prefix=descriptor and descriptor:getVoicePrefix()
    if prefix~="VoiceMale"and prefix~="VoiceFemale"then return false end
    return V.recorded(p,id)==nil
end
function F.recorded(id,style)
    for _=1,8 do
        if style and style.id~="majima.mad_dog" and styleAttacks[id] then return attackSounds[style.id] end
        local sound=PY.MajimaVoiceSounds[id] or extraSounds[id]
        if sound then return sound end
        id=C.fallbacks[id]
        if not id then return nil end
    end
end
function F.play(p,id)
    if not C.byId[id]or not V.allowed(p)or not F.style(p)or isGamePaused()then return false,"unavailable"end
    if F.sceneOwns(p)then return false,"scene_owns_voice"end
    local style=F.style(p)
    local name=F.recorded(id,style)
    if not name then return false,"missing_recording"end
    local level=PY.SoundSettings and PY.SoundSettings.voiceLevel()or 1
    local scale=(style.combatVoiceVolume or 1)*(style.combatVoiceGains and style.combatVoiceGains[id]or 1)*level
    if type(scale)~="number"or scale~=scale or scale<=0 then return false,"muted"end
    local time=getTimestampMs()
    local s=state(p)
    if time<(s.nextAt or 0)or time<(s.lines[id]or 0)then return false,"cooldown"end
    local emitter=p:getEmitter()
    if s.handle and emitter:isPlaying(s.handle)then return false,"voice busy"end
    local sound=GameSounds and GameSounds.getSound(name)
    if not sound then return false,"missing sound"end
    local handle=p:playSound(name)
    if type(handle)~="number"or handle==0 then return false,"playback refused"end
    emitter:setVolume(handle,scale)
    s.handle=handle;s.nextAt=time+250;s.lines[id]=time+C.byId[id].cooldown*1000
    return true,handle
end
function V.play(p,id)
    if F.style(p)and F.sceneOwns(p)then return false,"scene_owns_voice"end
    if F.route(p,id)then return F.play(p,id)end
    return originalPlay(p,id)
end
function V.queue(p,id)
    if F.style(p)and not V.ready()then
        if not V.allowed(p)then return end
        local combo=PY.stateFor(p)
        state(p).pending={id=id,stamp=combo.multiHitToken or combo.startedAt,at=getTimestampMs()+20}
        return
    end
    return originalQueue(p,id)
end
function F.clear(p)
    local function stop(player,s)
        if s.handle then local emitter=player:getEmitter();if emitter:isPlaying(s.handle)then emitter:stopSound(s.handle)end end
    end
    if p then local s=F.states[p];if s then stop(p,s)end;F.states[p]=nil
    else for player,s in pairs(F.states)do stop(player,s)end;F.states=setmetatable({}, {__mode="k"})end
end
function F.update(p)
    if not p or not p:isLocalPlayer()then return end
    F.mix()
    if not F.style(p)or not V.allowed(p)then if F.states[p]then F.clear(p)end;return end
    if V.ready()then local s=F.states[p];if s then s.pending=nil end;return end
    local s=state(p)
    local time=getTimestampMs()
    if isGamePaused()then if s.pending then s.pending=nil end;return end
    local stunned=V.stunned(p)
    if stunned and not s.stunned then F.play(p,"CombatGettingStunned")end
    s.stunned=stunned
    if s.pending and time>=s.pending.at then
        local pending=s.pending;s.pending=nil
        local combo=PY.stateFor(p)
        if not stunned and combo.active and(combo.multiHitToken or combo.startedAt)==pending.stamp then
            local id=combo.groundMove and V.forMove(F.style(p),combo.groundMove,"ground")or pending.id
            if id then V.play(p,id)end
        end
    end
end
PY.on("styleChanged",F.clear)
PY.on("comboCancelled",function(p)local s=F.states[p];if s then s.pending=nil end end)
PY.on("actionStarted",function(context)if context.player and F.style(context.player)and context.action and context.action.cmnAudio then F.clear(context.player)end end)
Events.OnPlayerUpdate.Add(F.update)
Events.OnGameStart.Add(function()F.clear();F.voiceMix=nil;F.mix()end)
Events.OnMainMenuEnter.Add(function()F.clear()end)
