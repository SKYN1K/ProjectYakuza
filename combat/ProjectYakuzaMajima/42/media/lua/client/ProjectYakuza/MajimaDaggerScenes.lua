-- The native two-person weapon ticket always resolves to Blade Flash.
-- Resolve the other scenes before creating that ticket, on the same Heat key.
if isClient() or isServer() then return end
require "ProjectYakuza/HeatRushUI"
require "ProjectYakuza/MajimaDaggerEquipment"
local S=require "ProjectYakuza/MajimaScenePlayer"
local PY=ProjectYakuza
if PY.MajimaDaggerScenes then return PY.MajimaDaggerScenes end
local H,R,E=PY.HeatRush,PY.HeatRushRules,PY.MajimaDaggerEquipment
local D={}
PY.MajimaDaggerScenes=D
local blindside=S.register(require "ProjectYakuza/MadDog/PYHeat014")
local maul=S.register(require "ProjectYakuza/MadDog/PYHeat093")
local deflect=S.register(require "ProjectYakuza/MadDog/PYHeat097")
local wall=S.register(require "ProjectYakuza/MadDog/PYHeat098")
local pin=S.register(require "ProjectYakuza/MadDog/PYHeat099")
D.defaults={
    {move=deflect,control="Counter a knife-wielding zombie attacking you before its hit lands."},
    {move=maul,control="Aim at one of three standing zombies within four tiles in open space."},
    {move=wall,control="Face a standing zombie against a solid wall."},
    {move=pin,control="Face a standing zombie beside an accessible table."},
    {move=blindside,control="Aim and use Heat within 1.5 seconds of drawing the dagger."}
}

local function weak() return setmetatable({},{__mode="k"}) end
local drawn,cache,labels=weak(),weak(),weak()
local function clear(p)
    drawn[p]=nil;cache[p]=nil;labels[p]=nil
end
PY.on("styleChanged",clear)
PY.on("lightAttackStarted",clear)
PY.on("actionStarted",function(c)
    if c.kind~="styleEntry" then clear(c.player) end
end)
Events.OnMainMenuEnter.Add(function() drawn,cache,labels=weak(),weak(),weak() end)
-- The equipment update refreshes the same item every tick. Only a completed
-- draw animation opens Blindside, never an inventory refresh or a save load.
PY.on("styleEntryStarted",function(p,style)
    if style.id==E.style then drawn[p]={item=p:getPrimaryHandItem()} end
end)
PY.on("styleEntryStopped",function(p,completed)
    local draw=drawn[p]
    if completed and draw and draw.item==p:getPrimaryHandItem() and E.owned(p,draw.item) then
        draw.untilMs=getTimestampMs()+1500
    else drawn[p]=nil end
    cache[p]=nil
end)

local function knifeAttack(p,z)
    if not z:isAttacking() or z:getTarget()~=p or z:getAttackDidDamage()
            or z:GetVariable("ZombieBiteDone")=="true" then return false end
    local outcome=z:getAttackOutcome()
    if outcome~="start" and outcome~="success" then return false end
    -- Embedded weapons and corpse loot cannot be used to attack. The general
    -- framework knife profile also accepts pens and screwdrivers.
    local item=z:getPrimaryHandItem()
    if not item or not instanceof(item,"HandWeapon") or item:getCondition()<=0 then return false end
    if ItemTag and ItemTag.SHARP_KNIFE and item:hasTag(ItemTag.SHARP_KNIFE) then return true end
    local name=string.lower(item:getType())
    return string.find(name,"knife",1,true) or string.find(name,"dagger",1,true)
        or string.find(name,"tanto",1,true) or string.find(name,"shiv",1,true)
end

-- The manual Heat Library route uses the same surface test as Mad Dog.
function D.hasTable(sq,minHeight,maxHeight)
    local objects=sq:getObjects()
    for i=objects:size()-1,0,-1 do
        local sprite=objects:get(i):getSprite()
        local props=sprite and sprite:getProperties()
        if props and props:has("IsTable") and props:has("Surface") then
            local height=tonumber(props:get("Surface")) or 0
            if height>0 and (not minHeight or height>=minHeight)
                    and (not maxHeight or height<=maxHeight) then return true end
        end
    end
    return false
