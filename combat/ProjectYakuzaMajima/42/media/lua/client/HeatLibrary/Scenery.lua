-- Match the contact side of a scene to a real tile edge. Never put a
-- character across a collision boundary to simulate a fall or broken window.
if isClient() or isServer() then return end
local dagger=require "ProjectYakuza/MajimaDaggerScenes"
local PY=ProjectYakuza
local R=PY.HeatRushRules
local F={}
-- nf,nr point from the pair toward the edge in scene coordinates.
-- depth and side locate its centre relative to the starting actor, in tiles.
local function edge(kind,nf,nr,depth,side,limit)
    return {kind=kind,nf=nf,nr=nr,depth=depth,side=side,limit=limit}
end
local throw=edge("ledge",-1,0,1.40,-.80,.23)
local kick=edge("ledge",1,0,2.18,-.34,.23)
local fits={
    h2020_table90_lapel=edge("low",0,-1,.59,.22),
    h2030_table90_neck=edge("low",1,0,.85,.01),
    h5430_knock_table110=edge("high",1,0,.73,.24),
    h5460_knock_table110_back=edge("high",1,0,.61,.34),
    h2530_stick_knife_table={kind="table"},
    -- Thin posts occupy the centre of the adjacent square, half a tile
    -- past its boundary. Allow the bodies to swing around the shaft.
    h2040_pole_knock_lapel=edge("post",-1,0,.64,-.25),
    h2620_gswing_pole=edge("post",0,-1,.45,.60),
    h2120_knock_togetoge=edge("rail",1,0,1.06,-.08),
    h2130_sit_needle_holder=edge("rail",0,1,.79,.06),
    h2140_brainbuster_bench=edge("rail",-.40673664,.91354546,.72,.60),
    h2650_grail_knock=edge("rail",0,-1,1.66,.60),
    h2300_throw_window=throw,h2300_throw_window_w=throw,h2301_throw_window_w=throw,
    h23040_mjm_keritobashi=kick,h23041_mjm_keritobashi_w=kick,
    h2306_throw_window_g_c=edge("window",-1,0,1.46,-.80,.44)
}
local labels={low="a low or regular table",high="a tall table or counter",
    table="a table",post="a post or streetlamp",rail="a low fence or railing",
    window="a closed, intact window",ledge="an open drop"}
-- Post Slam's backswing needs more clearance than the first head strike.
-- Shift the pair together during that swing and recoil. This keeps the hand
-- grip, reaches the shaft at frame 36 and leaves the later fall untouched.
local function postSwing(path)
    local fitted={}
    local recoil={.235,.16,.11,.08,.05,.025,.01}
    for i,point in ipairs(path) do
        local frame=i-1
        local shift=recoil[frame-36]
        if frame>30 and frame<=36 then
            local t=(frame-30)/6
            shift=.37*t*t*(3-2*t)
        end
        fitted[i]=shift and {point[1]-shift,point[2]} or point
    end
    return fitted
end
function F.setup(m)
    local f=fits[m.scene]
    if not f or m.scenery then return end
    m.scenery=labels[f.kind]
    local motion=R.motion(m)
    if m.scene=="h2040_pole_knock_lapel" then
        motion.actor=postSwing(m.actor)
        motion.victim=postSwing(m.roles[1].path)
    end
    if not f.limit then return end
    -- Ease only the outward root travel as it approaches the boundary.
    -- The source path, lateral movement, hit frames and clips stay intact.
    local path={}
    local stop=f.depth-f.limit
    local width=.22
    for i,point in ipairs(m.roles[1].path) do
        local d=point[1]*f.nf+point[2]*f.nr-(stop-width)
        if d>0 then
            local trim=d*d/(width+d)
            path[i]={point[1]-trim*f.nf,point[2]-trim*f.nr}
        else path[i]=point end
    end
    motion.victim=path
end

local function post(sq)
    local objects=sq:getObjects()
    for i=0,objects:size()-1 do
        local sprite=objects:get(i):getSprite()
        local props=sprite and sprite:getProperties()
        if props then
            local name=props:has("CustomName") and props:get("CustomName") or ""
            if name=="Post" or name=="Pole" or name=="Fence Post" or name=="Bollard"
                    or name=="Pillar" or name=="Lamp Post" or name=="Utility Pole" then return true end
            -- Only the base of a B42 streetlight or pylon. Signs and upper
            -- segments also have the streetlight flag without a solid base.
            local id=sprite:getName() or ""
            if (string.find(id,"lighting_outdoor_01_",1,true)==1 or string.find(id,"electricity_pylon_",1,true)==1)
                    and (props:has("StopCar") or (props:has("PhysicsShape") and props:get("PhysicsShape")=="Tree")) then return true end
        end
    end
    return false
end

local function window(sq,north)
    local objects=sq:getObjects()
    for i=0,objects:size()-1 do
        local obj=objects:get(i)
        if instanceof(obj,"IsoWindow") and obj:getNorth()==north then
            return not obj:IsOpen() and not obj:isDestroyed() and not obj:isBarricaded()
        end
    end
    return false
end

local function drop(cell,x,y,level,here,other,nx,ny)
    if other then
        if other:TreatAsSolidFloor() or other:isSolid() or other:isSolidTrans()
                or here:isWallTo(other) or here:isWindowTo(other) or here:isDoorTo(other)
                or here:isHoppableTo(other) then return false end
    elseif nx<0 or ny<0 then
        -- Empty upper floors can have no IsoGridSquare. North/west edges
        -- belong to this tile. South/east walls would occupy the missing one.
        local props=here:getProperties()
        if props:has(nx<0 and IsoFlagType.collideW or IsoFlagType.collideN) then return false end
    end
    -- Missing chunks aren't drops. Confirm there is a loaded floor below.
    for depth=1,math.min(32,level+32) do
        local lower=cell:getGridSquare(x+nx,y+ny,level-depth)
        if lower and lower:TreatAsSolidFloor() then return true end
    end
    return false
