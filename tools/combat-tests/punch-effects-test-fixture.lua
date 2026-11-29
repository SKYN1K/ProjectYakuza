require=function()end
local function any(t)for _ in pairs(t)do return true end;return false end
local count=0
local function check(v,m)count=count+1;assert(v,m)end
local function near(a,b)return math.abs(a-b)<.00002 end
local clock,paused=1000,false
getTimestampMs=function()return clock end
isGamePaused=function()return paused end
local function event()local e={hooks={}};function e.Add(f)e.hooks[f]=true end;function e.Remove(f)e.hooks[f]=nil end;return e end
Events={OnPlayerUpdate=event(),OnTick=event(),OnPostRender=event(),OnSave=event(),OnMainMenuEnter=event(),OnGameStart=event()}
Core={getTileScale=function()return 2 end}
IsoDirections={N=0}
ColorInfo={new=function(r,g,b,a)return {r=r,g=g,b=b,a=a}end}
local sparkDraws={};local sparkRenders={};local ribbonMode=false
IsoUtils={XToScreenExact=function(x,y,z)return (x-y)*64 end,YToScreenExact=function(x,y,z)return(x+y)*32-z*192 end}
local additive=true
SpriteRenderer={instance={getDoAdditive=function()return additive end,setDoAdditive=function(_,v)additive=v end}}
function SpriteRenderer.instance:renderPoly(texture,x1,y1,x2,y2,x3,y3,x4,y4,r,g,b,a)
 check(texture and a>=0 and a<=(ribbonMode and .65 or .32),'rotated spark uses a ready original texture with restrained opacity')
 sparkDraws[#sparkDraws+1]={texture=texture,x1=x1,y1=y1,x2=x2,y2=y2,x3=x3,y3=y3,x4=x4,y4=y4,alpha=a,additive=additive,r=r,g=g,b=b}
end
local allocated,disposed,updated,draws=0,0,0,{}
local spriteCreates=0
local failRender=false
local function centre(d)
 local x,y,z=d.x-d.rootX,d.y-d.rootY,d.z-d.rootZ
 return (x-y)*64-d.ox,(x+y)*32-z*192-d.oy-d.height*d.scale/2
end

local function instance()
 allocated=allocated+1
 return {setScale=function(s,x,y)s.xScale=x;s.scale=y end,setFrameSpeedPerFrame=function()end,SetAlpha=function(s,v)s.alpha=v end,SetTargetAlpha=function()end,
 Dispose=function(s)check(not s.disposed,'no double disposal');s.disposed=true;disposed=disposed+1 end,
 render=function(s,p,x,y,z,d,ox,oy,col)
  if failRender then error('injected render failure')end
  if s.sprite.texture and s.sprite.texture.width==64 and s.sprite.height==128 then s.xScale=2;s.scale=2 end
  draws[#draws+1]={instance=s,p=p,x=x,y=y,z=z,ox=ox,oy=oy,color=col,alpha=s.alpha,scale=s.scale,xScale=s.xScale,width=s.sprite.texture and s.sprite.texture.width,height=s.sprite.height,additive=additive,rootX=p:getX(),rootY=p:getY(),rootZ=p:getZ()}
 end}
end
IsoSprite={CreateSprite=function()
 spriteCreates=spriteCreates+1
 local s={height=64}
 function s:LoadFramesNoDirPageSimple(path)
  self.height=string.find(path,'ChargeSpark')and 32 or (string.find(path,'e_j_0073')or string.find(path,'e_j_0332')or string.find(path,'e_n_5001'))and 128 or 64
  local width=string.find(path,'e_j_0332')and 128 or string.find(path,'e_j_0361')and 32 or self.height==32 and 32 or 64
  self.texture={width=width,getHeight=function()return s.height end,setWidth=function(t,w)t.width=w end}
 end
 function s:getTextureForFrame()return self.texture end
 function s:LoadFramesNoDirPageDirect(path,kind)self.height=kind=='smoke'and 64 or 32;self.texture={width=self.height,getHeight=function()return s.height end}end
 function s:setAnimate()end
 function s:update()updated=updated+1 end
 return s
end}
IsoSpriteInstance={add=function()end,get=function(sprite)local i=instance();i.sprite=sprite;return i end}
local function actor()
 local a={dead=false,equipped=true,reaction='',floor=false,md={},angle=0,time=0,weight=1,localPlayer=true,lookup=0,empty=false,x=0,y=0,z=0}
 function a:isDead()return self.dead end
 function a:isLocalPlayer()return self.localPlayer end
 function a:isOnFloor()return self.floor end
 function a:getHitReaction()return self.reaction end
 function a:getModData()return self.md end
 function a:getAnimAngleRadians()return self.angle end
 function a:getShoulderTwist()return self.twist or 0 end
 function a:getX()return self.x end;function a:getY()return self.y end;function a:getZ()return self.z end
 function a:getOffsetX()return 0 end;function a:getOffsetY()return 0 end
 function a:getAttachedAnimSprite()return {remove=function()end}end
 function a:dbgGetAnimTrackName(layer,slot)
  self.lookup=self.lookup+1
  if self.empty then return '' end
  if layer==0 and slot==0 and self.baseClip then return self.baseClip end
  if layer==1 and slot==0 then return 'Idle' end
  if layer==1 and slot==1 then return self.clip or 'ProjectYakuza_DD_Light01' end
  return ''
 end
 function a:dbgGetAnimTrackTime(layer)if layer==0 and self.baseClip then return self.baseTime or 0 end;return self.time end
 function a:dbgGetAnimTrackWeight(layer)if layer==0 and self.baseClip then return 1 end;return self.weight end
 return a
end
local style={id='dragon_of_dojima',sounds={punchSwing='OriginalWhoosh'}}
local combo={active=true,multiHitToken={}}
local p=actor()
ProjectYakuza={listeners={},WorldEffects={attach=function()return instance()end},
 getPlayerStyle=function(who)return who.style or style end,isEquipped=function(who)return who.equipped end,stateFor=function()return combo end,
 isStyleToken=function()return false end,Heat={isExtreme=function(who)return who.extreme or false end,config={extremeSpeed=1.15}},HeatActivation={active={}}}
function ProjectYakuza.on(name,fn)local listeners=ProjectYakuza.listeners;listeners[name]=listeners[name] or {};table.insert(listeners[name],fn)end
local function emit(name,...)for _,f in ipairs(ProjectYakuza.listeners[name] or {})do f(...)end end
do local _="ProjectYakuzaFixture:WORLD" end
do local _="ProjectYakuzaFixture:SPARKRENDER" end
local nativeSparkRender=ProjectYakuza.SparkEffects.render
ProjectYakuza.SparkEffects.render=function(point,x,y,z,scale,angle,alpha,color,drop)sparkRenders[#sparkRenders+1]={point=point,x=x,y=y,z=z,angle=angle,drop=drop};return nativeSparkRender(point,x,y,z,scale,angle,alpha,color,drop)end
do local _="ProjectYakuzaFixture:TRACKS" end
do local _="ProjectYakuzaFixture:CATALOG" end
do local _="ProjectYakuzaFixture:PARENTTRACKS" end
do local _="ProjectYakuzaFixture:PARENTPREDICTION" end
local effectWarmups={}
ProjectYakuza.TextureWarmup={add=function(key,fn)effectWarmups[#effectWarmups+1]=fn end}
do local _="ProjectYakuzaFixture:EFFECTS" end
local F=ProjectYakuza.AttackEffects
for _,warm in ipairs(effectWarmups)do warm()end
local warmedSprites=spriteCreates;F.loadContacts()
check(#effectWarmups==2 and allocated==0 and spriteCreates==warmedSprites and F.smoke and F.flash and F.streak,'limb/contact sprite setup is warmed once without showing or allocating live effects')
check(ProjectYakuza.AttackTracks.dd_light_01==nil,'obsolete duplicate first-light numeric track is not loaded')
local track=ProjectYakuza.AttackTracks.dd_trail_light01_1
local move={animation=track.animation,duration=.625,impact=.2,attackEffects={track='dd_trail_light01_1',from=2/30,to=14/30,swingFrame=3,verticalOffset=2.5}}
style.lightAttacks={move}
check(not F.hooked and not any(Events.OnTick.hooks),'idle has no tick/render effects')
local nativeProjection="ProjectYakuzaFixture:PROJECTION"
for i=0,7 do
 local x,y,wx,wy,wz=F.project(.1,.65,-.4,i*math.pi/4,2)
 check(near(x,nativeProjection[i+1][1])and near(y,nativeProjection[i+1][2]),'native eight-facing model/world/screen projection')
 check(near(wx,nativeProjection[i+1][3])and near(wy,nativeProjection[i+1][4])and near(wz,nativeProjection[i+1][5]),'native limb-height projection')
end
local renderProjection="ProjectYakuzaFixture:MODELPROJECTION"
for i=0,15 do
 local x,y=F.project(.1,.65,-.4,i*math.pi/8,2)
 check(math.abs(x-renderProjection[i+1][1])<.0001 and math.abs(y-renderProjection[i+1][2])<.0001,'effect uses the native bone/world projection without an added camera translation')
end
for i=0,30 do
 for bone=1,4 do
  local x,y,z=F.sample(track,i/30,bone);local row=bone==4 and track.upperFrames[i*4+1]or track.frames[i*4+1];local n=bone==4 and 0 or (bone-1)*3
  check(near(x,row[n+1])and near(y,row[n+2])and near(z,row[n+3]),'exact imported shoulder/elbow/hand/knuckle sample')
 end
end
local x,y,z=F.sample(track,26.5/120,4)
check(near(x,(track.upperFrames[27][1]+track.upperFrames[28][1])/2),'shoulder source is interpolated at subframes')
F.start(p,style,1,{animation='Other'});check(not F.states[p],'unconfigured moves remain unchanged')
emit('lightAttackStarted',p,style,1,move);check(F.states[p]and F.hooked and allocated==0,'allocation waits for actual clip window')
p.time=.04;F.tick();F.render();check(allocated==0 and #draws==0,'no particles before source window')
p.time=.2;F.tick();F.render()
check(allocated==48 and #F.states[p].points==48,'limb coating and lingering trails have a fixed forty-eight-sprite budget')
local masked="ProjectYakuzaFixture:NATIVEMASK"
local testedState=F.states[p];local beforeTime=p.time
for facing=0,7 do
 p.baseClip=masked.base;p.baseTime=masked.baseTime;p.time=masked.time;p.angle=facing*math.pi/4
 F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
 local expected={masked.points[1],masked.points[2],{}}
 for axis=1,3 do expected[3][axis]=masked.points[3][axis]+(masked.points[4][axis]-masked.points[3][axis])*.35 end
 for point=1,3 do
  local model=expected[point];local _,_,x,y,z=F.project(model[1],model[2],model[3],p.angle,1);local start=(point-1)*3
  check(math.abs(testedState.joints[start+1]-p.x-x)<.00006 and math.abs(testedState.joints[start+2]-p.y-y)<.00006 and math.abs(testedState.joints[start+3]-p.z-z)<.00006,'rendered first punch uses the actual native standing-pose parent in every facing')
 end
end
p.baseClip=nil;p.baseTime=nil;p.time=beforeTime;p.angle=0;F.tick();draws={};sparkDraws={};sparkRenders={};F.render()

for _,d in ipairs(draws)do if d.width==65 then check(near(d.xScale*65,d.scale*64)and d.scale<.27,'64x128 wisp bypasses native automatic 2x scaling without stretching pixels')end end
check(#draws>=14 and additive,'contiguous coat and inner arm layers draw, restoring renderer state')
local wispTexture=F.states[p].points[12].texture;wispTexture.width=64;draws={};sparkDraws={};sparkRenders={};F.render()
check(wispTexture.width==65 and F.states[p].points[12].instance.scale<.27,'texture readiness or reload cannot restore automatic enlargement')
check(near(F.states[p].points[1].baseScale,.22*Core.getTileScale()*1.10)and near(F.states[p].points[15].baseScale,F.outerScale*Core.getTileScale()*1.10),'inner and outer swing smoke are exactly ten percent larger before animated breathing')
local tipJoints={0,0,0,.1,0,0,.4,0,0}
local tipX,tipY,tipZ=F.coatPoint(tipJoints,1);local contactX=F.armPoint(tipJoints,1)
check(near(tipX,.43)and near(contactX,.4)and tipY==0 and tipZ==0,'smoke extends three centimetres past the hand without shifting the actual impact anchor')
check(F.states[p].points[1].scale<=.72 and F.states[p].points[15].scale<.69,'wider visible core stays inside a larger smoke layer')
local glow,smoke=false,false;for _,d in ipairs(draws)do check(d.alpha<=.55,'layers preserve transparency');glow=glow or d.additive;smoke=smoke or not d.additive end;check(#sparkDraws>0 and smoke,'rotating spark quads sit outside alpha-blended smoke and cores')
check(F.normal.r>=.9 and F.normal.g>=.9 and F.normal.b==1,'limb coating returns to soft cool white')
for i=1,11 do
 local point=F.states[p].points[i];check(not point.additive and point.sprite==F.smoke,'inner coating uses animated source smoke with normal alpha blending')
 for _,d in ipairs(draws)do if d.instance==point.instance then check(not d.additive and d.alpha<=.28,'limb cores stay soft even where source sprites overlap')end end
end
check(F.outerScale/.23>1.25,'limb smoke footprint is at least one quarter larger without changing its anchor')
for facing=0,31 do
 p.angle=facing*math.pi/16;p.x=.13;p.y=-.17;p.z=.25;draws={};sparkDraws={};sparkRenders={};F.render()
 local ux,uy,uz=F.sample(track,.2,4);local wx,wy,wz=F.sample(track,.2,2);local kx,ky,kz=F.sample(track,.2,3)
 local sx,sy=F.project(ux,uy,uz,p.angle,2)
 local hx,hy=F.project(wx+(kx-wx)*.35,wy+(ky-wy)*.35,wz+(kz-wz)*.35,p.angle,2)
 local cx,cy=centre(draws[1]);local fx,fy=centre(draws[11])
 check(near(cx,sx)and near(cy,sy+F.coatOffset()),'coating starts at native shoulder for every continuous facing')
 check(near(fx,hx)and near(fy,hy+F.coatOffset()),'coating ends at native fist without an outward offset')
 for i=2,11 do
  local a,b=draws[i-1],draws[i];local ax,ay=centre(a);local bx,by=centre(b)
  check(math.sqrt((bx-ax)^2+(by-ay)^2)<math.min(a.height*a.scale,b.height*b.scale)*.6,'arm coverage stays connected in every direction')
 end
end
for frame=3,14 do for facing=0,7 do
 p.time=frame/30;F.states[p].time=p.time;p.angle=facing*math.pi/4;draws={};sparkDraws={};sparkRenders={};F.render()
 local ux,uy,uz=F.sample(track,p.time,4);local sx,sy=F.project(ux,uy,uz,p.angle,2);local x,y=centre(draws[1])
 check(near(x,sx)and near(y,sy+F.coatOffset()),'deforming source shoulder stays centred throughout the configured punch')
 for point=2,11 do
  local ax,ay=centre(draws[point-1]);local bx,by=centre(draws[point])
  check(math.sqrt((bx-ax)^2+(by-ay)^2)<draws[point].height*draws[point].scale*.6,'coating has no gaps across source frames and eight facings')
 end
end end
p.time=.2;F.states[p].time=.2
local allocations,updates=allocated,updated;F.render();check(allocated==allocations and updated==updates,'repeat render at the same clock neither allocates nor advances flames')
clock=clock+10;F.render()
local state=F.states[p];local old={};for i=1,9 do old[i]=state.joints[i]end;local oldAt=state.clock
clock=clock+20;p.angle=p.angle+math.pi/2;p.x=p.x+.1;draws={};sparkDraws={};sparkRenders={};F.render()
local fresh={};for i=1,9 do fresh[i]=state.joints[i]end
local sample={};check(F.historyPose(state,oldAt,sample),'recorded earlier world pose remains available')
for i=1,9 do check(near(sample[i],old[i]),'turning does not rotate historical arm positions')end
local trail
for _,d in ipairs(draws)do if d.instance==state.points[15].instance then trail=d end end
check(trail~=nil,'tethered smoke retains a short history layer')
local tx,ty,tz=F.armPoint(state.joints,0);local dsx=(trail.x-tx-trail.y+ty)*32;local dsy=(trail.x-tx+trail.y-ty)*16-(trail.z-tz)*96
check(math.sqrt(dsx*dsx+dsy*dsy)<=2.0001,'smoke cannot detach from the current shoulder while turning')
clock=clock+20;p.x=p.x+5;draws={};sparkDraws={};sparkRenders={};F.render()
check(state.historyCount==1,'teleport clears the trail instead of drawing across the map')
for i=1,40 do clock=clock+10;p.angle=p.angle+.02;F.render()end
check(state.historyCount==24 and #state.history==24 and allocated==allocations,'world history and native instances stay bounded during repeated frames')
local ticks=state.clock;local beforeUpdate=updated;paused=true;clock=clock+1000;p.time=.3;F.tick();F.render()
check(state.time==.2 and state.clock==ticks and updated==beforeUpdate,'pause freezes source clock, pose history and flames')
paused=false;p.time=.25;p.extreme=true;clock=clock+16;F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
check(draws[1].color==F.extreme and draws[1].alpha<=.50,'Extreme uses its restrained brighter tint without changing body aura')
local providerCalls=0
F.registerLimbProvider('live',function(who,animation,time)
 providerCalls=providerCalls+1
 return who.x+.05,who.y+.1,who.z+.3,who.x+.25,who.y-.15,who.z+.45
end)
for i=0,7 do
 p.angle=i*math.pi/4;draws={};sparkDraws={};sparkRenders={};F.render()
 local d=draws[11]
 check(near(d.x,p.x+.25)and near(d.y,p.y-.15)and near(d.z,p.z+.45),'existing six-coordinate provider keeps its exact hand endpoint')
end
check(providerCalls==8,'provider is queried once per actor draw')
F.removeLimbProvider('live')
F.registerLimbProvider('full',function(who)return who.x+.05,who.y+.1,who.z+.3,who.x+.25,who.y-.15,who.z+.45,who.x-.1,who.y+.1,who.z+.55 end)
state.config.limbProvider='full';draws={};sparkDraws={};sparkRenders={};F.render();check(near(draws[1].x,p.x-.1)and near(draws[1].z,p.z+.55),'optional shoulder endpoint is respected')
F.removeLimbProvider('full');state.config.limbProvider=nil
F.registerLimbProvider('broken',function()error('unavailable native pose')end);state.config.limbProvider='broken';draws={};sparkDraws={};sparkRenders={};F.render()
check(#draws>0 and state.providerRetry,'unavailable provider falls back with retry throttle')
state.config.limbProvider=nil;F.removeLimbProvider('broken')
local n=p.lookup;F.tick();check(p.lookup==n+1,'cached native clip slot avoids scanning every layer')
local duplicate=actor()
function duplicate:dbgGetAnimTrackName(layer,slot)if layer==1 and slot<2 then return move.animation end;return ''end
function duplicate:dbgGetAnimTrackTime(layer,slot)return slot==0 and .8 or .12 end
local time,weight,where=F.findTrack(duplicate,move.animation)
check(near(time,.12)and where.slot==1,'incoming native track wins over its fading copy')
p.reaction='Bite';F.tick();check(not F.states[p]and not F.hooked and allocated==disposed,'hit interruption disposes all instances');p.reaction=''
p.empty=true;F.start(p,style,1,move);clock=clock+351;F.tick();check(not F.states[p],'missing animation times out cleanly');p.empty=false
F.start(p,style,1,move);p.time=.8;F.tick();check(F.states[p]and not F.states[p].seen,'stale outgoing clip waits for replacement');clock=clock+351;F.tick();check(not F.states[p],'late incoming clip cannot produce stale burst')
p.time=.2;F.start(p,style,1,move);F.tick();F.render();p.clip='Other';F.tick();check(not F.states[p],'clip change clears coating');p.clip=nil
F.start(p,style,1,move);F.tick();p.time=.1;F.tick();check(F.states[p]and F.states[p].historyCount==0,'native restart drops previous pose history before following the new cycle')
p.time=.2;F.start(p,style,1,move);F.tick();F.render();emit('lightAttackFinished',p);check(not F.states[p],'light completion clears coating')
for _,key in ipairs({'comboCancelled','finisherStarted','runningAttackStarted','quickstepAttackStarted','chargedHeavyStarted','groundAttackStarted','styleChanged'})do
 F.start(p,style,1,move);emit(key,p);check(not F.states[p],key..' cleans up')
end
p.md.ProjectYakuzaHitEffectsDisabled=true;F.start(p,style,1,move);check(not F.states[p],'visual preference is respected');p.md.ProjectYakuzaHitEffectsDisabled=nil
p.localPlayer=false;F.remote(p,style,{clip=move.animation});check(F.states[p],'MP observer starts configured trail');F.remote(p,style,{clip='Other'});check(not F.states[p],'MP clip transition clears trail');p.localPlayer=true
local actors={};for i=1,10 do local who=actor();actors[i]=who;F.start(who,style,1,move)end
local total=0;for _ in pairs(F.states)do total=total+1 end;check(total==8,'actor budget stays eight under MP load');F.clearAll()
F.start(p,style,1,move);F.tick();failRender=true;local ok=pcall(F.render);check(not ok and additive and not any(F.states)and not F.hooked,'render failure restores global blend and cleans instances');failRender=false
for _,event in ipairs({Events.OnSave,Events.OnMainMenuEnter,Events.OnGameStart})do F.start(p,style,1,move);for fn in pairs(event.hooks)do fn()end;check(not any(F.states),'world transition clears coating and history')end

do local _="ProjectYakuzaFixture:CHARGELIMBTRACKS" end
do local _="ProjectYakuzaFixture:CHARGELIMBEFFECTS" end
local C=ProjectYakuza.ChargeEffects
ProjectYakuza.activeActions={};style.hitEffects='yakuza6';instanceof=function()return true end
function p:GetVariable(k)return self.vars and self.vars[k] end
local chargeAllocation=allocated
for branch=1,4 do
 local animation='ProjectYakuza_DD_ChargeWindup0'..branch
 ProjectYakuza.activeActions[p]={kind='heavyCharge',action={animation=animation,holdAnimation='ProjectYakuza_DD_ChargeHold0'..branch},timedAction={started=true,holding=true,power=.5}}
 p.time=0;C.update(p);clock=clock+120;C.update(p);draws={};sparkDraws={};sparkRenders={};C.render()
 local state=C.states[p];check(state and #state.instances==18,'branch has eighteen layered smoke and spark particles')
 local row=state.track.frames[1];local ax,ay,az=row[1],row[2],row[3];local bx,by,bz=row[4],row[5],row[6]
 local x,y=F.project(ax+(bx-ax)*.12,ay+(by-ay)*.12,az+(bz-az)*.12,p.angle,2)
 local d=draws[1];local cx,cy=centre(d);check(math.abs(cx-x)<.4 and math.abs(cy-y-4-F.coatOffset())<.4 and d.z>d.rootZ,'charge particle centres and depth follow the branch-specific limb')
 check(d.color.r>=.6 and d.color.g>=.8,'limb charge glow is white-blue')
 local n=allocated;C.update(p);C.render();check(allocated==n,'stable charge never rebuilds particles')
 C.clear(p)
end
ProjectYakuza.activeActions[p]=nil;C.update(p);check(not C.hooked and not C.states[p],'charge stop removes render callback')
local startingContext={kind='heavyCharge',action={animation='ProjectYakuza_DD_ChargeLoop'},timedAction={started=true,power=.5}}
p.empty=true
C.begin(p,style,startingContext.action,startingContext)
check(C.states[p] and C.owners[p]==startingContext,'synchronous action start creates effects before registry publishes its context')
clock=clock+120;draws={};sparkDraws={};sparkRenders={};C.render()
check(#draws==28 and not draws[1].additive and #sparkDraws>0,'missing debug track still draws bounded charging limbs with scoped core glow')
local lookups=p.lookup;clock=clock+10;C.render();check(p.lookup==lookups,'missing debug track retries are throttled')
check(draws[1].alpha>.1 and draws[1].alpha<=.26 and draws[1].scale>=.3,'charge cores are visible before full power')
C.clear(p);p.empty=false
check(not C.owners[p] and not C.states[p],'stopping charge clears early-start ownership too')

p.localPlayer=false;p.vars={ProjectYakuzaRemoteClip='ProjectYakuza_DD_ChargeHold02',ProjectYakuzaRemoteChargePower='.7'}
C.update(p);check(C.states[p] and near(C.states[p].power,.7),'remote limb charge follows bounded replicated power')
C.clear(p);p.localPlayer=true;p.vars=nil
local chargeActors={}
for i=1,10 do
 local who=actor();chargeActors[i]=who
 ProjectYakuza.activeActions[who]={kind='heavyCharge',action={animation='ProjectYakuza_DD_ChargeLoop'},timedAction={started=true,power=.4}}
 C.update(who)
end
local chargeCount=0;for _ in pairs(C.states)do chargeCount=chargeCount+1 end
check(chargeCount==8,'charge effect bounds active actors to eight');C.clearAll();ProjectYakuza.activeActions={}
check(not C.hooked and allocated==disposed,'all arm/leg charge instances return to the pool')
do local _="ProjectYakuzaFixture:FEEDBACK" end
local audio={}
function p:getPrimaryHandItem()return nil end
function p:playSound(name)audio[#audio+1]=name;return #audio end
function p:getEmitter()return {setVolume=function()end}end
local A=ProjectYakuza.Feedback
p.time=.02;clock=clock+1000;A.swing(p,style,1,move);A.tick();check(#audio==0,'whoosh waits for live source frame')
p.time=3/30;A.tick();check(#audio==1 and audio[1]=='OriginalWhoosh','single existing Y6 whoosh at source frame three')
A.tick();check(#audio==1,'no duplicate whoosh next tick')
p.time=.02;A.swing(p,style,1,move);paused=true;p.time=.2;clock=clock+1000;A.tick();check(#audio==1,'pause suppresses scheduled sound');paused=false;A.tick();check(#audio==2,'unpause resumes native timing')
p.time=.02;A.swing(p,style,1,move);combo.active=false;p.time=.2;A.tick();check(#audio==2,'interrupted swing has no whoosh');combo.active=true
p.time=.02;A.swing(p,style,1,move);p.clip='Other';clock=clock+351;A.tick();check(not A.pending[p] and #audio==2,'missing native clip discards stale whoosh');p.clip=nil
p.time=.02;A.swing(p,style,1,move);p.time=.6;A.tick();check(#audio==2,'late frame never plays delayed whoosh')
p.time=.2;p.localPlayer=false;A.swing(p,style,1,move);A.tick();check(#audio==2,'remote visuals do not duplicate local-only swing audio');p.localPlayer=true
A.clear();combo.active=true;p.clip='ProjectYakuza_DD_Heavy';p.time=.1;style.sounds.kickSwing='KickWhoosh'
local beforeHeavy=#audio;local heavy={animation=p.clip,duration=1,speed=1,impact=.6,neutralHeavy=true}
A.swing(p,style,0,heavy);clock=clock+400;A.tick();check(#audio==beforeHeavy and A.pending[p],'heavy whoosh waits past old 350ms cutoff for its source phase')
p.time=.54;A.tick();check(#audio==beforeHeavy+1 and audio[#audio]=='KickWhoosh','heavy whoosh follows actual clip phase instead of elapsed wall time')
A.tick();check(#audio==beforeHeavy+1,'heavy source-phase cue fires once');p.clip=nil
A.clear();check(not A.ticking and not F.hooked and allocated==disposed,'complete effects/audio cleanup')
local catalog=ProjectYakuza.AttackEffectCatalog.dragon_of_dojima
local clips,contacts=0,0
for animation,entry in pairs(catalog)do
 clips=clips+1
 local attack={animation=animation,duration=entry.duration,speed=1,impact=.5};local stamp={player=p}
 p.clip=animation;p.time=0;emit('attackCommitted',p,style,attack,stamp)
 local active=F.states[p];check(active and active.stamp==stamp,'committed attack starts catalogue coating '..animation)
 emit('finisherStarted',p,style,1,attack);check(F.states[p]==active,'category event preserves committed state')
 emit('actionCompleted',{player=p});check(F.states[p]==active,'unrelated completed context preserves active coating')
 for _,window in ipairs(entry.windows)do
  contacts=contacts+1;p.time=(window.from+window.to)/2
  for facing=0,7 do
   p.angle=facing*math.pi/4;clock=clock+10;F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
   check(F.states[p]==active and active.track==ProjectYakuza.AttackTracks[window.track],'correct source limb selected at contact')
   check(#draws>=14 and #active.points==48,'every contact has bounded animated coating')
   for i=1,11 do
    local x,y,z=F.armPoint(active.joints,(i-1)/10);local d=draws[i]
    check(math.sqrt((d.x-x)^2+(d.y-y)^2+(d.z-z)^2)<.025,'chaos remains tightly around the attacking limb')
   end
  end
 end
 emit('actionCompleted',stamp);check(not F.states[p],'matching action completion clears coating')
 F.remote(p,style,{clip=animation});check(F.states[p],'observer catalogue covers every attack');F.clear(p)
end
check(clips==95 and contacts==121,'complete active moveset coverage including four bottle hits, crate loops and both bicycle contacts')
p.style={id='other_style'};F.start(p,p.style,0,{animation='ProjectYakuza_DD_Heavy'});check(not F.states[p],'builtin catalogue remains style exclusive');p.style=nil
F.remote(p,nil,{clip='Unknown'});check(not F.states[p],'missing remote style is safe')

F.clearAll();p.clip=move.animation;p.time=.2;p.angle=0;p.x=0;p.y=0
F.start(p,style,1,move);F.tick();F.render()
for i=1,16 do clock=clock+10;p.time=.2+i*.005;p.angle=p.angle+.04;p.x=p.x+.004;F.tick();F.render()end
local old=F.states[p];local oldSmokeScale=old.points[20].scale;local oldRoot={p.x,p.y};emit('lightAttackFinished',p)
check(not F.states[p]and #F.tails==1 and F.hooked,'finished attack leaves a short world-space trail')
for i,point in ipairs(old.points)do check((point.instance~=nil)==(i>=15 and i<=38),'retired state keeps only twenty-four historical smoke instances')end
clock=clock+20;p.angle=p.angle+2;p.x=p.x+.1;draws={};sparkDraws={};sparkRenders={};F.render();check(#draws>0,'world history still renders after the source attack finishes')
for _,draw in ipairs(draws)do check(draw.alpha<=.16,'retired smoke remains translucent')end
check(old.points[20].scale<oldSmokeScale,'ending smoke shrinks as it fades')
check(F.trailMs==65,'ending smoke expires within 65 milliseconds')
F.start(p,style,1,move);F.tick();F.render();check(F.states[p]and #F.tails==1,'new attack does not erase the previous attack trail')
paused=true;local clocked=old.clock;clock=clock+1000;F.render();check(old.clock==clocked,'retired trail freezes during pause');paused=false
clock=clock+210;F.render();check(#F.tails==0,'retired trail expires without following the current hand')
F.clearAll()
local base='ProjectYakuza_DD_DoubleFinisher03';local linked='ProjectYakuza_DD_LinkedDoubleFinisher03'
p.clip=linked;local cfg=catalog[linked];p.time=(cfg.windows[1].from+cfg.windows[1].to)/2
local linkedMove={animation=base};F.start(p,style,0,linkedMove,901);F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
check(F.states[p]and F.states[p].track.animation==linked and F.states[p].track.limb=='leftLeg','base double-finisher request follows the actual playing linked kick and its native leg')
for facing=0,15 do p.angle=facing*math.pi/8;clock=clock+5;draws={};sparkDraws={};sparkRenders={};F.render();local a=F.states[p];local x,y,z=F.armPoint(a.joints,1);check(near(draws[11].x,x)and near(draws[11].y,y)and near(draws[11].z,z),'kicking foot endpoint matches current clip in every facing')end
F.clearAll();p.clip='ProjectYakuza_DD_Light01';F.start(p,style,0,linkedMove);clock=clock+351;F.tick();check(not F.states[p],'unrelated visible punch cannot substitute for a committed kick')
check(ProjectYakuza.AttackTracks[catalog.ProjectYakuza_DD_Finisher03.track].limb=='rightArm','normal finisher uses its own striking arm rather than the charge-up arm')
check(ProjectYakuza.AttackTracks[catalog.ProjectYakuza_DD_Finisher02.track].limb=='rightLeg','high-kick finisher retains the striking leg when recovering arms move faster')
check(#catalog.ProjectYakuza_DD_HeatRush.windows==13 and ProjectYakuza.AttackTracks[catalog.ProjectYakuza_DD_HeatRush.windows[13].track].limb=='rightLeg','current Rush has twelve original punch contacts followed by its actual kick')
do
 local name='ProjectYakuza_DD_KatanaHeat';local config=catalog[name];local limbs={'rightArm','leftArm','rightArm'}
 check(#config.windows==3,'katana has exactly three source strike windows')
 for i,window in ipairs(config.windows)do
  F.clearAll();p.clip=name;p.time=(window.from+window.to)/2;F.start(p,style,0,{animation=name},1000+i);F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
  check(F.states[p]and F.states[p].track.limb==limbs[i]and #draws>0,'katana tracks its actual striking limb '..i)
 end
 F.clearAll();p.time=97/30;F.start(p,style,0,{animation=name},1004);clock=clock+351;F.tick()
 check(not F.states[p],'katana recovery cannot emit the removed fourth hit trail')
end
for _,remoteOwner in ipairs({false,true})do
 for name,limbs in pairs({KnifeHeat={'rightArm','rightLeg'},KatanaHeat={'rightArm','leftArm','rightArm'},CrateHeat={'rightArm','rightLeg','leftLeg','rightLeg','leftLeg','rightArm'}})do
  F.clearAll();local clip='ProjectYakuza_DD_'..name;local config=catalog[clip];local owner={};local mask={true,true,true,true,true,true};local state
  p.localPlayer=not remoteOwner;p.clip=clip
  for i,window in ipairs(config.windows)do
   p.time=window.contact;clock=clock+300;F.paired(p,owner,{duration=config.duration},clip,0,1,mask)
   local active=F.states[p];check(not state or active==state,'mixed Heat Action keeps its paired state between limbs');state=active
   for facing=0,7 do
    p.angle=facing*math.pi/4;draws={};sparkDraws={};sparkRenders={};F.render()
    check(active.track.limb==limbs[i]and #draws>=14,'owner and observer use the actual striking limb for '..name..' contact '..i)
    local x,y,z=F.armPoint(active.joints,1);check(math.abs(draws[11].x-x)<.025 and math.abs(draws[11].y-y)<.025 and math.abs(draws[11].z-z)<.025,'mixed contact core follows its native hand or foot in every facing')
   end
   check(active.historyCount<=1,'limb switches cannot connect smoke history across limbs')
  end
  F.endPaired(p,owner,false);check(not F.states[p],'mixed paired action cleanup releases its effect state')
 end
end
p.localPlayer=true;F.clearAll()
p.clip=linked;p.time=(cfg.windows[1].from+cfg.windows[1].to)/2;p.localPlayer=false
F.remote(p,style,{clip=linked,action=77,swing=12});F.tick();F.render();local remote=F.states[p];F.remote(p,style,{clip=linked,action=77,swing=12});check(F.states[p]==remote,'repeated MP snapshots cannot reset current limb phase/history')
F.clear(p);p.localPlayer=true

F.clearAll();style.hitEffects='yakuza6'
local bottle=catalog.ProjectYakuza_DD_BottleHeat
local source={};local mask={true,true,true,true}
p.clip=bottle.animation;p.time=bottle.windows[1].contact
F.paired(p,source,{animation=bottle.animation,duration=bottle.duration},bottle.animation,0,1,mask)
local paired=F.states[p];check(paired and paired.external and near(paired.time,p.time),'paired heat uses the actual native clip clock before fallback time')
F.tick();draws={};sparkDraws={};sparkRenders={};F.render();check(#draws>0 and paired.track.limb=='rightArm','bottle Heat Action coats the swinging weapon arm')
p.time=bottle.windows[1].to+.3;clock=clock+16;F.tick();F.render();check(F.states[p]==paired,'paired effect driver survives gaps between strikes')
p.time=bottle.windows[2].contact;mask[2]=false;F.paired(p,source,{duration=bottle.duration},bottle.animation,0,1,mask)
check(not F.window(paired,p.time),'unconfirmed QTE contact has no limb effect')
mask[2]=true;F.paired(p,source,{duration=bottle.duration},bottle.animation,0,1,mask)
check(F.window(paired,p.time),'confirmed local or replicated contact enables its limb')
F.endPaired(p,{},false);check(F.states[p]==paired,'unrelated paired cleanup preserves current source')
F.endPaired(p,source,false);check(not F.states[p],'paired interruption disposes coating and pending tails')
local failure=catalog.ProjectYakuza_DD_HeatRushFail;p.clip=failure.animation;p.time=failure.windows[1].contact
F.paired(p,source,{duration=failure.duration},failure.animation,p.time,1,{[13]=true})
check(F.window(F.states[p],p.time).index==13,'failure ending retains original confirmed contact index')
F.clearAll();p.clip=bottle.animation;p.time=bottle.windows[1].contact;p.extreme=false
F.paired(p,source,{duration=bottle.duration},bottle.animation,p.time,1,mask);F.render()
local js=F.states[p].joints;local hx,hy,hz=F.armPoint(js,1)
F.hit(p,nil,true,false);local burst=F.bursts[1]
check(burst and near(burst.x,hx)and near(burst.y,hy)and near(burst.z,hz),'unanchored weapon sparks retain their existing swinging-hand fallback')
check(burst.color==F.normal and #burst.points==16,'twelve flying sparks, three source puffs and one flash use the exact limb colour')
local vx,vy=burst.points[1].vx,burst.points[1].vy
F.hit(p,nil,true,false);check(F.bursts[2].points[1].vx~=vx or F.bursts[2].points[1].vy~=vy,'successive impacts vary cosmetic flight directions')
check(F.bursts[2].variant~=burst.variant,'adjacent hits change their burst silhouette instead of repeating a radial stamp')
check(F.puffs[1].additive==true,'opaque-black original spark sheet uses additive drawing instead of a smoke blend')
for _,b in ipairs(F.bursts)do for _,point in ipairs(b.points)do if point.puff and point.ox==-64 then check(point.additive,'black-backed burst cannot draw an opaque rectangle')end end end
clock=clock+40;draws={};sparkDraws={};sparkRenders={};F.render();local emittedPoint
for _,b in ipairs(F.bursts)do for _,point in ipairs(b.points)do
 for _,draw in ipairs(draws)do if draw.instance==point.instance then
  check(draw.alpha<=(ribbonMode and .65 or .32),'contact effects remain below the washed-out white opacity')
  if point.flash then check(not draw.additive and draw.scale<=.18*Core.getTileScale(),'contact flash uses a small normally blended translucent source')
  elseif point.additive then check(draw.additive and draw.alpha<=.22,'opaque-black spark sources stay additive at restrained opacity')
  else check(not draw.additive,'transparent contact sources do not accumulate a white additive glare')end
 end end
end end
for _,d in ipairs(sparkRenders)do if d.point==burst.points[1]then emittedPoint=d end end
check(emittedPoint and near(emittedPoint.x,hx+vx*.04/(1+burst.points[1].drag*.04)-vy*burst.points[1].curve*.04^2)and near(emittedPoint.y,hy+vy*.04/(1+burst.points[1].drag*.04)+vx*burst.points[1].curve*.04^2),'sparks leave the hand with a world-space trajectory')
p.angle=p.angle+2;p.x=p.x+1;paused=true;clock=clock+500;draws={};sparkDraws={};sparkRenders={};F.render()
check(burst.age==40,'flying sparks pause without aging')
local frozen
for _,d in ipairs(sparkRenders)do if d.point==burst.points[1]then frozen=d end end
check(frozen and near(frozen.x,emittedPoint.x)and near(frozen.y,emittedPoint.y),'moving or turning after impact does not rotate emitted sparks')
paused=false;ISWorldMap_instance={isVisible=function()return true end};draws={};sparkDraws={};sparkRenders={};F.render();check(#draws==0 and #sparkDraws==0,'map suppresses limb, tail and free-spark layers');ISWorldMap_instance=nil
local previousBursts,previousAllocations=#F.bursts,allocated
p.extreme=true;check(F.hit(p,nil,false,false,{x=0,y=0,z=.5})==true and #F.bursts==previousBursts and allocated==previousAllocations,'Extreme Heat suppresses the contact spark without allocating a substitute flash')
for i=1,10 do F.hit(p,nil,false,false,{x=0,y=0,z=.5})end
check(#F.bursts==previousBursts and allocated==previousAllocations,'repeated Extreme hits cannot emit energy bursts')
p.extreme=false;ProjectYakuza.HeatActionPresentation={states={[p]={move={heatRush=true}}}}
check(F.hit(p,nil,true,false,{x=0,y=0,z=.5})==true and #F.bursts==previousBursts,'Extreme Heat QTE contact remains blood-only after its fuel expires')
ProjectYakuza.HeatActionPresentation=nil
for i=1,10 do F.hit(p,nil,false,false,{x=0,y=0,z=.5})end
check(#F.bursts==F.maxActorBursts,'dense confirmed hits cap burst instances per actor')
F.clearAll()
for i=1,30 do F.hit(actor(),nil,false,false,{x=0,y=0,z=.5})end
check(#F.bursts==F.maxBursts,'crowd sparks have a fixed global budget')
clock=clock+400;F.render();check(#F.bursts==0 and allocated==disposed,'all free sparks expire and return native instances')
p.extreme=false;p.clip=nil;F.clearAll()
style.actions={grab={throwAnimation='ProjectYakuza_DD_Throw'}};emit('throwStarted',p);check(F.states[p]and F.states[p].track.limb=='leftArm','ordinary grab throw follows its gripping arm');F.clearAll()
F.clearAll();p.clip=move.animation;p.time=.2;p.angle=0;p.x=0;p.y=0;p.weight=1
F.start(p,style,1,move);F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
local cloud=F.states[p];local coreDraw,outerDraw
for _,d in ipairs(draws)do if d.instance==cloud.points[6].instance then coreDraw=d elseif d.instance==cloud.points[20].instance then outerDraw=d end end
check(coreDraw and outerDraw and coreDraw.alpha>=outerDraw.alpha*.85 and outerDraw.alpha<=.16,'white inner smoke and soft outer layers stay translucent')
check(outerDraw.height*outerDraw.scale>coreDraw.height*coreDraw.scale and outerDraw.height*outerDraw.scale<58,'larger inner smoke remains below 58 pixels at normal tile scale')
check(cloud.points[26].scale<cloud.points[15].scale*.72,'outer smoke tapers towards the hand')
local startingScale=cloud.points[6].scale;local firstSeed=cloud.seed
for turn=1,24 do
 clock=clock+10;p.time=.2+turn*.004;p.angle=turn*.12;p.x=turn*.015;p.y=turn*.008;F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
 for i=15,38 do
  local d;for _,row in ipairs(draws)do if row.instance==cloud.points[i].instance then d=row;break end end
  if d then
   local x,y,z=F.armPoint(cloud.joints,((i-15)%12)/11);local dx,dy,dz=d.x-x,d.y-y,d.z-z
   local sx,sy=(dx-dy)*32,(dx+dy)*16-dz*96
   check(math.sqrt(sx*sx+sy*sy)<6.5,'outer smoke remains tethered during rapid turns, movement and source deformation')
   check(d.alpha<=.16,'chaotic outer smoke never becomes an opaque billboard')
  end
 end
end
check(cloud.points[6].scale~=startingScale,'source smoke breathes with independent size variation')
F.clearAll();p.time=.2;F.start(p,style,1,move);check(F.states[p].seed~=firstSeed,'repeated same attack gets a different cosmetic phase')
F.tick();F.render();p.weight=.3;clock=clock+16;F.tick();draws={};sparkDraws={};sparkRenders={};F.render();check(#draws>0 and near(F.states[p].poseWeight,.3),'active low-weight attacks remain visible without the old seventy-percent cutoff')
p.weight=1;clock=clock+16;F.tick();draws={};sparkDraws={};sparkRenders={};F.render();check(#draws>0,'limb coating returns once the attack owns the pose')
p.empty=true;draws={};sparkDraws={};sparkRenders={};F.render();check(#draws==0,'missing native track cannot render a stale limb or smoke pose');p.empty=false
F.clearAll();p.weight=1;p.time=.2
local overlap=actor();overlap.weight=.2
function overlap:dbgGetAnimTrackName(layer,slot)if layer==1 and slot<2 then return move.animation end;return ''end
function overlap:dbgGetAnimTrackTime(layer,slot)return slot==0 and .32 or .2 end
function overlap:dbgGetAnimTrackWeight(layer,slot)return slot==0 and 1-self.weight or self.weight end
local incoming,incomingWeight,incomingSlot=F.findTrack(overlap,move.animation,{layer=1,slot=0})
check(near(incoming,.2)and near(incomingWeight,.2)and incomingSlot.slot==1,'fading cached copy cannot hide the incoming source clock')
F.start(overlap,style,1,move);F.tick();draws={};sparkDraws={};sparkRenders={};F.render();check(#draws>0 and near(F.states[overlap].poseWeight,.2),'incoming low-weight attack remains visible with proportional alpha')
overlap.weight=.95;clock=clock+20;F.tick();draws={};sparkDraws={};sparkRenders={};F.render();check(#draws>0 and F.states[overlap].poseWeight>.5,'incoming coating fades in with the correct stronger native pose')
F.finish(overlap);overlap.weight=.1;draws={};sparkDraws={};sparkRenders={};F.render();check(#draws==0 and #F.tails==0,'retired smoke cannot float through the return-to-idle blend')
F.clearAll()
for i=1,12 do
 F.hit(p,nil,true,false,{x=0,y=0,z=.5});local b=F.bursts[#F.bursts]
 for _,point in ipairs(b.points)do check(point.scale<=.47,'impact sparks and puffs stay below the new size cap')end
 check(b.life<=320,'small chaotic bursts remain brief')
 local puff=b.points[14];check(puff.scale<=.30 and b.life*puff.life+puff.delay<=160,'staggered impact smoke stays bounded and expires within 160 milliseconds')
 if puff.widthScale~=1 then check(near(puff.instance.xScale*65,puff.scale*64),'impact wisp keeps original aspect ratio without native 2x enlargement')end
end
F.clearAll()
F.clearAll();local legContacts=0
for animation,entry in pairs(catalog)do for _,window in ipairs(entry.windows)do
 local track=ProjectYakuza.AttackTracks[window.track]
 if track.limb=='leftLeg'or track.limb=='rightLeg'then
  legContacts=legContacts+1
  for _,weight in ipairs({.2,.45,.69,1})do
   F.clearAll();p.clip=animation;p.time=window.contact;p.weight=weight;clock=clock+10
   F.start(p,style,0,{animation=animation});F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
   local active=F.states[p];check(active and active.track.limb==track.limb and #draws>=14,'every kick/stomp remains visible at actual partial track weights')
   local hx,hy,hz=F.armPoint(active.joints,1);local dx,dy=centre(draws[11])
   local expectedX=(hx-p.x-hy+p.y)*64;local expectedY=(hx-p.x+hy-p.y)*32-(hz-p.z)*192+F.coatOffset()
   check(near(dx,expectedX)and near(dy,expectedY),'foot coating uses only the requested compact ten-percent drop')
  end
 end
end end
check(legContacts>=30,'kick and stomp source coverage includes linked, directional, ground and Heat Action endings')
F.clearAll();p.clip=move.animation;p.time=.2;p.weight=1;F.start(p,style,1,move);F.tick();F.render();F.hit(p,nil,true,false)
local corrected=F.bursts[1];draws={};sparkDraws={};sparkRenders={};F.render();local spark
for _,d in ipairs(sparkRenders)do if d.point==corrected.points[1]then spark=d end end
check(spark and near(spark.drop,F.coatOffset()),'limb-emitted Gaiden sparks start at the same ten-percent drop as the coating')
F.clearAll();p.weight=1
F.clearAll();p.clip=move.animation;p.time=.2;p.weight=1;F.start(p,style,1,move);F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
check(near(F.coatOffset(),2.176)and F.coatOffset()<3,'requested ten-percent drop is about two pixels, not the removed fifty-six-pixel displacement')
local coat=F.states[p]
check(near(F.coatOffset(),64*.17*Core.getTileScale()*.1),'larger effects preserve the existing two-pixel placement instead of shifting their anchor')
for _,d in ipairs(draws)do
 local x,y=centre(d);local dx,dy,dz=d.x-p.x,d.y-p.y,d.z-p.z
 check(near(x,(dx-dy)*64)and near(y,(dx+dy)*32-dz*192+F.coatOffset()),'all coating layers share one small screen drop and preserve their world-depth positions')
end
F.clearAll();local originalTile=Core.getTileScale;Core.getTileScale=function()return 1 end
check(near(F.coatOffset(),1.088),'ten-percent placement follows native tile scale')
Core.getTileScale=originalTile
F.clearAll();p.weight=1;p.localPlayer=true
local dropkick=catalog.ProjectYakuza_DD_RunningAttack04;local dropWindow=dropkick.windows[1]
check(dropWindow.secondaryTrack and ProjectYakuza.AttackTracks[dropWindow.secondaryTrack].limb=='rightLeg','dropkick catalogue supplies the other foot from its own native track')
for _,angle in ipairs({0,math.pi/2,math.pi,math.pi*1.5})do
 F.clearAll();p.clip=dropkick.animation;p.time=dropWindow.contact;p.angle=angle
 F.start(p,style,0,{animation=dropkick.animation});F.tick();draws={};sparkDraws={};sparkRenders={};F.render()
 local left=F.states[p];local right=left and left.secondary
 check(left and right and left.track.limb=='leftLeg' and right.track.limb=='rightLeg','both actual legs are selected at every facing')
 check(left.points~=right.points and left.history~=right.history and left.seed~=right.seed,'each leg owns independent particles, history and cosmetic phase')
 local leftDraw,rightDraw=false,false
 for _,draw in ipairs(draws)do
  if draw.instance==left.points[1].instance then leftDraw=true end
  if draw.instance==right.points[1].instance then rightDraw=true end
 end
 check(leftDraw and rightDraw and #draws>=28,'both leg coatings render simultaneously')
 local lx,ly,lz=F.sample(left.track,p.time,2);local rx,ry,rz=F.sample(right.track,p.time,2)
 check(math.abs(lx-rx)+math.abs(ly-ry)+math.abs(lz-rz)>.02,'second trail uses a distinct foot path')
 paused=true;local leftCount,rightCount=left.historyCount,right.historyCount;clock=clock+80;F.tick();F.render()
 check(left.historyCount==leftCount and right.historyCount==rightCount,'pause freezes both independent histories')
 paused=false;local oldMap=ISWorldMap_instance;ISWorldMap_instance={isVisible=function()return true end};draws={};F.render()
 check(#draws==0,'map hides both leg trails');ISWorldMap_instance=oldMap
 F.finish(p);check(#F.tails==2,'both legs retire into bounded independent wakes')
 p.weight=.1;F.render();check(#F.tails==0,'both wakes disappear during the return to idle');p.weight=1
 F.clearAll();check(allocated==disposed,'both leg instances are released after each facing')
end
p.localPlayer=false;p.angle=.7;p.clip=dropkick.animation;p.time=dropWindow.contact
F.remote(p,style,{clip=dropkick.animation,action=123,swing=456});F.tick();F.render()
local remoteLeg=F.states[p]and F.states[p].secondary
check(remoteLeg and remoteLeg.track.limb=='rightLeg','multiplayer observer derives both legs from the same clip')
F.remote(p,style,{clip=dropkick.animation,action=123,swing=456});check(F.states[p].secondary==remoteLeg,'repeated MP snapshot preserves the second leg history')
p.reaction='hit';F.tick();check(not F.states[p]and allocated==disposed,'interruption releases both leg effects');p.reaction='';p.localPlayer=true;p.angle=0
p.clip=nil;F.clearAll();check(allocated==disposed and not F.hooked,'expanded effects release all sprites and hooks')
do
 local P=ProjectYakuza.LimbParticles;F.clearAll();local cfg={inertia={intervalMs=40,scale=.16,color={1,.55,.62}}}
 local state={style=style.id,config=cfg,clock=0}
 P.emit(p,state,0,0,.5,1);check(#P.motes==0,'inertial particles wait for a measured limb velocity')
 state.clock=50;clock=clock+50;P.emit(p,state,.1,0,.5,1)
 check(#P.motes==8,'moving limb sheds eight independently simulated fragments')
 check(P.motes[1].life~=P.motes[2].life and P.motes[1].curl~=P.motes[2].curl,'fragments vary lifetime and curved flight')
 for _,particle in ipairs(P.motes)do check(particle.scale<.16*Core.getTileScale()*.86,'larger inertial fragments retain a bounded scale')end
 local m=P.motes[1];local x,y,z=P.motion(m,.1);check(x>m.x,'released smoke inherits limb momentum')
 local initial=m.x;p.x=p.x+1;local same=P.motion(m,0);check(same==initial,'released particles retain world anchors after the limb moves')
 p.x=p.x-1;local age=m.age;clock=clock+30;P.draw(clock,true,true);check(m.age==age,'paused particle physics preserves lifetime')
 for i=2,40 do state.clock=i*50;clock=clock+50;P.emit(p,state,i*.1,0,.5,1)end
 check(#P.motes<=P.maxPerActor,'per-actor emission cap bounds limb particle cost')
 clock=clock+1000;P.draw(clock,false,true);check(#P.motes==0,'hidden expired particles release their instances')
 F.clearAll();check(allocated==disposed,'inertial and attached effects release all pooled instances')
 local previous=style.inertialParticles;style.inertialParticles={intervalMs=40,scale=.16,color={1,1,1}}
 local dragon={style=style.id,config={},clock=0};P.emit(p,dragon,0,0,.5,1);dragon.clock=50;P.emit(p,dragon,.1,0,.5,1)
 check(#P.motes==8 and P.motes[1].color.r==1 and P.motes[1].color.g==1 and P.motes[1].color.b==1,'style-level Dragon configuration emits eight white inertial fragments without rewriting shared catalogs')
 P.clear(p);style.inertialParticles=previous
 check(allocated==disposed,'style-level drifting particles release all sprites')
end
do
 local V=ProjectYakuza.VisualStability;local previous=getCore;local width,height=1920,1080
 getCore=function()return {getScreenWidth=function()return width end,getScreenHeight=function()return height end}end
 V.width=nil;V.untilAt=nil;check(V.ready(),'initial resolution renders normally')
 width=1280;height=720;check(not V.ready(),'resolution changes suppress transient UI textures')
 clock=clock+499;check(not V.ready(),'texture settling interval cannot end early')
 clock=clock+1;check(V.ready(),'stable resolution restores rendering after the bounded interval')
 check(not V.texture({isFailure=function()return true end}),'failed textures are rejected before drawing')
 check(not V.texture({isDestroyed=function()return true end}),'destroyed textures are rejected before drawing')
 check(not V.texture({isReady=function()return false end}),'pending textures are rejected before drawing')
 check(V.texture({isReady=function()return true end}),'ready original textures remain drawable')
 getCore=previous;V.width=nil;V.untilAt=nil
end
do
 local s={config={ribbon=true,trailMs=220},historyCount=3,historyHead=3,clock=100,lastEmission=0,lastColor={r=1,g=.16,b=.08},lastWeight=1,history={{at=0,0,0,0,0,0,0,0,0,.5},{at=20,0,0,0,0,0,0,.05,0,.55},{at=40,0,0,0,0,0,0,.1,0,.6}}}
 check(F.trailDuration({config={}})==65 and F.trailDuration(s)==220,'launcher line lasts longer than ordinary smoke')
 ribbonMode=true;sparkDraws={};F.drawHistory(p,s,false)
 check(#sparkDraws==2 and sparkDraws[1].r==1 and sparkDraws[1].g==.16 and not sparkDraws[1].additive,'red world-space line remains after smoke has expired')
 local initial=sparkDraws[1].x1;p.x=p.x+2;sparkDraws={};F.drawRibbon(s)
 check(sparkDraws[1].x1==initial,'lingering line retains historical foot path after actor moves');p.x=p.x-2
 s.clock=261;sparkDraws={};F.drawHistory(p,s,false);check(#sparkDraws==0,'red line expires within its configured lifetime');ribbonMode=false
end
do
 F.clearAll();p.extreme=false;p.style={id='akiyama_y5',hitEffects='yakuza6',hitEffectColor={.24,.62,1}}
 F.hit(p,nil,true,false,{x=0,y=0,z=.5});local burst=F.bursts[#F.bursts]
 check(burst and burst.color.r==.24 and burst.color.g==.62 and burst.color.b==1,'Akiyama impact sparks use the registered blue palette')
 check(burst.smokeColor==burst.color,'Akiyama impact smoke uses the same blue palette')
 F.clearAll();p.style=nil;F.hit(p,nil,true,false,{x=0,y=0,z=.5});burst=F.bursts[#F.bursts]
 check(burst and burst.color==F.normal and not burst.customColor,'Dragon keeps its existing white impact palette')
 F.clearAll()
end
do
 F.clearAll();p.extreme=false;p.style=nil
 local bat=catalog.ProjectYakuza_DD_BatHeat;p.clip=bat.animation;p.time=bat.windows[1].contact;p.weight=1
 F.paired(p,{}, {duration=bat.duration},bat.animation,p.time,1,{true,true});F.render()
 check(bat.impactOnlyParticles==true,'bat windup suppresses loose arm sparks and drifting particles')
 sparkRenders={};F.render();check(#sparkRenders==0,'bat windup cannot throw impact-like sparks behind the actor')
 F.hit(p,nil,true,false,{x=2,y=3,z=.75});local burst=F.bursts[#F.bursts]
 check(burst and near(burst.x,2)and near(burst.y,3)and near(burst.z,.75),'bat Heat Action burst follows the supplied original victim contact while its coating remains on the weapon arm')
 F.states[p].config={};F.hit(p,nil,true,false,{x=4,y=5,z=.25});burst=F.bursts[#F.bursts]
 check(near(burst.x,4)and near(burst.y,5)and near(burst.z,.25),'explicit victim contact overrides a stale or replaced limb configuration')
 F.finish(p);F.hit(p,nil,true,false,{x=6,y=7,z=.4});burst=F.bursts[#F.bursts]
 check(near(burst.x,6)and near(burst.y,7)and near(burst.z,.4),'explicit victim contact survives an absent limb state')
 F.clearAll()
end
return 'PASS '..count..' original-punch tracking, world projection, lifecycle, bounded MP and source-clock audio checks'