end
local sides={{1,0},{-1,0},{0,1},{0,-1}}
function D.tablePose(p,z)
    local x,y,level=math.floor(z:getX()),math.floor(z:getY()),math.floor(z:getZ())
    local cell=getCell()
    local here=cell:getGridSquare(x,y,level)
    if not here then return end
    local paths=R.motion(pin)
    local best,score
    for _,side in ipairs(sides) do
        local nx,ny=side[1],side[2]
        local square=cell:getGridSquare(x+nx,y+ny,level)
        local ex,ey=x+.5+.5*nx,y+.5+.5*ny
        local gap=(ex-z:getX())*nx+(ey-z:getY())*ny
        if gap<=.85 and square and D.hasTable(square) and not here:isWallTo(square)
                and not here:isWindowTo(square) and not here:isDoorTo(square) then
            -- At frame 33 the pinned hand is .59 tiles forward. Both roots
            -- remain short of .34 so only the hands reach across the edge.
            local pose={x=ex-.46*nx-.30*ny,y=ey-.46*ny+.30*nx,fx=nx,fy=ny,
                motion=paths,duration=pin.duration}
            local tx,ty=R.point(pose,paths.victim,0)
            local a=(pose.x-p:getX())^2+(pose.y-p:getY())^2
            local b=(tx-z:getX())^2+(ty-z:getY())^2
            if a<=1.2^2 and b<=1.2^2 and (not score or a+b<score)
                    and PY.NetworkProtocol.path(z,tx,ty) and R.space(p,pose) and R.clearance(p,pose) then
                best,score=pose,a+b
            end
        end
    end
    return best
end

local function choose(p,style,gear,fresh)
    local list,aimed={},{}
    for _,entry in ipairs(S.nearby(p)) do
        if S.standing(entry.z) then
            list[#list+1]=entry
            if R.validTarget(p,entry.z) then aimed[#aimed+1]=entry end
        end
    end
    if #aimed==0 then return end
    for _,rule in ipairs(D.defaults) do
        local m=rule.move
        if gear>=m.gear and #list>=#m.roles and (m~=blindside or fresh)
                and PY.Sandbox.actionAllowed(style,"heatAction",m) then
            for _,entry in ipairs(aimed) do
                local z=entry.z
                local ticket
                if m==pin then
                    local pose=D.tablePose(p,z)
                    if pose then ticket=S.ticket(p,m,z,list,pose) end
                elseif m~=deflect or (entry.d<=2.25 and knifeAttack(p,z)) then
                    ticket=S.ticket(p,m,z,list)
                end
                if ticket then return ticket,m end
            end
        end
    end
end

local function owns(p,style)
    return p and style and style.id==E.style and style.weaponProfile=="knife" and p:isLocalPlayer()
end
local function find(p,s,style,force)
    if not H.weaponReady(p,s,style) or PY.isBusy(p) then return end
    local item=p:getPrimaryHandItem()
    if not E.owned(p,item) then return end
    local now=getTimestampMs()
    local draw=drawn[p]
    local fresh=draw and draw.item==item and draw.untilMs and now<=draw.untilMs
    local gear=PY.MajimaGears.level(PY.actionHeat(p,style.actions.heatAction))
    local old=cache[p]
    if not force and old and old.item==item and old.gear==gear and old.fresh==fresh
            and now<old.untilMs then return old.ticket,old.move end
    local ticket,move=choose(p,style,gear,fresh)
    cache[p]={item=item,gear=gear,fresh=fresh,ticket=ticket,move=move,untilMs=now+120}
    return ticket,move
end

local candidate,input=H.weaponCandidate,H.weaponInput
local nativeInput=weak()
function H.weaponCandidate(p,s,style,force)
    if not owns(p,style) or nativeInput[p] then return candidate(p,s,style,force) end
    local ticket,move=find(p,s,style,force)
    if ticket then
        labels[p]=move.name
        H.previews[p]=nil
        return ticket.z,move
    end
    local z,action,variant=candidate(p,s,style,force)
    if z and action==style.actions.heatAction then labels[p]="Blade Flash" end
    return z,action,variant
end
function H.weaponInput(p,s,style,pressed)
    if not pressed or not owns(p,style) then return input(p,s,style,pressed) end
    -- Always rebuild from live targets on the key press. Preview tickets are
    -- display-only and can refer to an expired draw or an interrupted attack.
    local ticket,move=find(p,s,style,true)
    if ticket then return S.begin(p,style,move,ticket,false) end
    -- Native input queries weaponCandidate again to build its own ticket.
    nativeInput[p]=true
    local result=input(p,s,style,pressed)
    nativeInput[p]=nil
    return result
end

local ui=PY.HeatRushUI
local render=ui.renderEligibility
function ui:renderEligibility(p,active)
    if p then labels[p]=nil end
    render(self,p,active)
    local name=p and labels[p]
    if not name or active or (self.promptAlpha or 0)<=0 then return end
    local x,y=math.floor(self.width*.5),math.floor(self.height*.67+84)
    self:drawTextCentre(name,x+1,y+1,0,0,0,self.promptAlpha,UIFont.Medium)
    self:drawTextCentre(name,x,y,1,.94,.77,self.promptAlpha,UIFont.Medium)
end
return D
