require "ProjectYakuza/NetworkServer"
require "ProjectYakuza/HeatRushRules"
require "ProjectYakuza/HeatActions"
local PY=ProjectYakuza;local R=PY.HeatRushRules;local P=PY.NetworkProtocol;local S=PY.NetworkServer
local H={leases={},held=setmetatable({}, {__mode="k"}),serial=0};PY.HeatRushServer=H
local function now()return getTimestampMs()end
function H.reply(p,command,a)a.player=p:getOnlineID();sendServerCommand(p,P.module,command,a)end
function H.finish(p,completed)
    local job=H.leases[p];if not job then return end
    H.leases[p]=nil;if H.held[job.z]==job then H.held[job.z]=nil end;local z=job.z
    if completed and(not job.failed or R.pairedFailure(job.move))and job.hits[#job.contacts]then R.ground(z,R.endFacing(job))end
    if job.started then PY.HeatActions.finish(p,job);if not job.victimRestored then R.restore(z,job.old);job.victimRestored=true end end
    PY.HeatActions.settle(job,p,z,job.weapon,completed and(not job.failed or R.pairedFailure(job.move))and(R.targetKind(z)~="player"or R.playerAllowed(p,z)))
    PY.HeatActions.releaseWeapon(job,p,job.weapon)
    if completed and(not job.failed or R.pairedFailure(job.move))and job.hits[#job.contacts]and not z:isDead()then R.ground(z,R.endFacing(job))end
    S.fanout(p,"heatRushEnd",{player=p:getOnlineID(),action=job.action,zombie=z:getOnlineID(),targetKind=R.targetKind(z),health=z:getHealth(),useless=job.old.useless,ignore=job.old.ignore,deferred=job.old.deferred,locked=job.old.locked,completed=completed==true,weaponBroken=job.weaponBroken==true,weaponBrokenItem=job.weaponBroken and job.weapon.getID and job.weapon:getID()or nil,breakX=job.weaponBroken and job.z:getX()or nil,breakY=job.weaponBroken and job.z:getY()or nil,breakZ=job.weaponBroken and job.z:getZ()or nil})
end
function H.abort(job,index)
    if job.failed or not job.move.qteFailure then return end
    job.failed=true;job.failedIndex=index;job.failedAt=now();job.expires=job.failedAt+job.move.qteFailure.duration*1000+1000
    if R.pairedFailure(job.move)then
        local age=R.sourceTime(job.move,(now()-job.started)/1000);job.failurePose=R.failurePose(job,age);job.z:setVariable("ProjectYakuzaPairedVictimClip",job.move.qteFailure.targetAnimation);R.hold(job.z)
    else
        if H.held[job.z]==job then H.held[job.z]=nil end
        if not job.victimRestored then R.restore(job.z,job.old);job.victimRestored=true end
    end
    S.fanout(job.p,"heatRushFailed",{player=job.p:getOnlineID(),action=job.action,index=index})
end
function H.results(job,age,requested)
    local definition=job.definition;if not definition or not definition.failureLimit then return end
    job.resultIndex=job.resultIndex or 1
    while definition.prompts[job.resultIndex]do
        local index=job.resultIndex;local prompt=definition.prompts[index]
        if age*1000<prompt.atMs+(requested and index<=requested and -100 or job.presses[index]and 0 or 180)then return end
        job.resultIndex=index+1
        if job.presses[index]then job.consecutiveFailures=0
        else job.failures=(job.failures or 0)+1;job.consecutiveFailures=(job.consecutiveFailures or 0)+1 end
        local count=definition.failureMode=="total"and (job.failures or 0)or(job.consecutiveFailures or 0)
        if count>=definition.failureLimit then H.abort(job,index);return end
    end
end
function H.input(s,packet,style,move)
    if not packet.equipped or not packet.extreme or packet.weaponProfile~=""or not style or not style.heatRush then s.rushCount=0;s.rushInputSwing=nil;return end
    if packet.swing==0 or packet.swing==s.rushInputSwing then return end
    local count=now()-(s.rushAt or 0)<=1200 and (s.rushCount or 0)or 0
    local expected=style.extremeLightAttacks and style.extremeLightAttacks[count+1]
    if move and move.extremeHeat and expected and expected.nodeValue==move.nodeValue then count=count+1
    else count=move and style.extremeLightAttacks[1].nodeValue==move.nodeValue and 1 or 0 end
    s.rushCount=count;s.rushAt=now();s.rushInputSwing=packet.swing;s.rushVictim=nil;s.rushTargetKind=nil
end
function H.record(p,s,job,z,swing)
    local style=PY.getStyle(job.style)
    if not style or not style.heatRush or not job.extreme or job.profile and job.profile~=""or not job.move.extremeHeat
        or s.rushCount~=style.heatRush.hits or s.rushInputSwing~=swing then return end
    s.rushVictim=R.validTarget(p,z)and z:getOnlineID()or nil;s.rushTargetKind=R.targetKind(z);s.rushAt=now()
end
function H.command(p,command,a,s)
    local job=H.leases[p];local t=now()
    if command=="heatRushPlayerHit"then
        local z=P.integer(a.zombie,0,32767)and getPlayerByOnlineID(a.zombie)
        local move=P.move(s.packet.style,s.packet.move)
        if z and P.integer(a.swing,1,1000000000)and move and P.near(p,z,2)and P.path(p,z:getX(),z:getY())and R.playerAllowed(p,z)then
            H.record(p,s,{style=s.packet.style,move=move,extreme=s.packet.extreme,profile=s.packet.weaponProfile},z,a.swing)
        end
        return
    end
    if command=="heatRushBegin"then
        local style=PY.getStyle(s.packet.style)
        if a.weaponHeat==true and style then style=PY.Weapons.view(style,s.packet.weaponProfile)end
        local cfg=style and style.heatRush;local grabHeat=a.grabHeat==true;local groundHeat=a.groundHeat==true;local move=style and (grabHeat and style.actions.grabHeat or groundHeat and style.actions.groundHeat or style.actions.heatAction)
        if not PY.Sandbox.actionAllowed(style,grabHeat and"grabHeat"or groundHeat and"groundHeat"or"heatAction")then H.reply(p,"heatRushDenied",{request=a.request});return end
        local weaponHeat=a.weaponHeat==true;local z=style and R.target(p,a.zombie,a.targetKind)
        local ready
        local wallPose
        if grabHeat then
            move=PY.GrabRules.heatDefinition(style and style.actions.grabHeat,a.grabVariant)
            local lease=s.grab
            local cost=move and (move.heatStocks or 0)*PY.HeatRules.stockSize(style)or 0
            local available=move and move.useExtremeFuel and s.packet.extreme and s.packet.fuel or s.packet.heat
            ready=lease and not lease.breaking and lease.z==z and lease.weapon==p:getPrimaryHandItem()and move and move.enabled==true and move.grabHeat==true and s.packet.weaponProfile==""and s.packet.rightAim==true and PY.HeatRules.canAfford(available,cost)
            if ready then
                local selected,pose,variant=PY.GrabRules.heatSelection(p,z,style.actions.grabHeat)
                if selected==move and variant==(a.grabVariant or "default")then wallPose=pose end
            end
            ready=ready and wallPose
        elseif groundHeat then
            local cost=move and (move.heatStocks or 0)*PY.HeatRules.stockSize(style)or 0
            local available=move and move.useExtremeFuel and s.packet.extreme and s.packet.fuel or s.packet.heat
            ready=move and move.enabled and move.groundHeat and s.packet.weaponProfile==""and s.packet.rightAim==true and s.packet.comboBusy==false and PY.HeatRules.canAfford(available,cost) and R.validFor(p,z,move)
        elseif weaponHeat then
            local cost=move and (move.heatStocks or 0)*PY.HeatRules.stockSize(style)or 0
            local available=move and move.useExtremeFuel and s.packet.extreme and s.packet.fuel or s.packet.heat
            ready=s.packet.rightAim==true and s.packet.comboBusy==false and R.weaponAllowed(p,style,move)and PY.HeatRules.canAfford(available,cost)
        else ready=cfg and s.packet.extreme and s.packet.weaponProfile==""and (s.rushCount or 0)>=cfg.hits and s.rushVictim==a.zombie and (a.targetKind or"zombie")== (s.rushTargetKind or"zombie")and t-(s.rushAt or 0)<=1200 end
        if not P.integer(a.request,1,1000000000)or job or not s.packet.equipped or not ready or H.held[p]or H.held[z]or H.leases[z]or not grabHeat and not R.validFor(p,z,move)then H.reply(p,"heatRushDenied",{request=a.request});return end
        local pose=wallPose or R.placement(p,z,move)
        if not pose then H.reply(p,"heatRushDenied",{request=a.request});return end
        if not P.path(p,z:getX(),z:getY())or not R.space(p,pose)then H.reply(p,"heatRushDenied",{request=a.request});return end
        if grabHeat then S.release(p,a.request)end
        H.serial=H.serial+1;pose.action=H.serial;pose.p=p;pose.z=z;pose.weapon=p:getPrimaryHandItem();pose.style=style.id;pose.expires=t+7000;pose.presses={};pose.hits={};pose.move=move;pose.definition=R.qte(move);if move.qteStages then pose.hits.qte=pose.presses end;pose.contacts=R.contacts(move);pose.old=R.capture(z)
        R.captureEntry(pose,p,z,0)
        H.leases[p]=pose;H.held[z]=pose;s.rushCount=0
        H.reply(p,"heatRushGranted",{request=a.request,action=pose.action,zombie=z:getOnlineID(),targetKind=R.targetKind(z),x=pose.x,y=pose.y,fx=pose.fx,fy=pose.fy,grabHeat=grabHeat,grabVariant=grabHeat and(a.grabVariant or "default")or nil});return
    end
    if not job or job.action~=a.action then return end
    if not PY.Sandbox.actionAllowed(PY.getStyle(job.style),job.move.grabHeat and"grabHeat"or job.move.groundHeat and"groundHeat"or"heatAction",job.move)or job.weapon~=p:getPrimaryHandItem()or job.style~=s.packet.style or t>job.expires then H.finish(p,false);return end
    if command=="heatRushReady"then
        if job.started then return end
        if job.move.groundFacing=="up"and job.z:isFallOnFront()then H.finish(p,false);return end
        if job.move.grabHeat and job.move.requiresWall~=false and not PY.GrabRules.wallPresent(p,job)or (not job.move.grabHeat or job.move.requiresWall==false)and not R.clearance(p,job)or not R.space(p,job)then H.finish(p,false);return end
        job.started=t;job.expires=t+R.wallDuration(job.move)*1000+1000
        job.old=R.lock(job.z,job.move.targetAnimation,job.move);PY.HeatActions.begin(p,job,R.protection(job.move))
        S.fanout(p,"heatRushPose",{player=p:getOnlineID(),action=job.action,zombie=job.z:getOnlineID(),targetKind=R.targetKind(job.z),x=job.x,y=job.y,fx=job.fx,fy=job.fy,motionId=job.move.motionId,node=job.move.nodeValue,age=0});return
    end
    if command=="heatRushEnd"then
        local ended=job.failed and R.pairedFailure(job.move)and t-job.failedAt>=job.move.qteFailure.duration*1000-150 or not job.failed and job.started and t-job.started>=R.wallDuration(job.move)*1000-150
        H.finish(p,a.completed==true and ended);return
    end
    if job.failed then
        if R.pairedFailure(job.move)and command=="heatRushHit"and a.index==#job.contacts and not job.hits[a.index]then
            local age=t-job.failedAt;local contact=job.move.qteFailure.contactMs
            if age>=contact-100 and age<=contact+R.contactGraceMs and not job.z:isDead()and(R.targetKind(job.z)~="player"or R.playerAllowed(p,job.z))and P.near(p,job.z,2)and P.path(p,job.z:getX(),job.z:getY())then
                job.hits[a.index]=true;local amount=R.amount(job.move,a.index,job.weapon,job.hits);if amount then PY.HeatActions.strike(job,p,job.z,job.weapon,amount,a.index)end
                S.fanout(p,"heatRushContact",{player=p:getOnlineID(),action=job.action,index=a.index,zombie=job.z:getOnlineID(),targetKind=R.targetKind(job.z),health=job.z:getHealth(),node=job.move.nodeValue,presentation=true,strong=true})
            end
        end
        return
    end
    if not job.started then return end
    local realAge=(t-job.started)/1000;local age=R.sourceTime(job.move,realAge)
    if command=="heatRushFail"then
        if job.definition and P.integer(a.index,1,#job.definition.prompts)and not job.presses[a.index]then H.results(job,realAge,a.index)end
        return
    end
    H.results(job,realAge)
    if job.failed then return end
    if command=="heatRushPress"then
        if job.definition and P.integer(a.index,1,#job.definition.prompts)and not job.presses[a.index]and PY.QTE.window(job.definition,a.index,realAge*1000,100,120)then
            local prompt=job.definition.prompts[a.index]
            if prompt.presses then
                job.tapCounts=job.tapCounts or {};job.tapTimes=job.tapTimes or {}
                local count=job.tapCounts[a.index]or 0;local previous=job.tapTimes[a.index]
                if P.integer(a.tap,1,prompt.presses)and a.tap==count+1 and P.number(a.tapAt,0,120000)and math.abs(a.tapAt-realAge*1000)<=300 and PY.QTE.window(job.definition,a.index,a.tapAt)and(not previous or a.tapAt-previous>=(prompt.minPressIntervalMs or 120))then
                    job.tapCounts[a.index]=a.tap;job.tapTimes[a.index]=a.tapAt
                    if a.tap==prompt.presses then job.presses[a.index]=true end
                end
            else job.presses[a.index]=true end
        end;return
    end
    if not P.integer(a.index,1,#job.contacts)then return end
    local entry=job.contacts[a.index];local contact=entry.atMs/1000
    local prompt=entry.qteIndex or not job.move.contacts and job.definition and a.index
    if command=="heatRushHit"then
        if prompt and not job.presses[prompt]or job.hits[a.index]or age<contact-.1 or age>contact+R.contactGraceMs/1000 or job.z:isDead()or R.targetKind(job.z)=="player"and not R.playerAllowed(p,job.z)or not P.near(p,job.z,2)or not P.path(p,job.z:getX(),job.z:getY())then return end
        job.hits[a.index]=true
        local amount=R.amount(job.move,a.index,job.weapon,job.hits);if not amount then return end
        local applied=PY.HeatActions.strike(job,p,job.z,job.weapon,amount,a.index)
        if applied and a.index==#job.contacts then PY.HeatActions.breakWeapon(job,p,job.weapon,job.move,true)end
        S.fanout(p,"heatRushContact",{player=p:getOnlineID(),action=job.action,index=a.index,zombie=job.z:getOnlineID(),targetKind=R.targetKind(job.z),health=job.z:getHealth(),cue=entry.cue,node=job.move.nodeValue,presentation=true,strong=entry.strong~=false,weaponBroken=job.weaponBroken==true,weaponBrokenItem=job.weaponBroken and job.weapon.getID and job.weapon:getID()or nil,breakX=job.weaponBroken and job.z:getX()or nil,breakY=job.weaponBroken and job.z:getY()or nil,breakZ=job.weaponBroken and job.z:getZ()or nil})
    end
end
function H.tick(t,online)
    for p,job in pairs(H.leases)do
        local z=job.z;local peer=S.players[p:getOnlineID()]
        if not PY.Sandbox.actionAllowed(PY.getStyle(job.style),job.move.grabHeat and"grabHeat"or job.move.groundHeat and"groundHeat"or"heatAction",job.move)or not online[p]or p:isDead()or not job.failed and z:isDead()and not job.hits[#job.contacts]or t>job.expires or not peer or not peer.packet or not peer.packet.equipped or peer.packet.style~=job.style or p:getPrimaryHandItem()~=job.weapon or not job.failed and R.targetKind(z)=="player"and not R.playerAllowed(p,z)or (p:getHitReaction()or"")~=""then H.finish(p,false)
        elseif job.started then
            local sourceAge=(t-job.started)/1000
            if not job.failed then H.results(job,sourceAge)end
            if job.failed then
                S.fanout(p,"heatRushFailed",{player=p:getOnlineID(),action=job.action,index=job.failedIndex})
                if job.failurePose then
                    local age=math.min(job.move.qteFailure.duration,(t-job.failedAt)/1000);local x,y=R.point(job.failurePose,job.failurePose.motion.victim,age)
                    if not P.path(z,x,y)then H.finish(p,false)else z:setX(x);z:setY(y);z:setNextX(x);z:setNextY(y);R.hold(z)end
                end
                if H.leases[p]and t-job.failedAt>=job.move.qteFailure.duration*1000+500 then H.finish(p,job.hits[#job.contacts]==true and R.pairedFailure(job.move))end
            else
            local age=math.min(job.duration,R.sourceTime(job.move,(t-job.started)/1000));local x,y=R.point(job,job.motion.victim,age)
            if not z:isDead()and (not P.near(p,z,3)or not P.path(z,x,y))then H.finish(p,false)
            else if not z:isDead()then z:setX(x);z:setY(y);z:setNextX(x);z:setNextY(y);R.hold(z)end
                S.fanout(p,"heatRushPose",{player=p:getOnlineID(),action=job.action,zombie=z:getOnlineID(),targetKind=R.targetKind(z),x=job.x,y=job.y,fx=job.fx,fy=job.fy,motionId=job.move.motionId,node=job.move.nodeValue,age=age,weaponBroken=job.weaponBroken==true,weaponBrokenItem=job.weaponBroken and job.weapon.getID and job.weapon:getID()or nil})end
            end
        end
    end
end
Events.OnSave.Add(function()local players={};for p in pairs(H.leases)do players[#players+1]=p end;for _,p in ipairs(players)do H.finish(p,false)end end)
