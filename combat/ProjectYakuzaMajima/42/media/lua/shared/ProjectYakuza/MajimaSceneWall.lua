-- No Mercy starts on the floor, which the grab-only wall selector rejects.
-- Older API 3 builds also ignore the oblique wall normal on rear Wall Kick.
-- Use the same world convention as GrabRules, without changing either actor.
require "ProjectYakuza/HeatRushRules"
local PY=ProjectYakuza
if PY.MajimaSceneWall then return PY.MajimaSceneWall end
local R=PY.HeatRushRules
local W={}
PY.MajimaSceneWall=W
local normals={{1,0},{-1,0},{0,1},{0,-1}}
local function solid(cell,level,x,y,nx,ny)
    local gx,gy=math.floor(x),math.floor(y)
    local sq=cell:getGridSquare(gx,gy,level)
    local other=cell:getGridSquare(gx-math.abs(nx),gy-math.abs(ny),level)
    return sq and other and sq:isWallTo(other) and not sq:isDoorTo(other) and not sq:isWindowTo(other)
end
function W.present(p,pose)
    local cell=getCell()
    if not cell or not pose.wallX then return false end
    local level=math.floor(p:getZ())
    local nx,ny=pose.wallNX,pose.wallNY
    local span=pose.motion.wallSpan
    local function panel(t)
        return solid(cell,level,pose.wallX+ny*t,pose.wallY-nx*t,nx,ny)
    end
    if not span then return panel(0) end
    for t=span.min,span.max,.5 do if not panel(t) then return false end end
    return panel(span.max)
end

function W.pose(p,z,move)
    if p:isDead() or p:isOnFloor() or p:isKnockedDown() or p:isClimbing()
            or (p:getHitReaction() or "")~="" or z:isDead() or math.abs(p:getZ()-z:getZ())>.25 then return end
    local cell=getCell()
    if not cell then return end
    local paths=R.motion(move)
    local normal,depth,span=paths.wallNormal,paths.wallDepth,paths.wallSpan
    -- Rear Wall Kick starts with the victim 1.625 tiles off the wall.
    -- Its existing 660 ms entry blend covers grabs made flush to the wall.
    local victimLimit=move.grabHeat and 1.7 or 1.2
    local af,ar=R.sample(paths.actor,0)
    local vf,vr=R.sample(paths.victim,0)
    local px,py=p:getX(),p:getY()
    local zx,zy,level=z:getX(),z:getY(),math.floor(z:getZ())
    local best,score
    for _,n in ipairs(normals) do
        local nx,ny=n[1],n[2]
        local edge=nx~=0 and math.floor(zx)+(nx==1 and 1 or 0) or math.floor(zy)+(ny==1 and 1 or 0)
        local x,y=nx~=0 and edge or zx,ny~=0 and edge or zy
        local gap=(x-zx)*nx+(y-zy)*ny
        if gap<=.85 and (x-px)*nx+(y-py)*ny>0 and solid(cell,level,x,y,nx,ny) then
            local fx=nx*normal.forward-ny*normal.right
            local fy=ny*normal.forward+nx*normal.right
            -- Centre the two frame-zero roots on the pair, then try the
            -- nearest panel boundary if the swing would run past a corner.
            local u=((px+zx-fx*(af+vf)-fy*(ar+vr))*ny-(py+zy-fy*(af+vf)+fx*(ar+vr))*nx)*.5
            local aligned=math.floor(u+span.min+.5)-span.min+.04
            for _,along in ipairs({u,aligned,u-.35,u+.35}) do
                local wx,wy=nx~=0 and edge or ny*along,ny~=0 and edge or -nx*along
                local pose={x=wx-nx*depth,y=wy-ny*depth,fx=fx,fy=fy,motion=paths,duration=move.duration,
                    wallX=wx,wallY=wy,wallNX=nx,wallNY=ny}
                local ax,ay=R.point(pose,paths.actor,0)
                local tx,ty=R.point(pose,paths.victim,0)
                local da,dz=(ax-px)^2+(ay-py)^2,(tx-zx)^2+(ty-zy)^2
                if da<=1.2^2 and dz<=victimLimit^2 and (not score or da+dz<score)
                        and W.present(p,pose) and PY.NetworkProtocol.path(z,tx,ty) and R.space(p,pose) then
                    best,score=pose,da+dz
                end
            end
        end
    end
    return best
end
return W
