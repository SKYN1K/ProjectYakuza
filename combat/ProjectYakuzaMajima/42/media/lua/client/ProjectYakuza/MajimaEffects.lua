require "Majima_Style"
require "ProjectYakuza/MajimaPalette"
require "ProjectYakuza/MajimaLimbEffects"
require "ProjectYakuza/AttackEffects"
require "ProjectYakuza/HitEffects"
local PY=ProjectYakuza
if PY.MajimaEffects then return end
local F=PY.AttackEffects
local P=PY.MajimaPalette
local M={tails={},maxTails=8,maxPerActor=2}
PY.MajimaEffects=M
local retire=F.retire
local drawHistory=F.drawHistory
local draw=F.draw
local syncHook=F.syncHook
local clear=F.clear
local clearAll=F.clearAll
local drawLimb=F.drawLimb
local hit=F.hit
function M.owns(s)return s and s.style=="majima.mad_dog"end
function M.valid(p,s)
    local style=p and PY.getPlayerStyle(p)
    return p and not p:isDead()and PY.isEquipped(p)and style and style.id==s.style
        and not p:getModData().ProjectYakuzaHitEffectsDisabled and not p:isOnFloor()and p:getHitReaction()==""
        and(not p.getSquare or p:getSquare()~=nil)
end
function M.clear(p)
    for i=#M.tails,1,-1 do
        local s=M.tails[i]
        if not p or s.owner==p then F.dispose(s);table.remove(M.tails,i)end
    end
    if M.legacyClear then M.legacyClear(p)end
end
function M.fade(age,life)
    local t=math.max(0,math.min(1,age/life))
    return 1-t*t*(3-2*t)
end
function M.duration(s)
    local value=s.config and s.config.trailMs or P.trailMs
    return math.max(160,math.min(280,tonumber(value)or P.trailMs))
