-- Door Slamming needs a real animated passenger door. Keep locks, inventory,
-- damage and the vehicle's logical open/closed state under the game's control.
if isClient() or isServer() then return end
require "ProjectYakuza/HeatRushRules"
local cars=require "HeatLibrary/KI5Cars"
local PY=ProjectYakuza
local R=PY.HeatRushRules
local D={}
local fits={
    h11060_kyougeki={nf=-.60,nr=.80,f=-.769253,r=.410560,
        events={{17,"Open"},{35,"Opened"},{43,"Close"},{47,"hit"},{49,"Open"},{67,"Opened"},{102,"Close"},{108,"hit"}}},
    h11065_kyougeki={nf=-.979804,nr=.199960,f=-.759007,r=.431697,
        events={{5,"Open"},{23,"Opened"},{65,"Close"},{71,"hit"},{73,"Open"},{91,"Opened"},{113,"Close"},{120,"hit"}}}
}
-- R32 door travel spans 19 source frames. Closing runs in reverse at 1.5x.
-- Align the moving window with the victim, and finish closing before reopening.
local r32={
    h11060_kyougeki={aft=.69,events={{10,"Open"},{28,"Opened"},{41,"Close"},{47,"hit"},{54,"Open"},{72,"Opened"},{101,"Close"},{108,"hit"}}},
    h11065_kyougeki={aft=.63,events={{0,"Open"},{18,"Opened"},{63,"Close"},{71,"hit"},{76,"Open"},{94,"Opened"},{113,"Close"},{120,"hit"}}}
}
local function skyline(v)
    local name=v:getScript():getFullName()
    return name=="Base.92nissanGTR" or name=="Base.92nissanGTRlhd"
end
local across={DoorFrontLeft="DoorFrontRight",DoorFrontRight="DoorFrontLeft",
    DoorRearLeft="DoorRearRight",DoorRearRight="DoorRearLeft"}
local function supported(v)
    if not v or v:isRemovedFromWorld() or v:getDriver() or math.abs(v:getCurrentSpeedKmHour())>.5 then return false end
    local script=v:getScript()
    local id=script and cars[script:getFullName()]
    if not id then return false end
    local mods=getActivatedMods()
    return mods:contains(id) or mods:contains("\\"..id)
end
local function usable(v,part,seat)
    if not part or not across[part:getId()] or not part:getInventoryItem()
            or part:getCondition()<=0 or v:getCharacter(seat) then return false end
    local door=part:getDoor()
    return door and not door:isLocked() and not door:isOpen()
        and part:getAnimById("Open") and part:getAnimById("Close")
end
local function dist2(o,x,y) return (o:getX()-x)^2+(o:getY()-y)^2 end
local function center(v,part)
    local area=part and part:getArea()
    if area and v:getScript():getAreaById(area) then return v:getAreaCenter(area) end
end
local function reachable(p,z,v,seat,cx,cy)
    return math.abs(v:getZ()-p:getZ())<.5 and dist2(p,cx,cy)<=1.4^2 and dist2(z,cx,cy)<=1.25^2
        and not v:isEnterBlocked(p,seat) and PY.NetworkProtocol.path(p,cx,cy) and PY.NetworkProtocol.path(z,cx,cy)
