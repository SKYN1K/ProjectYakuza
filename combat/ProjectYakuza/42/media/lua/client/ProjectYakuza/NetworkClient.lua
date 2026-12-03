require "ProjectYakuza/Juggling"
require "ProjectYakuza/Runtime"
require "ProjectYakuza/GrabRules"
require "ProjectYakuza/NetworkProtocol"
require "ProjectYakuza/TauntReactions"
require "ProjectYakuza/SoundVariety"
local ProjectYakuza=ProjectYakuza;local P=ProjectYakuza.NetworkProtocol
local N={grabStates=setmetatable({}, {__mode="k"}),strikeSeen={},grabEpochs={},locals=setmetatable({}, {__mode="k"}),remote={},leases=setmetatable({}, {__mode="k"}),pending=setmetatable({}, {__mode="k"}),seen={},victims={},deferred={},sessions={},nextRemote=0}
ProjectYakuza.Network=N
local function now()return getTimestampMs()end
local stateFields={"style","weaponProfile","equipped","extreme","clip","move","phase","linked","ground","grabMoving","grabDirection","taunt","swing","action","attackHeatSpeed","rightAim","comboBusy"}
local function changed(previous,packet)
    if not previous then return true end
    for _,key in ipairs(stateFields)do if previous[key]~=packet[key]then return true end end
    return math.floor(previous.heat)~=math.floor(packet.heat)or math.floor(previous.fuel)~=math.floor(packet.fuel)or math.floor(previous.chargePower*10)~=math.floor(packet.chargePower*10)
end
function N.localState(p)
    local s=N.locals[p];if not s then s={seq=0,event=0,swing=0};N.locals[p]=s end;return s
end
function N.equip(p,style,playEntry,hadStyle)
    if not isClient() or not p:isLocalPlayer() then return end
    local s=N.localState(p)
    if playEntry~=nil then s.entryHadStyle=hadStyle==true end
    s.entryWanted=playEntry==true or (playEntry==nil and s.equipWanted==style and s.entryWanted) or false
    s.equipWanted=style;s.equipReady=nil;s.equipReply=nil
    s.equipRequest=(s.equipRequest or 0)+1;s.nextEquip=now()+1000
    local item=p:getPrimaryHandItem()
    s.equipSource=item
    local profile=ProjectYakuza.Weapons and ProjectYakuza.Weapons.profile(style,item)
    s.equipTarget=profile and item or nil
    if not profile and not ProjectYakuza.isStyleItemFor(item,style) then
        local items=p:getInventory():getItems()
        item=nil
        for i=0,items:size()-1 do if ProjectYakuza.isStyleItemFor(items:get(i),style) then item=items:get(i);break end end
    end
    sendClientCommand(p,P.module,"equip",{style=style,request=s.equipRequest,
        weaponProfile=profile or "",item=item and (profile or ProjectYakuza.isStyleToken(item)) and item:getID() or -1})
end
function N.finishEquipment(p,s)
    local a=s.equipReply;if not a then return false end
    local item=a.item~=-1 and p:getInventory():getItemWithID(a.item) or nil
    local armed=a.weaponProfile and a.weaponProfile~=""
    if armed and (s.equipTarget~=p:getPrimaryHandItem() or not item or item~=s.equipTarget) then
        s.equipReply=nil;s.equipWanted=nil;s.equipTarget=nil;s.entryWanted=nil;s.entryHadStyle=nil;s.nextEquip=0;return false
    end
    if a.item~=-1 and (not item or (armed and (not ProjectYakuza.Weapons or ProjectYakuza.Weapons.profile(a.style,item)~=a.weaponProfile)) or (not armed and not ProjectYakuza.isStyleItemFor(item,a.style))) then return false end
    if item then ProjectYakuza.prepareToken(item) end
    local held=p:getPrimaryHandItem()
    if not armed and a.style~="none" and held~=s.equipSource and held~=item then
        s.equipReply=nil;s.equipWanted=nil;s.entryWanted=nil;s.entryHadStyle=nil;s.nextEquip=0;return false
    end
    if not armed and (a.style~="none" or ProjectYakuza.isStyleToken(held)) then p:setSecondaryHandItem(nil);p:setPrimaryHandItem(item) end
    p:resetModelNextFrame()
    p:updateHandEquips()
    local entry,hadStyle=s.entryWanted,s.entryHadStyle;s.entryWanted=nil;s.entryHadStyle=nil
    s.equipReady=item;s.equipStyle=a.style;s.equipReply=nil;s.equipWanted=nil
    if ProjectYakuza.StyleItem then ProjectYakuza.StyleItem.remember(p) end
    if entry and item and ProjectYakuza.StyleEntry then ProjectYakuza.StyleEntry.request(p,a.style,hadStyle) end
    return true
end
function N.ensureEquipment(p,style)
    local s=N.localState(p)
    if s.equipReply then N.finishEquipment(p,s) end
    if s.equipReady==p:getPrimaryHandItem() and s.equipStyle==style then return true end
    if now()>=(s.nextEquip or 0) then N.equip(p,style) end
    return false
end
function N.equipmentReady(p)
    local style=ProjectYakuza.getPlayerStyle(p)
    return style and N.ensureEquipment(p,style.id) or false
