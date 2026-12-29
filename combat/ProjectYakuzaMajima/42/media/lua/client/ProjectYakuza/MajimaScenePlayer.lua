-- Paired and crowd moves share the core's timed action and native contact clock.
-- The extra actors cannot be represented by the multiplayer HeatRush protocol.
if isClient() or isServer() then return end
require "ProjectYakuza/MajimaPairedMotionClient"
require "ProjectYakuza/MajimaSceneWall"
local PY=ProjectYakuza
if PY.MajimaScenePlayer then return PY.MajimaScenePlayer end
local audio=require "ProjectYakuza/MajimaSceneSounds"
local maul=require "ProjectYakuza/MajimaMaulAudio"
local wall=PY.MajimaSceneWall
local entryMoves=require "ProjectYakuza/MajimaSceneEntry"
local H,R=PY.HeatRush,PY.HeatRushRules
local S={byScene={}}
PY.MajimaScenePlayer=S
local function distance(p,x,y)return (p:getX()-x)^2+(p:getY()-y)^2 end

-- Menu categories describe the move, not the starting posture of each role.
-- No Mercy's wall lies diagonally to the starting pair. The victim reaches
-- the far end of the solid span during the swing at frames 75-77.
local floorStarts={
    h1010_kiryu_gswing={role=1},
    h11210_washidukami={role=1,face="up",angle=28,depth=1.080},
    h11215_washidukami_b={role=1,face="down",angle=34,depth=1.134},
    h1530_nage_oiuchi_lapel={role=2,side="front"},
    h1540_nage_oiuchi_neck={role=2,side="rear"},
    h23010_oi_kick={role=1,face="down"},
    h23020_oi_upper={role=1,face="up"},
    h2620_gswing_pole={role=1}
}
function S.register(m)
    S.byScene[m.scene]=m
    if m.motionId then return m end
    m.motionId=m.animation.."_Motion"
    m.targetAnimation=m.roles[1].clip
    m.enabled=true;m.requiresTarget=true;m.syncPaired=true;m.noKnockback=true
    m.nodeValue=m.animation.."_action";m.heatStocks=m.gear-1
    local setup=floorStarts[m.scene]
    m.floorRole=setup and setup.role or (m.category=="floor" and 1 or nil)
    m.groundHeat=m.floorRole==1;m.requiresFloor=m.groundHeat
    if setup then m.groundFacing=setup.face;m.grabSide=setup.side end
    m.library=true
    -- Identify paired combat to MajimaGearRuntime so its six-second idle
    -- timer cannot consume a second, unintended debit during a long scene.
    m.majimaScene=m.scene
    if m.scene=="h23240_dosunagashi" then m.cmnAudio=true end
    -- Group scenes address different targets, sometimes on the same frame.
    -- Handle sound on the action clock so each cue follows the right target.
    PY.HeatPresentationData.moves[m.animation]={contacts={}}
    PY.PairedMotions[m.motionId]={actor=m.actor,victim=m.roles[1].path,duration=m.duration,
        fps=30,victimFacing=m.roles[1].facing,wallDepth=m.wallDepth}
    if setup and setup.angle then
        local paths=PY.PairedMotions[m.motionId]
        local angle=setup.angle*math.pi/180
        paths.wallDepth=setup.depth
        paths.wallNormal={forward=math.cos(angle),right=math.sin(angle)}
        paths.wallSpan={min=0,max=1.90}
    end
    return m
end

function S.standing(z)
    if z:isDead() or z:isOnFloor() or z:isKnockedDown() or z:isUseless()
            or z:GetVariable("ProjectYakuzaGrabbed")=="true"
            or z:GetVariable("ProjectYakuzaHeatRushVictim")=="true" then return false end
    if R.standingTarget then return R.standingTarget(z) end
    return not (z.isCrawling and z:isCrawling() or z.isFakeDead and z:isFakeDead()
        or z.isReanimate and z:isReanimate() or PY.GrabRules.landings and PY.GrabRules.landings[z])
end

local function fallen(z)
    if not z:isOnFloor() or z:isDead() or z:isUseless() or z:GetVariable("ProjectYakuzaGrabbed")=="true"
            or z:GetVariable("ProjectYakuzaHeatRushVictim")=="true" or PY.GrabRules.locks[z]
            or z.isCrawling and z:isCrawling() or z.isFakeDead and z:isFakeDead()
            or z.isReanimate and z:isReanimate() then return false end
    local function moving(name)
        name=string.lower(name or "")
        return string.find(name,"getup",1,true) or string.find(name,"gettingup",1,true)
            or string.find(name,"falldown",1,true) or string.find(name,"falling",1,true)
    end
    return not moving(z:getCurrentStateName()) and not (z.getActionStateName and moving(z:getActionStateName()))
