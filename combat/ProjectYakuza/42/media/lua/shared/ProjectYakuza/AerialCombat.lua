require "ProjectYakuza/Registry"
require "ProjectYakuza/StyleViews"
require "ProjectYakuza/Juggling"
require "ProjectYakuza/GrabRules"
local PY=ProjectYakuza
local A={styles={},targets=setmetatable({}, {__mode="k"}),victims=setmetatable({}, {__mode="k"})}
PY.AerialCombat=A
local function now()return getTimestampMs()end
function A.canFollow(player,styleId)
    local victim=A.targets[player];local state=victim and PY.Juggling.get(victim)
    local cfg=state and A.styles[state.style]
    return cfg and state.owner==player and(not styleId or state.style==styleId)and state.remaining>0 and state.hardRemaining>0
        and not victim:isDead()and not victim:isOnFloor()and not victim:isKnockedDown()
        and math.abs(player:getZ()-victim:getZ())<.5 and(player:getX()-victim:getX())^2+(player:getY()-victim:getY())^2<=cfg.range^2 or false
end
function A.hold(victim)
    victim:setStaggerBack(false);victim:setKnockedDown(false);victim:setHitReaction("")
    if ZombieIdleState and victim.changeState then
        local current=string.lower(tostring(victim:getCurrentStateName()))
        if current~="idle"and current~="zombieidlestate"then victim:changeState(ZombieIdleState.instance())end
    end
    victim:setDeferredMovementEnabled(false)
end
local function unhook()
    for _ in pairs(A.victims)do return end
    if A.hooked then A.event.Remove(A.tick);A.hooked=false end
end
function A.release(victim,landed)
    local state=A.victims[victim];if not state then return end
    A.victims[victim]=nil
    victim:setVariable("ProjectYakuzaAerialVictim","");victim:setVariable("ProjectYakuzaAerialStyle","");victim:setVariable("ProjectYakuzaAerialVictimDone","")
    victim:setUseless(state.useless);victim:setIgnoreMovement(state.ignore);victim:setDeferredMovementEnabled(state.deferred)
    if not victim:isDead()and victim:getTarget()==nil then victim:setTarget(state.target)end
    if A.targets[state.owner]==victim then A.targets[state.owner]=nil end
    local cfg=A.styles[state.style]
    if landed and cfg and cfg.landingKnockdown and PY.GrabRules and not(isClient and isClient()and victim.isRemoteZombie and victim:isRemoteZombie())then PY.GrabRules.land(victim,cfg.groundSeconds)end
    unhook()
end
local function present(owner,victim,styleId,value,landing)
    if victim:isDead()or victim:isOnFloor()or victim:isKnockedDown()then A.release(victim);return end
    local config=A.styles[styleId];if not config then return end
    if not landing and(not A.targets[owner]or not PY.Juggling.get(A.targets[owner]))then A.targets[owner]=victim end
    local state=A.victims[victim]
    if state and(state.owner~=owner or state.style~=styleId)then A.release(victim);state=nil end
    if not state then
        PY.HitResponses.releaseStun(victim,"aerial")
        state={owner=owner,style=styleId,useless=victim:isUseless(),ignore=victim:getIgnoreMovement(),deferred=victim:isDeferredMovementEnabled()or PY.Juggling.stumbling(victim),target=victim:getTarget()};A.victims[victim]=state
    end
    state.updated=now();state.last=state.updated;state.landing=landing
    victim:setVariable("ProjectYakuzaAerialVictimDone","");victim:setVariable("ProjectYakuzaAerialStyle",styleId);victim:setVariable("ProjectYakuzaAerialVictim",value)
    victim:setUseless(true);victim:setIgnoreMovement(true);victim:setDeferredMovementEnabled(false);victim:setTarget(nil)
    victim:setHitFromBehind(false);A.hold(victim)
    if not A.hooked then A.event=Events.OnTickEvenPaused or Events.OnTick;A.event.Add(A.tick);A.hooked=true end