end
function N.remoteEquipped(p)
    if p:isLocalPlayer() then return nil end
    local s=N.remote[p:getOnlineID()];return s and s.packet.equipped==true or false
end
function N.protectionHook()
    local active=false
    for _,s in pairs(N.remote) do if s.packet.protected then active=true;break end end
    if active and not N.protectionActive then Events.OnZombieUpdate.Add(N.protect);N.protectionActive=true
    elseif not active and N.protectionActive then Events.OnZombieUpdate.Remove(N.protect);N.protectionActive=false end
end
function N.pickClip(p,style,s)
    if not style then return "" end
    local context=ProjectYakuza.activeActions[p]
    if not s.active and not (context and context.timedAction and context.timedAction.started) then return "" end
    local group=s.active and (s.groundMove and p:isPerformingStompAnimation() and "stomp" or "melee") or "actions"
    local values={}
    for _,entry in ipairs(P.selectors(style.id,group) or {}) do
        local matches=true
        for _,condition in ipairs(entry.conditions) do
            local value=values[condition.name]
            if value==nil then value=tostring(p:GetVariable(condition.name) or ""):lower();values[condition.name]=value end
            if value~=condition.value then matches=false;break end
        end
        if matches then return entry.id end
    end
    return ""
end
function N.capture(p,force,onlyChanged)
    if not isClient() or not p or not p:isLocalPlayer() then return end
    local s=N.localState(p);local t=now()
    if s.equipReply then N.finishEquipment(p,s) end
    if s.equipWanted then
        if t>=(s.nextEquip or 0) then N.equip(p,s.equipWanted) end
        return
    end
    if not force and t<(s.nextCapture or 0) then return end;s.nextCapture=t+50
    local style=ProjectYakuza.getPlayerStyle(p);local combo=ProjectYakuza.stateFor(p);local equipped=ProjectYakuza.isEquipped(p) and not p:isDead()
    if s.equipWanted then return end
    local action=ProjectYakuza.activeActions[p]
    if equipped and not N.ensureEquipment(p,style.id) then return end
    if action~=s.actionRef then
        s.actionRef=action
        if action then s.action=(s.action or 0)+1 end
    end
    local move=combo.groundMove or combo.finisherMove or combo.activeLightMove or (style and style.lightAttacks[combo.step>0 and combo.step or 1])
    local facing=p:getForwardDirection()
    local packet={aimX=facing:getX(),aimY=facing:getY(),style=style and style.id or "none",weaponProfile=style and style.weaponProfile or "",equipped=equipped,heat=ProjectYakuza.getHeat(p),fuel=ProjectYakuza.Heat.display(p),extreme=ProjectYakuza.Heat.isExtreme(p),
        clip=equipped and N.pickClip(p,style,combo) or "",move=equipped and move and move.nodeValue or "",
        rightAim=equipped and p:isAiming()and isMouseButtonDown(1),comboBusy=equipped and ProjectYakuza.HeatRushRules and not ProjectYakuza.HeatRushRules.noCombo(combo,style,t)or false,
        chargePower=action and action.kind=="heavyCharge" and action.timedAction and (action.timedAction.power or 0) or move and move.chargePower or 0,
        swing=s.swing,action=s.action or 0,taunt=s.taunt or 0,linked=p:GetVariable("ProjectYakuzaLinkedDouble")=="true",ground=combo.groundMove~=nil,phase=p:GetVariable("ProjectYakuzaDefensePhase") or "",
        grabMoving=p:GetVariable("ProjectYakuzaGrabMoving")=="true",grabDirection=action and action.kind=="grab"and action.target and action.target:GetVariable("ProjectYakuzaGrabWalkDirection") or "forward"}
    if equipped and type(style.heatAttackSpeed)=="table"and (combo.active or action and action.timedAction and action.timedAction.started)then packet.attackHeatSpeed=ProjectYakuza.Heat.attackHeatMultiplier and ProjectYakuza.Heat.attackHeatMultiplier(p)or 1 end
    local stocks=ProjectYakuza.Heat.stocks(p)
    local fuelStocks=math.floor((packet.fuel+0.000001)/ProjectYakuza.HeatRules.stockSize(style))
    if (force and not onlyChanged)or changed(s.lastPacket,packet)or stocks~=s.lastStocks or fuelStocks~=s.lastFuelStocks or t>=(s.heartbeat or 0)then
        s.seq=s.seq+1;packet.seq=s.seq;sendClientCommand(p,P.module,"state",packet)
        s.lastPacket=packet;s.lastStocks=stocks;s.lastFuelStocks=fuelStocks;s.heartbeat=t+(equipped and 1000 or 3000)
    end
    if not s.hello then sendClientCommand(p,P.module,"hello",{});s.hello=true end
    return s.lastPacket
end
function N.step(p,action,finished)
    if not isClient() or not p:isLocalPlayer() or not action.started then return end
    local t=now()
    if not finished and t<(action.nextNetwork or 0) then return end
    action.nextNetwork=t+50
    local s=N.localState(p)
    if not action.networkID then s.step=(s.step or 0)+1;action.networkID=s.step end
    local fx,fy=ProjectYakuza.Quicksteps.facing(p);if not fx then return end
    N.send(p,"step",{step=action.networkID,clip=action.context.action.animation,
        x=p:getX(),y=p:getY(),z=p:getZ(),fx=fx,fy=fy,finished=finished==true})

    p:setIgnoreMovement(true)
