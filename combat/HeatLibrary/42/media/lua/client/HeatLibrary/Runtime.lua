-- Local-only, because API 3 has no protocol for extra synchronized roles.
if isClient() or isServer() then return end
require "ProjectYakuza/HeatRush"
require "ProjectYakuza/HeatRushUI"
local dagger=require "ProjectYakuza/MajimaDaggerScenes"
local automatic=require "ProjectYakuza/MajimaAutomaticHeat"
local S=require "ProjectYakuza/MajimaScenePlayer"
local entryMoves=require "ProjectYakuza/MajimaSceneEntry"
local props=require "HeatLibrary/PropPlayback"
local doors=require "HeatLibrary/KI5Doors"
local scenery=require "HeatLibrary/Scenery"
local PY=ProjectYakuza
if PY.HeatLibrary then return PY.HeatLibrary end
local L=require "HeatLibrary/Index"
PY.HeatLibrary=L
local R,H=PY.HeatRushRules,PY.HeatRush
L.byId={}
local cache=setmetatable({},{__mode="k"})
-- Debug state belongs to this local player for this session only.
local ignoreHeat=setmetatable({},{__mode="k"})
function L.ignoresHeat(p)
    return ignoreHeat[p]==true and not isClient() and not isServer()
end
function L.toggleIgnoreHeat(p)
    if isClient() or isServer() or not p or not p:isLocalPlayer() or not PY.isEquipped(p) then return end
    ignoreHeat[p]=not ignoreHeat[p]
    cache[p]=nil
    return ignoreHeat[p]
end
Events.OnMainMenuEnter.Add(function()
    ignoreHeat=setmetatable({},{__mode="k"})
    cache=setmetatable({},{__mode="k"})
end)
for _,m in ipairs(L.moves) do
    S.register(m)
    scenery.setup(m)
    L.byId[m.scene]=m
