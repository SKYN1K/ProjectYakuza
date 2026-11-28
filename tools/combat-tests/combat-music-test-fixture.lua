require=function()end
local count=0
local function check(v,message)count=count+1;assert(v,message)end
local clock=1000
getTimestampMs=function()return clock end
isGamePaused=function()return false end
getCore=function()return{getOptionMusicVolume=function()return 8 end}end
local function event()local e={callbacks={}};e.Add=function(fn)e.callbacks[#e.callbacks+1]=fn end;e.Remove=function()end;return e end
Events={OnSave=event(),OnMainMenuEnter=event(),OnGameStart=event(),OnTick=event(),OnTickEvenPaused=event(),OnCreatePlayer=event()}
local handlers={}
ProjectYakuza={styles={akiyama_y5={id='akiyama_y5',name='Akiyama',music=AKIYAMA_PLAYLIST},dragon_of_dojima={id='dragon_of_dojima',name='Dragon',music={{sound='DragonA',title='Dragon A'},{sound='DragonB',title='Dragon B'}}}},on=function(name,fn)handlers[name]=fn end,getPlayerStyle=function(p)return ProjectYakuza.styles[p.style]end,isEquipped=function(p)return p.equipped~=false end,SoundSettings={musicLevel=function()return .45 end}}
local p={style='akiyama_y5',data={ProjectYakuzaMusic={shuffle=false,repeatMode='all'}}}
function p:getModData()return self.data end
function p:isLocalPlayer()return true end
function p:isDead()return self.dead==true end
function p:getVehicle()return nil end
instanceof=function(obj,kind)return kind=='IsoPlayer'and obj==p or kind=='IsoZombie'and obj==true end
ZombRand=function(n)return n-1 end
local events,playing={},{}
local emitter={serial=0,volumes={}}
function emitter:playSoundImpl(name)self.serial=self.serial+1;playing[self.serial]=true;events[#events+1]='play:'..name;return self.serial end
function emitter:stopSoundLocal(id)playing[id]=nil;events[#events+1]='stop:'..id end
function emitter:setPlayRemoteEvents()end
function emitter:set3D()end
function emitter:setVolume(id,value)self.volumes[id]=value end
function emitter:tick()end
function emitter:isPlaying(id)return playing[id]==true end
FMODSoundEmitter={new=function()return emitter end}
local manager={volume=.8,restores=0,unregisterEmitter=function()end,getMusicVolume=function(self)return self.volume end,setMusicVolume=function(self,value)self.volume=value;self.restores=self.restores+1 end}
getSoundManager=function()return manager end
COMBAT_MUSIC_MODULE
local M=ProjectYakuza.CombatMusic
check(#M.themes.akiyama_y5==2,'production Akiyama playlist contains both supplied songs')
local heard={};local last
for i=1,6 do
 M.onHit(p,true,{},1)
 check(M.sound and M.theme.sound~=last,'automatic encounters avoid immediate track repetition even with manual shuffle off')
 heard[M.theme.sound]=true;last=M.theme.sound;M.stop()
end
check(heard.ProjectYakuza_Akiyama_SpeedStar and heard.ProjectYakuza_Akiyama_AffectedFight,'both Speed Star and Affected Fight play automatically')
M.onHit(p,true,{},1);M.mix=.7;local old=M.sound;local base=M.originalMusic;local restores=manager.restores
p.style='dragon_of_dojima';events={};handlers.styleChanged(p,p.style)
check(M.sound~=old and M.theme.sound:find('Dragon')and not M.manual,'style switch immediately picks the destination playlist')
check(events[1]:find('play:',1,true)==1 and events[2]=='stop:'..old,'new song starts before old handle is released')
check(M.mix==.7 and M.originalMusic==base and manager.restores==restores and M.ticking,'style switch preserves mix, ducking and active tick hook')
check(math.abs(emitter.volumes[M.sound]-.315)<.000001,'replacement track receives the continuing mix immediately')
local same=M.sound;handlers.styleChanged(p,p.style);check(M.sound==same,'reselecting the equipped style does not restart music')
p.style='akiyama_y5';handlers.styleChanged(p,p.style)
check(M.theme.sound==last,'Akiyama combat bag survives intervening styles and continues its remaining selection')
local saved=M.sound;for _,fn in ipairs(Events.OnSave.callbacks)do fn()end;check(M.sound==saved,'save does not stop music or discard the prepared combat playlist')
M.setShuffle(p,false);local ok=M.play(p,1,true,'akiyama_y5');check(ok and M.manual,'manual playlist selection still works')
check(M.skip(p,1)and M.theme.sound=='ProjectYakuza_Akiyama_AffectedFight','manual next-track order remains available')
M.userStop(p);p.style='dragon_of_dojima';handlers.styleChanged(p,p.style);check(not M.sound,'switching styles does not start music when no song was active')
p.style='akiyama_y5';M.onHit(p,true,{},0);check(not M.sound,'misses cannot start combat music')
M.onHit(p,true,{},1);p.style='none';handlers.styleChanged(p,'none');check(not M.sound and not M.ticking,'unequipping releases music and its hooks')
M.clear();local empty=true;for _ in pairs(M.combatOrders)do empty=false end;check(empty,'world cleanup clears per-style shuffle bags')
do
 local queued={};ProjectYakuza.AudioWarmup={queue=function(sound)queued[#queued+1]=sound end}
 M.themes.third_style={{sound='ExtraA'},{sound='ExtraB'}};M.playlistOptions=nil;M.prepareCombat(p)
 check(#queued==2,'prewarming is bounded to two style playlists even with more installed styles')
end
return 'PASS '..count..' production combat playlists, random style switches, continuous mix, manual controls and cleanup checks'