end
function N.updateStep(p,s)
    local step=s.step
    if not step then return end
    local t=now()
    if t>step.expires or not s.packet.equipped or p:isDead() or p:getVehicle() then s.step=nil;return end
    local factor=math.max(0,math.min(1,(t-step.at)/50))
    local x=step.fromX+(step.x-step.fromX)*factor
    local y=step.fromY+(step.y-step.fromY)*factor
    if math.abs(p:getZ()-step.z)>.5 or (p:getX()-x)^2+(p:getY()-y)^2>2.5^2 then s.step=nil;return end

    ProjectYakuza.Defense.snapActor(p,x,y)
    p:setTargetAndCurrentDirection(step.fx,step.fy)
end
function N.send(p,command,args)
    if not isClient() or not p:isLocalPlayer() then return false end
    local intent=command=="grabRequest"or command=="heatRushBegin"
    local packet=N.capture(p,true,not intent)
    if intent then
        if not packet then return false end
        args.state=packet
    end
    local s=N.localState(p);s.event=s.event+1;args.event=s.event
    sendClientCommand(p,P.module,command,args);return true
end
function N.swing(p)
    if not isClient() or not p:isLocalPlayer() then return end
    local s=N.localState(p);s.swing=s.swing+1;N.capture(p,true)
end
function N.sound(p,cue,index,gain)return N.send(p,"sfx",{cue=cue,index=index,gain=gain})end
function N.hit(p,z,weapon,damage)
    if N.replaying or not isClient()or not p or not p:isLocalPlayer()or not z or type(damage)~="number"or damage<=0 then return end
    local s=N.localState(p);if s.swing<1 then return end
    if instanceof(z,"IsoZombie")then N.send(p,"impact",{zombie=z:getOnlineID(),swing=s.swing})
    elseif instanceof(z,"IsoPlayer")and ProjectYakuza.HeatRushRules and ProjectYakuza.HeatRushRules.playerAllowed(p,z)then
        N.send(p,"heatRushPlayerHit",{zombie=z:getOnlineID(),swing=s.swing})
    end
end
function N.extra(p,z)
    return N.send(p,"extra",{zombie=z:getOnlineID(),swing=N.localState(p).swing})
end
function N.requestGrab(p,z)
    if N.leases[p]==z:getOnlineID() then return true end
    local job=N.pending[p]
    if not job or now()-job.at>1500 then
        N.grabRequestSerial=(N.grabRequestSerial or 0)%1000000000+1
        job={z=z,at=now(),request=N.grabRequestSerial,unsent=true};N.pending[p]=job
    end
    if job.z==z and job.unsent and now()>=(job.nextSend or 0)then
        job.unsent=not N.send(p,"grabRequest",{zombie=z:getOnlineID(),request=job.request});job.nextSend=now()+50
    end
    return false
end
function N.releaseGrab(p)
    if not isClient() or not p:isLocalPlayer() then return end
    if N.leases[p] then N.send(p,"grabRelease",{}) end
    N.leases[p]=nil;N.grabStates[p]=nil;N.pending[p]=nil
end
function N.stopObserver(p,s)
    if s.actionOverride and p:GetVariable("PerformingAction")=="ProjectYakuza_MP" then
        p:setVariable("PerformingAction","");p:setVariable("IsPerformingAnAction",false)
    end
    s.actionOverride=nil
end
function N.clearRemote(id)
    local s=N.remote[id];if not s then return end
    local p=s.actor or getPlayerByOnlineID(id)
    if s.grab then
        local z=s.grab;local restore=s.grabRestore or {}
        z:setVariable("ProjectYakuzaGrabbed",false);z:setVariable("ProjectYakuzaGrabStyle","");z:setVariable("ProjectYakuzaGrabPhase","");z:setVariable("ProjectYakuzaGrabMoving",false)
        if z:GetVariable("ProjectYakuzaHeatRushVictim")~="true"then ProjectYakuza.GrabRules.restore(z,restore)end
        if z:getHitReaction()=="ProjectYakuzaGrabbed"then z:setHitReaction("");z:reportEvent("ActiveAnimFinishing")end
    end
    if p and not p:isLocalPlayer() then
        N.stopObserver(p,s)
        p:setVariable("ProjectYakuzaRemoteClip","");p:setVariable("ProjectYakuzaActive",false);p:setVariable("ProjectYakuzaStyle","")
        p:setVariable("ProjectYakuzaRemoteObserver",false)
        p:setVariable("ProjectYakuzaRemoteCycle","")
        p:setVariable("ProjectYakuzaMove","");p:setVariable("ProjectYakuzaWeaponProfile","")
        p:setVariable("ProjectYakuzaLinkedDouble",false);p:setVariable("ProjectYakuzaGroundEnabled",false);p:setVariable("ProjectYakuzaRemoteChargePower","0")
        if ProjectYakuza.HeatAura then ProjectYakuza.HeatAura.clear(p) end
        if ProjectYakuza.AttackEffects then ProjectYakuza.AttackEffects.clear(p)end
        if ProjectYakuza.ChargeEffects then ProjectYakuza.ChargeEffects.clear(p)end
        ProjectYakuza.Heat.states[p]=nil
    end
    N.remote[id]=nil
    N.protectionHook()