end
function F.retire(p,s)
    if not M.owns(s)then return retire(p,s)end
    if not s.lastEmission and s.majimaLast then
        s.lastEmission=s.majimaLast.emission;s.lastColor=s.majimaLast.color;s.lastWeight=s.majimaLast.weight
        s.historyCount=s.majimaLast.historyCount
    end
    local now=getTimestampMs()
    if not isGamePaused()then s.clock=s.clock+math.max(0,now-s.last)end
    s.last=now
    if s.lastEmission and s.points and s.joints and s.track and s.track.limb and s.clock-s.lastEmission<M.duration(s)and M.valid(p,s)then
        F.dispose(s,true)
        for i=27,38 do local point=s.points[i];if point and point.instance then point.instance:Dispose();IsoSpriteInstance.add(point.instance);point.instance=nil end end
        local count=0;for _,tail in ipairs(M.tails)do if tail.owner==p then count=count+1 end end
        if #M.tails>=M.maxTails or count>=M.maxPerActor then
            for i,tail in ipairs(M.tails)do if count<M.maxPerActor or tail.owner==p then F.dispose(tail);table.remove(M.tails,i);break end end
        end
        s.owner=p;s.majimaLimb=s.track.limb;s.majimaRoot={p:getX(),p:getY(),p:getZ()}
        M.tails[#M.tails+1]=s
    else F.dispose(s)end
    F.syncHook()
end
function M.follow(p,s)
    local best,bestTime,bestWeight,bestRank
    local root=s.majimaRoot
    local moving=(p:getX()-root[1])^2+(p:getY()-root[2])^2>.000001
    -- Resolve once per carried tail and frame; the scan has a fixed 8 x 16 bound.
    for layer=0,7 do
        for slot=0,15 do
            local name=p:dbgGetAnimTrackName(layer,slot)
            if not name or name==""then break end
            local track=PY.AttackTracks[name.."_"..s.majimaLimb]
            local allowed=track and track.majimaCarry~=false
            if track and track.majimaCarry=="base"then allowed=layer==0 and not moving end
            local weight=allowed and p:dbgGetAnimTrackWeight(layer,slot)or 0
            local rank=(name=="Majima_MadDog_Idle"or name=="Majima_MadDog_IdleRelaxed")and 0 or 1
            if allowed and weight>=.05 and(not bestRank or rank>bestRank or rank==bestRank and weight>=bestWeight)then
                best=track;bestTime=p:dbgGetAnimTrackTime(layer,slot);bestWeight=weight;bestRank=rank
            end
        end
    end
    if best then
        s.track=best;s.time=bestTime
        F.worldJoints(p,s,bestTime,F.pose(p,s,bestTime))
    else
        local prior=s.majimaRoot;local dx,dy,dz=p:getX()-prior[1],p:getY()-prior[2],p:getZ()-prior[3]
        for i=1,9,3 do s.joints[i]=s.joints[i]+dx;s.joints[i+1]=s.joints[i+1]+dy;s.joints[i+2]=s.joints[i+2]+dz end
    end
    s.majimaRoot={p:getX(),p:getY(),p:getZ()}
end
function F.drawHistory(p,s,animate)
    if not M.owns(s)then return drawHistory(p,s,animate)end
    if not s.lastEmission or not s.points or not s.lastColor then return end
    s.majimaStrength=math.max(s.majimaStrength or 0,s.lastWeight or 0)
    local fade=M.fade(s.clock-s.lastEmission,M.duration(s))
    if fade<=.001 then return end
    local renderer=SpriteRenderer.instance;local previous=renderer:getDoAdditive()
    for i=15,26 do
        local point=s.points[i]
        if point and point.instance and PY.WorldEffects.ready(point.instance)then
            local t=((i-15)%12)/11;local x,y,z=F.coatPoint(s.joints,t);local cx,cy,cz=x,y,z
            if F.historyPose(s,s.clock-6-(i%6)*5,s.scratch)then x,y,z=F.coatPoint(s.scratch,t)end
            local dx,dy,dz=x-cx,y-cy,z-cz;local sx,sy=(dx-dy)*32,(dx+dy)*16-dz*96
            local distance=math.sqrt(sx*sx+sy*sy);local tether=i>26 and 4 or 2
            if distance>tether then local k=tether/distance;x=cx+dx*k;y=cy+dy*k;z=cz+dz*k end
            local ox,oy,oz,pulse=F.swirl(s,i,t,s.clock,1)
            F.resize(point,(.90+.18*pulse)*(1-.35*t*t)*(.40+.60*fade))
            if animate and point.animated then point.sprite:update(point.instance)end
            local alpha=.075*fade*pulse*s.majimaStrength
            point.instance:SetAlpha(alpha);point.instance:SetTargetAlpha(alpha);point.alpha=alpha
            renderer:setDoAdditive(false)
            point.instance:render(p,x+ox,y+oy,z+oz,IsoDirections.N,0,-point.height*point.scale/2-F.coatOffset(),s.lastColor)
        end
    end
    renderer:setDoAdditive(previous)
end
function F.drawLimb(p,s,...)
    if M.owns(s)then
        s.config.trailMs=P.trailMs
        local time,window,paused,hidden,trackName=...
        local nextTrack=window and PY.AttackTracks[trackName or window.track]
        if s.points and s.windowRef and nextTrack and nextTrack.limb~=s.track.limb then
            -- A paired scene may change the striking limb without starting a
            -- new action. Give its previous limb the same bounded fade tail.
            local old={};for key,value in pairs(s)do old[key]=value end
            old.secondary=nil;F.retire(p,old)
            s.points=nil;s.joints={};s.scratch={};s.history={};s.historyHead=0;s.historyCount=0
            for i=1,F.historySize do s.history[i]={}end
            s.windowRef=nil;s.lastEmission=nil;s.recordedAt=nil;s.majimaLast=nil;s.majimaStrength=nil;s.majimaLimb=nil
        end
        for i=12,14 do if s.points and s.points[i]then s.points[i].additive=false end end
    end
    local result=drawLimb(p,s,...)
    if M.owns(s)then
        for i=12,14 do if s.points and s.points[i]then s.points[i].additive=false end end
        if s.lastEmission then
            s.majimaLast={emission=s.lastEmission,color=s.lastColor,weight=math.max(s.lastWeight or 0,s.majimaStrength or 0),historyCount=s.historyCount}
        elseif s.majimaLast and s.clock-s.majimaLast.emission<M.duration(s)then
            s.lastEmission=s.majimaLast.emission;s.lastColor=s.majimaLast.color;s.lastWeight=s.majimaLast.weight
            s.historyCount=s.majimaLast.historyCount
            s.majimaLimb=s.majimaLimb or s.track.limb
            s.majimaRoot=s.majimaRoot or {p:getX(),p:getY(),p:getZ()}
            if not isGamePaused()then M.follow(p,s)end
            F.drawHistory(p,s,false)
        end
    end
    return result
end
function F.hit(p,...)
    local burst=hit(p,...)
    if type(burst)=="table"and M.owns(burst)then
        burst.life=math.min(360,burst.life+60)
        M.smokeColor=M.smokeColor or ColorInfo.new(P.smoke[1],P.smoke[2],P.smoke[3],1)
        burst.smokeColor=M.smokeColor
        for _,point in ipairs(burst.points)do
            point.majimaGain=.45
            -- The framework's generic white crosshair disc is not source flame.
            if point.flash then point.delay=burst.life+1 end
        end
    end
    return burst
end
function F.draw()
    for p,s in pairs(F.states)do if M.owns(s)and not M.valid(p,s)then F.clear(p)end end
    for i=#F.bursts,1,-1 do local b=F.bursts[i];if M.owns(b)and not M.valid(b.owner,b)then F.dispose(b);table.remove(F.bursts,i)end end
    local particles=PY.LimbParticles
    for i=#particles.motes,1,-1 do
        local m=particles.motes[i]
        if M.owns(m)and m.owner.getSquare and not m.owner:getSquare()then particles.dispose(m);table.remove(particles.motes,i)end
    end
    draw()
    local now=getTimestampMs();local paused=isGamePaused()
    local hidden=ISWorldMap_instance and ISWorldMap_instance:isVisible()or PY.VisualStability and not PY.VisualStability.ready()or false
    for i=#M.tails,1,-1 do
        local s=M.tails[i];local p=s.owner;local dt=math.max(0,now-s.last);s.last=now
        if not paused then s.clock=s.clock+dt end
        local root=s.majimaRoot
        if not M.valid(p,s)or s.clock-s.lastEmission>=M.duration(s)or(p:getX()-root[1])^2+(p:getY()-root[2])^2>1 or math.abs(p:getZ()-root[3])>.5 then
            F.dispose(s);table.remove(M.tails,i)
        else
            if not paused then M.follow(p,s)end
            if not hidden then F.drawHistory(p,s,not paused)end
        end
    end
    F.syncHook()
end
function F.syncHook()
    if #M.tails==0 then return syncHook()end
    if not F.hooked then Events.OnTick.Add(F.tick);Events.OnPostRender.Add(F.render);F.hooked=true end
end
function F.clear(p)M.clear(p);return clear(p)end
function F.clearAll()M.clear();return clearAll()end
PY.on("styleChanged",M.clear)
Events.OnSave.Add(function()M.clear()end)
Events.OnMainMenuEnter.Add(function()M.clear()end)
Events.OnGameStart.Add(function()M.clear()end)
local sparks=PY.SparkEffects
local renderSpark=sparks.render
function sparks.render(point,x,y,z,scale,angle,alpha,color,drop)
    return renderSpark(point,x,y,z,scale,angle,alpha*(point.majimaGain or 1),color,drop)
end
local fly=sparks.fly
function sparks.fly(point,p,clock,x,y,z,scale,alpha,color,drop)
    local style=PY.getPlayerStyle(p)
    if style and style.id=="majima.mad_dog"then
        point.majimaGain=.45
        M.hitColor=M.hitColor or ColorInfo.new(P.hit[1],P.hit[2],P.hit[3],1)
        color=M.hitColor
    end
    return fly(point,p,clock,x,y,z,scale,alpha,color,drop)
end
-- Guard feedback has a separate framework fallback path. Keep its real
-- sparks, omit the same hard disc, and tint only its owned sprite instances.
local legacy=PY.HitEffects
local spawnLegacy,updateLegacy=legacy.spawn,legacy.update
M.legacyInstances=setmetatable({}, {__mode="k"})
local function releaseLegacy(b)
    for _,e in ipairs(b.emitters)do
        M.legacyInstances[e.instance]=nil;e.instance:Dispose();IsoSpriteInstance.add(e.instance);e.slot.busy=false
    end
end
function M.legacyClear(p)
    for i=#legacy.bursts,1,-1 do local b=legacy.bursts[i]
        if b.majimaTuned and(not p or b.player==p)then releaseLegacy(b);table.remove(legacy.bursts,i)end
    end
    if #legacy.bursts==0 then updateLegacy()end
end
function legacy.spawn(p,...)
    local result=spawnLegacy(p,...)
    local style=PY.getPlayerStyle(p)
    if not style or style.id~="majima.mad_dog"then return result end
    for i=#legacy.bursts,1,-1 do local b=legacy.bursts[i]
        if b.player==p and not b.majimaTuned then
            b.majimaTuned=true
            for j=#b.emitters,1,-1 do local e=b.emitters[j]
                if e.point.path=="media/textures/ProjectYakuza/HitGlint.png"then
                    e.instance:Dispose();IsoSpriteInstance.add(e.instance);e.slot.busy=false;table.remove(b.emitters,j)
                else M.legacyInstances[e.instance]=p end
            end
            if #b.emitters==0 then table.remove(legacy.bursts,i)end
        end
    end
    if #legacy.bursts==0 then updateLegacy()end
    return result
end
function legacy.update()
    for i=#legacy.bursts,1,-1 do local b=legacy.bursts[i]
        if b.majimaTuned and not M.valid(b.player,{style="majima.mad_dog"})then releaseLegacy(b);table.remove(legacy.bursts,i)end
    end
    return updateLegacy()
end
local centered=PY.WorldEffects.renderCentered
function PY.WorldEffects.renderCentered(p,instance,height,scale,x,y,color,ax,ay,az)
    local owner=M.legacyInstances[instance]
    if not owner then return centered(p,instance,height,scale,x,y,color,ax,ay,az)end
    if not M.valid(owner,{style="majima.mad_dog"})then return end
    M.hitColor=M.hitColor or ColorInfo.new(P.hit[1],P.hit[2],P.hit[3],1)
    local alpha,target=instance:getAlpha(),instance:getTargetAlpha()
    instance:SetAlpha(alpha*.45);instance:SetTargetAlpha(target*.45)
    local ok,err=pcall(centered,p,instance,height,scale,x,y,M.hitColor,ax,ay,az)
    instance:SetAlpha(alpha);instance:SetTargetAlpha(target)
    if not ok then error(err)end
end