end
local function candidate(p,z,m,v,seat,part)
    if not usable(v,part,seat) then return end
    local c=center(v,part)
    if not c then return end
    local cx,cy=c:getX(),c:getY()
    if not reachable(p,z,v,seat,cx,cy) then return end
    local opposite=center(v,v:getPartById(across[part:getId()]))
    if not opposite then return end
    -- The opposing seat areas give an inward normal even on a diagonal road.
    local nx,ny=opposite:getX()-cx,opposite:getY()-cy
    local width=math.sqrt(nx*nx+ny*ny)
    if width<1 then return end
    nx,ny=nx/width,ny/width
    local inset=(width-v:getScript():getExtents():x())*.5
    if inset<0 or inset>1 then return end
    local dx,dy=cx+nx*inset,cy+ny*inset
    if (p:getX()-dx)*nx+(p:getY()-dy)*ny>0 or (z:getX()-dx)*nx+(z:getY()-dy)*ny>0 then return end
    local profile
    if skyline(v) then
        -- A coupe's rear passengers share the front doors. Determine the
        -- hinge direction from the vehicle, independent of the driver seat.
        local front,back=v:getAreaCenter("Engine"),v:getAreaCenter("TruckBed")
        if not front or not back then return end
        local along=(front:getY()-back:getY())*nx-(front:getX()-back:getX())*ny
        if math.abs(along)<1 then return end
        local scene=along>0 and "h11060_kyougeki" or "h11065_kyougeki"
        m=PY.MajimaScenePlayer.byScene[scene]
        if not m then return end
        profile=r32[scene]
        local aft=along>0 and profile.aft or -profile.aft
        dx,dy=dx+ny*aft,dy-nx*aft
    end
    -- Each clip has a different orientation. Anchor its measured contact
    -- plane to the body side, keeping both character roots outside the car.
    local fit=fits[m.scene]
    local fx,fy=fit.nf*nx-fit.nr*ny,fit.nr*nx+fit.nf*ny
    local pose={fx=fx,fy=fy,x=dx-fx*fit.f-fy*fit.r,y=dy-fy*fit.f+fx*fit.r,
        duration=m.duration,motion=R.motion(m)}
    local tx,ty=R.point(pose,pose.motion.victim,0)
    local a,b=dist2(p,pose.x,pose.y),dist2(z,tx,ty)
    if a>1.3^2 or b>1.3^2 or not PY.NetworkProtocol.path(z,tx,ty)
            or not R.space(p,pose) or not R.clearance(p,pose) then return end
    return {vehicle=v,seat=seat,part=part,item=part:getInventoryItem(),cx=cx,cy=cy,
        pose=pose,score=a+b,move=m,events=profile and profile.events or fit.events,index=1}
end
-- Build 42.23 exposes the cell's vehicles as a Set. Use the same square
-- lookup as the vehicle menu, once per preview even in a crowd.
function D.nearby(p)
    local cell=getCell()
    local px,py,level=math.floor(p:getX()),math.floor(p:getY()),math.floor(p:getZ())
    local seen,vehicles={},{}
    for y=py-3,py+3 do
        for x=px-3,px+3 do
            local sq=cell:getGridSquare(x,y,level)
            local v=sq and sq:getVehicleContainer()
            if v and not seen[v] then
                seen[v]=true
                if dist2(p,v:getX(),v:getY())<=36 and supported(v) then
                    vehicles[#vehicles+1]=v
                end
            end
        end
    end
    return vehicles
end
function D.find(p,z,m,vehicles)
    if not fits[m.scene] then return end
    local best
    for _,v in ipairs(vehicles) do
        local n=v:getMaxPassengers()
        if skyline(v) then n=math.min(2,n) end
        for seat=0,n-1 do
            local fit=candidate(p,z,m,v,seat,v:getPassengerDoor(seat))
            if fit and (not best or fit.score<best.score) then best=fit end
        end
    end
    return best
end
function D.valid(d,p,z,starting)
    if not d then return false end
    local v=d.vehicle
    if not supported(v) or v:getPassengerDoor(d.seat)~=d.part
            or not usable(v,d.part,d.seat) or d.item~=d.part:getInventoryItem() then return false end
    local c=center(v,d.part)
    if not c or (c:getX()-d.cx)^2+(c:getY()-d.cy)^2>.08^2 then return false end
    return not starting or (reachable(p,z,v,d.seat,d.cx,d.cy) and R.validTarget(p,z)
        and R.space(p,d.pose) and R.clearance(p,d.pose))
end
function D.update(d,p,t)
    local event=d.events[d.index]
    while event and t*30+.001>=event[1] do
        local eventName=event[2]
        if eventName=="hit" then
            d.vehicle:playPartSound(d.part,p,"Close")
        elseif eventName=="Opened" then
            -- B42 resets a finished clip from the logical door flag. Hold the
            -- static open pose until the swing back, without changing that flag.
            if d.open and d.part:getAnimById("Opened") then
                d.vehicle:playPartAnim(d.part,"Opened")
            end
        else
            d.vehicle:playPartAnim(d.part,eventName)
            d.open=eventName=="Open"
            if d.open then d.vehicle:playPartSound(d.part,p,"Open") end
        end
        d.index=d.index+1
        event=d.events[d.index]
    end
end
function D.finish(d)
    if not d or not d.open then return end
    d.open=false
    local v=d.vehicle
    if not v:isRemovedFromWorld() and v:getPassengerDoor(d.seat)==d.part
            and d.part:getInventoryItem()==d.item and d.part:getDoor() and not d.part:getDoor():isOpen() then
        v:playPartAnim(d.part,d.part:getAnimById("Closed") and "Closed" or "Close")
    end
end
return D