end
function N.resetPeerEvents(id)
    for key in pairs(N.seen)do if tonumber(string.match(key,"^[^:]+:(%d+):"))==id then N.seen[key]=nil end end
    for key,entry in pairs(N.deferred)do if entry.args.player==id then N.deferred[key]=nil end end
    ProjectYakuza.VictimSync.resetOwner(id)
end
function N.acceptSession(id,session)
    if session==nil then return true end
    if not P.integer(session,1,1000000000)then return false end
    local previous=N.sessions[id]
    if previous and session<previous then return false end
    if previous~=session then
        if previous then N.clearRemote(id);N.resetPeerEvents(id)end
        N.sessions[id]=session
    end
    return true
end
function N.applyState(p,packet,s)
    if p:isLocalPlayer() then return end
    p:getModData().ProjectYakuzaStyle=packet.style;p:getModData().ProjectYakuzaHeat=packet.heat
    ProjectYakuza.Heat.states[p]=ProjectYakuza.Heat.states[p] or {}
    local heat=ProjectYakuza.Heat.states[p];heat.extreme=packet.extreme;heat.fuel=packet.fuel;heat.attackHeatSpeed=packet.attackHeatSpeed
    p:setVariable("ProjectYakuzaActive",packet.equipped);p:setVariable("ProjectYakuzaStyle",packet.equipped and packet.style or "")
    p:setVariable("ProjectYakuzaLinkedDouble",packet.linked);p:setVariable("ProjectYakuzaGroundEnabled",packet.ground)
    p:setVariable("ProjectYakuzaMove",packet.move)
    p:setVariable("ProjectYakuzaWeaponProfile",packet.equipped and (packet.weaponProfile or "") or "")
    p:setVariable("ProjectYakuzaRemoteChargePower",tostring(packet.chargePower or 0))
    p:setVariable("ProjectYakuzaRemoteObserver",packet.equipped)
    ProjectYakuza.Heat.playback(p,packet.extreme,packet.attackHeatSpeed or 1)
    local clip=P.clip(packet.style,packet.clip)
    local serialChanged=clip and (clip.group=="actions" and s.action~=(packet.action or 0) or clip.group~="actions" and s.swing~=packet.swing)
    if s.style~=packet.style or s.clip~=packet.clip or serialChanged then
        N.stopObserver(p,s)
        p:setVariable("ProjectYakuzaRemoteClip",packet.clip)
        s.cycle=((s.cycle or 0)+1)%2
        p:setVariable("ProjectYakuzaRemoteCycle",tostring(s.cycle))
        if clip and clip.group=="actions" then

            p:setVariable("PerformingAction","ProjectYakuza_MP");p:setVariable("IsPerformingAnAction",true)
            s.actionOverride=true
        end
        if packet.equipped and packet.clip=="ProjectYakuza_DD_StyleEntry"and ProjectYakuza.HeatAura and ProjectYakuza.HeatAura.entry then ProjectYakuza.HeatAura.entry(p)end
        if ProjectYakuza.AttackEffects then ProjectYakuza.AttackEffects.remote(p,ProjectYakuza.getPlayerStyle(p),packet) end
    end
    s.style=packet.style;s.clip=packet.clip;s.swing=packet.swing;s.action=packet.action or 0
    if ProjectYakuza.HeatAura then
        if s.taunt~=nil and (packet.taunt or 0)>s.taunt then ProjectYakuza.HeatAura.flash(p) end
        ProjectYakuza.HeatAura.update(p)
    end
    s.taunt=packet.taunt or 0
    s.applied=packet.seq;s.actor=p
end
function N.defer(command,a)
    if command~="impact" and command~="damage" and command~="juggle"and command~="stun"and command~="taunt"and command~="throwCollision"then return end
    if not P.integer(a.event,0,1000000000)then return end
    if command=="taunt"then if type(a.zombies)~="table"or #a.zombies<1 or #a.zombies>8 then return end
    elseif not P.integer(a.zombie,-32768,32767)then return end
    local key=command..":"..a.player..":"..a.event
    if N.seen[key] or N.deferred[key] then return end
    local count=0;for _ in pairs(N.deferred) do count=count+1 end
    if count<128 then local time=now();N.deferred[key]={command=command,args=a,receivedAt=time,expires=time+((command=="juggle"or command=="stun")and 2000 or 750)} end
