if not isServer() then return end
require "ProjectYakuza/Styles/DragonOfDojima"
require "ProjectYakuza/NetworkProtocol"
require "ProjectYakuza/Juggling"
require "ProjectYakuza/TauntReactions"
require "ProjectYakuza/SoundVariety"
require "ProjectYakuza/GrabRules"
require "ProjectYakuza/HeatActions"
local ProjectYakuza=ProjectYakuza;local P=ProjectYakuza.NetworkProtocol
local S={players={},grabs={},nextTick=0,reactions={},nextSession=0,grabSerial=0}
ProjectYakuza.NetworkServer=S
local function now()return getTimestampMs()end
local function alive(p)return p and not p:isDead() and not p:getVehicle() end
local function reply(p,command,args)sendServerCommand(p,P.module,command,args)end
function S.fanout(p,command,args)
    local peer=S.players[p:getOnlineID()]
    if peer and peer.player~=p then return end
    if peer then args.session=peer.session end
    local all=getOnlinePlayers();local x,y,z=p:getX(),p:getY(),p:getZ();local rangeSquared=P.range*P.range
    for i=0,all:size()-1 do local other=all:get(i)
        if math.abs(other:getZ()-z)<2 and (other:getX()-x)^2+(other:getY()-y)^2<=rangeSquared then reply(other,command,args) end
    end
end
function S.clearVictims(p)
    for victim,entry in pairs(ProjectYakuza.Juggling.states)do if entry.owner==p and not entry.remote then ProjectYakuza.Juggling.finish(victim,"owner_changed",false)end end
    for victim,entry in pairs(ProjectYakuza.HitResponses.stuns)do if entry.owner==p and not entry.remote then ProjectYakuza.HitResponses.releaseStun(victim,"owner_changed")end end
end
function S.syncVictims(p,recipient)
    local peer=S.players[p:getOnlineID()];if not peer or peer.player~=p then return end
    local function send(command,victim,packet)
        if not packet or packet.remaining<=0 or recipient and not P.near(recipient,p,P.range)then return end
        local args={player=p:getOnlineID(),zombie=victim:getOnlineID(),event=packet.seq,session=peer.session};args[command]=packet
        if recipient then reply(recipient,command,args)else S.fanout(p,command,args)end
    end
    for victim,entry in pairs(ProjectYakuza.Juggling.states)do if entry.owner==p then send("juggle",victim,ProjectYakuza.Juggling.snapshot(victim))end end
    for victim,entry in pairs(ProjectYakuza.HitResponses.stuns)do if entry.owner==p then send("stun",victim,ProjectYakuza.HitResponses.snapshot(victim))end end
end
local function state(p)
    local id=p:getOnlineID();local s=S.players[id]
    if s and s.player~=p then S.restoreProtection(s.player,s);S.clearVictims(s.player);S.release(s.player)end
    if not s or s.player~=p then S.nextSession=S.nextSession+1;s={player=p,seq=-1,event=-1,swings={},session=S.nextSession};S.players[id]=s end
    return s
end
local function token(p)local item=p:getPrimaryHandItem();return item and (ProjectYakuza.isStyleToken(item) or (ProjectYakuza.Weapons and ProjectYakuza.Weapons.matches(p,item))) and item end
function S.restoreProtection(p,s)
    local protection=s.protection;if not protection then return end
    p:setGhostMode(protection.ghost);p:setInvincible(protection.invincible);s.protection=nil
end
function S.release(p,heatRequest)
    local s=S.players[p:getOnlineID()];local lease=s and s.grab
    if not lease then return end
    local z=lease.z;S.grabs[z]=nil;s.grab=nil
    ProjectYakuza.GrabRules.restore(z,lease)
    z:setVariable("ProjectYakuzaGrabbed",false);z:setVariable("ProjectYakuzaGrabPhase","");z:setVariable("ProjectYakuzaGrabMoving",false)
    if lease.thrown then ProjectYakuza.GrabRules.land(z)
    elseif z:getHitReaction()=="ProjectYakuzaGrabbed"then z:setHitReaction("");z:reportEvent("ActiveAnimFinishing")end
    if not z:isDead() and z:getTarget()==nil and lease.target then z:setTarget(lease.target) end
    S.fanout(p,"grabEnd",{player=p:getOnlineID(),zombie=z:getOnlineID(),useless=lease.useless,ignore=lease.ignore,deferred=lease.deferred,locked=lease.locked,grabId=lease.id,landed=lease.thrown==true,heatRequest=heatRequest})
end
function S.extremeMoveAllowed(s,style,move,swing,active)
    if move and move.extremeHeat and not ProjectYakuza.Sandbox.enabled("ExtremeHeat")then return false end
    if not move or not move.extremeHeat or active then return true end
    local previous=s.packet
    if previous and previous.equipped and previous.style==style.id and previous.move==move.nodeValue and previous.swing==swing then return true end
    if not move.double and previous and previous.equipped and previous.style==style.id and previous.extreme
        and now()-(s.seen or 0)<=250 then return true end
    local first=s.extremeFinisher
    return move.double==true and first~=nil and first.style==style.id and first.branch==move.afterLight and now()<=first.expires