end
-- Menu tips restore automatic selection without changing the catalog entries.
for _,rule in ipairs(automatic.defaults) do L.native[#L.native+1]=rule end
for _,rule in ipairs(dagger.defaults) do
    local m=rule.move
    L.native[#L.native+1]={style="majima.mad_dog",name=m.name,scene=m.scene,
        category=m.category,gear=m.gear,cost=m.cost,control=rule.control}
end
-- Version 1.0.1 saved a single scene without its owner. The style equipped
-- when the world loads need not be the one that originally chose the scene.
local function choices(p)
    local data=p:getModData()
    if data.PYHeatLibraryScene~=nil then data.PYHeatLibraryScene=nil end
    if type(data.PYHeatLibraryScenes)~="table" then data.PYHeatLibraryScenes={} end
    return data.PYHeatLibraryScenes
end
local function activeStyle(p)
    if p and PY.isEquipped(p) then return PY.getPlayerStyle(p) end
end
local function lookup(p,expected)
    local style=activeStyle(p)
    if not style or (expected and style.id~=expected.id) then return end
    local saved=choices(p)
    local scene=saved[style.id]
    if scene and not L.byId[scene] then
        saved[style.id]=nil
        cache[p]=nil
    end
    return L.byId[scene],style
end
function L.selected(p)
    local move=lookup(p)
    return move
end
function L.select(p,scene,menuStyle)
    local style=activeStyle(p)
    if not style or (menuStyle and style.id~=menuStyle) or (scene and not L.byId[scene]) then return false end
    choices(p)[style.id]=scene
    cache[p]=nil
    H.clear(p)
    return true
end
PY.on("styleChanged",function(p) cache[p]=nil end)
local partners={
    a60380_hact_tachibana="A partner about 1.5 tiles in front of the target, slightly to the side",
    a60480_hact_oda="A partner about 1 tile behind you and 3 tiles to the side",
    h10200_shinada_tag="A partner beside the target",
    h1495_2p_tougi="A partner beside the target"
}
local function aim(m)
    local range=entryMoves.profile(m)
    if range then return "Face a standing zombie "..range.min.." to "..range.max.." tiles away" end
    if m.groundFacing then return "Face a fallen zombie lying face "..m.groundFacing end
    if m.groundHeat then return "Face a fallen zombie" end
    if m.floorRole==2 then
        return "Face a standing zombie "..(m.grabSide=="rear" and "from behind" or "from the front").." near a fallen one"
    end
    return "Face a standing zombie"
end
function L.setup(m)
    local desc=aim(m)
    if m.wall then desc=desc..(m.groundHeat and " along a clear stretch of solid wall" or " near a solid wall") end
    if m.scenery then desc=desc.." beside "..m.scenery end
    if partners[m.scene] then desc=desc.." <LINE> "..partners[m.scene] end
    return desc
end
local function atScenery(p,z,m,list)
    if not m.groundHeat and not S.standing(z) then return end
    local pose=scenery.find(p,z,m)
    if not pose then return end
    local ticket=S.ticket(p,m,z,list,pose)
    if not ticket then return end
    -- Check the same edge again before either actor is locked. The object
    -- could be gone, the window open or the target on a different side.
    local level=math.floor(p:getZ())
    ticket.validate=function()
        if math.floor(p:getZ())~=level or not R.validFor(p,z,m)
                or not m.groundHeat and not S.standing(z)
                or not PY.NetworkProtocol.path(p,z:getX(),z:getY()) then return false end
        local now=scenery.find(p,z,m)
        return now and now.x==pose.x and now.y==pose.y and now.fx==pose.fx and now.fy==pose.fy
    end
    return ticket
end
function L.find(p,s,style,m,force)
    if not style or not m or lookup(p,style)~=m
        or not PY.Sandbox.actionAllowed(style,"heatAction",m)
        or not isMouseButtonDown(1) or not p:isAiming() or not PY.Defense.safe(p) or p:hasTimedActions()
        or PY.isBusy(p) or H.tickets[p] or p:isAttackStarted() or p:isPerformingAttackAnimation()
        or not R.noCombo(s,style,getTimestampMs()) then return nil,"Aim from neutral" end
    if PY.HeatActions.remaining and PY.HeatActions.remaining(p)>0 then return nil,"Heat Action cooldown" end
    if not L.ignoresHeat(p) and PY.actionHeat(p,m)+.000001<(m.gear-1)*100/3 then
        return nil,"Requires Gear "..m.gear
    end
    local hit=cache[p]
    if not force and hit and hit.style==style.id and hit.move==m and getTimestampMs()<hit.untilMs then return hit.ticket,hit.reason end
    local range=entryMoves.profile(m)
    local list=S.nearby(p,range and range.scan)
    local reason=aim(m)
    local ticket,vehicles
    for _,entry in ipairs(list) do
        local z=entry.z
        local eligible
        if range then
            eligible=entry.d>=range.min^2 and R.validTarget(p,z,range.max) and S.standing(z)
        else eligible=R.validFor(p,z,m) end
        if eligible then
            if #list<#m.roles then reason="Need "..#m.roles.." nearby zombies";break end
            reason=m.wall and "Move the target nearer a solid wall" or "Allow more clear space"
            if m.floorRole==2 then reason=aim(m) end
            if partners[m.scene] then reason=partners[m.scene] end
            if m.prop=="car" then
                reason="Face a zombie at an unlocked, closed KI5 car door"
                vehicles=vehicles or doors.nearby(p)
                if #vehicles==0 then break end
                local door=S.standing(z) and doors.find(p,z,m,vehicles)
                if door then
                    ticket=S.ticket(p,door.move,z,list,door.pose)
                    if ticket then ticket.door=door end
                end
            elseif m.scenery then
                reason="Move beside "..m.scenery.." with room for the action"
                ticket=atScenery(p,z,m,list)
            else
                ticket=S.ticket(p,m,z,list)
            end
            if ticket then reason=nil;break end
        end
    end
    cache[p]={style=style.id,move=m,ticket=ticket,reason=reason,untilMs=getTimestampMs()+180}
    return ticket,reason
end

function L.play(p,style,m,ticket)
    local hit=cache[p]
    if isClient() or not style or not ticket or not ticket.cast or not hit or hit.ticket~=ticket
        or hit.style~=style.id or hit.move~=m or getTimestampMs()>=hit.untilMs
        or PY.isBusy(p) or lookup(p,style)~=m then return false end
    if (m.prop=="car" and not doors.valid(ticket.door,p,ticket.z,true))
            or (ticket.validate and not ticket.validate()) then
        cache[p]=nil
        return false
    end
    -- Keep the saved choice, but use the clip fitted to this side of the R32.
    local move=ticket.door and ticket.door.move or m
    local ok=S.begin(p,style,move,ticket,L.ignoresHeat(p),props)
    if ok then cache[p]=nil end
    return ok
end
local candidate,input=H.weaponCandidate,H.weaponInput
function H.weaponCandidate(p,s,style,force)
    local m,current=lookup(p,style)
    if not current or not style then return end
    if not m then return candidate(p,s,style,force) end
    local ticket=L.find(p,s,style,m,force)
    if ticket then return ticket.z,ticket.door and ticket.door.move or m end
end
function H.weaponInput(p,s,style,pressed)
    local m,current=lookup(p,style)
    if not current or not style then return false end
    if not m then return input(p,s,style,pressed) end
    if not pressed then return false end
    local ticket=L.find(p,s,style,m,true)
    return ticket and L.play(p,style,m,ticket) or false
end
return L
