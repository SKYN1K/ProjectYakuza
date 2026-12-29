-- These six clips open at a distance. Start near the authored formation
-- instead of moving a melee target several tiles away during the blend.
if isClient() or isServer() then return end
require "ProjectYakuza/HeatRushRules"
local PY=ProjectYakuza
local R=PY.HeatRushRules
local E={}
local profiles={
    -- Ranges and maximum partner corrections in tiles. The extra search
    -- radius includes the partner even when the target is at maximum range.
    a60380_hact_tachibana={min=3.5,max=5.0,scan=5,partner=.85},
    a60480_hact_oda={min=2.5,max=4.0,scan=5,partner=1},
    h10200_shinada_tag={min=4.5,max=6.0,scan=7,partner=.75},
    h1495_2p_tougi={min=2.8,max=4.2,scan=5,partner=.5},
    h23310_hangeki={min=2.4,max=3.8,scan=3.8},
    h23320_finishblow={min=3.8,max=5.3,scan=5.3}
}
function E.profile(m)
    return m and profiles[m.scene]
end

function E.valid(p,z,m,pose)
    if (p:getX()-z:getX())^2+(p:getY()-z:getY())^2<E.profile(m).min^2 then return false end
    local ax,ay=R.point(pose,pose.motion.actor,0)
    local tx,ty=R.point(pose,pose.motion.victim,0)
    -- Flying Punch opens at 5.3032 tiles. Starting at 4.5 needs .402 each.
    return (ax-p:getX())^2+(ay-p:getY())^2<=.41^2 and (tx-z:getX())^2+(ty-z:getY())^2<=.41^2
        and PY.NetworkProtocol.path(p,ax,ay) and PY.NetworkProtocol.path(z,tx,ty)
end

function E.placement(p,z,m,shift)
    local profile=E.profile(m)
    if not profile then return end
    local px,py=p:getX(),p:getY()
    local x,y=z:getX()-px,z:getY()-py
    local distance=math.sqrt(x*x+y*y)
    if distance<profile.min or distance>profile.max then return end

    local paths=R.motion(m)
    local af,ar=R.sample(paths.actor,0)
    local vf,vr=R.sample(paths.victim,0)
    local f,r=vf-af,vr-ar
    local length=distance*math.sqrt(f*f+r*r)
    if length<.00001 then return end
    local fx,fy=(f*x-r*y)/length,(r*x+f*y)/length
    -- Rotate about the pair's midpoint. Halve the standard obstacle
    -- adjustments so both characters stay near their current positions.
    local angle=shift[1]*.5
    fx,fy=fx*math.cos(angle)-fy*math.sin(angle),fx*math.sin(angle)+fy*math.cos(angle)
    local mf,mr=(af+vf-shift[2])*.5,(ar+vr-shift[3])*.5
    local pose={x=px+x*.5-fx*mf-fy*mr,y=py+y*.5-fy*mf+fx*mr,
        fx=fx,fy=fy,duration=m.duration,motion=paths,move=m}
    if not E.valid(p,z,m,pose) then return end
    -- Check the same eased approach that HeatRush will capture on start.
    R.captureEntry(pose,p,z,0)
    if not R.space(p,pose) or not R.clearance(p,pose) then return end
    pose.entry=nil
    return pose
end

function E.extra(m,i,distSq,blend)
    local profile=E.profile(m)
    if not profile then return blend end
    if i~=2 or not profile.partner or distSq>profile.partner^2 then return end
    -- Keep the partner's correction near walking speed. Rising Drop has a
    -- tighter limit so restraint is established before frame 19 (633 ms).
    return math.max(blend,math.sqrt(distSq)*900)
end
return E