end
function N.command(module,command,a,deferredAge)
    if module~=P.module or type(a)~="table" then return end
    if command=="equipReady" then
        if not P.integer(a.player,0,32767) or not P.integer(a.item,-2147483648,2147483647) then return end
        local p=getPlayerByOnlineID(a.player)
        if not p or not p:isLocalPlayer() then return end
        local s=N.localState(p)
        if a.request~=s.equipRequest or a.style~=s.equipWanted then return end
        if not N.acceptSession(a.player,a.session)then return end
        s.equipReply=a;N.finishEquipment(p,s);return
    end
    if command=="grabDenied" then
        if not P.integer(a.player,0,32767)or not P.integer(a.request,1,1000000000)then return end
        local player=getPlayerByOnlineID(a.player);local pending=player and N.pending[player]
        if pending and pending.request==a.request then N.pending[player]=nil end;return
    end
    if not P.integer(a.player,0,32767) then return end
    local p=getPlayerByOnlineID(a.player)
    if command~="state"and not N.acceptSession(a.player,a.session)then return end
    if command=="sfx"then
        if not p or p:isLocalPlayer()or not P.integer(a.event,0,1000000000)or not P.number(a.gain,0,1)then return end
        local style=ProjectYakuza.getStyle(a.style);if not style then return end
        if ProjectYakuza.Weapons then style=ProjectYakuza.Weapons.view(style,a.weaponProfile)end
        if not ProjectYakuza.SoundVariety.allowed(style,a.cue,a.index)then return end
        local key="sfx:"..a.player..":"..a.event;if N.seen[key]then return end;N.seen[key]=now()
        ProjectYakuza.SoundVariety.play(p,style,a.cue,a.index,a.gain);return
    end
    if command=="step" then
        if not p or p:isLocalPlayer() then return end
        local s=N.remote[a.player];if not s or not s.packet.equipped then return end
        if not P.integer(a.step,1,1000000000) or not P.integer(a.event,0,1000000000)
            or not P.number(a.x,p:getX()-2.5,p:getX()+2.5) or not P.number(a.y,p:getY()-2.5,p:getY()+2.5)
            or not P.number(a.z,p:getZ()-.1,p:getZ()+.1) or not P.number(a.fx,-1,1) or not P.number(a.fy,-1,1) then return end
        local old=s.step
        if (s.stepEvent or -1)>=a.event or (s.stepID or 0)>a.step then return end
        s.stepEvent=a.event;s.stepID=a.step
        local x,y=p:getX(),p:getY()
        if old then N.updateStep(p,s);x,y=p:getX(),p:getY() end
        s.step={id=a.step,at=now(),expires=now()+(a.finished and 100 or 350),
            fromX=x,fromY=y,x=a.x,y=a.y,z=a.z,fx=a.fx,fy=a.fy}
        return
    end
    if command=="state" then
        if a.chargePower~=nil and not P.number(a.chargePower,0,1) then return end
        if not P.integer(a.seq,0,1000000000) or not P.number(a.heat,0,100) or not P.number(a.fuel,0,100) then return end
        if a.taunt~=nil and not P.integer(a.taunt,0,1000000000) then return end
        if not N.acceptSession(a.player,a.session)then return end
        local s=N.remote[a.player]
        if s and p and s.actor and s.actor~=p then N.clearRemote(a.player);N.resetPeerEvents(a.player);s=nil end
        if s and a.seq<s.packet.seq then return end
        if type(a.style)~="string"or (a.style~="none"and not ProjectYakuza.getStyle(a.style))then N.clearRemote(a.player);return end
        local speedStyle=ProjectYakuza.getStyle(a.style)
        if speedStyle and ProjectYakuza.Weapons then speedStyle=ProjectYakuza.Weapons.view(speedStyle,a.weaponProfile)end
        if not ProjectYakuza.HeatSpeed.allowed(speedStyle,a.attackHeatSpeed,a.extreme==true)then return end
        if p and p:isLocalPlayer() then return end
        if not s then s={};N.remote[a.player]=s end
        local protectionChanged=not s.packet or s.packet.protected~=a.protected
        s.packet=a;s.last=now()
        if protectionChanged then N.protectionHook()end
        if p then N.applyState(p,a,s) end
        return
    end
    if not p then N.defer(command,a);return end
    if command=="taunt"then
        local cfg=ProjectYakuza.TauntReactions.config(ProjectYakuza.getStyle(a.style))
        if not cfg or not P.integer(a.event,0,1000000000)or type(a.zombies)~="table"or #a.zombies<1 or #a.zombies>cfg.maxTargets then return end
        local key="taunt:"..a.player..":"..a.event;if N.seen[key]then return end
        local ids={};local count=0
        for _,id in ipairs(a.zombies)do if not P.integer(id,-32768,32767)or id==-1 or ids[id]then return end;ids[id]=true;count=count+1 end
        local matched=0
        for _,z in ipairs(ProjectYakuza.TauntReactions.targets(p,cfg,ids))do
            matched=matched+1;local targetKey="tauntTarget:"..a.player..":"..a.event..":"..z:getOnlineID()
            if not N.seen[targetKey]then N.seen[targetKey]=now();ProjectYakuza.TauntReactions.apply(p,z,cfg)end
        end
        if matched<count then N.defer(command,a)else N.seen[key]=now();N.deferred[key]=nil end
        return
    end
    local z=P.zombie(p,a.zombie)
    local recent=N.victims[a.zombie]
    if not z and recent and now()-recent.time<1500 and P.near(p,recent.z,3) then z=recent.z end
    if not z then N.defer(command,a);return end
    if command=="impact" or command=="damage" or command=="juggle"or command=="stun"or command=="throwCollision" then N.deferred[command..":"..a.player..":"..tostring(a.event)]=nil end
    if command=="grabStart"or command=="grabPose"or command=="grabEscape"or command=="grabEnd"then
        if not P.integer(a.grabId,1,1000000000)then return end
        local epoch=N.grabEpochs[a.player]
        if not epoch or epoch.session~=a.session then epoch={session=a.session,highest=0,ended=0};N.grabEpochs[a.player]=epoch end
        if a.grabId<epoch.highest or command~="grabEnd"and a.grabId<=epoch.ended then return end
        epoch.highest=math.max(epoch.highest,a.grabId)
        if command=="grabEnd"then epoch.ended=math.max(epoch.ended,a.grabId)end
    end
    if command=="grabEscape"and z:GetVariable("ProjectYakuzaHeatRushVictim")=="true"then return end
    if command=="grabEscape"then
        if p:isLocalPlayer()then
            local c=ProjectYakuza.activeActions[p];local action=c and c.kind=="grab"and c.timedAction
            if action and action.grabId==a.grabId and c.target==z then action:escape()end
        else
            local state=N.remote[a.player]
            if state and state.grab==z and state.grabRestore and state.grabRestore.grabId==a.grabId and z:GetVariable("ProjectYakuzaGrabPhase")=="escape"then return end
            if state then state.grab=z;if not state.grabRestore or state.grabRestore.grabId~=a.grabId then state.grabRestore=a end end
            ProjectYakuza.GrabRules.captureLock(z);z:setVariable("ProjectYakuzaGrabbed",true);z:setVariable("ProjectYakuzaGrabStyle",N.remote[a.player]and N.remote[a.player].packet and N.remote[a.player].packet.style or "");z:setVariable("ProjectYakuzaGrabPhase","escape");z:setHitReaction("ProjectYakuzaGrabbed");z:reportEvent("wasHit");ProjectYakuza.GrabRules.keep(z)
        end
        return
    end
    if command=="throwCollision"then
        if not P.integer(a.event,0,1000000000)or not P.integer(a.grabId,1,1000000000)or not P.number(a.force,0,1.5)then return end
        local key="throwCollision:"..a.player..":"..a.event;if N.seen[key]then return end;N.seen[key]=now()
        ProjectYakuza.GrabRules.collide(p,z,{force=a.force});return
    end
    if command=="grabStrikeContact"then
        if not P.integer(a.serial,1,1000000)or not P.number(a.amount,0,10)then return end
        local key=tostring(a.player)..":"..tostring(a.session)..":"..tostring(a.grabId)..":"..tostring(a.serial)..":"..tostring(a.zombie)
        if N.strikeSeen[key]then return end;N.strikeSeen[key]=now()
        if p:isLocalPlayer()then ProjectYakuza.Heat.onHit(p,z,a.amount,{active=true})elseif ProjectYakuza.GrabCombat then ProjectYakuza.GrabCombat.present(p,z)end
        return
    end
    if (command=="grabStart"or command=="grabPose")and z:GetVariable("ProjectYakuzaHeatRushVictim")=="true"then return end
    if command=="grabStart" then
        if p:isLocalPlayer()and N.grabStates[p]and N.grabStates[p].grabId==a.grabId and N.leases[p]==a.zombie then return end
        if p:isLocalPlayer() then
            N.leases[p]=a.zombie;N.grabStates[p]=a;N.pending[p]=nil
            local c=ProjectYakuza.activeActions[p];local action=c and c.kind=="grab"and c.timedAction
            local style=ProjectYakuza.getPlayerStyle(p);local slot=style and style.actions.grab
            local ok
            if action and c.attempt and action.acceptGrab then ok=action:acceptGrab(z)
            elseif not(slot and slot.attemptContactMs)then ok=ProjectYakuza.requestAction(p,"grab",nil,z)end
            if not ok then N.releaseGrab(p) end
        else
            local s=N.remote[a.player];if s and s.grab==z and s.grabRestore and s.grabRestore.grabId==a.grabId then return end
            if s then s.grab=z;s.grabRestore=a end
            ProjectYakuza.GrabRules.captureLock(z)
            z:setVariable("ProjectYakuzaGrabbed",true);z:setVariable("ProjectYakuzaGrabStyle",N.remote[a.player]and N.remote[a.player].packet and N.remote[a.player].packet.style or "");z:setVariable("ProjectYakuzaGrabPhase","enter");z:setHitReaction("ProjectYakuzaGrabbed")
            z:reportEvent("wasHit");ProjectYakuza.GrabRules.keep(z)
        end
    elseif command=="grabEnd" then
        if p:isLocalPlayer()then
            local pending=ProjectYakuza.GrabCombat and ProjectYakuza.GrabCombat.pending[p];local c=ProjectYakuza.activeActions[p]
            if pending and pending.z==z and P.integer(a.heatRequest,1,1000000000)and pending.request==a.heatRequest and c and c.kind=="grab"and c.target==z and c.timedAction==pending.grab and pending.grab.grabId==a.grabId then pending.serverReleased=true;return end
        end
        N.leases[p]=nil;N.grabStates[p]=nil
        if p:isLocalPlayer() then local c=ProjectYakuza.activeActions[p];if c and c.kind=="grab" then ProjectYakuza.cancelAction(p,"server_released") end end
        if not p:isLocalPlayer() then
            z:setVariable("ProjectYakuzaGrabbed",false);z:setVariable("ProjectYakuzaGrabStyle","");z:setVariable("ProjectYakuzaGrabPhase","");z:setVariable("ProjectYakuzaGrabMoving",false)
            if z:GetVariable("ProjectYakuzaHeatRushVictim")~="true"then ProjectYakuza.GrabRules.restore(z,a)end
            if a.landed==true then ProjectYakuza.GrabRules.land(z)
            elseif z:getHitReaction()=="ProjectYakuzaGrabbed" then z:setHitReaction("");z:reportEvent("ActiveAnimFinishing") end
            local s=N.remote[a.player];if s then s.grab=nil end
        end
    elseif command=="grabPose" then
        if p:isLocalPlayer()and a.phase=="escape"then
            local c=ProjectYakuza.activeActions[p];local action=c and c.kind=="grab"and c.timedAction
            if action and action.grabId==a.grabId and c.target==z then action:escape()end
        end
        if not P.number(a.x,p:getX()-2,p:getX()+2) or not P.number(a.y,p:getY()-2,p:getY()+2) then return end
        if not p:isLocalPlayer() then
            local s=N.remote[a.player];local previous=s and s.grabRestore
            if s then s.grab=z;s.grabRestore=a end
            ProjectYakuza.Defense.snapActor(z,a.x,a.y);p:setTargetAndCurrentDirection(a.fx,a.fy);z:setTargetAndCurrentDirection(-a.fx,-a.fy)
            ProjectYakuza.GrabRules.keep(z)
            z:setVariable("ProjectYakuzaGrabbed",true);z:setVariable("ProjectYakuzaGrabStyle",N.remote[a.player]and N.remote[a.player].packet and N.remote[a.player].packet.style or "")
            if not previous or previous.grabId~=a.grabId or previous.phase~=a.phase then z:setVariable("ProjectYakuzaGrabPhase",a.phase)end
            z:setVariable("ProjectYakuzaGrabMoving",a.moving==true);z:setVariable("ProjectYakuzaGrabWalkDirection",a.direction or "forward")
        end
    elseif command=="guard" then z:setAttackOutcome("fail");z:setTarget(nil)
        if not p:isLocalPlayer() and ProjectYakuza.HitEffects then ProjectYakuza.HitEffects.guard(p,z) end
    elseif command=="juggle" then
        local key="juggle:"..a.player..":"..tostring(a.event)
        if N.seen[key] then return end;N.seen[key]=now()
        ProjectYakuza.Juggling.receive(p,z,a.juggle,deferredAge)
    elseif command=="stun"then
        local key="stun:"..a.player..":"..tostring(a.event)
        if N.seen[key]then return end;N.seen[key]=now()
        ProjectYakuza.HitResponses.receive(p,z,a.stun,deferredAge)
    elseif command=="impact" then
        local key="impact:"..a.player..":"..tostring(a.event)
        if N.seen[key] then return end;N.seen[key]=now()
        ProjectYakuza.Juggling.receive(p,z,a.juggle,deferredAge)
        if a.stun then ProjectYakuza.HitResponses.receive(p,z,a.stun,deferredAge)end
        local clip=P.reaction(a.style,a.reaction) and a.reaction or nil
        local response=a.responseKind=="stun"and a.stun~=nil or ProjectYakuza.Reactions and ProjectYakuza.Reactions.confirmed(p,z,a.responseKind,a.responseForce,clip,a)
        if not response and ProjectYakuza.Reactions and clip then ProjectYakuza.Reactions.remote(z,clip)end
        if p:isLocalPlayer() then return end
        if ProjectYakuza.HitEffects then ProjectYakuza.HitEffects.spawn(p,z,a.strong,a.charged,false,a.impactFeedback) end
    elseif command=="damage" then
        local key="damage:"..a.player..":"..tostring(a.event)
        if N.seen[key] then return end;N.seen[key]=now()
        if not P.number(a.health,0,1000) then return end

        z:setHealth(math.min(z:getHealth(),a.health));z:setAttackedBy(p)
        if P.number(a.dx,-1,1) and P.number(a.dy,-1,1) then z:getHitDir():set(a.dx,a.dy) end
        if not a.quiet and a.responseKind~="stun"and P.number(a.force,0,12)then z:setHitForce(a.force)end
        if not a.quiet and a.responseKind~="stun"and type(a.hitReaction)=="string" and #a.hitReaction<80 then z:setHitReaction(a.hitReaction);z:reportEvent("wasHit") end
        if a.kill then z:getHitDir():set(a.dx,a.dy);z:setHitForce(12);z:setUsePhysicHitReaction(true);z:setHitReaction("ShotBelly") end
        if a.knock then z:setKnockedDown(true);z:setFallOnFront(false) end
        if a.landed==true then ProjectYakuza.GrabRules.land(z)end
        ProjectYakuza.Juggling.receive(p,z,a.juggle,deferredAge)
        if a.stun then ProjectYakuza.HitResponses.receive(p,z,a.stun,deferredAge)end
        if not a.kill and not a.knock and ProjectYakuza.Reactions and not(a.responseKind=="stun"and a.stun~=nil)then
            local clip=P.reaction(a.style,a.reaction) and a.reaction or nil
            if not ProjectYakuza.Reactions.confirmed(p,z,a.responseKind,a.responseForce,clip,a) and clip then ProjectYakuza.Reactions.remote(z,clip) end
        end
        if p:isLocalPlayer() then
            N.replaying=true
            if a.kill then ProjectYakuza.emit("tigerDrop",p,z)
            elseif a.knock then ProjectYakuza.emit("throwHit",p,z)
            elseif P.number(a.amount,0,10) then
                local combo=ProjectYakuza.stateFor(p);ProjectYakuza.Heat.onHit(p,z,a.amount,combo)
                if ProjectYakuza.MultiHit then ProjectYakuza.MultiHit.confirm(p,z,a.sourceSwing,a.amount)end
                if a.sourceSwing==nil or a.sourceSwing==N.localState(p).swing then ProjectYakuza.emit("combatHit",p,z,p:getPrimaryHandItem(),a.amount,combo.step)end
            end
            N.replaying=false
        elseif not a.quiet and ProjectYakuza.HitEffects then ProjectYakuza.HitEffects.spawn(p,z,a.kill or a.knock or a.strong,a.charged,false,a.impactFeedback) end
    end
