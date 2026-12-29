require "ProjectYakuza/HeatActionPresentation"
require "ProjectYakuza/MajimaHeatVoices"
local PY=ProjectYakuza
if PY.MajimaHeatAudioSync then return end
local C=PY.HeatActionPresentation
local M={expired=0,sourceFrameMs=1000/30,readyWeight=.35}
PY.MajimaHeatAudioSync=M
local start,track,authoredEvents=C.start,C.track,C.authoredEvents
function M.owns(p,s)
    local style=p and PY.getPlayerStyle(p)
    return style and style.id=="majima.mad_dog"and s and s.move and s.move.cmnAudio==true
        and s.move.animation=="Majima_MadDog_HeatDosuGorou"or false
end
function C.start(p,z,move,source)
    local previous=C.states[p]
    local result=start(p,z,move,source)
    local s=C.states[p]
    if s and s~=previous and M.owns(p,s)then s.majimaAudioStartedAt=getTimestampMs()end
    return result
end
function C.track(p,s,clip)
    if not M.owns(p,s)then return track(p,s,clip)end
    -- Match HeatRush.Action's accepted native track and readiness. A previous
    -- outgoing instance must not become the next scene's clock. Packet age is
    -- placement/network information, not an audible presentation clock.
    local owner=s.source and not s.source.remote and s.source.context
    if owner and not s.source.seen then return nil,0 end
    local phase,weight,location
    local slot=owner and s.source.slot
    if slot and p:dbgGetAnimTrackName(slot.layer,slot.slot)==clip then
        phase=p:dbgGetAnimTrackTime(slot.layer,slot.slot);weight=p:dbgGetAnimTrackWeight(slot.layer,slot.slot);location=slot
    else phase,weight,location=PY.AttackEffects.findTrack(p,clip,nil,false)end
    if type(phase)~="number"or phase~=phase or type(weight)~="number"or weight~=weight or weight<M.readyWeight then return nil,0 end
    local source=s.move.pacedAnimation and PY.HeatRushRules.sourceTime(s.move,phase)or phase
    local time=source*1000;local now=getTimestampMs()
    local clock=s.majimaAudioClock
    if not clock or clock.clip~=clip then
        clock={clip=clip,phase=time,wall=now,grace=math.min(C.late(s),math.max(M.sourceFrameMs,now-(s.majimaAudioStartedAt or s.waitAt or now)))}
        s.majimaAudioClock=clock
    else
        clock.grace=math.min(C.late(s),math.max(M.sourceFrameMs,time-clock.phase))
        clock.phase=time;clock.wall=now
    end
    return phase,weight,location
end
function C.authoredEvents(p,s,time,definition)
    if M.owns(p,s)then
        if isGamePaused()then return end
        local clock=s.majimaAudioClock
        if clock then
            -- A late join or skipped render must not start an old whole WAV
            -- from its beginning. Preserve indices, future starts and each
            -- source cue's own recorded lead; do not add contact lead twice.
            for i,event in ipairs((definition or s.move).audioEvents or {})do
                local entry=s.authored[i]
                if time-event.atMs>clock.grace+.001 and(not entry or not entry.done)then
                    s.authored[i]={done=true,majimaAudioExpired=true};M.expired=M.expired+1
                end
            end
        end
    end
    return authoredEvents(p,s,time,definition)
end
