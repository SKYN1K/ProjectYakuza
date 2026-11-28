require "ProjectYakuza/Registry"
require "ProjectYakuza/SoundVariety"
local PY=ProjectYakuza
local A={jobs={},names={},files={}}
PY.AudioWarmup=A
local function hook()
    if A.started and not A.hooked and #A.jobs>0 then Events.OnTick.Add(A.tick);A.hooked=true end
end
function A.queue(name,music)
    if type(name)~="string"or name==""or A.names[name]then return end
    A.names[name]=true;A.jobs[#A.jobs+1]={name=name,music=music==true};hook()
end
function A.style(style)
    if not style then return end
    local sounds=style.sounds or{}
    for _,role in ipairs({"punchImpact","kickImpact","punchSwing","kickSwing","finisher","doubleFinisher","guardHit","grab","throwImpact"})do A.queue(sounds[role])end
    for _,name in pairs(sounds)do A.queue(name)end
end
function A.expand(job)
    local sound=GameSounds and GameSounds.getSound(job.name)
    if not sound then A.names[job.name]=nil;return end
    local clips=PY.SoundVariety.pools[job.name]and PY.SoundVariety.resolve(job.name)or{sound:getRandomClip()}
    for i=#(clips or{}),1,-1 do
        local clip=clips[i];local file=clip and clip:getFile()
        if type(file)=="string"and file~=""and not A.files[file]then
            A.files[file]="queued";table.insert(A.jobs,1,{clip=clip,file=file,music=job.music})
        end
    end
end
function A.tick()
    if isGamePaused and isGamePaused()then return end
    local p=A.player or getSpecificPlayer(0)
    local combat=p and PY.stateFor and PY.stateFor(p)
    if combat and(combat.active or combat.starting)or p and p.isAttackStarted and p:isAttackStarted()then return end
    local music=PY.CombatMusic
    local quiet=not music or not music.sound or getTimestampMs()-(music.lastCombat or 0)>=3000
    local job
    for i=1,#A.jobs do if not A.jobs[i].music or quiet then job=table.remove(A.jobs,i);break end end
    if job then
        local ok,err=pcall(function()
            if not job.clip then A.expand(job);return end
            if not A.emitter then
                A.emitter=FMODSoundEmitter.new();getSoundManager():unregisterEmitter(A.emitter);A.emitter:setPlayRemoteEvents(false)
            end
            local handle=A.emitter:playClip(job.clip,nil)
            if handle and handle~=0 then
                A.emitter:set3D(handle,false);A.emitter:setVolume(handle,0);A.emitter:stopSoundLocal(handle);A.emitter:tick();A.files[job.file]=true
            else A.files[job.file]=nil end
        end)
        if not ok then print("[ProjectYakuza] Audio warm-up: "..tostring(err))end
    end
    if #A.jobs==0 and A.hooked then Events.OnTick.Remove(A.tick);A.hooked=false end
end
function A.start()
    A.started=true;A.player=getSpecificPlayer(0)or A.player
    if A.player then A.style(PY.getPlayerStyle(A.player))end
    hook()
end
function A.clear()
    if A.hooked then Events.OnTick.Remove(A.tick);A.hooked=false end
    if A.emitter then A.emitter:stopAll();A.emitter:tick();A.emitter=nil end
    A.jobs={};A.names={};A.files={};A.player=nil;A.started=false
end
PY.on("styleChanged",function(p)if p:isLocalPlayer()then A.player=p;A.style(PY.getPlayerStyle(p));A.start()end end)
Events.OnGameStart.Add(A.start)
Events.OnCreatePlayer.Add(function(index,p)A.player=p;A.start()end)
Events.OnMainMenuEnter.Add(A.clear)