end
function A.register(styleId,definition)
    local style=PY.getStyle(styleId);local views=PY.StyleViews.styles[styleId]
    assert(style and type(style.juggling)=="table"and type(definition)=="table","registered juggling style and aerial definition required")
    assert(type(definition.view)=="string"and views and views.views[definition.view],"register the aerial move view first")
    local range=definition.range or 1.5;local landingMs=definition.landingMs or 700
    assert(type(range)=="number"and range==range and range>=.25 and range<=3,"aerial range must be .25..3")
    assert(type(landingMs)=="number"and landingMs==landingMs and landingMs>=50 and landingMs<=5000,"aerial landing duration must be 50..5000ms")
    local phases=definition.hitPhases or{"1","2","3","4"};assert(type(phases)=="table"and #phases>=1 and #phases<=12,"aerial hit phases require 1..12 supplied phases")
    local copy={view=definition.view,range=range,landingMs=landingMs,presentation=style.juggling.presentation or"",launch=definition.launchPhase or"launch",landing=definition.landingPhase or"land",hits={}}
    assert(definition.landingKnockdown==nil or type(definition.landingKnockdown)=="boolean","landingKnockdown must be boolean")
    copy.landingKnockdown=definition.landingKnockdown==true
    assert(definition.groundSeconds==nil or type(definition.groundSeconds)=="number"and definition.groundSeconds>=0 and definition.groundSeconds<=8,"groundSeconds must be 0..8")
    copy.groundSeconds=definition.groundSeconds
    local function phase(value)return type(value)=="string"and #value>0 and #value<=80 and value:match("^[%w_.-]+$")end
    assert(phase(copy.launch)and phase(copy.landing),"invalid aerial launch/landing phase")
    for i,value in ipairs(phases)do assert(phase(value),"invalid aerial hit phase");copy.hits[i]=value end
    A.styles[styleId]=copy
    PY.StyleViews.provider(styleId,function(player)
        local victim=A.targets[player];local state=victim and PY.Juggling.get(victim)
        if state and state.owner==player and state.style==styleId and state.remaining>0 and state.hardRemaining>0
            and not victim:isDead()and not victim:isOnFloor()and not victim:isKnockedDown()
            and math.abs(player:getZ()-victim:getZ())<.5 and(player:getX()-victim:getX())^2+(player:getY()-victim:getY())^2<=copy.range^2 then return copy.view end
    end)
    return copy
end
local function config(result)
    local value=A.styles[result.style]
    return value and value.presentation==result.presentation and value or nil
end
PY.on("juggleStarted",function(owner,victim,result)
    local c=config(result);if not c then return end
    if not A.targets[owner]or not PY.Juggling.get(A.targets[owner])then A.targets[owner]=victim end
    present(owner,victim,result.style,c.launch,false)
end)
PY.on("juggleHit",function(owner,victim,result)
    local c=config(result);if c then present(owner,victim,result.style,c.hits[math.min(#c.hits,math.max(1,result.hits))],false)end
end)
PY.on("juggleEnded",function(owner,victim,result)
    local c=config(result);if not c then return end
    if A.targets[owner]==victim then A.targets[owner]=nil end
    if A.victims[victim]and(result.reason=="timeout"or result.reason=="hit_limit"or result.reason=="ender"or result.reason=="missed_attack")then present(owner,victim,result.style,c.landing,true)
    else A.release(victim)end
end)
function A.tick()
    local time=now();local paused=isGamePaused and isGamePaused()
    for victim,state in pairs(A.victims)do
        local elapsed=math.max(0,time-state.last);state.last=time
        local cfg=A.styles[state.style]
        if paused then state.updated=state.updated+elapsed
        elseif not cfg or victim:isDead()then A.release(victim)
        elseif victim:isOnFloor()then A.release(victim,state.landing==true)
        elseif state.landing and(time-state.updated>=cfg.landingMs or victim:GetVariable("ProjectYakuzaAerialVictimDone")==cfg.landing)then A.release(victim,true)
        elseif not state.landing and not PY.Juggling.get(victim)then A.release(victim)
        else A.hold(victim)end
    end
end
function A.cancel(owner,reason)
    for victim,state in pairs(A.victims)do if state.owner==owner then
        if PY.Juggling.get(victim)then PY.Juggling.finish(victim,reason or"interrupted",false)else A.release(victim)end
    end end
end
PY.on("styleChanged",function(player)A.cancel(player,"owner_changed")end)
PY.on("comboCancelled",function(player)A.cancel(player,"interrupted")end)
PY.on("actionStarted",function(context)if A.styles[context.style.id]and context.kind~="finisher"then A.cancel(context.player,"interrupted")end end)
PY.on("styleRegistered",function(style)
    for victim,state in pairs(A.victims)do if state.style==style.id then A.release(victim)end end
    A.styles[style.id]=nil
end)
function A.clear()
    for victim in pairs(A.victims)do A.release(victim)end
    A.targets=setmetatable({}, {__mode="k"})
end
if Events.OnSave then Events.OnSave.Add(A.clear)end
if Events.OnMainMenuEnter then Events.OnMainMenuEnter.Add(A.clear)end
