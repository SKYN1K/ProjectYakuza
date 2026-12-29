require "ProjectYakuza/HeatRushRules"
require "ProjectYakuza/HeatActions"
require "ProjectYakuza/MajimaHeatData"
require "ProjectYakuza/MajimaThugHeat"
require "ProjectYakuza/MajimaThugPaths"
require "ProjectYakuza/MajimaBladeStealData"
require "ProjectYakuza/MajimaThugWallData"
require "ProjectYakuza/MajimaSceneWall"

local PY=ProjectYakuza
if PY.MajimaThugScenes then return PY.MajimaThugScenes end
local G,R,H=PY.GrabRules,PY.HeatRushRules,PY.HeatActions
local wall=PY.MajimaSceneWall
local T={names={BladeSteal="Essence of Thug: Blade Steal",WallKick="Essence of Wall Smashing",WallSlam="Essence of the Thug: Wall Slam"}}
PY.MajimaThugScenes=T
local function paired(name,source)
    local clip="MajimaThug_"..name
    local motionId=clip.."_pair"
    local row=assert(PY.MajimaHeatData.scenes[source.scene],source.scene)
    PY.PairedMotions[motionId]={fps=30,actorAnimation=clip,targetAnimation=clip.."Victim",
        duration=source.duration,actor=source.actor,victim=source.victim,
        wallDepth=source.wallDepth,victimFacing=source.victimFacing}
    local move={enabled=true,grabHeat=true,requiresTarget=true,requiresWall=source.wallDepth~=nil,
        syncPaired=true,noKnockback=true,hitResponse=false,animation=clip,targetAnimation=clip.."Victim",
        nodeValue=clip.."_action",motionId=motionId,entryBlendMs=275,duration=source.duration,
        majimaScene=source.scene,heatStocks=row.gear-1,majimaName=T.names[name],
        majimaBlade=source.showBladeFrame,majimaProne=name=="BladeSteal",contacts={}}
    for i,c in ipairs(source.contacts) do
        local stab=source.showBladeFrame and i==1
        move.contacts[i]={atMs=c.frame*1000/30,damageMultiplier=c.damage/100,
            strong=c.damage>=100,cue=stab and "majimaBladeImpact" or c.cue,
            voice="CombatHeavyAttack",point=c.point,bone=c.bone,
            feedback=source.showBladeFrame and "blade" or "unarmed",
            bloodOnly=source.showBladeFrame and i==2 or false}
    end
    return move
end
local v={default=PY.MajimaThugHeat.BackCrush}
v.default.majimaName="Essence of the Thug: Wall Kick"
v.BladeSteal=paired("BladeSteal",PY.MajimaBladeStealData.BladeSteal)
for _,name in ipairs({"WallKick","WallSlam"}) do v[name]=paired(name,PY.MajimaThugWallData[name]) end
local function anchor(move,depth,left,right,nf,nr)
    local path=PY.PairedMotions[move.motionId]
    path.wallDepth=depth
    path.wallNormal={forward=nf,right=nr}
    path.wallSpan={min=left,max=right}
    path.wallAlignPair=true
end
anchor(v.WallSlam,.957,-.53,.20,1,0)
anchor(v.WallKick,.960,-1,.53,1,0)
anchor(v.default,1.154,-.35,.72,.23418078324,-.97219306764)
T.slot={enabled=true,majimaThug=true,variants=v}
local high
if PY.HeatSelection and G.side then
    local rear={variant="default",grabSide="rear"}
    local front={variant="WallSlam",grabSide="front"}
    T.slot.selections={rear,front}
    high={enabled=true,variants=v,selections={rear,{variant="WallKick",grabSide="front",priority=1},front}}
elseif not isClient() and not isServer() then
    -- Older single-player grabs turn the target to face the player before
    -- grabConnected fires. Save the original approach on this grab only.
    local capture=G.capture
    function G.capture(z)
        local old=capture(z)
        for p,c in pairs(PY.activeActions) do
            if c.kind=="grab" and c.target==z and c.style.id=="majima.thug" then
                local f=z:getForwardDirection()
                old.majimaRear=(p:getX()-z:getX())*f:getX()+(p:getY()-z:getY())*f:getY()<-.05
                break
            end
        end
        return old
    end
end

