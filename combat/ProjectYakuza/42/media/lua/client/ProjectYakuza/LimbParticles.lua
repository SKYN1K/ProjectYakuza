require "ProjectYakuza/WorldEffects"
require "ProjectYakuza/SparkEffects"
local PY=ProjectYakuza
local P={motes={},maxParticles=288,maxPerActor=48,serial=0}
PY.LimbParticles=P
function P.setting(value,fallback,minimum,maximum)
    if type(value)~="number"or value~=value then return fallback end
    return math.max(minimum,math.min(maximum,value))
end
function P.dispose(m)
    if m.instance then m.instance:Dispose();IsoSpriteInstance.add(m.instance);m.instance=nil end
end
function P.clear(actor)
    for i=#P.motes,1,-1 do if not actor or P.motes[i].owner==actor then P.dispose(P.motes[i]);table.remove(P.motes,i)end end
end
function P.load()
    if P.smoke then return end
    P.smoke=IsoSprite.CreateSprite(nil);P.smoke:LoadFramesNoDirPageDirect("media/textures/ProjectYakuza/ExtremeHeat","smoke",64);P.smoke:setAnimate(true)
end
function P.motion(m,t)
    local travel=(1-math.exp(-m.drag*t))/m.drag
    local curl=(m.curl or 0)*t*t
    return m.x+m.vx*travel-m.vy*curl,m.y+m.vy*travel+m.vx*curl,math.max(math.floor(m.z)+.005,m.z+m.vz*travel-.5*m.gravity*t*t)
end
function P.emit(actor,state,x,y,z,alpha)
    local style=PY.getPlayerStyle(actor)
    local config=state.config.inertia or style and style.inertialParticles
    if type(config)~="table"or alpha<.12 then return end
    local at=state.clock;local prior=state.particleSample
    state.particleSample={x=x,y=y,z=z,at=at}
    if not prior or at<=prior.at then return end
    if state.particleAt and at-state.particleAt<P.setting(config.intervalMs,45,20,200)then return end
    state.particleAt=at
    local dt=(at-prior.at)*.001
    if dt>.15 or dt<.004 then return end
    local vx,vy,vz=(x-prior.x)/dt,(y-prior.y)/dt,(z-prior.z)/dt
    local speed=math.sqrt(vx*vx+vy*vy+vz*vz)
    if speed<.15 or speed>12 then return end
    if speed>4 then local k=4/speed;vx,vy,vz=vx*k,vy*k,vz*k end
    P.load()
    local color=type(config.color)=="table"and config.color or {}
    local tint=ColorInfo.new(P.setting(color[1],1,0,1),P.setting(color[2],.65,0,1),P.setting(color[3],.68,0,1),1)
    for i=1,8 do
        local count=0;for _,m in ipairs(P.motes)do if m.owner==actor then count=count+1 end end
        if #P.motes>=P.maxParticles or count>=P.maxPerActor then
            for index,m in ipairs(P.motes)do if count<P.maxPerActor or m.owner==actor then P.dispose(m);table.remove(P.motes,index);break end end
        end
        P.serial=P.serial+1
        local m={owner=actor,style=state.style,x=x,y=y,z=z,age=0,last=getTimestampMs(),drag=2.8,gravity=.7,color=tint,opacity=math.min(.28,alpha*.32)}
        PY.SparkEffects.assign(m,P.serial*7919+at)
        local random=PY.SparkEffects.random
        m.life=170+random(m)*180;m.drag=1.6+random(m)*2.4;m.curl=(random(m)-.5)*1.4
        local inherited=.5+random(m)*.4
        m.vx=vx*inherited+(random(m)-.5)*.9;m.vy=vy*inherited+(random(m)-.5)*.9;m.vz=vz*inherited+.08+random(m)*.4
        m.scale=P.setting(config.scale,.16,.08,.5)*Core.getTileScale()*(.45+random(m)*.40)
        m.isSpark=i>2 and random(m)>.25
        if m.isSpark then m.gravity=1.5;m.opacity=m.opacity*.8
        else m.instance=PY.WorldEffects.detached(P.smoke,m.scale,.6+random(m)*.5);PY.WorldEffects.phase(m.instance,random(m)*30,.8)end
        P.motes[#P.motes+1]=m
    end
end
function P.draw(now,paused,hidden)
    for i=#P.motes,1,-1 do
        local m=P.motes[i];local actor=m.owner;local dt=math.max(0,now-m.last);m.last=now
        if not paused then m.age=m.age+dt end
        local style=PY.getPlayerStyle(actor)
        if m.age>=m.life or actor:isDead()or not PY.isEquipped(actor)or not style or style.id~=m.style or actor:getModData().ProjectYakuzaHitEffectsDisabled or actor:isOnFloor()or actor:getHitReaction()~=""then P.dispose(m);table.remove(P.motes,i)
        elseif not hidden then
            local t=m.age*.001;local k=m.age/m.life;local x,y,z=P.motion(m,t);local alpha=m.opacity*(1-k)^1.7
            if m.isSpark then PY.SparkEffects.render(m,x,y,z,m.scale*.55,m.angle+m.spin*t,alpha,m.color,0)
            elseif PY.WorldEffects.ready(m.instance)then
                if not paused then P.smoke:update(m.instance)end
                local scale=m.scale*(1+.4*k);m.instance:setScale(scale,scale);m.instance:SetAlpha(alpha);m.instance:SetTargetAlpha(alpha)
                SpriteRenderer.instance:setDoAdditive(false);m.instance:render(actor,x,y,z,IsoDirections.N,0,-32*scale,m.color)
            end
        end
    end
end
