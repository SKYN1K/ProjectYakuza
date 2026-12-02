local PY=ProjectYakuza;local R=PY.HeatRushRules;local style=PY.getStyle('akiyama_y5');local move=style.actions.grabHeat;local motion=R.motion(move);local count=0
local function verify(v,message)count=count+1;assert(v,message)end
verify(move.grabHeat and move.requiresWall and move.syncPaired and not move.qte,'original wall sequence uses the shared grab cinematic handler')
verify(#move.contacts==9 and #motion.actor==498 and #motion.victim==498,'both actors remove the same replay shots')
verify(move.heatStocks==1 and move.speed==1 and math.abs(move.duration-497/30)<1e-8,'one main bar with original playback speed')
for rotation=0,7 do
 local angle=rotation*math.pi/4;local job={x=2,y=3,fx=math.cos(angle),fy=math.sin(angle),move=move,motion=motion}
 local actor={getX=function()return 3 end,getY=function()return 4 end};local victim={getX=function()return 3.5 end,getY=function()return 4 end}
 R.captureEntry(job,actor,victim,0);local x,y=R.point(job,motion.actor,0);local zx,zy=R.point(job,motion.victim,0)
 verify(math.abs(x-3)<1e-8 and math.abs(y-4)<1e-8 and math.abs(zx-3.5)<1e-8 and math.abs(zy-4)<1e-8,'entry starts at exact live grabbed positions at every heading')
 local previous={x,y,zx,zy}
 for f=1,84 do
  local t=f/120;local ax,ay=R.point(job,motion.actor,t);local vx,vy=R.point(job,motion.victim,t);local now={ax,ay,vx,vy};local plain={x=job.x,y=job.y,fx=job.fx,fy=job.fy,move=move,motion=motion};local a,b=R.point(plain,motion.actor,t)
  verify(math.sqrt((ax-previous[1])^2+(ay-previous[2])^2)<.15 and math.sqrt((vx-previous[3])^2+(vy-previous[4])^2)<.15,'entry advances continuously at 120 Hz')
  if t>=.65 then verify(math.abs(ax-a)<1e-8 and math.abs(ay-b)<1e-8,'entry converges to the original shared path')end
  previous=now
 end
end
if PY.HeatRushServer then
 local rush=PY.HeatRushServer;local owner=player(207,0);owner.data.ProjectYakuzaStyle=style.id;local target=zombie(19090,.7);target.health=10;target.y=0
 local oldCell,oldPath=getCell,P.path;P.path=function()return true end
 getCell=function()return {getGridSquare=function(_,x,y,level)return {x=x,y=y,getMovingObjects=function()return list({target})end,isWallTo=function(_,other)return x==1 and other.x==0 end,isWindowTo=function()return false end,isDoorTo=function()return false end}end}end
 local function state(heat,clip,node)snapshot(owner,{style=style.id,weaponProfile='',clip=clip or '',move=node or '',phase='hold',rightAim=true,comboBusy=false,heat=heat,fuel=heat,extreme=false,swing=9821})end
 state(100);command('heatRushBegin',{zombie=target.id,request=9821,grabHeat=true},owner);verify(not rush.leases[owner],'wall action requires an owned grab')
 command('grabRequest',{zombie=target.id},owner);verify(server.players[owner.id].grab~=nil,'Akiyama obtains an actual server grab')
 state(0,'ProjectYakuza_Akiyama_GrabHold');command('heatRushBegin',{zombie=target.id,request=9822,grabHeat=true},owner);verify(not rush.leases[owner]and server.players[owner.id].grab~=nil,'rejected Heat cost preserves the grab')
 state(100,'ProjectYakuza_Akiyama_GrabHold');command('heatRushBegin',{zombie=target.id,request=9823,grabHeat=true},owner);local job=rush.leases[owner]
 verify(job and job.move==move and job.entry and not server.players[owner.id].grab,'server transfers the grab to Akiyama original wall pair atomically')
 local x,y=R.point(job,job.motion.actor,0);local zx,zy=R.point(job,job.motion.victim,0);verify(math.abs(x-owner:getX())<1e-8 and math.abs(zx-target:getX())<1e-8,'server staging starts without teleporting either actor')
 command('heatRushReady',{action=job.action},owner);verify(job.started and target.vars.ProjectYakuzaPairedVictimClip==move.targetAnimation,'victim uses the isolated paired clip')
 for i,c in ipairs(move.contacts)do clock=job.started+c.atMs;state(100,move.animation,move.nodeValue);command('heatRushHit',{action=job.action,index=i},owner);local health=target.health;command('heatRushHit',{action=job.action,index=i},owner);verify(job.hits[i]and target.health==health,'every wall hit applies once without replaying the victim reaction')end
 clock=job.started+move.duration*1000;state(100,move.animation,move.nodeValue);command('heatRushEnd',{action=job.action,completed=true},owner);verify(not rush.leases[owner]and not owner.invincible and not target.ignore and target.nativeFloor,'finished wall sequence restores AI and settles the victim')
 getCell=oldCell;P.path=oldPath
else
 local H=PY.HeatRush;PY.cancelAction(p,'wall_test');H.clear(p);PY.HeatActions.clear();PY.resetPlayer(p,'wall_test');clock=clock+2000;PY.Heat.stop(p,'test');p.data.ProjectYakuzaStyle=style.id;p.held=token;p.x=0;p.y=0;p.attacking=false;p.isLocalPlayer=function()return true end;z.x=.7;z.y=0;z.health=10;z.useless=false;z.knock=false;z.nativeFloor=false;z.front=false;z.isOnFloor=function(self)return self.nativeFloor==true end;phase=nil;mouse[1]=true;PY.Weapons.sync(p)
 local oldCell=getCell;getCell=function()return {getGridSquare=function(_,x,y)return {x=x,y=y,isWallTo=function(_,other)return x==1 and other.x==0 end,isWindowTo=function()return false end,isDoorTo=function()return false end}end}end
 local pose={x=1-motion.wallDepth,y=.15,fx=1,fy=0,wallX=1,wallY=.15,wallNX=1,wallNY=0};PY.setHeat(p,100)
 verify(PY.requestAction(p,'grabHeat',nil,{z=z,fromGrab=true,pose=pose}),'original wall scene starts through the shared owner handler');local context=PY.activeActions[p];local action=context.timedAction;fire('OnPlayerUpdate',p)
 verify(not action.cleaned and p.x==0 and p.y==0 and z.x==.7 and z.y==0,'native cinematic startup preserves both initial positions: '..tostring(action.started)..'/'..tostring(action.cleaned)..'/'..tostring(action:isValid()))
 phase=.01;fire('OnPlayerUpdate',p);verify(context.heatPaid and math.abs(PY.getHeat(p)-(100-100/3))<1e-6,'one main bar pays once after visible playback: '..tostring(context.heatPaid)..'/'..tostring(PY.getHeat(p))..'/'..tostring(action.cleaned))
 for i,c in ipairs(move.contacts)do phase=c.atMs/1000+.001;fire('OnPlayerUpdate',p);verify(action.success[i]and math.abs(z.vars.ProjectYakuzaHeatVictimPhase-phase/move.duration)<1e-8,'all wall kicks share the actor source clock')end
 phase=move.duration;fire('OnPlayerUpdate',p);verify(action.cleaned and not z.useless and not p.blocked,'completed owner sequence releases both actors');getCell=oldCell
end
return 'PASS '..count..' Akiyama wall pair source timing, continuous entry, grab ownership and replay safety checks'
