require=function()end
local checks=0
local function check(v,message)checks=checks+1;assert(v,message)end
local function event()local e={callbacks={}};e.Add=function(fn)e.callbacks[#e.callbacks+1]=fn end;e.Remove=function(fn)for i=#e.callbacks,1,-1 do if e.callbacks[i]==fn then table.remove(e.callbacks,i)end end end;return e end
Events={OnSave=event(),OnTick=event(),OnGameStart=event(),OnCreatePlayer=event(),OnMainMenuEnter=event()}
local clock,paused=1000,false
getTimestampMs=function()return clock end;isGamePaused=function()return paused end
local p={};local combat={};local style={id='akiyama_y5',soundVariety=true,sounds={punchImpact='ProjectYakuza_TestImpact',punchSwing='ProjectYakuza_TestSwing',heatGain='ProjectYakuza_TestAlias'}}
local handlers={}
ProjectYakuza={on=function(name,fn)handlers[name]=fn end,getPlayerStyle=function()return style end,stateFor=function()return combat end}
function p:isLocalPlayer()return true end;function p:isAttackStarted()return combat.active==true end
getSpecificPlayer=function()return p end
local function clip(file)return{getFile=function()return file end}end
local clips={clip('impact1.wav'),clip('impact2.wav')};local swing=clip('swing.wav');local musicClip=clip('music.mp3');local selections=0
GameSounds={getSound=function(name)
 if name=='ProjectYakuza_TestImpact'then return GameSounds.pool end
 if name=='ProjectYakuza_TestSwing'or name=='ProjectYakuza_TestAlias'then return GameSounds.swing end
 if name=='ProjectYakuza_TestMusic'then return GameSounds.music end
end}
GameSounds.pool={getRandomClip=function()selections=selections+1;return clips[(selections-1)%2+1]end}
GameSounds.swing={getRandomClip=function()return swing end};GameSounds.music={getRandomClip=function()return musicClip end}
SOUND_VARIETY
local V=ProjectYakuza.SoundVariety;V.registerPool('ProjectYakuza_TestImpact',2)
local played,handles,serial={}, {},0
local emitter={}
function emitter:setPlayRemoteEvents(value)check(value==false,'preload emitter never sends remote events')end
function emitter:playClip(value,parent)check(parent==nil,'preloading has no character/world owner');serial=serial+1;handles[serial]={clip=value,paused=true,volume=0};played[value:getFile()]=(played[value:getFile()]or 0)+1;return serial end
function emitter:set3D(handle,value)check(value==false,'preloading is local 2D')end
function emitter:setVolume(handle,value)check(value==0,'all preload handles remain inaudible');handles[handle].volume=value end
function emitter:stopSoundLocal(handle)handles[handle].stopped=true end
function emitter:tick()for _,handle in pairs(handles)do check(handle.stopped and handle.volume==0,'handle is stopped before emitter tick can start playback')end end
function emitter:stopAll()for _,handle in pairs(handles)do handle.stopped=true end end
FMODSoundEmitter={new=function()return emitter end}
getSoundManager=function()return{unregisterEmitter=function(self,value)check(value==emitter,'private warmup emitter is removed from automatic world updates')end}end
AUDIO_WARMUP
local A=ProjectYakuza.AudioWarmup
ProjectYakuza.CombatMusic={sound=99,lastCombat=clock,prepareCombat=function()A.queue('ProjectYakuza_TestMusic',true)end}
A.start();ProjectYakuza.CombatMusic.prepareCombat(p);local before=#A.jobs;paused=true;A.tick();check(#A.jobs==before,'paused game defers native cache work');paused=false
combat.active=true;A.tick();check(#A.jobs==before and serial==0,'attack path never executes preloading');combat.active=false
for i=1,30 do local previous=serial;A.tick();check(serial-previous<=1,'at most one native file is warmed per tick')end
check(played['impact1.wav']==1 and played['impact2.wav']==1 and played['swing.wav']==1,'original SFX pool clips and shared aliases are loaded once')
check(not played['music.mp3']and #A.jobs>0,'long music loads wait for a combat lull')
clock=clock+3001;for i=1,5 do A.tick()end
check(played['music.mp3']==1 and #A.jobs==0 and not A.hooked,'next music file warms quietly and idle hook is removed')
local cached=V.clips.ProjectYakuza_TestImpact;local previous=selections
for _,fn in ipairs(Events.OnSave.callbacks)do fn()end
check(V.clips.ProjectYakuza_TestImpact==cached,'saving preserves resolved native clip metadata')
V.resolve('ProjectYakuza_TestImpact');check(selections==previous,'first hit after save performs no fresh clip enumeration')
A.style(style);A.queue('ProjectYakuza_TestMusic',true);check(#A.jobs==0,'repeat style use does not reload warmed sounds')
A.clear();check(not A.hooked and not A.emitter and #A.jobs==0,'world exit releases emitter and pending work')
return 'PASS '..checks..' muted native-cache preloading, per-frame budget, attack/pause deferral, save cache and cleanup checks'