end
function S.snapshot(p,a,s)
    if a.extreme==true and not ProjectYakuza.Sandbox.enabled("ExtremeHeat")then return end
    if not P.integer(a.seq,0,1000000000) or a.seq<=s.seq then return end

    local t=now()
    if t-(s.stateBucketAt or 0)>=1000 then s.stateBucketAt=t;s.stateBucket=0 end
    s.stateBucket=(s.stateBucket or 0)+1;if s.stateBucket>80 then return end
    if type(a.style)~="string" or #a.style>100 or (a.style~="none" and not ProjectYakuza.getStyle(a.style)) then return end
    if not P.number(a.heat,0,100) or not P.number(a.fuel,0,100) then return end
    if a.chargePower~=nil and not P.number(a.chargePower,0,1) then return end
    if a.aimX~=nil or a.aimY~=nil then
        if not P.number(a.aimX,-1,1)or not P.number(a.aimY,-1,1)then return end
        local length=a.aimX*a.aimX+a.aimY*a.aimY
        if length<.99 or length>1.01 then return end
    end
    local held=p:getPrimaryHandItem()
    local profile=ProjectYakuza.Weapons and ProjectYakuza.Weapons.profile(a.style,held) or nil
    if a.weaponProfile~=nil and (type(a.weaponProfile)~="string" or a.weaponProfile~=(profile or "")) then return end
    local equipped=a.equipped==true and ProjectYakuza.getStyle(a.style)~=nil and alive(p) and (ProjectYakuza.isStyleToken(held) or profile~=nil)
    local clip=equipped and type(a.clip)=="string" and P.clip(a.style,a.clip) or nil
    local style=ProjectYakuza.getStyle(a.style)
    if profile then style=ProjectYakuza.Weapons.view(style,profile) end
    if equipped and ProjectYakuza.Weapons then
        if a.move~="" and not ProjectYakuza.Weapons.findMove(style,a.move) then return end
        if clip and not P.supports(style,clip)then return end
    end
    local kind,activation
    local move=equipped and (ProjectYakuza.Weapons and ProjectYakuza.Weapons.findMove(style,a.move)or P.move(a.style,a.move)) or nil
    if move and not S.extremeMoveAllowed(s,style,move,a.swing,a.extreme==true and style.heat==true) then return end
    if not ProjectYakuza.HeatSpeed.allowed(style,a.attackHeatSpeed,a.extreme==true)then return end
    local old=s.packet
    if old and old.style==a.style and old.weaponProfile==(profile or"")and old.clip~=""and clip and old.clip==clip.id and old.move==a.move and old.swing==a.swing and old.action==(a.action or 0)and (old.attackHeatSpeed or 1)~=(a.attackHeatSpeed or 1)then return end
    local moveHeatCost=ProjectYakuza.HeatRules.actionCost(style,move)
    local newPaidMove=moveHeatCost>0 and(not old or old.style~=a.style or old.move~=a.move or old.swing~=a.swing)
    if newPaidMove and(not old or not P.integer(a.swing,1,1000000000)or not ProjectYakuza.HeatRules.canAfford(old.heat,moveHeatCost))then return end
    if ProjectYakuza.FinisherChains and not ProjectYakuza.FinisherChains.allowSwing(s,style,move,a.swing,now())then return end
    if clip then kind,activation=P.kind(a.style,clip.id) end
    if kind and kind~="finisher"then s.finisherProof=nil end
    if not equipped or kind~="heatActivation" then S.restoreProtection(p,s);s.wasActivation=false
    elseif not s.wasActivation then
        s.wasActivation=true
        local protection=ProjectYakuza.HeatActions;local grace=protection and protection.active[p]
        if grace and not grace.playing then protection.restore(p,grace)end
        if a.heat>=ProjectYakuza.HeatRules.stockSize(style) and activation then
            s.protection={ghost=p:isGhostMode(),invincible=p:isInvincible(),expires=now()+math.min(3500,(activation.duration or 2)*1000+500)}
            if ProjectYakuza.HeatActions.useGhostProtection()then p:setGhostMode(true)end;p:setInvincible(true)
        end
    end
    local packet={player=p:getOnlineID(),session=s.session,seq=a.seq,style=a.style,weaponProfile=profile or "",equipped=equipped,
        heat=equipped and(newPaidMove and math.min(a.heat,old.heat-moveHeatCost)or a.heat)or 0,fuel=equipped and a.fuel or 0,extreme=equipped and a.extreme==true and style.heat==true,
        clip=clip and clip.id or "",move=move and a.move or "",
        rightAim=equipped and a.rightAim==true,comboBusy=a.comboBusy~=false,aimX=a.aimX,aimY=a.aimY,
        chargePower=equipped and (a.chargePower or 0) or 0,
        attackHeatSpeed=equipped and type(style.heatAttackSpeed)=="table"and a.attackHeatSpeed or nil,
        swing=P.integer(a.swing,0,1000000000) and a.swing or 0,
        action=P.integer(a.action,0,1000000000) and a.action or 0,
        taunt=equipped and style.actions.taunt and P.integer(a.taunt,0,1000000000) and a.taunt or 0,
        protected=s.protection~=nil,grabMoving=a.grabMoving==true,
        grabDirection=(a.grabDirection=="forward" or a.grabDirection=="backward" or a.grabDirection=="left" or a.grabDirection=="right") and a.grabDirection or "forward",
        linked=a.linked==true,ground=a.ground==true,phase=(a.phase=="enter" or a.phase=="hold" or a.phase=="hit" or a.phase=="throw" or a.phase=="exit"or ProjectYakuza.GrabRules.phase(a.phase)) and a.phase or ""}
    local previous=s.packet
    if move and (not previous or previous.move~=packet.move or previous.swing~=packet.swing) then
        if move.extremeHeat and move.afterLight and not move.double then
            s.extremeFinisher={style=style.id,branch=move.afterLight,expires=now()+(move.duration or 2)*1000+style.comboResetMs+500}
        else s.extremeFinisher=nil end
    elseif not equipped then s.extremeFinisher=nil end
    if s.grab and packet.phase=="throw"and not s.grab.throwStarted then s.grab.throwStarted=now()end
    s.seq=a.seq;s.packet=packet;s.seen=now()
    if ProjectYakuza.HeatRushServer then ProjectYakuza.HeatRushServer.input(s,packet,style,move)end
    p:getModData().ProjectYakuzaStyle=a.style;p:getModData().ProjectYakuzaHeat=packet.heat
    if equipped and move and packet.swing>0 then ProjectYakuza.Juggling.beginAttack(p,style,move,packet.swing)end
    if not equipped then s.finisherProof=nil;S.release(p) end
    S.fanout(p,"state",packet)
    S.tauntUpdate(p,packet,s,style,kind,activation,previous)
