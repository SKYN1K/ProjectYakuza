require "ProjectYakuza/FinisherChains"
ProjectYakuza = ProjectYakuza or {}
do
local S={sequence=0,received=setmetatable({}, {__mode="k"})}
ProjectYakuza.VictimSync=S
function S.next()
    S.sequence=S.sequence+1
    return S.sequence
end
function S.accept(owner,victim,sequence,kind)
    if type(sequence)~="number"or sequence~=sequence or sequence<1 or sequence>1000000000 or sequence~=math.floor(sequence)then return false end
    local previous=S.received[victim]
    if previous and sequence<=previous.sequence then return false end
    S.received[victim]={sequence=sequence,kind=kind,owner=owner.getOnlineID and owner:getOnlineID()or owner}
    return true
end
function S.resetOwner(id)
    for victim,entry in pairs(S.received)do if entry.owner==id then S.received[victim]=nil end end
    local J=ProjectYakuza.Juggling
    if J then
        for victim,state in pairs(J.states)do if state.remote and state.owner and state.owner.getOnlineID and state.owner:getOnlineID()==id then J.finish(victim,"owner_changed",false)end end
        for victim,owner in pairs(J.receivedOwners or{})do if owner==id then J.received[victim]=nil;J.receivedOwners[victim]=nil end end
    end
    local H=ProjectYakuza.HitResponses
    if H then for victim,state in pairs(H.stuns)do if state.remote and state.owner and state.owner.getOnlineID and state.owner:getOnlineID()==id then H.releaseStun(victim,"owner_changed")end end end
end
function S.clear()S.received=setmetatable({}, {__mode="k"})end
end
do
local C={defaults={maxStocks=6,gainPerDamage=1.25,secondaryTargetGain=1,lossPerDamage=.5,idleGraceMs=3000,idleLossPerSecond=4,knockdownLoss=8,secondsPerStock=4.125,attackFuelCost=1.5,extremeDamage=1.5,extremeSpeed=1.2,retainStocks=true}}
ProjectYakuza.HeatRules=C
local limits={maxStocks={1,32},gainPerDamage={0,100},secondaryTargetGain={0,1},lossPerDamage={0,100},idleGraceMs={0,600000},idleLossPerSecond={0,100},knockdownLoss={0,100},secondsPerStock={.1,600},attackFuelCost={0,100}}
local cache=setmetatable({}, {__mode="k"})
function C.valid(cfg)
    if cfg==nil or cfg==false then return true end
    if type(cfg)~="table"then return false end
    for key,value in pairs(cfg)do
        if key=="retainStocks"then if type(value)~="boolean"then return false end
        else
            local range=limits[key]
            if not range or type(value)~="number"or value~=value or value<range[1]or value>range[2]or key=="maxStocks"and value~=math.floor(value)then return false end
        end
    end
    return true
end
function C.forStyle(style)
    local cfg=style and style.heatConfig
    if type(cfg)~="table"then return C.defaults end
    local result=cache[cfg]
    if not result then
        if not C.valid(cfg)then return C.defaults end
        result={};for key,value in pairs(cfg)do result[key]=value end
        setmetatable(result,{__index=C.defaults});cache[cfg]=result
    end
    return result
end
function C.canAfford(value,cost)
    return type(value)=="number"and value==value and value>=0 and value<math.huge and type(cost)=="number"and cost==cost and cost>=0 and cost<math.huge and value+0.000001>=cost
end
function C.stockSize(style)return 100/C.forStyle(style).maxStocks end
function C.actionCost(style,move)return move and(move.heatStocks and move.heatStocks*C.stockSize(style)or move.heatCost)or 0 end
function C.invalidate(style)if type(style.heatConfig)=="table"then cache[style.heatConfig]=nil end end
end
do
local S={};ProjectYakuza.HeatSpeed=S
local function finite(v)return type(v)=="number"and v==v and v<math.huge and v>-math.huge end
function S.valid(cfg)
    if cfg==nil or cfg==false then return true end
    if type(cfg)~="table"or not finite(cfg.max)or cfg.max<1 or cfg.max>2 then return false end
    if cfg.power~=nil and (not finite(cfg.power)or cfg.power<.25 or cfg.power>4)then return false end
    if cfg.useExtremeFuel~=nil and type(cfg.useExtremeFuel)~="boolean"then return false end
    for key in pairs(cfg)do if key~="max"and key~="power"and key~="useExtremeFuel"then return false end end
    return true
end
function S.factor(style,heat,fuel,extreme)
    local cfg=style and style.heatAttackSpeed
    if not style or style.heat~=true or type(cfg)~="table"or not S.valid(cfg)or extreme and not cfg.useExtremeFuel then return 1 end
    local value=extreme and fuel or heat
    if not finite(value)then return 1 end
    return 1+(cfg.max-1)*(math.max(0,math.min(100,value))/100)^(cfg.power or 1)
end
function S.allowed(style,value,extreme)
    if value==nil then return true end
    if not finite(value)or value<1 or value>2 then return false end
    local cfg=style and style.heatAttackSpeed
    if not style or style.heat~=true or type(cfg)~="table"or not S.valid(cfg)or extreme and not cfg.useExtremeFuel then return value==1 end
    return value<=cfg.max