end

local function match(cell,f,x,y,level,nx,ny)
    local here=cell:getGridSquare(x,y,level)
    if not here or not here:TreatAsSolidFloor() or here:isSolid() or here:isSolidTrans() then return false end
    local other=cell:getGridSquare(x+nx,y+ny,level)
    local kind=f.kind
    if kind=="ledge" then return drop(cell,x,y,level,here,other,nx,ny) end
    if not other or here:isDoorTo(other) then return false end
    if kind=="window" then
        return here:isWindowTo(other) and window((nx<0 or ny<0) and here or other,ny~=0)
    end
    if here:isWindowTo(other) then return false end
    if kind=="rail" then return here:isHoppableTo(other) end
    if here:isWallTo(other) or here:isHoppableTo(other) then return false end
    if kind=="post" then return post(other) end
    if kind=="low" then return dagger.hasTable(other,12,34) end
    if kind=="high" then return dagger.hasTable(other,33,49) end
    return false
end

local directions={{1,0},{-1,0},{0,1},{0,-1}}
-- Low rails can report a wall collision and open air can have no square.
-- Relax the .42 tile buffer only along the verified edge. R.space still
-- checks the entire route on the walkable side.
local function edgeRoom(cell,level,pose,ex,ey,nx,ny,kind)
    if kind~="rail" and kind~="ledge" then return false end
    local function clear(x,y)
        local gx,gy=math.floor(x),math.floor(y)
        local sq=cell:getGridSquare(gx,gy,level)
        if not sq then return false end
        for _,dir in ipairs(directions) do
            local dx,dy=dir[1],dir[2]
            local gap=.5+(gx+.5-x)*dx+(gy+.5-y)*dy
            if gap<.42 then
                local other=cell:getGridSquare(gx+dx,gy+dy,level)
                local aligned=dx==nx and dy==ny and (gx+.5-ex)*nx+(gy+.5-ey)*ny==-.5
                if not other then
                    if not aligned or kind~="ledge" or not drop(cell,gx,gy,level,sq,nil,dx,dy) then return false end
                elseif sq:isDoorTo(other) or sq:isWindowTo(other)
                        or sq:isWallTo(other) and not (aligned and kind=="rail" and sq:isHoppableTo(other)) then
                    return false
                end
            end
        end
        return true
    end
    for _,path in ipairs({pose.motion.actor,pose.motion.victim}) do
        for i=1,#path,4 do
            if not clear(R.point(pose,path,(i-1)/30)) then return false end
        end
        if not clear(R.point(pose,path,pose.duration)) then return false end
    end
    return true
end
local function dist2(o,x,y) return (o:getX()-x)^2+(o:getY()-y)^2 end
local function candidate(p,z,m,f,cell,x,y,level,nx,ny,best)
    local ex,ey=x+.5+.5*nx,y+.5+.5*ny
    local gap=(ex-z:getX())*nx+(ey-z:getY())*ny
    local reach=f.kind=="ledge" or f.kind=="window" or f.kind=="post" or m.scene=="h2650_grail_knock"
    if gap<=0 or gap>(reach and 1.65 or 1.1) or dist2(z,ex,ey)>(reach and 1.8 or 1.3)^2
            or (ex-p:getX())*nx+(ey-p:getY())*ny<=0 or dist2(p,ex,ey)>2.35^2 then return end
    local pose={x=ex-f.depth*nx-f.side*ny,y=ey-f.depth*ny+f.side*nx,
        fx=nx*f.nf-ny*f.nr,fy=ny*f.nf+nx*f.nr,duration=m.duration,motion=R.motion(m),move=m}
    local px,py=R.point(pose,pose.motion.actor,0)
    local zx,zy=R.point(pose,pose.motion.victim,0)
    local a,b=dist2(p,px,py),dist2(z,zx,zy)
    if a>1.05^2 or b>1.05^2 or (best and a+b>=best) or not match(cell,f,x,y,level,nx,ny) then return end
    if not PY.NetworkProtocol.path(p,ex-.15*nx,ey-.15*ny)
            or not PY.NetworkProtocol.path(p,px,py) or not PY.NetworkProtocol.path(z,zx,zy) then return end
    R.captureEntry(pose,p,z,0)
    if not R.space(p,pose) then return end
    if not R.clearance(p,pose) and not edgeRoom(cell,level,pose,ex,ey,nx,ny,f.kind) then return end
    pose.entry=nil
    if f.kind=="ledge" then
        local below=cell:getGridSquare(x+nx,y+ny,level-1)
        pose.highDrop=not (below and below:TreatAsSolidFloor())
    end
    return pose,a+b
end
function F.find(p,z,m)
    local f=fits[m.scene]
    if not f then return end
    if f.kind=="table" then return dagger.tablePose(p,z) end
    local cell=getCell()
    local x,y,level=math.floor(z:getX()),math.floor(z:getY()),math.floor(z:getZ())
    local best,score
    -- Search only edges close to the target, including the next tile out
    -- for a running kick or a throw that starts with the player's back to it.
    for _,dir in ipairs(directions) do
        local nx,ny=dir[1],dir[2]
        for along=0,1 do for across=-1,1 do
            local gx,gy=x+nx*along+ny*across,y+ny*along-nx*across
            local pose,d=candidate(p,z,m,f,cell,gx,gy,level,nx,ny,score)
            if pose then best,score=pose,d end
        end end
    end
    return best
end
return F