end
function N.update(p)
    if not isClient() then return end
    if p:isLocalPlayer() then N.capture(p);return end
    local s=N.remote[p:getOnlineID()]
    if s then N.updateStep(p,s) end
    if s and now()-s.last<4000 and (s.applied~=s.packet.seq or s.actor~=p) then N.applyState(p,s.packet,s) end
end
function N.tick()
    if not isClient() then return end
    local t=now()
    if t>=(N.nextDeferred or 0)then
        N.nextDeferred=t+50
        local hasDeferred=false;for _ in pairs(N.deferred)do hasDeferred=true;break end
        if hasDeferred then
            local keys={};for key in pairs(N.deferred)do keys[#keys+1]=key end
            for _,key in ipairs(keys)do
                local entry=N.deferred[key]
                if entry then
                    if t>entry.expires then N.deferred[key]=nil
                    else N.command(P.module,entry.command,entry.args,t-(entry.receivedAt or t))end
                end
            end
        end
    end
    if t<N.nextRemote then return end;N.nextRemote=t+500
    for id,s in pairs(N.remote)do if t-s.last>4000 then N.clearRemote(id)end end
    for key,at in pairs(N.strikeSeen)do if t-at>10000 then N.strikeSeen[key]=nil end end
    for key,time in pairs(N.seen)do if t-time>5000 then N.seen[key]=nil end end
    for key,entry in pairs(N.victims)do if t-entry.time>1500 then N.victims[key]=nil end end
end
function N.protect(z)
    if not isClient() or z:isRemoteZombie() then return end
    local p=z:getTarget();local s=p and not p:isLocalPlayer() and N.remote[p:getOnlineID()]
    local clip=s and P.clip(s.packet.style,s.packet.clip)
    if clip and s.packet.protected and P.kind(s.packet.style,clip.id)=="heatActivation" and now()-s.last<3000 and P.near(p,z,3) then
        z:setAttackOutcome("fail");z:setTarget(nil)
    end
end
function N.clear()
    for id in pairs(N.remote) do N.clearRemote(id) end
    for p in pairs(N.leases) do N.releaseGrab(p) end
    ProjectYakuza.Juggling.clearAll();ProjectYakuza.HitResponses.clearStuns();ProjectYakuza.VictimSync.clear()
    N.locals=setmetatable({}, {__mode="k"});N.seen={};N.victims={};N.deferred={};N.sessions={};N.grabEpochs={};N.strikeSeen={};N.grabStates=setmetatable({}, {__mode="k"});N.pending=setmetatable({}, {__mode="k"})
end
ProjectYakuza.on("lightAttackStarted",N.swing)
ProjectYakuza.on("finisherStarted",N.swing)
ProjectYakuza.on("runningAttackStarted",N.swing)
ProjectYakuza.on("quickstepAttackStarted",N.swing)
ProjectYakuza.on("chargedHeavyStarted",N.swing)
ProjectYakuza.on("groundAttackStarted",N.swing)
ProjectYakuza.on("tauntStopped",function(p,completed)
    if completed and isClient() and p:isLocalPlayer() then
        local s=N.localState(p);s.taunt=(s.taunt or 0)+1;N.capture(p,true)
    end
end)
ProjectYakuza.on("combatHit",N.hit)
ProjectYakuza.on("guardHit",function(p,z)if isClient() then N.send(p,"guard",{zombie=z:getOnlineID()}) end end)
Events.OnServerCommand.Add(N.command)
Events.OnPlayerUpdate.Add(N.update)
Events.OnTick.Add(N.tick)
Events.OnMainMenuEnter.Add(N.clear)
Events.OnWeaponHitCharacter.Add(function(p,z)
    if isClient() and z and instanceof(z,"IsoZombie") then N.victims[z:getOnlineID()]={z=z,time=now()} end
end)