end
end
do
local L={defaults={threshold=30,recover=35,critical=15,volume=.18,quietMs=6000,soundKey="lowHealth",hud=true,enabled=true}}
ProjectYakuza.LowHealthRules=L
local cache=setmetatable({}, {__mode="k"})
local function finite(v)return type(v)=="number"and v==v and v<math.huge and v>-math.huge end
function L.valid(cfg)
    if cfg==nil or cfg==false then return true end
    if type(cfg)~="table"then return false end
    for key,value in pairs(cfg)do
        if key=="enabled"or key=="hud"then if type(value)~="boolean"then return false end
        elseif key=="soundKey"then if value~=false and(type(value)~="string"or not value:match("^[%w_.-]+$")or #value>120)then return false end
        elseif not({threshold=true,recover=true,critical=true,volume=true,quietMs=true})[key]or not finite(value)then return false end
    end
    local threshold=cfg.threshold or L.defaults.threshold;local recover=cfg.recover or L.defaults.recover;local critical=cfg.critical or L.defaults.critical
    return threshold>0 and threshold<100 and critical>=0 and critical<threshold and recover>threshold and recover<=100 and(cfg.volume or L.defaults.volume)>=0 and(cfg.volume or L.defaults.volume)<=1 and(cfg.quietMs or L.defaults.quietMs)>=500 and(cfg.quietMs or L.defaults.quietMs)<=30000
end
function L.forStyle(style)
    local cfg=style and style.lowHealthFeedback
    if type(cfg)~="table"or cfg.enabled==false then return end
    local result=cache[cfg]
    if not result then
        if not L.valid(cfg)then return end
        result={};for key,value in pairs(cfg)do result[key]=value end;setmetatable(result,{__index=L.defaults});cache[cfg]=result
    end
    return result
end
function L.invalidate(style)if type(style.lowHealthFeedback)=="table"then cache[style.lowHealthFeedback]=nil end end
end
do
local Q={};ProjectYakuza.QTE=Q
local function finite(x)return type(x)=="number"and x==x and x<math.huge and x>-math.huge end
function Q.valid(def,durationMs)
    if type(def)~="table"or type(def.prompts)~="table"or #def.prompts<1 or #def.prompts>32 then return false,"QTE requires 1..32 prompts"end
    if def.failureLimit~=nil and (not finite(def.failureLimit)or def.failureLimit<1 or def.failureLimit>32 or def.failureLimit~=math.floor(def.failureLimit))then return false,"invalid QTE failure limit"end
    if def.failureMode~=nil and def.failureMode~="consecutive"and def.failureMode~="total"then return false,"invalid QTE failure mode"end
    if def.feedback~=nil then
        if type(def.feedback)~="table"then return false,"invalid QTE feedback"end
        for key,value in pairs(def.feedback)do
            if key=="gain"then if not finite(value)or value<0 or value>1 then return false,"invalid QTE feedback gain"end
            elseif not ({prompt=true,success=true,miss=true,failure=true})[key]or type(value)~="string"or #value>120 or not value:match("^[%w_.-]+$")then return false,"invalid QTE feedback cue"end
        end
    end
    if def.allowOverlap~=nil and type(def.allowOverlap)~="boolean"then return false,"invalid QTE overlap policy"end
    local last=0;local extra=0
    for _,v in ipairs(def.prompts)do
        if type(v)~="table"or not finite(v.atMs)or v.atMs<=last or v.atMs>120000 or not finite(v.windowMs)or v.windowMs<50 or v.windowMs>(v.presses and 4000 or 2000) or not v.countdownMs and v.atMs-v.windowMs<(def.allowOverlap and 0 or last)or type(v.binding)~="string"or not v.binding:match("^[%w_.-]+$")or #v.binding>80 then return false,"invalid QTE prompt timing or binding"end
        if v.countdownMs~=nil then
            local first=v.sourceStartMs or math.max(last,v.atMs-v.windowMs)
            if not finite(v.countdownMs)or v.countdownMs<100 or v.countdownMs>2000 or not finite(first)or first<last or first>=v.atMs or (v.atMs-first)/v.countdownMs<.05 or (v.atMs-first)/v.countdownMs>4 then return false,"invalid paced QTE countdown"end
            extra=extra+v.countdownMs-(v.atMs-first)
        elseif v.sourceStartMs~=nil then return false,"sourceStartMs requires countdownMs"end
        if durationMs and v.atMs>durationMs then return false,"QTE prompt exceeds animation duration"end
        if v.damageMultiplier~=nil and (not finite(v.damageMultiplier)or v.damageMultiplier<0 or v.damageMultiplier>10)then return false,"invalid QTE damage multiplier"end
        if v.presses~=nil and(not finite(v.presses)or v.presses<2 or v.presses>20 or v.presses~=math.floor(v.presses)or not finite(v.minPressIntervalMs or 120)or (v.minPressIntervalMs or 120)<50 or (v.minPressIntervalMs or 120)>1000 or (v.presses-1)*(v.minPressIntervalMs or 120)>=(v.countdownMs or v.windowMs))then return false,"invalid mash QTE"end
        if v.minPressIntervalMs~=nil and not v.presses then return false,"mash interval requires presses"end
        last=v.atMs
    end
    if (durationMs or last)+extra>120000 then return false,"paced QTE exceeds maximum runtime"end
    return true
end
function Q.window(def,index,timeMs,earlyMs,lateMs)
    local v=def and def.prompts and def.prompts[index]
    return v~=nil and finite(timeMs)and timeMs>=v.atMs-v.windowMs-(earlyMs or 0)and timeMs<v.atMs+(lateMs or 0)
end
function Q.create(def,down,context)
    local valid,reason=Q.valid(def);assert(valid,reason)
    if ProjectYakuza.QTEPlayback then def=ProjectYakuza.QTEPlayback.definition(def) end
    local s={definition=def,context=context,index=1,accepted={},results={},downs={},lastTime=0,successes=0,failures=0,consecutiveFailures=0,inputAt={},pressCounts={},lastPressAt={}}
    for _,v in ipairs(def.prompts)do s.downs[v.binding]=down and down(v.binding)==true or false end
    return s
end
local function emit(s,name,...)
    if ProjectYakuza.emit then ProjectYakuza.emit(name,s.context,...)end
end
function Q.promptIndex(s)
    for i=s.index,#s.definition.prompts do if not s.accepted[i]then return i end end
end
function Q.update(s,timeMs,down,callback)
    if s.closed then return false,"closed"end
    if not finite(timeMs)or timeMs<s.lastTime then return false,"invalid_time"end
    s.lastTime=timeMs
    local current={};for binding in pairs(s.downs)do current[binding]=down(binding)==true end
    local index
    if s.definition.allowOverlap then index=Q.promptIndex(s)else index=s.index end
    local v=index and s.definition.prompts[index]
    if v and Q.window(s.definition,index,timeMs)then
        if s.promptedIndex~=index then s.promptedIndex=index;emit(s,"qtePrompt",index,v)end
        if current[v.binding]and not s.downs[v.binding]and not s.accepted[index]then
            local last=s.lastPressAt[index]
            if not last or timeMs-last>=(v.minPressIntervalMs or 120)then
                s.pressCounts[index]=(s.pressCounts[index]or 0)+1;s.lastPressAt[index]=timeMs;s.lastInputAt=timeMs
                if v.presses then emit(s,"qteTap",index,v,s.pressCounts[index],v.presses);if callback then callback("tap",index,true,v)end end
                if s.pressCounts[index]>=(v.presses or 1)then
                    s.accepted[index]=true;s.inputAt[index]=timeMs;emit(s,"qteInput",index,v)
                    if callback then callback("input",index,true,v)end
                end
            end
        end
    end
    s.downs=current
    while s.index<=#s.definition.prompts and timeMs>=s.definition.prompts[s.index].atMs do
        local i=s.index;local prompt=s.definition.prompts[i];local success=s.accepted[i]==true
        s.results[i]=success
        if success then s.successes=s.successes+1;s.consecutiveFailures=0 else s.failures=s.failures+1;s.consecutiveFailures=s.consecutiveFailures+1 end
        s.index=i+1;s.prompted=nil;emit(s,"qteResult",i,success,prompt,s)
        if callback then callback("result",i,success,prompt)end
        local count=s.definition.failureMode=="total"and s.failures or s.consecutiveFailures
        if not success and s.definition.failureLimit and count>=s.definition.failureLimit then
            s.failed=true;s.failedIndex=i;s.closed=true;emit(s,"qteFailed",i,s.failures,s.consecutiveFailures)
            if callback then callback("failure",i,false,prompt)end
            return true
        end
    end
    if s.index>#s.definition.prompts then s.closed=true;emit(s,"qteFinished",s.successes,#s.definition.prompts)end
    return true
end
function Q.cancel(s,reason)
    if not s or s.closed then return end;s.closed=true;emit(s,"qteCancelled",reason or "interrupted")
end
end
local R={}
ProjectYakuza.ChargeRules=R
function R.power(age,minimum,maximum)
    return math.max(0,math.min(1,(age-minimum)/math.max(1,maximum-minimum)))
end
function R.damage(move,power)
    local maximum=move.damageMultiplier or 1
    local minimum=math.max(0,math.min(maximum,move.minChargedDamageMultiplier or maximum))
    power=type(power)=="number" and power==power and math.max(0,math.min(1,power)) or 0
    return minimum+(maximum-minimum)*power
end

local H={kinds={flinch=true,stagger=true,knockdown=true,stun=true},stuns=setmetatable({}, {__mode="k"})}
ProjectYakuza.HitResponses=H
function H.valid(kind,force)
    return H.kinds[kind]==true and (kind~="stun"or force==0)and type(force)=="number" and force==force and force>=0 and force<=1.5
end
function H.resolve(style,move)
    if not style or not move or move.groundAttack or move.hitResponse==false then return nil end
    local profiles=style.hitResponses;if not profiles then return nil end
    local key=move.hitResponse
    if not key then
        if move.chargedHeavy then key="chargedHeavy"
        elseif move.double then key="doubleFinisher"
        elseif move.afterLight then key="finisher"
        else for _,light in ipairs(style.lightAttacks or {}) do
            if light==move or (move.nodeValue and light.nodeValue==move.nodeValue) then key="light";break end
        end end
    end
    local profile=key and profiles[key];if not profile then return nil end
    local kind,force=profile.kind,profile.force
    local power=move.chargePower
    if move.chargedHeavy and type(power)=="number" and power==power and profile.fullChargeAt
        and power>=profile.fullChargeAt and power<=1 then kind=profile.fullChargeKind;force=profile.fullChargeForce end
    if H.valid(kind,force) then
        local response={kind=kind,force=force}
        if kind=="stun"then response.durationMs=profile.durationMs or 250;response.maxDurationMs=profile.maxDurationMs;response.presentation=profile.presentation or"";response.style=style.id end
        return response
    end
end
function H.releaseStun(victim,reason)
    local state=H.stuns[victim];if not state then return end
    H.stuns[victim]=nil
    victim:setVariable("ProjectYakuzaStunned",false);victim:setVariable("ProjectYakuzaStunStyle","");victim:setVariable("ProjectYakuzaStunPresentation","")
    victim:setUseless(state.useless);victim:setIgnoreMovement(state.ignore);victim:setDeferredMovementEnabled(state.deferred)
    if state.ignoreStagger~=nil then victim:setIgnoreStaggerBack(state.ignoreStagger)end
    local any=false;for _ in pairs(H.stuns)do any=true;break end
    if not any and H.stunHooked then Events.OnTick.Remove(H.tickStuns);H.stunHooked=false end
    local sequence=state.remote and state.sequence or ProjectYakuza.VictimSync.next()
    if ProjectYakuza.emit then ProjectYakuza.emit("stunEnded",state.owner,victim,{seq=sequence,style=state.style,presentation=state.presentation,reason=reason or"released",active=false,remaining=0,hardRemaining=0,localOnly=state.remote==true})end
end
function H.snapshot(victim)
    local state=H.stuns[victim];if not state or state.remote or not state.sequence then return nil end
    local time=getTimestampMs()
    return {seq=state.sequence,style=state.style,presentation=state.presentation,active=true,remaining=math.max(0,state.untilAt-time),hardRemaining=state.hardEnd and math.max(0,state.hardEnd-time)}
end
function H.receive(owner,victim,packet,delayMs)
    if not owner or not victim or type(packet)~="table"or type(packet.active)~="boolean"or type(packet.style)~="string"or not ProjectYakuza.getStyle(packet.style)
        or type(packet.presentation)~="string"or #packet.presentation>100 or packet.presentation~=""and not packet.presentation:match("^[%w_.-]+$")then return false end
    local function duration(v,max)return type(v)=="number"and v==v and v>=0 and v<=max end
    if not duration(packet.remaining,5000)or packet.hardRemaining~=nil and not duration(packet.hardRemaining,10000)then return false end
    local existing=H.stuns[victim]
    if existing and not existing.remote and isServer and isServer()then return true end
    if not ProjectYakuza.VictimSync.accept(owner,victim,packet.seq,"stun")then return existing~=nil end
    local J=ProjectYakuza.Juggling
    if J and J.states[victim]and J.states[victim].remote then J.finish(victim,"interrupted",false)end
    local delay=type(delayMs)=="number"and delayMs==delayMs and math.max(0,math.min(10000,delayMs))or 0
    local remaining=math.max(0,packet.remaining-delay)
    local hard=packet.hardRemaining and math.max(0,packet.hardRemaining-delay)
    if not packet.active or remaining==0 or hard==0 or victim:isDead()or victim:isOnFloor()or victim:isKnockedDown()then H.releaseStun(victim,"synchronized");return false end
    local durationMs=math.max(50,math.min(remaining,hard or remaining))
    if not H.stun(victim,{style=packet.style,presentation=packet.presentation,durationMs=durationMs,remote=true,sequence=packet.seq},owner)then return false end
    local state=H.stuns[victim];local time=getTimestampMs()
    state.remote=true;state.sequence=packet.seq;state.untilAt=time+math.min(remaining,hard or remaining);state.remaining=state.untilAt-time;state.hardEnd=hard and(time+hard)
    return true
end
function H.getStun(victim)
    local state=H.stuns[victim];if not state then return nil end
    local time=getTimestampMs();local remaining=isGamePaused()and state.remaining or math.max(0,state.untilAt-time)
    return {owner=state.owner,style=state.style,presentation=state.presentation,remaining=remaining,hardRemaining=state.hardEnd and math.max(0,state.hardEnd-time)}
end
function H.reactionFamily(style,move)
    if style.weaponProfile then return style.impactFeedback=="blade"and "blade"or "blunt"end
    if move.kick or move.neutralHeavy or move.runningAttack and(move.variant=="knee"or move.variant=="dropkick")then return "kick"end
    return "punch"
end
function H.reactionSeed(victim,swing)
    local id=victim.getOnlineID and victim:getOnlineID()or -1
    if id<0 then id=math.floor(victim:getX()*17)+math.floor(victim:getY()*29)end
    return id*31+(type(swing)=="number"and swing or 0)
end
function H.reaction(style,move,seed)
    if not style or not style.enemyReactions or not move or move.groundAttack or move.heatRush or move.noKnockback then return end
    local response=H.resolve(style,move)
    local stagger=response and response.kind=="stagger"
    if response and response.kind~="flinch"and not stagger then return end
    local pool=style.reactionPools and style.reactionPools[stagger and "stagger"or H.reactionFamily(style,move)]
    if stagger and not pool then return end
    if not pool or #pool==0 then return move.reaction end
    if type(seed)~="number"or seed~=seed or seed==math.huge or seed==-math.huge then seed=0 end
    return pool[math.floor(seed)%#pool+1]
end
function H.clearStuns()
    for victim in pairs(H.stuns)do H.releaseStun(victim,"world_exit")end
end
function H.tickStuns()
    local t=getTimestampMs()
    for victim,state in pairs(H.stuns)do
        local elapsed=math.max(0,t-(state.lastTick or t));state.lastTick=t
        if isGamePaused()then state.untilAt=t+state.remaining;if state.hardEnd then state.hardEnd=state.hardEnd+elapsed end
        else
            state.remaining=math.max(0,state.untilAt-t)
            local owner=state.owner;local style=owner and ProjectYakuza.getPlayerStyle(owner)
            if victim:isDead()or victim:isOnFloor()or victim:isKnockedDown()or state.remaining==0 or state.hardEnd and t>=state.hardEnd then H.releaseStun(victim,victim:isDead()and"death"or(victim:isOnFloor()or victim:isKnockedDown())and"landed"or"timeout")
            elseif owner and(owner:isDead()or not state.remote and(owner:getPrimaryHandItem()~=state.weapon or state.style~=""and(not style or style.id~=state.style)))then H.releaseStun(victim,"owner_changed")
            else H.holdStun(victim)end
        end
    end
end
function H.holdStun(victim)
    victim:setStaggerBack(false);victim:setHitForce(0)
    if victim.setIgnoreStaggerBack then victim:setIgnoreStaggerBack(true)end
    if victim.setHitReaction then victim:setHitReaction("")end
    if ZombieIdleState and victim.changeState then
        local name=victim.getCurrentStateName and string.lower(victim:getCurrentStateName()or "")or ""
        if name:find("hitreaction",1,true)or name:find("stagger",1,true)then victim:changeState(ZombieIdleState.instance())end
    end
end
function H.stun(victim,response,attacker)
    if not victim or victim:isDead()or victim:isOnFloor()or victim:isKnockedDown()then return false end
    if victim.GetVariable and victim:GetVariable("ProjectYakuzaHeatRushVictim")=="true"then return false end
    response=response or{}
    local duration=response.durationMs or 250;local maximum=response.maxDurationMs
    if type(duration)~="number"or duration~=duration or duration<50 or duration>5000 or maximum~=nil and(type(maximum)~="number"or maximum~=maximum or maximum<duration or maximum>10000)then return false end
    local presentation=response.presentation or"";local style=response.style or""
    if type(presentation)~="string"or #presentation>100 or presentation~=""and not presentation:match("^[%w_.-]+$")or type(style)~="string"or style~=""and not ProjectYakuza.getStyle(style)then return false end
    if ProjectYakuza.Juggling and ProjectYakuza.Juggling.get(victim)then ProjectYakuza.Juggling.finish(victim,"interrupted",false)end
    if ProjectYakuza.AerialCombat then ProjectYakuza.AerialCombat.release(victim)end
    local state=H.stuns[victim]
    if state and(state.owner~=attacker or state.style~=style or state.presentation~=presentation)then H.releaseStun(victim,"replaced");state=nil end
    local fresh=state==nil;local time=getTimestampMs()
    if not state then
        state={owner=attacker,weapon=attacker and attacker:getPrimaryHandItem(),style=style,presentation=presentation,useless=victim:isUseless(),ignore=victim:getIgnoreMovement(),deferred=victim:isDeferredMovementEnabled(),ignoreStagger=victim.isIgnoreStaggerBack and victim:isIgnoreStaggerBack(),hardEnd=maximum and time+maximum};H.stuns[victim]=state
    end
    if state.hardEnd and time>=state.hardEnd then H.releaseStun(victim,"timeout");return false end
    state.untilAt=math.min(time+duration,state.hardEnd or(time+duration));state.remaining=state.untilAt-time;state.lastTick=time
    victim:setVariable("ProjectYakuzaStunned",true);victim:setVariable("ProjectYakuzaStunStyle",style);victim:setVariable("ProjectYakuzaStunPresentation",presentation)
    victim:setUseless(true);victim:setIgnoreMovement(true);victim:setDeferredMovementEnabled(false)
    H.holdStun(victim);victim:setAttackOutcome("fail")
    if not H.stunHooked then Events.OnTick.Add(H.tickStuns);H.stunHooked=true end
    if not H.stunCleanup then
        if Events.OnSave then Events.OnSave.Add(H.clearStuns)end
        if Events.OnMainMenuEnter then Events.OnMainMenuEnter.Add(H.clearStuns)end
        H.stunCleanup=true
    end
    state.remote=response.remote==true;state.sequence=state.remote and response.sequence or ProjectYakuza.VictimSync.next()
    if ProjectYakuza.emit then ProjectYakuza.emit(fresh and"stunStarted"or"stunRefreshed",attacker,victim,{seq=state.sequence,style=style,presentation=presentation,remaining=state.remaining,localOnly=state.remote})end
    return true
end
function H.nativeHit(attacker,victim,item,amount,move)
    local saved
    if move and move.noKnockback and item.getPushBackMod then
        saved={item:getPushBackMod(),item:getKnockdownMod(),item:isKnockBackOnNoDeath(),item:isAlwaysKnockdown()}
        item:setPushBackMod(0);item:setKnockdownMod(0);item:setKnockBackOnNoDeath(false);item:setAlwaysKnockdown(false)
    end
    local stagger=move and move.noKnockback and victim.isIgnoreStaggerBack and victim:isIgnoreStaggerBack()
    if stagger~=nil and move and move.noKnockback and victim.setIgnoreStaggerBack then victim:setIgnoreStaggerBack(true)end
    local ok,result=pcall(victim.Hit,victim,item,attacker,amount,false,1)
    if stagger~=nil and move and move.noKnockback and victim.setIgnoreStaggerBack then victim:setIgnoreStaggerBack(stagger)end
    if saved then item:setPushBackMod(saved[1]);item:setKnockdownMod(saved[2]);item:setKnockBackOnNoDeath(saved[3]);item:setAlwaysKnockdown(saved[4])end
    return ok,result
end
function H.apply(attacker,victim,response)
    if not response or not H.valid(response.kind,response.force) or not attacker or not victim
        or victim:isDead() or victim:isOnFloor() or victim:isKnockedDown() then return false end
    if response.kind=="stun"then return H.stun(victim,response,attacker)end
    local dx,dy=victim:getX()-attacker:getX(),victim:getY()-attacker:getY()
    local length=math.sqrt(dx*dx+dy*dy);if length<.001 then return false end
    victim:getHitDir():set(dx/length,dy/length)
    victim:setHitForce(response.force)
    if response.kind~="flinch" then
        victim:setVariable("ProjectYakuzaEnemyReaction",false);victim:setVariable("ProjectYakuzaEnemyHitClip","")
        victim:setHitReaction("")
        victim:setStaggerBack(true)
        if response.kind=="knockdown" then victim:setFallOnFront(false);victim:setKnockedDown(true) end
    else victim:setStaggerBack(false)end
    return true
end

local ProjectYakuza = ProjectYakuza
ProjectYakuza.FEATURES={grab=true}
ProjectYakuza.TigerDropRules={windowMs=160,cooldownMs=20000}
do
local S={};ProjectYakuza.Sandbox=S
local function value(key)
    local vars=type(SandboxVars)=="table"and SandboxVars.ProjectYakuza
    if type(vars)=="table"then return vars[key]end
end
function S.enabled(key)
    local v=value(key)
    return type(v)~="boolean"or v
end
local function number(key,default,low,high)
    local v=value(key)
    if type(v)~="number"or v~=v or v==math.huge or v==-math.huge then return default end
    return math.max(low,math.min(high,v))
end
function S.tigerDrop(style)
    return not style or style.id~="dragon_of_dojima"or S.enabled("DragonTigerDrop")
end
function S.tigerWindowMs(style)
    if not style or style.id~="dragon_of_dojima"then return ProjectYakuza.TigerDropRules.windowMs end
    return math.floor(number("DragonTigerDropWindowMs",160,10,1000)+.5)
end
function S.tigerCooldownMs(style)
    if not style or style.id~="dragon_of_dojima"then return ProjectYakuza.TigerDropRules.cooldownMs end
    return number("DragonTigerDropCooldownSeconds",20,0,600)*1000
end
function S.actionAllowed(style,kind,move)
    if kind=="parry"then return S.tigerDrop(style)end
    if kind=="heatActivation"then return S.enabled("ExtremeHeat")end
    if kind=="grab"or kind=="grabHeat"then if not S.enabled("Grabs")then return false end end
    if kind=="heatAction"or kind=="groundHeat"or kind=="grabHeat"then
        local action=move or style and style.actions and style.actions.heatAction
        return S.enabled("HeatActions")and(kind~="heatAction"or not action or not action.extremeHeat or S.enabled("ExtremeHeat"))
    end
    return true
end
end
ProjectYakuza.VERSION = "1.2.20"
ProjectYakuza.API_VERSION = 3
ProjectYakuza.styles = ProjectYakuza.styles or {}
ProjectYakuza.styleOrder = ProjectYakuza.styleOrder or {}
ProjectYakuza.actionHandlers = ProjectYakuza.actionHandlers or {}
ProjectYakuza.styleActionHandlers = ProjectYakuza.styleActionHandlers or {}
ProjectYakuza.styleInputHandlers = ProjectYakuza.styleInputHandlers or {}
ProjectYakuza.listeners = ProjectYakuza.listeners or {}
ProjectYakuza.actionKinds = { finisher=true, grab=true, grabHeat=true, groundHeat=true, parry=true, block=true, quickstep=true, quickstepAttack=true, runningAttack=true, heatAction=true, heatActivation=true, taunt=true, styleEntry=true, heavyCharge=true, chargedHeavy=true }
ProjectYakuza.actionDefinitions = ProjectYakuza.actionDefinitions or {}
ProjectYakuza.activeActions = ProjectYakuza.activeActions or setmetatable({}, {__mode="k"})
ProjectYakuza.MAX_HIT_COUNT = 3
ProjectYakuza.TOKEN = "ProjectYakuza.Dragon_DE_Style"
ProjectYakuza.styleItemTypes=ProjectYakuza.styleItemTypes or {[ProjectYakuza.TOKEN]="dragon_of_dojima"}
function ProjectYakuza.on(event, fn)
    assert(type(fn) == "function", "listener must be a function")
    ProjectYakuza.listeners[event] = ProjectYakuza.listeners[event] or {}
    table.insert(ProjectYakuza.listeners[event], fn)
    return fn
end
function ProjectYakuza.off(event,fn)
    local listeners=ProjectYakuza.listeners[event]
    if not listeners then return false end
    for i=#listeners,1,-1 do if listeners[i]==fn then table.remove(listeners,i);return true end end
    return false
end
function ProjectYakuza.emit(event, ...)
    local listeners=ProjectYakuza.listeners[event]
    if not listeners then return end
    local dispatch={}
    for i,fn in ipairs(listeners) do dispatch[i]=fn end
    for _, fn in ipairs(dispatch) do
        local ok, err = pcall(fn, ...)
        if not ok then print("[ProjectYakuza] listener error: " .. tostring(err)) end
    end
end
function ProjectYakuza.validateStyle(style)
    local errors={}
    local function problem(text)errors[#errors+1]=text end
    local function text(value)return type(value)=="string" and value~="" end
    local function number(value)return type(value)=="number" and value==value and value<math.huge and value>-math.huge end
    if type(style)=="table" and style.hitResponses~=nil then
        if type(style.hitResponses)~="table" then problem("hitResponses must be a profile table")
        else for key,profile in pairs(style.hitResponses) do
            local path="hitResponses."..tostring(key)
            if not text(key) or type(profile)~="table" or not H.valid(profile.kind,profile.force) then
                problem(path.." requires kind flinch/stagger/knockdown/stun and force 0..1.5")
            end
            if type(profile)=="table"then
                if profile.durationMs~=nil and(profile.kind~="stun"and profile.fullChargeKind~="stun"or not number(profile.durationMs)or profile.durationMs<50 or profile.durationMs>5000)then problem(path..".durationMs requires a stun and 50..5000ms")end
                if profile.maxDurationMs~=nil and(profile.kind~="stun"and profile.fullChargeKind~="stun"or not number(profile.maxDurationMs)or profile.maxDurationMs<(number(profile.durationMs)and profile.durationMs or 250)or profile.maxDurationMs>10000)then problem(path..".maxDurationMs must bound the configured stun within 10000ms")end
                if profile.presentation~=nil and(profile.kind~="stun"and profile.fullChargeKind~="stun"or not text(profile.presentation)or #profile.presentation>100 or not profile.presentation:match("^[%w_.-]+$"))then problem(path..".presentation requires a namespaced stun presentation")end
            end
            if type(profile)=="table"and(profile.fullChargeAt~=nil or profile.fullChargeKind~=nil or profile.fullChargeForce~=nil)then
                if not number(profile.fullChargeAt) or profile.fullChargeAt<0 or profile.fullChargeAt>1
                    or not H.valid(profile.fullChargeKind,profile.fullChargeForce) then problem(path.." requires a fullChargeAt 0..1 and valid full-charge kind/force") end
            end
        end end
    end
    if type(style)=="table" and style.juggling~=nil and style.juggling~=false then
        local c=style.juggling
        if type(c)~="table" then problem("juggling must be false or a configuration table")
        else
            if c.enabled~=nil and type(c.enabled)~="boolean" then problem("juggling.enabled must be boolean") end
            local limits={maxHits={1,12,true},maxRelaunches={0,3,true},windowMs={50,2000},maxDurationMs={50,6000},landingCooldownMs={0,5000}}
            for k,b in pairs(limits) do local v=c[k]
                if v~=nil and (not number(v) or v<b[1] or v>b[2] or (b[3] and v~=math.floor(v))) then problem("invalid juggling."..k) end
            end
            if number(c.windowMs or 650) and number(c.maxDurationMs or 1800) and (c.windowMs or 650)>(c.maxDurationMs or 1800) then problem("juggling window exceeds hard duration") end
            if c.presentation~=nil and (not text(c.presentation) or #c.presentation>100) then problem("juggling.presentation must name an addon presentation") end
        end
    end
    local function events(value,path)
        for _,field in ipairs({"audioEvents","voiceEvents"})do
            local list=value[field]
            if list~=nil then
                if type(list)~="table"or #list>32 then problem(path.."."..field.." requires at most 32 events")
                else local last=-1;for _,event in ipairs(list)do
                    if type(event)~="table"then problem(path.."."..field.." contains an invalid event")
                    else
                        if not number(event.atMs)or event.atMs<last or event.atMs<0 or not number(value.duration)or event.atMs>value.duration*1000 then problem(path.."."..field.." has invalid source timing")else last=event.atMs end
                        if field=="audioEvents"then
                            if not text(event.cue)or #event.cue>120 then problem(path..".audioEvents requires a sound cue")end
                            if event.target~=nil and event.target~="actor"and event.target~="victim"then problem(path..".audioEvents target must be actor or victim")end
                            if event.point~=nil then
                                if type(event.point)~="table"or #event.point~=3 then problem(path..".audioEvents point must have three coordinates")
                                else for _,coordinate in ipairs(event.point)do if not number(coordinate)or math.abs(coordinate)>8 then problem(path..".audioEvents point must use finite model coordinates")end end end
                            end
                            if event.gain~=nil and(not number(event.gain)or event.gain<0 or event.gain>1)then problem(path..".audioEvents gain must be 0..1")end
                        elseif not text(event.entry)or not event.entry:match("^Combat[%w_]+$")then problem(path..".voiceEvents requires a combat voice entry")end
                    end
                end end
            end
        end
    end
    local function move(value,path,light)
        if type(value)~="table" then problem(path.." must be a table");return end
        if value.enduranceCost~=nil and (not number(value.enduranceCost)or value.enduranceCost<0 or value.enduranceCost>.1)then problem(path..".enduranceCost must be 0..0.1")end
        if value.targetGraceMs~=nil and (not number(value.targetGraceMs)or value.targetGraceMs<0 or value.targetGraceMs>2000)then problem(path..".targetGraceMs must be 0..2000")end
        if value.contacts~=nil then
            local contacts=value.contacts;local last=0
            if type(contacts)~="table"or #contacts<1 or #contacts>32 then problem(path..".contacts requires 1..32 contacts")
            else for _,contact in ipairs(contacts)do
                if type(contact)~="table"or not number(contact.atMs)or contact.atMs<=last or not number(value.duration)or contact.atMs>value.duration*1000 then problem(path..".contacts has invalid source timing")
                else last=contact.atMs end
                if type(contact)=="table"and contact.damageMultiplier~=nil and (not number(contact.damageMultiplier)or contact.damageMultiplier<0 or contact.damageMultiplier>10)then problem(path..".contacts has invalid damage multiplier")end
            end end
        end
        events(value,path)
        if value.qte~=nil then local ok,reason=ProjectYakuza.QTE.valid(value.qte,type(value.duration)=="number"and value.duration*1000 or nil);if not ok then problem(path..".qte: "..reason)end end
        if value.qteStages~=nil and type(value.qteStages)~="boolean"then problem(path..".qteStages must be boolean")end
        if value.pacedAnimation~=nil and type(value.pacedAnimation)~="boolean"then problem(path..".pacedAnimation must be boolean")end
        if type(value.qte)=="table"and type(value.qte.prompts)=="table"then
            for _,prompt in ipairs(value.qte.prompts)do if type(prompt)=="table"and prompt.countdownMs and value.pacedAnimation~=true then problem(path..".qte countdownMs requires a supplied pre-paced animation and pacedAnimation=true")end end
        end
        if value.qteFailure~=nil then
            local f=value.qteFailure
            if type(f)=="table"then events(f,path..".qteFailure")end
            if type(f)=="table"and f.paired~=nil and(type(f.paired)~="boolean"or f.paired and(not text(f.motionId)or not ProjectYakuza.PairedMotions or not ProjectYakuza.PairedMotions[f.motionId]or not text(f.targetAnimation)or not number(f.contactMs)or f.contactMs<0 or not number(f.duration)or f.contactMs>=f.duration*1000))then problem(path..".qteFailure paired ending requires targetAnimation and a contact inside its duration")end
            if type(f)~="table"or not text(f.animation)or not text(f.nodeValue)or not number(f.duration)or f.duration<=0 or f.duration>10 then problem(path..".qteFailure requires an authored recovery clip and duration")end
        end
        if type(value.contacts)=="table"then
            local mapped={};local prompts=type(value.qte)=="table"and value.qte.prompts
            for _,contact in ipairs(value.contacts)do
                if type(contact)=="table"then
                    if contact.charged~=nil and type(contact.charged)~="boolean"then problem(path..".contacts.charged must be boolean")end
                    if contact.voice~=nil and (not text(contact.voice)or not contact.voice:match("^Combat[%w_]+$"))then problem(path..".contacts.voice must name a combat voice entry")end
                    if contact.layers~=nil then
                        if type(contact.layers)~="table"or #contact.layers>4 then problem(path..".contacts.layers requires at most four sound cues")
                        else for _,cue in ipairs(contact.layers)do if not text(cue)or #cue>120 then problem(path..".contacts.layers contains an invalid sound cue")end end end
                    end
                    local i=contact.qteIndex
                    if i~=nil then
                        local prompt=type(prompts)=="table"and number(i)and i==math.floor(i)and prompts[i]
                        if type(prompt)~="table"or mapped[i]or contact.atMs~=prompt.atMs then problem(path..".contacts has invalid QTE mapping")else mapped[i]=true end
                    end
                    if contact.strong~=nil and type(contact.strong)~="boolean"then problem(path..".contacts.strong must be boolean")end
                    if contact.baseDamageMultiplier~=nil and(not contact.sumQTE or not number(contact.baseDamageMultiplier)or contact.baseDamageMultiplier<0 or contact.baseDamageMultiplier>10)then problem(path..".contacts invalid base damage")end
                    if contact.sumQTE~=nil and type(contact.sumQTE)~="boolean"then problem(path..".contacts.sumQTE must be boolean")end
                    if contact.sumQTE and (i~=nil or type(prompts)~="table"or #prompts==0 or not number(contact.atMs)or type(prompts[#prompts])~="table"or not number(prompts[#prompts].atMs)or contact.atMs<=prompts[#prompts].atMs)then problem(path..".contacts summed damage must follow all QTE prompts")end
                end
            end
            if type(prompts)=="table"and value.qteStages~=true then for i=1,#prompts do if not mapped[i]then problem(path..".contacts is missing a QTE prompt")end end end
        end
        if value.combatVoiceLine~=nil and value.combatVoiceLine~=false and(not text(value.combatVoiceLine)or #value.combatVoiceLine>80 or not value.combatVoiceLine:match("^Combat[%w_]+$"))then problem(path..".combatVoiceLine must name a Combat voice entry or be false")end
        if value.hitResponse~=nil and value.hitResponse~=false
            and (not text(value.hitResponse) or type(style.hitResponses)~="table" or not style.hitResponses[value.hitResponse]) then problem(path..".hitResponse must name a hitResponses profile or be false") end
        if value.juggle~=nil and value.juggle~=false then
            local j=value.juggle;local c=style.juggling
            if type(c)~="table" or type(j)~="table" then problem(path..".juggle requires enabled style.juggling")
            else
                if j.kind~="launch" and j.kind~="followup" and j.kind~="ender" then problem(path..".juggle.kind must be launch/followup/ender") end
                if value.groundAttack then problem(path..".juggle is not allowed for ground attacks") end
                if j.requiresWindow~=nil and(type(j.requiresWindow)~="boolean"or j.requiresWindow and j.kind=="launch")then problem(path..".juggle.requiresWindow is only valid for followup/ender moves")end
                if j.windowMs~=nil and (not number(j.windowMs) or j.windowMs<50 or j.windowMs>2000 or j.windowMs>(number(c.maxDurationMs) and c.maxDurationMs or 1800)) then problem(path..".juggle.windowMs is outside allowed duration") end
            end
        end
        if not text(value.animation) then problem(path..".animation is required") end
        if value.holdAnimation~=nil and not text(value.holdAnimation) then problem(path..".holdAnimation must name a native clip") end
        if light and not text(value.nodeValue) then problem(path..".nodeValue is required") end
        if light or value.duration~=nil then
            if not number(value.duration) or value.duration<=0 then problem(path..".duration must be positive seconds") end
        end
        for _,key in ipairs({"impact","chainAt","quickstepCancelAt","aerialChainAt"}) do
            local v=value[key];if v~=nil and (not number(v) or v<0 or v>1) then problem(path.."."..key.." must be 0..1") end
        end
        if value.groundFacing~=nil and value.groundFacing~="up"and value.groundFacing~="down"then problem(path..".groundFacing must be up or down")end
        if value.requiresFloor~=nil and type(value.requiresFloor)~="boolean"then problem(path..".requiresFloor must be a boolean")end
        if value.noKnockback~=nil and type(value.noKnockback)~="boolean"then problem(path..".noKnockback must be a boolean")end
        if value.damageMultiplier~=nil and (not number(value.damageMultiplier) or value.damageMultiplier<0) then problem(path..".damageMultiplier must be nonnegative") end
        if value.minChargedDamageMultiplier~=nil and (not number(value.minChargedDamageMultiplier) or value.minChargedDamageMultiplier<0 or value.minChargedDamageMultiplier>(value.damageMultiplier or 1)) then problem(path..".minChargedDamageMultiplier must be between zero and maximum damageMultiplier") end
        for _,key in ipairs({"heatCost","heatStocks","distance","cooldownMs","windowMs","holdMs","minChargeMs","windupMs","maxHoldMs"}) do
            if value[key]~=nil and (not number(value[key]) or value[key]<0) then problem(path.."."..key.." must be nonnegative") end
        end
        if value.heatFallback~=nil and not text(value.heatFallback)then problem(path..".heatFallback must name an action variant")end
        if value.entryBlendMs~=nil and(not number(value.entryBlendMs)or value.entryBlendMs<80 or value.entryBlendMs>2000)then problem(path..".entryBlendMs must be 80..2000")end
        if value.wallMaxShift~=nil and(not number(value.wallMaxShift)or value.wallMaxShift<=0 or value.wallMaxShift>3)then problem(path..".wallMaxShift must be positive and no greater than 3")end
        if value.afterLight~=nil and (not number(value.afterLight) or value.afterLight<1 or value.afterLight~=math.floor(value.afterLight) or (type(style.lightAttacks)=="table" and value.afterLight>#style.lightAttacks)) then problem(path..".afterLight must index lightAttacks") end
        if value.speed~=nil and (not number(value.speed) or value.speed<=0) then problem(path..".speed must be positive") end
    end
    if type(style)~="table" then return false,{"style must be a table"} end
    if not text(style.id) or style.id=="none" or not string.match(style.id,"^[%w_.-]+$") then problem("style.id must be a unique namespaced ID using letters, numbers, underscore, dot or hyphen") end
    if not text(style.name) then problem("style.name is required") end
    if style.ui~=nil then
        if type(style.ui)~="table" then problem("ui must be a channel/provider table")
        else for key,value in pairs(style.ui) do
            if not ({heat=true,status=true,selector=true,selectorSlot=true,setup=true,encounter=true,heatAction=true})[key] then problem("unknown UI channel: "..tostring(key)) end
            if value~=false and not text(value) then problem("ui."..tostring(key).." must be a provider ID or false") end
        end end
    end
    if style.selectorIcon~=nil and not text(style.selectorIcon) then problem("selectorIcon must name a supplied texture") end
    if style.itemType~=nil then
        if not text(style.itemType)or not string.match(style.itemType,"^[%w_]+%.[%w_]+$")then problem("itemType must name a supplied module.item")
        elseif ProjectYakuza.styleItemTypes[style.itemType]and ProjectYakuza.styleItemTypes[style.itemType]~=style.id then problem("itemType must be unique to the style")end
    end
    if style.encounterIntro~=nil and style.encounterIntro~=false then
        local intro=style.encounterIntro
        if type(intro)~="table" then problem("encounterIntro must be false or a configuration table")
        else
            if intro.enabled~=nil and type(intro.enabled)~="boolean" then problem("encounterIntro.enabled must be boolean") end
            for key,limits in pairs({radius={1,30},durationMs={100,10000},quietMs={1000,120000},pollMs={100,5000},soundVolume={0,2},minZombies={0,1000},playerRadius={1,100},playerFov={1,360},textScale={.1,1},textWidth={.1,1},rejectRetryMs={100,30000}}) do
                local value=intro[key]
                if value~=nil and (not number(value) or value<limits[1] or value>limits[2]) then problem("invalid encounterIntro."..key) end
            end
            if intro.minZombies and number(intro.minZombies) and intro.minZombies~=math.floor(intro.minZombies) then problem("encounterIntro.minZombies must be an integer") end
            if intro.countZombies~=nil and type(intro.countZombies)~="boolean" then problem("encounterIntro.countZombies must be boolean") end
            if intro.countZombies==false and number(intro.minZombies) and intro.minZombies>0 then problem("minZombies requires counting") end
            if intro.detector~=nil and not text(intro.detector) then problem("encounterIntro.detector must name a registered detector") end
            if intro.triggers~=nil then
                if type(intro.triggers)~="table" then problem("encounterIntro.triggers must be a table")
                else for k,v in pairs(intro.triggers) do
                    if not ({threat=true,hit=true,playerHit=true,visiblePlayer=true,seenByPlayer=true})[k] or type(v)~="boolean" then problem("invalid encounterIntro trigger: "..tostring(k)) end
                end end
            end
            if intro.soundKey~=nil and not text(intro.soundKey) then problem("encounterIntro.soundKey must name a style sound") end
            if type(intro.titles)~="table" or #intro.titles<1 or #intro.titles>16 then problem("encounterIntro.titles requires 1..16 entries")
            else
                local previous=-1
                for i,entry in ipairs(intro.titles) do
                    if type(entry)~="table" or not text(entry.text) or #entry.text>120 then problem("invalid encounterIntro title")
                    elseif entry.max==nil then if i~=#intro.titles then problem("only final encounterIntro title may omit max") end
                    elseif not number(entry.max) or entry.max<0 or entry.max~=math.floor(entry.max) or entry.max<=previous then problem("encounterIntro title maxima must increase")
                    else previous=entry.max end
                end
                if type(intro.titles[#intro.titles])=="table" and intro.titles[#intro.titles].max~=nil then problem("final encounterIntro title must omit max") end
            end
        end
    end
    for _,key in ipairs({"attackSpeed","runningKneeSpeed"}) do
        if style[key]~=nil and (not number(style[key]) or style[key]<=0) then problem(key.." must be positive") end
    end
    if style.hudScale~=nil and(not number(style.hudScale)or style.hudScale<.5 or style.hudScale>2)then problem("hudScale must be 0.5..2")end
    if style.hudOffsetY~=nil and(not number(style.hudOffsetY)or style.hudOffsetY< -32 or style.hudOffsetY>64)then problem("hudOffsetY must be -32..64")end
    if style.hudHealthLength~=nil and(not number(style.hudHealthLength)or style.hudHealthLength<120 or style.hudHealthLength>800)then problem("hudHealthLength must be 120..800")end
    if style.inertialParticles~=nil then
        local c=style.inertialParticles
        if type(c)~="table"or not number(c.intervalMs)or c.intervalMs<20 or c.intervalMs>200 or not number(c.scale)or c.scale<.08 or c.scale>.5 or type(c.color)~="table"or #c.color~=3 then problem("invalid inertialParticles configuration")
        else for _,v in ipairs(c.color)do if not number(v)or v<0 or v>1 then problem("invalid inertialParticles color")end end end
    end
    for _,key in ipairs({"heatAuraColor","hitEffectColor"})do
        if style[key]~=nil then
            local color=style[key]
            if type(color)~="table"or #color~=3 then problem(key.." requires three RGB components")
            else for _,value in ipairs(color)do if not number(value)or value<0 or value>1 then problem(key.." components must be 0..1")end end end
        end
    end
    if style.reactionPools~=nil then
        if type(style.reactionPools)~="table"then problem("reactionPools must be a table")
        else for family,pool in pairs(style.reactionPools)do
            if not({punch=true,kick=true,blade=true,blunt=true,stagger=true})[family]or type(pool)~="table"or #pool<1 or #pool>8 then problem("invalid reaction pool")
            else local seen={};for _,clip in ipairs(pool)do if not text(clip)or not clip:match("^[%w_.-]+$")or seen[clip]then problem("reaction pool needs unique animation IDs")else seen[clip]=true end end end
        end end
    end
    for _,key in ipairs({"heat","combatVoices","quickstepVoices","tigerDrop","enemyReactions","quickstepCancelLights","locomotion"}) do
        if style[key]~=nil and type(style[key])~="boolean" then problem(key.." must be true or false") end
    end
    if not ProjectYakuza.HeatRules.valid(style.heatConfig)then problem("invalid heatConfig capacity, gain or drain setting")end
    if not ProjectYakuza.LowHealthRules.valid(style.lowHealthFeedback)then problem("invalid lowHealthFeedback thresholds, audio or HUD settings")end
    if not ProjectYakuza.HeatSpeed.valid(style.heatAttackSpeed)then problem("heatAttackSpeed requires max 1..2, optional power 0.25..4 and useExtremeFuel boolean")end
    if style.exertion~=nil and style.exertion~=false then
        local allowed={light=true,directional=true,quickstepAttack=true,ground=true,running=true,dropkick=true,heavy=true,finisher=true,double=true,charged=true,counter=true,heatAction=true}
        if type(style.exertion)~="table"then problem("exertion must be a cost table or false")
        else for key,cost in pairs(style.exertion)do if not allowed[key]or not number(cost)or cost<0 or cost>.1 then problem("invalid exertion cost: "..tostring(key))end end end
    end
    if style.combatVoiceVolume~=nil and (not number(style.combatVoiceVolume) or style.combatVoiceVolume<0) then problem("combatVoiceVolume must be nonnegative") end
    if style.combatVoiceGains~=nil then
        if type(style.combatVoiceGains)~="table"then problem("combatVoiceGains must map line IDs to nonnegative gains")
        else for id,gain in pairs(style.combatVoiceGains)do if not text(id)or not number(gain)or gain<0 then problem("combatVoiceGains requires line IDs and nonnegative gains")end end end
    end
    if style.soundVariety~=nil and type(style.soundVariety)~="boolean"then problem("soundVariety must be boolean")end
    if style.impactFeedback~=nil and style.impactFeedback~=false and not ({unarmed=true,blunt=true,blade=true})[style.impactFeedback]then problem("impactFeedback must be unarmed, blunt, blade or false")end
    if type(style.lightAttacks)~="table" or #style.lightAttacks==0 then problem("lightAttacks must contain at least one move")
    else for i,value in ipairs(style.lightAttacks) do move(value,"lightAttacks["..i.."]",true) end end
    if style.extremeLightAttacks~=nil then
        if type(style.extremeLightAttacks)~="table" or #style.extremeLightAttacks<1 or #style.extremeLightAttacks>16 then problem("extremeLightAttacks requires 1..16 moves")
        else for i,value in ipairs(style.extremeLightAttacks)do move(value,"extremeLightAttacks["..i.."]",true)end end
    end
    if style.finisherBranches~=nil and (not number(style.finisherBranches)or style.finisherBranches<1 or style.finisherBranches~=math.floor(style.finisherBranches))then problem("finisherBranches must be a positive integer")end
    if style.directionalFinishers~=nil then
        local cfg=style.directionalFinishers
        if type(cfg)~="table"or not number(cfg.minimumDegrees)or cfg.minimumDegrees<90 or cfg.minimumDegrees>180 or not text(cfg.prefix)then problem("directionalFinishers requires a reverse angle and variant prefix")end
    end
    if style.heatRush~=nil then
        local cfg=style.heatRush
        if type(cfg)~="table"or not number(cfg.hits)or cfg.hits<4 or cfg.hits>16 or cfg.hits~=math.floor(cfg.hits)or not number(cfg.windowMs)or cfg.windowMs<100 or cfg.windowMs>1500 then problem("heatRush requires hits 4..16 and windowMs 100..1500")end
        if cfg.handoffWaitMs~=nil and (not number(cfg.handoffWaitMs)or cfg.handoffWaitMs<0 or cfg.handoffWaitMs>500)then problem("heatRush handoffWaitMs must be 0..500")end
    end
    if style.directionalAttacks~=nil then
        local cfg=style.directionalAttacks
        if type(cfg)~="table"or type(cfg.moves)~="table"then problem("directionalAttacks requires moves")
        else
            local minimum,rear=cfg.minimumDegrees or 65,cfg.rearDegrees or 145
            if not number(minimum)or not number(rear)or minimum<30 or rear<=minimum or rear>180 then problem("invalid directional turn thresholds")end
            local count=0
            for key,value in pairs(cfg.moves)do count=count+1;if key~="left"and key~="right"and key~="rear"then problem("invalid directional move key")end;move(value,"directionalAttacks.moves."..tostring(key),true)end
            if count==0 then problem("directionalAttacks requires at least one move")end
        end
    end
    if style.crouchedTaunts~=nil then
        local cfg=style.crouchedTaunts;local slot=type(style.actions)=="table"and style.actions.taunt
        if type(cfg)~="table"or type(cfg.enabled)~="boolean"or not number(cfg.radius)or cfg.radius<.5 or cfg.radius>6 then problem("crouchedTaunts requires enabled and radius .5..6")
        elseif cfg.enabled and(type(slot)~="table"or slot.enabled~=true or type(slot.variants)~="table"or type(slot.variants.default)~="table"or type(slot.variants.crouched)~="table"or slot.variants.crouched.enabled==false or not number(slot.variants.crouched.duration)or slot.variants.crouched.duration<=0 or slot.variants.crouched.duration>10)then problem("crouchedTaunts requires default and crouched taunt variants with a duration up to 10 seconds")end
    end
    if style.tauntReactions~=nil then
        local cfg=style.tauntReactions
        if type(cfg)~="table"or not number(cfg.radius)or cfg.radius<1 or cfg.radius>6 or not number(cfg.maxTargets)or cfg.maxTargets<1 or cfg.maxTargets>8 or cfg.maxTargets~=math.floor(cfg.maxTargets)then problem("tauntReactions requires radius 1..6 and maxTargets 1..8")end
    end
    if style.comboResetMs~=nil and (not number(style.comboResetMs) or style.comboResetMs<0) then problem("comboResetMs must be nonnegative milliseconds") end
    if style.lightBufferLimit~=nil and (not number(style.lightBufferLimit) or style.lightBufferLimit<1 or style.lightBufferLimit~=math.floor(style.lightBufferLimit)) then problem("lightBufferLimit must be a positive integer") end
    if style.groundAttacks~=nil then
        if type(style.groundAttacks)~="table" or #style.groundAttacks==0 then problem("groundAttacks must be omitted or contain at least one move")
        else for i,value in ipairs(style.groundAttacks) do move(value,"groundAttacks["..i.."]",true) end end
    end
    if style.actions~=nil and type(style.actions)~="table" then problem("actions must be a table")
    else for kind,slot in pairs(style.actions or {}) do
        if not ProjectYakuza.actionKinds[kind] then problem("unknown action kind: "..tostring(kind).."; register it with registerActionKind first") end
        if type(slot)~="table" then problem("actions."..tostring(kind).." must be a table")
        elseif slot.enabled==true then
            if kind=="runningAttack"then
                if slot.runupMs~=nil and(not number(slot.runupMs)or slot.runupMs<0 or slot.runupMs>1000)then problem("runningAttack.runupMs must be between 0 and 1000")end
                if slot.inputBufferMs~=nil and(not number(slot.inputBufferMs)or slot.inputBufferMs<0 or slot.inputBufferMs>500)then problem("runningAttack.inputBufferMs must be between 0 and 500")end
            end
            if kind=="grab"then
                local function offset(value)
                    return type(value)=="table"and number(value.forward)and value.forward>=.05 and value.forward<=1.5 and number(value.right)and math.abs(value.right)<=.75
                end
                if slot.breakout~=nil and slot.breakout~=false then
                    local b=slot.breakout
                    if type(b)~="table"or not number(b.chance)or b.chance<0 or b.chance>1 or not number(b.intervalMs)or b.intervalMs<250 or b.intervalMs>10000 or b.firstCheckMs~=nil and(not number(b.firstCheckMs)or b.firstCheckMs<0 or b.firstCheckMs>10000)or not text(b.animation)or not text(b.targetAnimation)or not number(b.duration)or b.duration<=0 or b.duration>10 then problem("invalid grab breakout settings")end
                end
                if slot.releaseOnAimLoss~=nil and type(slot.releaseOnAimLoss)~="boolean"then problem("grab.releaseOnAimLoss must be boolean")end
                if slot.entryBlendMs~=nil and(not number(slot.entryBlendMs)or slot.entryBlendMs<80 or slot.entryBlendMs>400)then problem("grab.entryBlendMs must be between 80 and 400")end
                if slot.attemptContactMs~=nil and(not text(slot.attemptAnimation)or not number(slot.attemptContactMs)or slot.attemptContactMs<0 or not number(slot.attemptDurationMs)or slot.attemptDurationMs<=slot.attemptContactMs or slot.attemptDurationMs>2000 or slot.requiresTarget~=false)then problem("invalid grab attempt timing")end
                if slot.attemptContactEndMs~=nil and(not number(slot.attemptContactEndMs)or not number(slot.attemptContactMs)or not number(slot.attemptDurationMs)or slot.attemptContactEndMs<slot.attemptContactMs or slot.attemptContactEndMs>=slot.attemptDurationMs)then problem("invalid grab contact window")end
                local function motion(value,duration,paired)
                    if type(value)~="table"or not number(value.fps)or value.fps<1 or value.fps>120 or type(value.frames)~="table"or #value.frames<2 or #value.frames>1201 or not number(duration)or math.abs((#value.frames-1)/value.fps-duration)>.001 then return false end
                    local previous=0
                    for _,sample in ipairs(value.frames)do
                        if paired then
                            if type(sample)~="table"or not number(sample[1])or sample[1]<=0 or sample[1]>1.5 or not number(sample[2])or math.abs(sample[2])>.75 then return false end
                        else
                            if not number(sample)or sample<previous or sample>2 then return false end
                            previous=sample
                        end
                    end
                    return paired or value.frames[1]==0
                end
                if slot.recoveryMs~=nil and(not number(slot.recoveryMs)or slot.recoveryMs<80 or slot.recoveryMs>500)then problem("invalid grab recovery timing")end
                if slot.attemptMoveDurationMs~=nil and(not number(slot.attemptMoveDurationMs)or slot.attemptMoveDurationMs<=0 or not number(slot.attemptDurationMs)or slot.attemptMoveDurationMs>slot.attemptDurationMs)then problem("invalid grab movement duration")end
                if slot.attemptDistance~=nil and(not number(slot.attemptDistance)or slot.attemptDistance<=0 or slot.attemptDistance>2 or not number(slot.attemptDurationMs))then problem("invalid grab movement distance")end
                if slot.attemptMotion~=nil and not motion(slot.attemptMotion,(slot.attemptDurationMs or 0)/1000,false)then problem("invalid grab attempt motion")end
                for _,strike in ipairs(type(slot.strikes)=="table"and slot.strikes or {})do if type(strike)=="table"and strike.pairMotion~=nil and not motion(strike.pairMotion,strike.duration,true)then problem("invalid grab strike motion")end end
                for _,strike in ipairs(type(slot.strikes)=="table"and slot.strikes or {})do if type(strike)=="table"and strike.returnMotion~=nil and not motion(strike.returnMotion,(slot.recoveryMs or 160)/1000,true)then problem("invalid grab return motion")end end
                if slot.throwMotion~=nil and not motion(slot.throwMotion,slot.throwDuration,true)then problem("invalid grab throw motion")end
                if slot.throwContactMs~=nil and(not number(slot.throwContactMs)or slot.throwContactMs<0 or not number(slot.throwDuration)or slot.throwDuration<=0 or slot.throwDuration>10 or slot.throwContactMs>=slot.throwDuration*1000)then problem("invalid grab throw contact timing")end
                if slot.throwCrowd~=nil and slot.throwCrowd~=false then
                    local cfg=slot.throwCrowd
                    if type(cfg)~="table"or not number(cfg.radius)or cfg.radius<.25 or cfg.radius>2 or not number(cfg.forward)or cfg.forward<0 or cfg.forward>1 or not number(cfg.maxTargets)or cfg.maxTargets<1 or cfg.maxTargets>8 or cfg.maxTargets~=math.floor(cfg.maxTargets)or not number(cfg.force)or cfg.force<0 or cfg.force>1.5 then problem("invalid grab crowd-throw settings")end
                end
                if slot.distance~=nil and(not number(slot.distance)or slot.distance<.25 or slot.distance>1)then problem("grab.distance must be between .25 and 1")end
                if slot.lateral~=nil and(not number(slot.lateral)or math.abs(slot.lateral)>.75)then problem("invalid grab lateral offset")end
                if slot.holdOffset~=nil and not offset(slot.holdOffset)then problem("invalid grab holdOffset")end
                if slot.walkOffset~=nil and not offset(slot.walkOffset)then problem("invalid grab walkOffset")end
                if slot.throwOffset~=nil and not offset(slot.throwOffset)then problem("invalid grab throw offset")end
                for _,strike in ipairs(type(slot.strikes)=="table"and slot.strikes or {})do if type(strike)=="table"and strike.pairOffset~=nil and not offset(strike.pairOffset)then problem("invalid grab strike pair offset")end end
            end
            if kind=="grab"and slot.strikes~=nil then
                if type(slot.strikes)~="table"or #slot.strikes<1 or #slot.strikes>4 then problem("grab.strikes must contain 1..4 paired moves")
                else
                    for index,strike in ipairs(slot.strikes)do
                        if type(strike)~="table"or not text(strike.animation)or not text(strike.targetAnimation)or not number(strike.duration)or strike.duration<=0 or strike.duration>10 or not number(strike.contactMs)or strike.contactMs<0 or strike.contactMs>=strike.duration*1000 or strike.damageMultiplier~=nil and(not number(strike.damageMultiplier)or strike.damageMultiplier<0 or strike.damageMultiplier>3)then problem("invalid paired grab strike "..index)end
                        if type(strike)=="table"and strike.returnAtMs~=nil and(not number(strike.returnAtMs)or not number(strike.duration)or not number(strike.contactMs)or strike.returnAtMs<=strike.contactMs or strike.returnAtMs+(slot.recoveryMs or 160)>=strike.duration*1000)then problem("grab return must finish before source playback ends")end
                    end
                end
            end
            if slot.variants~=nil then
                if type(slot.variants)~="table" then problem("actions."..kind..".variants must be a table")
                else for id,value in pairs(slot.variants)do
                    if type(value)~="table"or value.enabled~=false then move(value,"actions."..kind..".variants."..tostring(id),false)end
                    if type(value)=="table"and value.heatFallback~=nil then
                        local fallback=slot.variants[value.heatFallback]
                        if type(fallback)~="table"or fallback==value or fallback.enabled==false then problem("actions."..kind..".variants."..tostring(id)..".heatFallback must name another enabled variant")end
                    end
                end end
            else move(slot,"actions."..kind,false) end
        end
    end end
    if style.music~=nil and style.music~=false then
        if type(style.music)~="table" then problem("music must be false or a list of named sound definitions")
        else
            local seen={}
            for i,track in ipairs(style.music) do
                if type(track)~="table" or not text(track.sound) then problem("music["..i.."].sound is required")
                elseif seen[track.sound] then problem("duplicate music sound: "..track.sound)
                elseif track.duration~=nil and(not number(track.duration)or track.duration<=0)then problem("music duration must be positive seconds")
                elseif track.artist~=nil and not text(track.artist)then problem("music artist must be text")
                elseif track.album~=nil and not text(track.album)then problem("music album must be text")
                elseif track.cover~=nil and(not text(track.cover)or not track.cover:match("^media/textures/[%w_./ -]+%.png$")or track.cover:find("..",1,true))then problem("music cover must be a relative PNG texture path")
                else seen[track.sound]=true end
            end
        end
    end
    if style.sounds~=nil and style.sounds~=false then
        if type(style.sounds)~="table" then problem("sounds must be false or a cue-name table")
        else for key,value in pairs(style.sounds) do if not text(value) then problem("sounds."..tostring(key).." must name an existing sound") end end end
    end
    if style.finisherChains~=nil and style.finisherChains~=false and(not ProjectYakuza.FinisherChains or not ProjectYakuza.FinisherChains.valid(style))then problem("finisherChains requires unique enabled same-branch sequences of 2..8 finisher variants")end
    return #errors==0,errors
end
function ProjectYakuza.registerStyle(style)
    local valid,errors=ProjectYakuza.validateStyle(style)
    assert(valid,"Invalid ProjectYakuza style: "..table.concat(errors,"; "))
    style.actions = style.actions or {}
    style.comboResetMs = style.comboResetMs or 750
    style.lightBufferLimit = style.lightBufferLimit or 1
    if not ProjectYakuza.styles[style.id] then table.insert(ProjectYakuza.styleOrder, style.id) end
    ProjectYakuza.HeatRules.invalidate(style)
    ProjectYakuza.LowHealthRules.invalidate(style)
    ProjectYakuza.styles[style.id] = style
    if style.itemType then ProjectYakuza.styleItemTypes[style.itemType]=style.id end
    ProjectYakuza.emit("styleRegistered", style)
    return style
end
function ProjectYakuza.listStyles()
    local result={}
    for _,id in ipairs(ProjectYakuza.styleOrder) do local s=ProjectYakuza.styles[id];result[#result+1]={id=id,name=s.name,description=s.description} end
    return result
end
function ProjectYakuza.getStyle(id) return ProjectYakuza.styles[id] end
function ProjectYakuza.styleItemType(id)
    local style=ProjectYakuza.styles[id];return style and(style.itemType or ProjectYakuza.TOKEN)
end
function ProjectYakuza.styleItemDefinition(item)
    return item and ProjectYakuza.styles[ProjectYakuza.styleItemTypes[item:getFullType()]]
end
function ProjectYakuza.isStyleItemFor(item,id)
    return item~=nil and item:getFullType()==ProjectYakuza.styleItemType(id)
end
function ProjectYakuza.isStyleToken(item)
    return item~=nil and ProjectYakuza.styleItemTypes[item:getFullType()]~=nil
end
function ProjectYakuza.getPlayerStyle(player)
    local data = player:getModData()
    local id = data.ProjectYakuzaStyle or "dragon_of_dojima"
    local style=ProjectYakuza.styles[id]
    style=ProjectYakuza.Weapons and ProjectYakuza.Weapons.forPlayer(player,style) or style
    if ProjectYakuza.StyleViews then style=ProjectYakuza.StyleViews.forPlayer(player,style)end
    if style and not style.weaponProfile and style.extremeLightAttacks and ProjectYakuza.Heat and ProjectYakuza.Heat.states and ProjectYakuza.Heat.states[player] and ProjectYakuza.Heat.states[player].extreme then
        ProjectYakuza.extremeViews=ProjectYakuza.extremeViews or setmetatable({}, {__mode="k"})
        local view=ProjectYakuza.extremeViews[style]
        if not view then view={};for k,v in pairs(style)do view[k]=v end;view.lightAttacks=style.extremeLightAttacks;view.extremeView=true;ProjectYakuza.extremeViews[style]=view end
        return view
    end
    return style
end
function ProjectYakuza.isEquipped(player)
    if ProjectYakuza.Network and not player:isLocalPlayer() then return ProjectYakuza.Network.remoteEquipped(player) end
    local item = player:getPrimaryHandItem()
    local id=player:getModData().ProjectYakuzaStyle
    local style=ProjectYakuza.styles[id or "dragon_of_dojima"]
    local equipped=style~=nil and (ProjectYakuza.isStyleToken(item) or (id~=nil and ProjectYakuza.Weapons and ProjectYakuza.Weapons.profile(id,item)~=nil)) or false
    if equipped and isClient and isClient() and ProjectYakuza.Network and ProjectYakuza.Network.equipmentReady then
        return ProjectYakuza.Network.equipmentReady(player)
    end
    return equipped
end
function ProjectYakuza.selectStyle(player, id, feedback)
    if id ~= "none" and not ProjectYakuza.styles[id] then return false, "unknown_style" end
    if ProjectYakuza.isBusy and ProjectYakuza.isBusy(player) then return false, "busy" end
    player:getModData().ProjectYakuzaStyle = id
    if ProjectYakuza.resetPlayer then ProjectYakuza.resetPlayer(player, "style_changed") end
    if ProjectYakuza.Weapons then ProjectYakuza.Weapons.sync(player) end
    ProjectYakuza.emit("styleChanged", player, id, feedback~=false)
    return true
end
function ProjectYakuza.registerActionHandler(kind, handler)
    assert(ProjectYakuza.actionKinds[kind], "unknown action kind")
    assert(type(handler) == "table" and type(handler.start) == "function", "handler.start required")
    assert(handler.canStart==nil or type(handler.canStart)=="function","handler.canStart must be a function")
    assert(handler.cancel==nil or type(handler.cancel)=="function","handler.cancel must be a function")
    assert(handler.update==nil or type(handler.update)=="function","handler.update must be a function")
    ProjectYakuza.actionHandlers[kind] = handler
end

function ProjectYakuza.registerActionKind(kind,options)
    assert(type(kind)=="string" and string.match(kind,"^[%w_.-]+$"),"namespaced action kind required")
    assert(options==nil or type(options)=="table","action options must be a table")
    local old=ProjectYakuza.actionDefinitions[kind]
    if ProjectYakuza.actionKinds[kind] and not old then
        assert(options==nil,"built-in action policies cannot be replaced; use a namespaced kind")
        return nil
    end
    local blocked=not options or options.blocksAttacks~=false
    if options then
        for key in pairs(options) do assert(key=="blocksAttacks","unknown action option: "..tostring(key)) end
        assert(options.blocksAttacks==nil or type(options.blocksAttacks)=="boolean","blocksAttacks must be boolean")
    end
    if old then
        assert(not options or old.blocksAttacks==blocked,"action kind already has a different policy")
        return old
    end
    ProjectYakuza.actionKinds[kind]=true
    local definition={blocksAttacks=blocked}
    ProjectYakuza.actionDefinitions[kind]=definition
    return definition
end
function ProjectYakuza.isCustomAction(player)
    local c=ProjectYakuza.activeActions[player]
    return c~=nil and ProjectYakuza.actionDefinitions[c.kind]~=nil
end
function ProjectYakuza.blocksNativeAttacks(player)
    if player:GetVariable("ProjectYakuzaHeatRushVictim")=="true"then return true end
    if ProjectYakuza.StyleEntry and ProjectYakuza.StyleEntry.pending and ProjectYakuza.StyleEntry.pending[player] then return true end
    if ProjectYakuza.Quicksteps and ProjectYakuza.Quicksteps.isCancelling and ProjectYakuza.Quicksteps.isCancelling(player) then return true end
    local c=ProjectYakuza.activeActions[player]
    local d=c and ProjectYakuza.actionDefinitions[c.kind]
    return c~=nil and (c.kind=="styleEntry" or c.kind=="heatAction" or c.kind=="grabHeat" or c.kind=="groundHeat" or c.kind=="grab" or c.kind=="quickstep" or c.kind=="quickstepAttack" or c.kind=="heavyCharge" or c.kind=="chargedHeavy" or (d~=nil and d.blocksAttacks)) or false
end

function ProjectYakuza.updateCustomAction(player)
    local c=ProjectYakuza.activeActions[player]
    if not c or not ProjectYakuza.actionDefinitions[c.kind] then return false end
    if isGamePaused() then return true end
    if (player:getHitReaction() or "")~="" then
        ProjectYakuza.cancelAction(player,"hit_reaction",c);return true
    end
    if c.handler.update then
        local ok,err=pcall(c.handler.update,c)
        if not ok then
            print("[ProjectYakuza] custom action update error: "..tostring(err))
            ProjectYakuza.cancelAction(player,"update_failed",c)
        end
    end
    return true
end
function ProjectYakuza.registerStyleActionHandler(styleId,kind,handler)
    assert(type(styleId)=="string" and styleId~="","style ID required")
    assert(ProjectYakuza.actionKinds[kind],"unknown action kind")
    assert(type(handler)=="table" and type(handler.start)=="function","handler.start required")
    assert(handler.canStart==nil or type(handler.canStart)=="function","handler.canStart must be a function")
    assert(handler.cancel==nil or type(handler.cancel)=="function","handler.cancel must be a function")
    assert(handler.update==nil or type(handler.update)=="function","handler.update must be a function")
    ProjectYakuza.styleActionHandlers[styleId]=ProjectYakuza.styleActionHandlers[styleId] or {}
    ProjectYakuza.styleActionHandlers[styleId][kind]=handler
end
function ProjectYakuza.getActionHandler(styleId,kind)
    local handlers=ProjectYakuza.styleActionHandlers[styleId]
    return handlers and handlers[kind] or ProjectYakuza.actionHandlers[kind]
end
function ProjectYakuza.registerStyleInputHandler(styleId,handler)
    assert(type(styleId)=="string" and styleId~="","style ID required")
    assert(type(handler)=="function","input handler must be a function")
    ProjectYakuza.styleInputHandlers[styleId]=handler
end
function ProjectYakuza.handleStyleInput(player,input)
    local style=ProjectYakuza.getPlayerStyle(player)
    local handler=style and ProjectYakuza.styleInputHandlers[style.id]
    if not handler then return false end
    local ok,consumed=pcall(handler,player,input)
    if not ok then print("[ProjectYakuza] style input handler error: "..tostring(consumed));return false end
    return consumed==true
end
function ProjectYakuza.getHeat(player) return player:getModData().ProjectYakuzaHeat or 0 end
function ProjectYakuza.setHeat(player, value)
    if ProjectYakuza.Heat and ProjectYakuza.Heat.isExtreme(player) and value>ProjectYakuza.getHeat(player) then return false end
    player:getModData().ProjectYakuzaHeat = math.max(0, math.min(100, value))
    ProjectYakuza.emit("heatChanged", player, ProjectYakuza.getHeat(player))
end

function ProjectYakuza.actionHeat(player,action)
    local state=ProjectYakuza.Heat and ProjectYakuza.Heat.states and ProjectYakuza.Heat.states[player]
    if action.useExtremeFuel and state and state.extreme then return state.fuel or 0,true end
    return ProjectYakuza.getHeat(player),false
end
function ProjectYakuza.payActionHeat(context)
    if context.heatPaid then return true end
    local player=context.player;local cost=context.heatCost or 0
    if ProjectYakuza.activeActions[player]~=context then return false end
    if cost<=0 then context.heatPaid=true;return true end
    local available,fuelPayment=ProjectYakuza.actionHeat(player,context.action)
    if not ProjectYakuza.HeatRules.canAfford(available,cost) or fuelPayment~=context.heatFuel then return false end
    context.heatPaid=true
    if fuelPayment then
        local heat=ProjectYakuza.Heat;local state=heat.states[player];state.fuel=math.max(0,(state.fuel or 0)-cost)
        if state.extreme and state.fuel==0 then heat.stop(player,"depleted")end
    else ProjectYakuza.setHeat(player,ProjectYakuza.getHeat(player)-cost)end
    return true
end
function ProjectYakuza.requestAction(player, kind, variant, target)
    if not ProjectYakuza.Sandbox.actionAllowed(ProjectYakuza.getPlayerStyle(player),kind)then return false,"sandbox_disabled"end
    if kind=="grab" and ProjectYakuza.FEATURES.grab==false then return false,"temporarily_disabled" end
    if not ProjectYakuza.actionKinds[kind] then return false, "unknown_action" end
    if not ProjectYakuza.isEquipped(player) then return false, "style_not_equipped" end
    if ProjectYakuza.isBusy and ProjectYakuza.isBusy(player) then return false, "busy" end
    local style = ProjectYakuza.getPlayerStyle(player)
    local slot = style.actions[kind]
    if not slot or slot.enabled ~= true then return false, "not_implemented" end
    local action = slot
    if slot.variants then action = slot.variants[variant or "default"] end
    if not action or action.enabled == false then return false, "unknown_variant" end
    local cost=ProjectYakuza.HeatRules.actionCost(style,action)
    local available,fuelPayment=ProjectYakuza.actionHeat(player,action)
    if not ProjectYakuza.HeatRules.canAfford(available,cost)and action.heatFallback then
        local fallback=slot.variants and slot.variants[action.heatFallback]
        if fallback and fallback.enabled~=false then
            variant=action.heatFallback;action=fallback
            cost=ProjectYakuza.HeatRules.actionCost(style,action)
            available,fuelPayment=ProjectYakuza.actionHeat(player,action)
        end
    end
    if not ProjectYakuza.HeatRules.canAfford(available,cost)then return false,"insufficient_heat"end
    if type(action.animation) ~= "string" or action.animation == "" then return false, "missing_animation" end
    if action.requiresTarget and not target then return false, "target_required" end
    if action.requiresTarget and not action.targetAnimation then return false, "missing_target_animation" end
    local handler = ProjectYakuza.getActionHandler(style.id,kind)
    if not handler then return false, "missing_handler" end
    local combo = ProjectYakuza.stateFor and ProjectYakuza.stateFor(player) or nil
    local comboStep = combo and combo.step or 0
    if action.afterLight and style.finisherBranches and comboStep>style.finisherBranches then comboStep=(comboStep-1)%style.finisherBranches+1 end
    if action.afterLight then
        if comboStep ~= action.afterLight then return false, "wrong_combo_step" end
        if not combo.finishedAt or getTimestampMs() - combo.finishedAt > style.comboResetMs then return false, "combo_window_closed" end
    end
    local context = { player=player, style=style, kind=kind, variant=variant, action=action, target=target, comboStep=comboStep, handler=handler,heatCost=cost,heatFuel=fuelPayment }
    if handler.canStart then
        local ok, allowed, reason = pcall(handler.canStart, context)
        if not ok then return false, "handler_error" end
        if not allowed then return false, reason or "requirements_not_met" end
    end
    local ok, started, reason = pcall(handler.start, context)
    if not ok or started~=true then
        if handler.cancel then
            local cleaned,err=pcall(handler.cancel,context,"start_failed")
            if not cleaned then print("[ProjectYakuza] failed-start cleanup error: "..tostring(err)) end
        end
        if not ok then print("[ProjectYakuza] action handler error: "..tostring(started));return false,"handler_error" end
        return false,reason or "start_failed"
    end
    ProjectYakuza.activeActions[player] = context
    if ProjectYakuza.blocksNativeAttacks(player) and ProjectYakuza.Bindings then ProjectYakuza.Bindings.update(player) end
    if kind~="heatAction"and kind~="groundHeat"and kind~="grabHeat"and not ProjectYakuza.payActionHeat(context)then
        ProjectYakuza.cancelAction(player,"insufficient_heat",context);return false,"insufficient_heat"
    end
    ProjectYakuza.emit("actionStarted", context)
    return true
end
function ProjectYakuza.completeAction(player,expectedContext)
    local context = ProjectYakuza.activeActions[player]
    if expectedContext and context~=expectedContext then return false end
    if not context then return false end
    ProjectYakuza.activeActions[player] = nil
    ProjectYakuza.emit("actionCompleted", context)
    return true
end
function ProjectYakuza.cancelAction(player, reason,expectedContext)
    local context = ProjectYakuza.activeActions[player]
    if expectedContext and context~=expectedContext then return false end
    if not context then return false end
    ProjectYakuza.activeActions[player] = nil
    local handler = context.handler or ProjectYakuza.getActionHandler(context.style.id,context.kind)
    if handler and handler.cancel then
        local ok, err = pcall(handler.cancel, context, reason)
        if not ok then print("[ProjectYakuza] cancellation error: " .. tostring(err)) end
    end
    ProjectYakuza.emit("actionCancelled", context, reason)
    return true
end

require "ProjectYakuza/Weapons"

require "ProjectYakuza/StyleItemPolicy"