end
local function primaryReady(p,m,z)
    if not m.floorRole then return true end
    if not R.validFor(p,z,m) or not PY.NetworkProtocol.path(p,z:getX(),z:getY()) then return false end
    if m.groundHeat then return fallen(z) end
    if not S.standing(z) or PY.GrabRules.locks[z] then return false end
    local f=z:getForwardDirection()
    local rear=(p:getX()-z:getX())*f:getX()+(p:getY()-z:getY())*f:getY()<-.05
    return rear==(m.grabSide=="rear")
end
local function extraReady(p,m,i,z,x,y)
    if m.floorRole~=i then return S.standing(z) end
    -- This body stays down while the primary is thrown onto it. It need
    -- not lie on the player's aim ray, but must be close to the landing.
    return fallen(z) and math.abs(p:getZ()-z:getZ())<.25 and distance(z,x,y)<=1.2^2
        and PY.NetworkProtocol.path(p,z:getX(),z:getY())
end

-- Walk the nearby squares once. The player supplies the aim, no cross-floor
-- moves, spectators or multiplayer characters may be recruited as targets.
function S.nearby(p,range)
    local result,seen={},{}
    range=range or 4
    local radius=math.ceil(range)
    local gx,gy,level=math.floor(p:getX()),math.floor(p:getY()),math.floor(p:getZ())
    local cell=getCell()
    for x=gx-radius,gx+radius do for y=gy-radius,gy+radius do
        local sq=cell:getGridSquare(x,y,level)
        local objects=sq and sq:getMovingObjects()
        if objects then for i=0,objects:size()-1 do
            local z=objects:get(i)
            if not seen[z] and R.targetKind(z)=="zombie" and not z:isDead()
                and math.abs(p:getZ()-z:getZ())<.25 and not z:isUseless()
                and z:GetVariable("ProjectYakuzaHeatRushVictim")~="true"
                and z:GetVariable("ProjectYakuzaGrabbed")~="true" then
                seen[z]=true
                local d=distance(z,p:getX(),p:getY())
                if d<=range^2 and PY.NetworkProtocol.path(p,z:getX(),z:getY()) then
                    result[#result+1]={z=z,d=d}
                end
            end
        end end
    end end
    table.sort(result,function(a,b)return a.d<b.d end)
    return result
end
local function placement(p,z,m,shift)
    if entryMoves.profile(m) then return entryMoves.placement(p,z,m,shift) end
    local paths=R.motion(m)
    if m.wall then
        if m.groundHeat then return wall.pose(p,z,m) end
        local pose=PY.GrabRules.wall(p,z,m)
        if pose then
            local x,y=R.point(pose,paths.victim,0)
            if PY.NetworkProtocol.path(z,x,y) then return pose end
        end
        return
    end
    -- Rotate the whole group so the first scene partner lies on the aim ray.
    local af,ar=R.sample(paths.actor,0)
    local vf,vr=R.sample(paths.victim,0)
    local f,r=vf-af,vr-ar
    local x,y=z:getX()-p:getX(),z:getY()-p:getY()
    local n=math.sqrt((x*x+y*y)*(f*f+r*r))
    local fx,fy
    if n>.00001 then fx,fy=(f*x-r*y)/n,(r*x+f*y)/n
    else local dir=p:getForwardDirection();fx,fy=dir:getX(),dir:getY() end
    local angle=shift[1]
    fx,fy=fx*math.cos(angle)-fy*math.sin(angle),fx*math.sin(angle)+fy*math.cos(angle)
    local pose={x=p:getX()-fx*af-fy*ar+fx*shift[2]+fy*shift[3],
        y=p:getY()-fy*af+fx*ar+fy*shift[2]-fx*shift[3],
        fx=fx,fy=fy,duration=m.duration,motion=paths}
    local tx,ty=R.point(pose,paths.victim,0)
    if PY.NetworkProtocol.path(z,tx,ty) and R.space(p,pose) and R.clearance(p,pose) then return pose end
end
local function cast(p,m,pose,z,list,allowed)
    local cast,used={{z=z}},{[z]=true}
    for i=2,#m.roles do
        local role=m.roles[i]
        local sub={x=pose.x,y=pose.y,fx=pose.fx,fy=pose.fy,duration=m.duration,
            motion={actor=m.actor,victim=role.path}}
        if not R.space(p,sub) or not m.wall and not R.clearance(p,sub) then return end
        local x,y=R.point(pose,role.path,0)
        local best,score
        for _,entry in ipairs(list) do
            local other=entry.z
            if not used[other] and extraReady(p,m,i,other,x,y)
                    and (not allowed or allowed(p,z,other)) then
                local d=distance(other,x,y)
                if (not score or d<score) and PY.NetworkProtocol.path(other,x,y) then
                    best,score=other,d
                end
            end
        end
        if not best then return end
        local blend=entryMoves.extra(m,i,score,m.entryBlendMs)
        if not blend then return end
        -- Maul's second enemy starts over three tiles behind the actor. A
        -- longer approach avoids pulling a distant extra there in 375 ms.
        -- The second and third strikes occur at 3.3 and 7.47 seconds.
        if m.scene=="h23240_dosunagashi" then
            blend=math.max(blend,math.min(1700,math.sqrt(score)*320))
        end
        used[best]=true;cast[i]={z=best,dx=best:getX()-x,dy=best:getY()-y,blend=blend}
    end
    return {z=z,pose=pose,cast=cast}
end
local adjustments={{0,0,0},{.26,0,0},{-.26,0,0},{0,-.55,0},{0,0,.55},{0,0,-.55},{0,.55,0}}

function S.ticket(p,m,z,list,anchor,allowed)
    if #list<#m.roles or not primaryReady(p,m,z) then return end
    if anchor then return cast(p,m,anchor,z,list,allowed) end
    for n=1,(m.wall and 1 or #adjustments) do
        local pose=placement(p,z,m,adjustments[n])
        if pose then
            local ticket=cast(p,m,pose,z,list,allowed)
            if ticket then return ticket end
        end
    end
end

local floorLock={groundHeat=true}
local function start(a)
    if a.started or a.cleaned then return end
    local target=a.context.target
    if target.validate and not target.validate() then a:cleanup(false);return end
    local m,cast,p=a.context.action,target.cast,a.character
    local range=entryMoves.profile(m)
    if range and (not S.standing(target.z) or not R.validTarget(p,target.z,range.max)
            or not entryMoves.valid(p,target.z,m,target.pose)
            or not PY.NetworkProtocol.path(p,target.z:getX(),target.z:getY())) then
        a:cleanup(false);return
    end
    if not primaryReady(p,m,target.z) or m.wall and not wall.present(p,target.pose) then
        a:cleanup(false);return
    end
    for i=2,#cast do
        local member=cast[i]
        local x,y=R.point(target.pose,m.roles[i].path,0)
        if not extraReady(p,m,i,member.z,x,y) or not PY.NetworkProtocol.path(member.z,x,y) then
            a:cleanup(false);return
        end
        member.dx,member.dy=member.z:getX()-x,member.z:getY()-y
        if range then
            member.blend=entryMoves.extra(m,i,member.dx^2+member.dy^2,m.entryBlendMs)
            if not member.blend then a:cleanup(false);return end
        end
    end
    if m.floorRole then a.floorFront=cast[m.floorRole].z:isFallOnFront() end
    for i=2,#cast do
        local member=cast[i]
        -- Only the actual fallen role should return to the floor on cancel.
        member.old=R.lock(member.z,m.roles[i].clip,m.floorRole==i and floorLock or nil)
    end
    if a.sceneProps then a.sceneProps.start(a) end
    H.Action.start(a)
end
-- The actor's native clock drives every role, including non-damaging partners.
local align=H.align
function H.align(job,t)
    if not align(job,t) then return false end
    if not job.move or not job.move.library then return true end
    local a=H.active[job.p]
    if not a then return false end
    local m=job.move;local cast=a.context.target.cast
    if a.sceneProps then a.sceneProps.update(a,t) end
    -- Follow-up debits belong to the player only. Paired NPC debits are excluded.
    local ctx=a.context
    while not ctx.libraryIgnoreHeat and m.charges[(a.paidStages or 0)+1] and t>=m.charges[(a.paidStages or 0)+1].at do
        a.paidStages=(a.paidStages or 0)+1
        ctx.heatCost=math.min(PY.actionHeat(job.p,m),m.charges[a.paidStages].cost/3)
        ctx.heatPaid=false
        if not PY.payActionHeat(ctx) then return false end
    end
    for i=2,#cast do
        local member=cast[i];local z=member.z
        local fade=math.max(0,1-t*1000/math.max(1,member.blend));fade=fade*fade*(3-2*fade)
        local x,y=R.point(job,m.roles[i].path,t)
        x,y=x+member.dx*fade,y+member.dy*fade
        if z:isDead() or not PY.NetworkProtocol.path(z,x,y) then return false end
        R.hold(z);z:setVariable("ProjectYakuzaHeatVictimPhase",math.min(1,t/m.duration))
        PY.Defense.snapActor(z,x,y);z:setTargetAndCurrentDirection(job.fx,job.fy)
    end
    if m.scene=="h23240_dosunagashi" then maul.update(a,t) end
    return true
end
local function contact(a,i)
    local m=a.context.action;local c=m.contacts[i];local member=a.context.target.cast[c.victim]
    if not a.success[i] or m.roles[c.victim].role~="enemy" then return end
    local receipt=c.victim==1 and a or member
    receipt.majimaStartGear=a.context.majimaStartGear
    receipt.style=a.context.style.id
    local amount=R.amount(m,i,a.held,a.success)
    if amount and PY.HeatActions.strike(receipt,a.character,member.z,a.held,amount,i) then
        local anchor=PY.HeatActionPresentation.anchor(a.character,member.z,c.point)
        local cue,feedback=audio.impact(m,i,a.sprite,a.context.style.id)
        H.present(a.character,member.z,m,i,true,true,anchor,feedback)
        if cue and not (a.maulHits and a.maulHits[i]) then
            local cues=PY.MajimaHeatCues
            if not (cues and cues.contact(a,member.z,cue)) then PY.Feedback.play(a.character,cue,.55) end
        end
    end
    if i==#m.contacts then a.finalRequested=true end
end
local function cleanup(a,done)
    if a.cleaned then return end
    if a.maulFallback then maul.stop(a,done) end
    if a.sceneProps then a.sceneProps.finish(a) end
    local m,cast=a.context.action,a.context.target.cast
    local target=a.context.target
    if done and a.started and not a.failed and target.onFinish and not a.character:isDead()
            and not a.damageSettled and a.damageContacts and a.damageContacts[#m.contacts] then
        target:onFinish(a.character)
    end
    for i=2,#cast do
        local member=cast[i];local z=member.z
        if member.old then
            z:clearVariable("ProjectYakuzaHeatVictimPhase");R.restore(z,member.old);member.old=nil
            if m.roles[i].role=="enemy" then
                local struck=member.damageContacts~=nil
                PY.HeatActions.settle(member,a.character,z,a.held,done)
                if done and struck and not z:isDead() then
                    local face=m.roles[i].facing or {forward=1,right=0}
                    local q=a.pose
                    R.ground(z,q.fx*face.forward+q.fy*face.right,q.fy*face.forward-q.fx*face.right)
                end
            end
        end
    end
    H.Action.cleanup(a,done)
    if not done and a.floorFront~=nil then
        local z=cast[m.floorRole].z
        if not z:isDead() and z:isOnFloor() then
            z:setFallOnFront(a.floorFront)
            local landing=PY.GrabRules.landings and PY.GrabRules.landings[z]
            if landing then landing.endPose={fallOnFront=a.floorFront} end
        end
    end
end
function S.begin(p,style,m,ticket,free,props)
    if isClient() or isServer() or PY.isBusy(p) or H.tickets[p]
        or not PY.Sandbox.actionAllowed(style,"heatAction",m)
        or (PY.HeatActions.remaining and PY.HeatActions.remaining(p)>0) then return false end
    local available,fuel=PY.actionHeat(p,m)
    if not free and available+.000001<(m.gear-1)*100/3 then return false end
    -- The regular handler owns the native timed action, payment, completion,
    -- cancellation and save cleanup. Registry style tables stay unmodified.
    local handler=PY.getActionHandler(style.id,"heatAction")
    if not handler then return false end
    -- Snapshot the toggle for the entire scene. The native action checks
    -- heatPaid at its first animation frame. Keep real gear for damage.
    local c={player=p,style=style,action=m,kind="heatAction",target=ticket,handler=handler,
        libraryIgnoreHeat=free,heatPaid=free,heatCost=free and 0 or math.min(available,m.cost/3),
        heatFuel=fuel,majimaStartGear=PY.MajimaGears.level(available)}
    if not handler.start(c) then return false end
    local a=c.timedAction
    a.start=start;a.contact=contact;a.cleanup=cleanup
    a.sceneProps=props
    PY.activeActions[p]=c
    PY.Bindings.update(p);PY.emit("actionStarted",c)
    return true
end
return S