end
function S.tauntUpdate(p,packet,s,style,kind,action,previous)
    local cfg=packet.equipped and ProjectYakuza.TauntReactions.config(style);local t=now()
    if not cfg then s.tauntLease=nil;return end
    local held=p:getPrimaryHandItem();local lease=s.tauntLease
    if lease and (lease.style~=packet.style or lease.weapon~=held or t>lease.expires)then lease=nil;s.tauntLease=nil end
    if kind=="taunt"and packet.action>0 and packet.action>(s.lastTauntAction or 0)then
        s.lastTauntAction=packet.action
        if not ProjectYakuza.TauntReactions.canTaunt(p,style)then s.tauntLease=nil;return end
        lease={action=packet.action,style=packet.style,weapon=held,started=t,duration=action.duration*1000,expires=t+action.duration*1000+1000};s.tauntLease=lease
    end
    if previous and packet.taunt>(previous.taunt or 0)then
        s.tauntLease=nil
        if not lease or packet.taunt~=(previous.taunt or 0)+1 or t-lease.started<lease.duration-250 then return end
        if not ProjectYakuza.TauntReactions.canTaunt(p,style)then return end
        local targets=ProjectYakuza.TauntReactions.react(p,style);local ids={};local seen={}
        for _,z in ipairs(targets)do local id=z:getOnlineID();if P.integer(id,-32768,32767)and id~=-1 and not seen[id]then ids[#ids+1]=id;seen[id]=true end end
        if #ids>0 then s.tauntResult=(s.tauntResult or 0)+1;S.fanout(p,"taunt",{player=p:getOnlineID(),event=s.tauntResult,style=packet.style,zombies=ids})end
    elseif lease and packet.clip~=""and kind~="taunt"then s.tauntLease=nil end
end
function S.equip(p,a,s)
    if not alive(p) or not P.integer(a.request,1,1000000000) or type(a.style)~="string"
        or (a.style~="none" and not ProjectYakuza.getStyle(a.style)) then return end
    if a.request<(s.equipRequest or 0) then return end
    if now()<(s.nextEquip or 0) then return end
    s.equipRequest=a.request;s.nextEquip=now()+200
    local item
    local armed=a.weaponProfile and a.weaponProfile~=""
    if armed then
        if not P.integer(a.item,-2147483648,2147483647) then return end
        item=p:getInventory():getItemWithID(a.item)
        if not item or not ProjectYakuza.Weapons or ProjectYakuza.Weapons.profile(a.style,item)~=a.weaponProfile then return end
        p:setPrimaryHandItem(item)
        p:setSecondaryHandItem(item:isTwoHandWeapon() and item or nil)
    elseif a.style~="none" then
        local inventory=p:getInventory();local items=inventory:getItems()
        for i=0,items:size()-1 do
            local candidate=items:get(i)
            if ProjectYakuza.isStyleItemFor(candidate,a.style) then item=candidate;break end
        end
        local created=not item
        if not item then item=inventory:AddItem(ProjectYakuza.styleItemType(a.style)) end
        if not item then return end
        if ProjectYakuza.StyleItem then ProjectYakuza.StyleItem.clean(item) end
        item:setMaxHitCount(ProjectYakuza.MAX_HIT_COUNT)
        item:setWeaponSprite("ProjectYakuza_EmptyHand");item:setOriginalWeaponSprite("ProjectYakuza_EmptyHand")

        if created or a.item~=item:getID() then sendAddItemToContainer(inventory,item) end
        p:setSecondaryHandItem(nil);p:setPrimaryHandItem(item)
    elseif ProjectYakuza.isStyleToken(p:getPrimaryHandItem()) then p:setPrimaryHandItem(nil) end
    if p:getModData().ProjectYakuzaStyle~=a.style then S.clearVictims(p)end
    p:getModData().ProjectYakuzaStyle=a.style
    s.extremeFinisher=nil
    if ProjectYakuza.StyleItem then ProjectYakuza.StyleItem.removeUnused(p,not armed and item or nil) end
    sendEquip(p)
    reply(p,"equipReady",{player=p:getOnlineID(),session=s.session,request=a.request,style=a.style,weaponProfile=armed and a.weaponProfile or "",item=item and item:getID() or -1})
    if a.style=="none" then
        S.restoreProtection(p,s);S.release(p)
        if s.packet then s.packet.equipped=false;s.packet.clip="";S.fanout(p,"state",s.packet) end
    end
end
function S.step(p,a,s)
    if not P.integer(a.step,1,1000000000) or type(a.clip)~="string" then return end
    local kind,move=P.kind(s.packet.style,a.clip)
    if kind~="quickstep" or not move or not P.number(move.distance,0,3) then return end
    if not P.number(a.x,p:getX()-2,p:getX()+2) or not P.number(a.y,p:getY()-2,p:getY()+2)
        or not P.number(a.z,p:getZ()-.1,p:getZ()+.1) or not P.number(a.fx,-1,1) or not P.number(a.fy,-1,1) then return end
    local t=now();local step=s.step
    if not step or a.step~=step.id then
        if a.step<=(s.lastStep or 0) then return end
        local history={}
        for _,stamp in ipairs(s.steps or {}) do if t-stamp<15000 then history[#history+1]=stamp end end
        if #history>=3 then return end
        history[#history+1]=t;s.steps=history
        step={id=a.step,clip=a.clip,x=a.x,y=a.y,travel=0,expires=t+(move.duration or .5)*1000+750}
        s.step=step;s.lastStep=a.step
    end
    if step.finished or step.clip~=a.clip or t>step.expires then return end
    if not a.finished and t<(step.nextSample or 0) then return end
    local dx,dy=a.x-step.x,a.y-step.y;local length=math.sqrt(dx*dx+dy*dy)
    if step.travel+length>move.distance+.15 or not P.path(p,a.x,a.y) then return end
    local f=math.sqrt(a.fx*a.fx+a.fy*a.fy);if f<.9 or f>1.1 then return end
    step.travel=step.travel+length;step.x=a.x;step.y=a.y;step.nextSample=t+30;step.finished=a.finished==true
    S.fanout(p,"step",{player=p:getOnlineID(),event=a.event,step=a.step,x=a.x,y=a.y,z=a.z,
        fx=a.fx/f,fy=a.fy/f,finished=step.finished})
end
function S.validVictim(p,id,range,cone)
    local z=P.zombie(p,id)
    if not z or z:isDead() or not P.near(p,z,range) or not P.path(p,z:getX(),z:getY()) then return nil end
    local f=p:getForwardDirection();local dx,dy=z:getX()-p:getX(),z:getY()-p:getY()
    local distance=math.sqrt(dx*dx+dy*dy);local length=math.sqrt(f:getX()^2+f:getY()^2)
    if distance<.001 or length<.001 or (dx*f:getX()+dy*f:getY())/(distance*length)<(cone or .5) then return nil end
    return z
end
function S.damage(p,z,amount,knock,kill,s,hitMove,hitStyle,jugglePlan,swing,quiet)
    local item=token(p);if not item then return end
    local move=hitMove or P.move(hitStyle or s.packet.style,s.packet.move)
    if not ProjectYakuza.Juggling.canHit(p,z,hitStyle or s.packet.style,move)then return end
    local dx,dy=z:getX()-p:getX(),z:getY()-p:getY();local n=math.sqrt(dx*dx+dy*dy)
    if n<.001 then return end
    z:setAttackedBy(p);z:getHitDir():set(dx/n,dy/n)
    if kill then z:setAttackOutcome("fail");z:setTarget(nil);z:setHitForce(12);z:setUsePhysicHitReaction(true);z:setHitReaction("ShotBelly");z:Kill(p)
    else S.processing=true;local ok,err
        if move and move.grabStrike then ok=ProjectYakuza.GrabRules.strike(p,z,item,amount)else ok,err=ProjectYakuza.HitResponses.nativeHit(p,z,item,amount,move)end;S.processing=false
        if not ok then print("[ProjectYakuza] server hit failed: "..tostring(err));return end end
    if knock then z:setKnockedDown(true);z:setFallOnFront(false) end
    s.result=(s.result or 0)+1
    local styleId=hitStyle or s.packet.style
    local style=ProjectYakuza.getStyle(styleId)
    if ProjectYakuza.Weapons then style=ProjectYakuza.Weapons.view(style,ProjectYakuza.Weapons.profile(styleId,item))end
    local response=not kill and not knock and ProjectYakuza.HitResponses.resolve(style,move)
    local juggle,juggling=ProjectYakuza.Juggling.hit(p,z,not kill and not knock and (jugglePlan or ProjectYakuza.Juggling.plan(style,move)) or nil,swing)
    if response and not juggling then ProjectYakuza.HitResponses.apply(p,z,response) end
    S.fanout(p,"damage",{player=p:getOnlineID(),event=s.result,zombie=z:getOnlineID(),health=math.max(0,z:getHealth()),amount=amount,quiet=quiet==true,knock=knock==true,kill=kill==true,landed=hitMove and hitMove.grabThrow==true or false,
          dx=dx/n,dy=dy/n,force=z:getHitForce(),hitReaction=z:getHitReaction() or "ShotBelly",reaction=ProjectYakuza.HitResponses.reaction(style,move,ProjectYakuza.HitResponses.reactionSeed(z,swing))or "",style=styleId,sourceSwing=swing,impactFeedback=style and style.impactFeedback,strong=move and ((style.weaponStandaloneHeavy and style.actions.finisher.variants.default.nodeValue==move.nodeValue)or move.neutralHeavy==true or move.afterLight~=nil or move.chargedHeavy==true or move.heatRush==true or move.weaponHeat==true),charged=move and move.chargedHeavy==true,juggle=juggle,stun=response and response.kind=="stun"and ProjectYakuza.HitResponses.snapshot(z)or nil,responseKind=response and response.kind,responseForce=response and response.force,responseDurationMs=response and response.durationMs,responseMaxDurationMs=response and response.maxDurationMs,responsePresentation=response and response.presentation})
    return true
end
function S.command(module,command,p,a)
    if module~=P.module or type(a)~="table" or not p then return end
    local s=state(p);local t=now()
    if command=="equip" then S.equip(p,a,s);return end
    if command=="hello" then
        if t<(s.nextHello or 0) then return end;s.nextHello=t+2000
        for _,other in pairs(S.players) do if other.packet and P.near(p,other.player,P.range) then if other.player~=p then reply(p,"state",other.packet)end;S.syncVictims(other.player,p)end end
        return
    end
    if command=="state" then S.snapshot(p,a,s);return end
    local intent=command=="grabRequest"or command=="heatRushBegin"
    if intent and a.state~=nil then
        if type(a.state)~="table"or not P.integer(a.state.seq,0,1000000000)then return end
        if a.state.seq>s.seq then S.snapshot(p,a.state,s)end
        if not s.packet or a.state.seq~=s.seq or s.packet.aimX~=a.state.aimX or s.packet.aimY~=a.state.aimY then return end
    end
    if not alive(p) or not token(p) or not s.packet or not s.packet.equipped or t-(s.seen or 0)>4000 then return end
    if not P.integer(a.event,0,1000000000) or a.event<=s.event then return end
    s.event=a.event
    s.bucketAt=s.bucketAt or t;s.bucket=s.bucket or 0
    if t-s.bucketAt>=1000 then s.bucketAt=t;s.bucket=0 end
    s.bucket=s.bucket+1;if s.bucket>60 then return end
    if intent and s.packet.aimX and s.packet.aimY then p:setTargetAndCurrentDirection(s.packet.aimX,s.packet.aimY)end
    if command:sub(1,8)=="heatRush"and ProjectYakuza.HeatRushServer then ProjectYakuza.HeatRushServer.command(p,command,a,s);return end
    if command=="step" then S.step(p,a,s);return end
    if command=="sfx"then
        local style=ProjectYakuza.getStyle(s.packet.style);local profile=ProjectYakuza.Weapons and ProjectYakuza.Weapons.profile(style.id,p:getPrimaryHandItem())or""
        if (profile or"")~=(s.packet.weaponProfile or"")then return end
        if ProjectYakuza.Weapons then style=ProjectYakuza.Weapons.view(style,profile)end
        if not P.number(a.gain,0,1)or not ProjectYakuza.SoundVariety.allowed(style,a.cue,a.index)then return end
        if t-(s.sfxAt or 0)>=1000 then s.sfxAt=t;s.sfxCount=0 end
        s.sfxCount=(s.sfxCount or 0)+1;if s.sfxCount>12 then return end
        S.fanout(p,"sfx",{player=p:getOnlineID(),event=a.event,style=style.id,weaponProfile=profile or"",cue=a.cue,index=a.index,gain=a.gain});return
    end
    if command=="grabRequest" then
        if ProjectYakuza.FEATURES.grab==false or not ProjectYakuza.Sandbox.enabled("Grabs")then S.release(p);reply(p,"grabDenied",{player=p:getOnlineID(),request=a.request});return end
        local slot=ProjectYakuza.getStyle(s.packet.style).actions.grab
        local z=s.packet.weaponProfile==""and slot and slot.enabled and S.validVictim(p,a.zombie,1.3)
        if not z or S.grabs[z] or s.grab or ProjectYakuza.HeatRushServer and ProjectYakuza.HeatRushServer.held[z]or z and ProjectYakuza.GrabRules.unavailable(z)or z:isAttacking()or (z:getHitReaction()or "")~="" or z:isOnFloor() or z:isKnockedDown() then reply(p,"grabDenied",{player=p:getOnlineID(),request=a.request});return end
        local dx,dy=z:getX()-p:getX(),z:getY()-p:getY();local length=math.sqrt(dx*dx+dy*dy)
        if length<.25 then reply(p,"grabDenied",{player=p:getOnlineID(),request=a.request});return end
        local lease=ProjectYakuza.GrabRules.capture(z);lease.entryAt=t;lease.entryX=z:getX();lease.entryY=z:getY();lease.z=z;lease.player=p;lease.expires=t+2500;lease.weapon=p:getPrimaryHandItem();lease.style=s.packet.style;lease.strikeCount=0;lease.slot=slot;lease.spacing=ProjectYakuza.GrabRules.spacing(slot);S.grabSerial=S.grabSerial+1;lease.id=S.grabSerial
        lease.fx,lease.fy=dx/length,dy/length
        S.grabs[z]=lease;s.grab=lease;ProjectYakuza.GrabRules.keep(z)
        z:setVariable("ProjectYakuzaGrabbed",true);z:setVariable("ProjectYakuzaGrabPhase","enter");z:setHitReaction("ProjectYakuzaGrabbed");z:reportEvent("wasHit");ProjectYakuza.GrabRules.keep(z)
        S.fanout(p,"grabStart",{player=p:getOnlineID(),zombie=z:getOnlineID(),useless=lease.useless,ignore=lease.ignore,deferred=lease.deferred,locked=lease.locked,grabId=lease.id});return
    end
    if command=="grabStrike"or command=="grabStrikeHit"then
        if not ProjectYakuza.Sandbox.enabled("Grabs")then S.release(p);return end
        local lease=s.grab;if lease and lease.breaking then return end;local style=ProjectYakuza.getStyle(s.packet.style);local moves=style and style.actions.grab and style.actions.grab.strikes
        if not lease or not moves or a.grabId~=lease.id or lease.z:getOnlineID()~=a.zombie or lease.weapon~=p:getPrimaryHandItem()or not P.near(p,lease.z,1.5)or not P.integer(a.serial,1,1000000)then return end
        if command=="grabStrike"then
            local index=(lease.strikeCount or 0)%#moves+1
            if a.serial~=(lease.strikeCount or 0)+1 or a.index~=index or lease.strike and t-lease.strike.at<lease.strike.move.duration*1000-150 then return end
            lease.strikeCount=a.serial;lease.strike={serial=a.serial,index=index,move=moves[index],at=t};return
        end
        local strike=lease.strike
        if not strike or strike.serial~=a.serial or strike.hit or t-strike.at<strike.move.contactMs-200 or t-strike.at>strike.move.duration*1000+650 then return end
        strike.hit=true;local amount=ProjectYakuza.GrabRules.damage(p,strike.move)
        if amount and (amount==0 or S.damage(p,lease.z,amount,false,false,s,{grabStrike=true,noKnockback=true,hitResponse=false},style.id,nil,nil,true))then
            ProjectYakuza.GrabRules.retainAfterHit(lease.z)
            S.fanout(p,"grabStrikeContact",{player=p:getOnlineID(),zombie=lease.z:getOnlineID(),serial=a.serial,grabId=lease.id,amount=amount})
        end
        return
    end
    if command=="grabRelease" then S.release(p);return end
    if command=="throw" then
        if ProjectYakuza.FEATURES.grab==false or not ProjectYakuza.Sandbox.enabled("Grabs")then S.release(p);return end
        local lease=s.grab
        if not lease or lease.breaking or a.grabId~=lease.id or lease.z:getOnlineID()~=a.zombie or lease.thrown or not S.validVictim(p,a.zombie,1.5,-1) or s.packet.phase~="throw" then return end
        if lease.slot.throwContactMs and(not lease.throwStarted or t-lease.throwStarted<lease.slot.throwContactMs-250 or t-lease.throwStarted>lease.slot.throwDuration*1000+1000)then return end
        lease.thrown=true;S.damage(p,lease.z,.7,true,false,s,{noKnockback=true,hitResponse=false,grabThrow=true},nil,nil,nil,true)
        for _,victim in ipairs(ProjectYakuza.GrabRules.crowd(p,lease.z,lease.slot,lease.fx,lease.fy))do
            if ProjectYakuza.GrabRules.collide(p,victim,lease.slot.throwCrowd)then
                s.result=(s.result or 0)+1;S.fanout(p,"throwCollision",{player=p:getOnlineID(),event=s.result,zombie=victim:getOnlineID(),grabId=lease.id,force=lease.slot.throwCrowd.force})
            end
        end
        S.release(p);return
    end
    if command=="guard" then
        local clip=P.clip(s.packet.style,s.packet.clip);local z=S.validVictim(p,a.zombie,1.6,.35)
        if not clip or P.kind(s.packet.style,clip.id)~="block" or not z or (z:getTarget()~=nil and z:getTarget()~=p) or z:getAttackDidDamage() then return end
        z:setAttackOutcome("fail");S.fanout(p,"guard",{player=p:getOnlineID(),zombie=z:getOnlineID()});return
    end
    if command=="counter" then
        local style=ProjectYakuza.getStyle(s.packet.style)
        if ProjectYakuza.Weapons then style=ProjectYakuza.Weapons.view(style,s.packet.weaponProfile) end
        local z=S.validVictim(p,a.zombie,1.6,.35)
        if not style.tigerDrop or not ProjectYakuza.Sandbox.tigerDrop(style)or not z or z:isOnFloor() or z:isKnockedDown() then return end
        if not s.counterUntil or t>s.counterUntil then
            if not P.number(a.age,0,ProjectYakuza.Sandbox.tigerWindowMs(style)) then return end
            if t<(s.counterReady or 0) or z:getTarget()~=p or not z:isAttacking() or z:getAttackDidDamage() then return end
            s.counterReady=t+ProjectYakuza.Sandbox.tigerCooldownMs(style);s.counterUntil=t+400;s.counterSeen={};s.counterCount=0
        end
        if s.counterSeen[a.zombie] or s.counterCount>=ProjectYakuza.MAX_HIT_COUNT then return end
        s.counterSeen[a.zombie]=true;s.counterCount=s.counterCount+1;S.damage(p,z,0,false,true,s);return
    end
    if command=="impact" or command=="extra" then
        if not P.integer(a.swing,1,1000000000) then return end
        local move=P.move(s.packet.style,s.packet.move);if not move then return end
        if move.contactFrames then return end
        local held=token(p);if not held then return end
        local profile=ProjectYakuza.Weapons and ProjectYakuza.Weapons.profile(s.packet.style,held) or ""
        if (profile or "")~=(s.packet.weaponProfile or "") then return end
        local view=ProjectYakuza.Weapons and ProjectYakuza.Weapons.view(ProjectYakuza.getStyle(s.packet.style),profile) or ProjectYakuza.getStyle(s.packet.style)
        if ProjectYakuza.Weapons and not ProjectYakuza.Weapons.findMove(view,s.packet.move) then return end
        local job=s.swings[a.swing]
        if command=="extra" and not job then return end
        if not job then
            if a.swing<=(s.lastSwing or 0) then return end
            if move.chargedHeavy then
                local scaled={};for key,value in pairs(move) do scaled[key]=value end
                scaled.damageMultiplier=ProjectYakuza.ChargeRules.damage(move,s.packet.chargePower)
                scaled.chargePower=s.packet.chargePower
                move=scaled
            end
            s.lastSwing=a.swing;job={seen={},count=0,expires=t+2500,feedback=view.impactFeedback,heavy=view.weaponStandaloneHeavy and view.actions.finisher.variants.default.nodeValue==move.nodeValue,weapon=held,extreme=s.packet.extreme,profile=profile,move=move,style=s.packet.style,juggle=ProjectYakuza.Juggling.plan(view,move)};s.swings[a.swing]=job
        end
        if job.weapon~=held or t>job.expires or job.count>=ProjectYakuza.MAX_HIT_COUNT or job.seen[a.zombie] then return end
        local range=command=="extra" and profile~="" and ProjectYakuza.Weapons and ProjectYakuza.Weapons.hitRange(held) or 1.65
        local z=S.validVictim(p,a.zombie,range)
        if not z and command=="impact" then
            local evidence=s.evidence and s.evidence[a.zombie]
            if evidence and t-evidence.time<2000 and P.near(p,evidence.z,1.65) and P.path(p,evidence.z:getX(),evidence.z:getY()) then z=evidence.z end
        end
        if not z then return end
        if not ProjectYakuza.Juggling.canHit(p,z,job.style,job.move)then return end
        if command=="extra" and ((z:isOnFloor() or z:isKnockedDown())~=(job.move.groundAttack==true)) then return end
        job.seen[a.zombie]=true;job.count=job.count+1
        if command=="impact" then
            if ProjectYakuza.HeatRushServer then ProjectYakuza.HeatRushServer.record(p,s,job,z,a.swing)end
            local response=ProjectYakuza.HitResponses.resolve(view,job.move)
            local packet={player=p:getOnlineID(),event=a.event,zombie=a.zombie,style=job.style,impactFeedback=job.feedback,reaction=ProjectYakuza.HitResponses.reaction(view,job.move,ProjectYakuza.HitResponses.reactionSeed(z,a.swing))or "",strong=job.heavy or job.move.neutralHeavy==true or job.move.afterLight~=nil or job.move.chargedHeavy==true,charged=job.move.chargedHeavy==true,
                responseKind=response and response.kind,responseForce=response and response.force,responseDurationMs=response and response.durationMs,responseMaxDurationMs=response and response.maxDurationMs,responsePresentation=response and response.presentation}
            if response or job.juggle or ProjectYakuza.Juggling.get(z) then

                if #S.reactions<128 then S.reactions[#S.reactions+1]={player=p,zombie=z,response=response,packet=packet,at=t,juggle=job.juggle,swing=a.swing,move=job.move}
                else packet.responseKind=nil;packet.responseForce=nil;S.fanout(p,"impact",packet) end
            else S.fanout(p,"impact",packet) end
        else

            if not S.baseWeapon then S.baseWeapon=instanceItem(ProjectYakuza.TOKEN) end
            local item=job.profile and job.profile~="" and job.weapon or S.baseWeapon;local factor=job.move.damageMultiplier or 1
            if not item then return end
            local cap=job.profile and job.profile~="" and 20 or 2
            local base=math.max(0,math.min(cap,(item:getMinDamage()+item:getMaxDamage())*.5))
            local applied=S.damage(p,z,base*factor*(job.extreme and 1.5 or 1),false,false,s,job.move,job.style,job.juggle,a.swing)
            if applied and ProjectYakuza.HeatRushServer then ProjectYakuza.HeatRushServer.record(p,s,job,z,a.swing)end
        end
    end
end
function S.tick()
    local t=now();if t<S.nextTick then return end;S.nextTick=t+100
    local reactions=S.reactions;S.reactions={}
    for _,job in ipairs(reactions) do
        local z=job.zombie
        if t-job.at<=1000 and alive(job.player) and P.near(job.player,z,2.5) then
            local evidence=state(job.player).evidence
            local proof=evidence and evidence[z:getOnlineID()]
            local juggle,juggling=ProjectYakuza.Juggling.hit(job.player,z,job.juggle,job.swing,proof and proof.standing==true and proof.move==job.move.nodeValue and t-proof.time<2000)
            job.packet.juggle=juggle
            if not juggling then ProjectYakuza.HitResponses.apply(job.player,z,job.response) end
            if job.response and job.response.kind=="stun"then job.packet.stun=ProjectYakuza.HitResponses.snapshot(z)end
            S.fanout(job.player,"impact",job.packet)
        end
    end
    local online={};local players=getOnlinePlayers();for i=0,players:size()-1 do online[players:get(i)]=true end
    local syncVictims=t>=(S.nextVictimSync or 0);if syncVictims then S.nextVictimSync=t+500 end
    if ProjectYakuza.HeatRushServer then ProjectYakuza.HeatRushServer.tick(t,online)end
    for id,s in pairs(S.players) do
        local p=s.player
        if s.protection and (not ProjectYakuza.Sandbox.enabled("ExtremeHeat")or t>s.protection.expires or not online[p] or not alive(p)) then
            S.restoreProtection(p,s)
            if s.packet then s.packet.protected=false;S.fanout(p,"state",s.packet) end
        end
        for key,job in pairs(s.swings) do if t>job.expires then s.swings[key]=nil end end
        for key,entry in pairs(s.evidence or {}) do if t-entry.time>2500 then s.evidence[key]=nil end end
        if not online[p] or not alive(p) or t-(s.seen or 0)>5000 then
            s.finisherProof=nil
            S.clearVictims(p)
            S.release(p)
            if s.packet and s.packet.equipped then s.packet.equipped=false;s.packet.clip="";S.fanout(p,"state",s.packet) end
            if not online[p] then S.players[id]=nil end
        elseif s.grab then
            local lease=s.grab;local z=lease.z
            if not ProjectYakuza.Sandbox.enabled("Grabs")or lease.breaking and t-lease.escapeAt>lease.slot.breakout.duration*1000+500 or t>lease.expires or z:isDead()or p:isDead()or z:isOnFloor()or z:isKnockedDown()or lease.weapon~=p:getPrimaryHandItem()or lease.style~=s.packet.style or not P.near(p,z,2) then S.release(p)
            else
                if not lease.breaking and s.packet.phase=="hold"and ProjectYakuza.GrabRules.escapeDue(lease,lease.slot,t)then
                    lease.breaking=true;lease.escapeAt=t
                    S.fanout(p,"grabEscape",{player=id,zombie=z:getOnlineID(),grabId=lease.id,useless=lease.useless,ignore=lease.ignore,deferred=lease.deferred,locked=lease.locked})
                end
                local phase=lease.breaking and "escape"or s.packet.phase
                if phase=="attempt"then phase="enter"end
                if ProjectYakuza.GrabRules.phase(phase)then lease.expires=t+1500 end
                z:setVariable("ProjectYakuzaGrabPhase",phase)
                ProjectYakuza.GrabRules.keep(z)
                local fx,fy=lease.fx,lease.fy
                if phase=="hold"then
                    local facing=p:getForwardDirection();local x,y=facing:getX(),facing:getY();local length=math.sqrt(x*x+y*y)
                    if length>.001 then fx,fy=x/length,y/length;lease.fx,lease.fy=fx,fy end
                end
                p:setTargetAndCurrentDirection(fx,fy);z:setTargetAndCurrentDirection(-fx,-fy)
                lease.grabMoving=s.packet.grabMoving==true
                local offset=ProjectYakuza.GrabRules.alignment(lease.slot,phase,lease,t)
                local x,y=p:getX()+fx*offset.forward+fy*offset.right,p:getY()+fy*offset.forward-fx*offset.right
                if phase=="enter"then x,y=ProjectYakuza.GrabRules.entryPosition(p,z,lease.slot,lease,t,fx,fy)end
                local sq=getCell():getGridSquare(math.floor(x),math.floor(y),math.floor(p:getZ()))
                if not sq or not P.path(z,x,y) then S.release(p)
                else z:setX(x);z:setY(y);z:setNextX(x);z:setNextY(y);z:setTarget(nil)
                    S.fanout(p,"grabPose",{player=id,zombie=z:getOnlineID(),x=x,y=y,fx=fx,fy=fy,phase=phase,
                        moving=not lease.breaking and s.packet.grabMoving,direction=s.packet.grabDirection,useless=lease.useless,ignore=lease.ignore,deferred=lease.deferred,locked=lease.locked,grabId=lease.id}) end
            end
        end
        if syncVictims and online[p]and alive(p)and s.packet and s.packet.equipped then S.syncVictims(p)end
    end
end
Events.OnClientCommand.Add(S.command)
Events.OnTick.Add(S.tick)
Events.OnWeaponHitCharacter.Add(function(p,z,weapon)
    if S.processing or not p or not instanceof(p,"IsoPlayer") or not z or not instanceof(z,"IsoZombie") or not token(p) then return end
    local s=state(p);s.evidence=s.evidence or {};s.evidence[z:getOnlineID()]={z=z,time=now(),standing=not z:isOnFloor()and(not z:isKnockedDown()or ProjectYakuza.Juggling.stumbling(z)),move=s.packet and s.packet.move}
end)

local function juggleResult(p,z,a)
    if not a.localOnly and p and z then S.fanout(p,"juggle",{player=p:getOnlineID(),zombie=z:getOnlineID(),event=a.seq,juggle=a})end
end
ProjectYakuza.on("juggleStarted",juggleResult)
ProjectYakuza.on("juggleHit",juggleResult)
ProjectYakuza.on("juggleEnded",juggleResult)
local function stunResult(p,z,a)
    if a.localOnly or not p or not z or not p.getOnlineID then return end
    local packet=a.active==false and a or ProjectYakuza.HitResponses.snapshot(z)
    if packet then S.fanout(p,"stun",{player=p:getOnlineID(),zombie=z:getOnlineID(),event=packet.seq,stun=packet})end
end
ProjectYakuza.on("stunStarted",stunResult)
ProjectYakuza.on("stunRefreshed",stunResult)
ProjectYakuza.on("stunEnded",stunResult)