-- Only steal a real, serviceable knife from a zombie. Never mint an item
-- from a type name, or use an item supplied by a client.
local function isKnife(item)
    if not item or not instanceof(item,"HandWeapon") or item:getCondition()<=0 then return false end
    -- The knife animation profile includes pens, scissors and screwdrivers.
    -- The vanilla sharp-knife recipe tag also covers machetes and multitools.
    local name=string.lower(item:getType())
    if not (string.find(name,"knife",1,true) or string.find(name,"dagger",1,true)
            or string.find(name,"shiv",1,true) or string.find(name,"tanto",1,true)) then return false end
    return PY.Weapons.profile("dragon_of_dojima",item)=="knife"
        or ItemTag and ItemTag.SHARP_KNIFE and item:hasTag(ItemTag.SHARP_KNIFE)
end
function T.knife(z,only)
    if not z or not z.getPrimaryHandItem or R.targetKind(z)~="zombie" then return end
    local main,off=z:getPrimaryHandItem(),z:getSecondaryHandItem()
    if (not only or only==main) and isKnife(main) then return main end
    if (not only or only==off) and isKnife(off) then return off end
    local attached=z:getAttachedItems()
    for i=0,attached:size()-1 do
        local entry=attached:get(i)
        local item=entry and entry:getItem()
        if (not only or item==only) and isKnife(item) then return item end
    end
    local inv=z:getInventory()
    local items=inv and inv:getItems()
    if items then
        for i=0,items:size()-1 do
            local item=items:get(i)
            if (not only or item==only) and isKnife(item) then return item end
        end
    end
end

local original=G.heatSelection
function G.heatSelection(p,z,slot,side)
    if not slot or not slot.majimaThug then return original(p,z,slot,side) end
    if not slot.enabled or not p or not z or not R.validFor(p,z,v.default) then return end
    local peer=PY.NetworkServer and PY.NetworkServer.players and PY.NetworkServer.players[p:getOnlineID()]
    local heat=peer and peer.packet and peer.packet.heat or PY.actionHeat(p,v.default)
    local style=PY.getStyle("majima.thug")
    local function affordable(move)
        return PY.HeatRules.canAfford(heat,PY.HeatRules.actionCost(style,move))
    end
    if affordable(v.BladeSteal) and T.knife(z) then
        local pose=R.placement(p,z,v.BladeSteal)
        if pose then return v.BladeSteal,pose,"BladeSteal" end
    end
    if not affordable(v.WallSlam) then return end
    local canSmash=affordable(v.WallKick)
    if high then return original(p,z,canSmash and high or slot,side) end
    local active=PY.activeActions[p]
    local grab=active and active.kind=="grab" and active.target==z and active.timedAction
    if side=="rear" or grab and grab.victimState and grab.victimState.majimaRear then
        local pose=wall.pose(p,z,v.default)
        if pose then return v.default,pose,"default" end
        return
    end
    if canSmash then
        local pose=G.wall(p,z,v.WallKick)
        if pose then return v.WallKick,pose,"WallKick" end
    end
    local pose=G.wall(p,z,v.WallSlam)
    if pose then return v.WallSlam,pose,"WallSlam" end
end

local begin,settle=H.begin,H.settle
function H.begin(p,job,definition)
    local move=job and (job.move or job.context and job.context.action)
    if move and move.majimaBlade and not isClient() then
        local z=job.z or job.context and job.context.target.z
        job.majimaLoot=T.knife(z)
    end
    return begin(p,job,definition)
end
local function take(p,z,item)
    if not item or T.knife(z,item)~=item then return end
    local container=item:getContainer()
    local zs=z:getInventory()
    if container and container~=zs then return end
    if item==z:getPrimaryHandItem() then z:setPrimaryHandItem(nil) end
    if item==z:getSecondaryHandItem() then z:setSecondaryHandItem(nil) end
    z:removeAttachedItem(item)
    if container then
        container:Remove(item)
        if isServer() then sendRemoveItemFromContainer(container,item) end
    end
    local bag=p:getInventory()
    bag:AddItem(item)
    if isServer() then sendAddItemToContainer(bag,item) end
    PY.emit("majimaBladeStolen",p,z,item)
end
function H.settle(job,p,z,held,done)
    -- Transfer before lethal damage creates a corpse. If the scene is cut
    -- short, the original knife stays on its owner.
    local knife=job.majimaLoot
    job.majimaLoot=nil
    if knife and done and not isClient() and not job.damageSettled and job.damageContacts
            and job.damageContacts[1] and job.damageContacts[2] and not p:isDead() then
        take(p,z,knife)
    end
    return settle(job,p,z,held,done)
end
return T
