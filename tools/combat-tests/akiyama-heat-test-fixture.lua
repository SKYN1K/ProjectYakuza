do
 local PY=ProjectYakuza;local base=PY.getStyle('akiyama_y5');local R=PY.HeatRushRules
 local added=0;local function verify(value,message)added=added+1;assert(value,message)end
 for _,key in ipairs({'stomp','bat','knife','katana'})do
  local profile=key=='katana'and'blade'or key
  local view=key=='stomp'and base or PY.Weapons.views[base.id][profile]
  local move=view.actions[key=='stomp'and'groundHeat'or'heatAction'];local motion=R.motion(move)
  verify(move and move.syncPaired and not move.qte,'ordinary paired Heat Action needs no special combo')
  verify(move.speed==1 and move.duration==motion.duration,'original source speed and paired duration')
  verify(motion.actorAnimation==move.animation and motion.targetAnimation==move.targetAnimation,'isolated original paired clips')
  verify(#motion.actor==#motion.victim and #motion.actor==math.floor(move.duration*30+.5)+1,'complete shared source path')
  verify(math.abs(move.heatStocks-(key=='stomp'and 2/3 or 4/3))<1e-9,'small-block action cost')
  local total=0;local last=-1
  for _,contact in ipairs(move.contacts)do verify(contact.atMs>last and contact.atMs<move.duration*1000,'ordered source collision inside scene');last=contact.atMs;total=total+contact.damageMultiplier end
  verify(math.abs(total-(key=='stomp'and 4.5 or 1.5))<1e-9,'bounded original damage weights')
  for _,event in ipairs(move.audioEvents)do verify(event.atMs>=0 and event.atMs<=move.duration*1000 and view.sounds[event.cue]~=nil,'original sound resolves within the selected style')end
 end
 if PY.HeatRushServer then
  local rush=PY.HeatRushServer
  for index,key in ipairs({'stomp','bat','knife','katana'})do
   local owner=player(180+index,0);owner.data.ProjectYakuzaStyle=base.id
   local target=zombie(18000+index,.8);target.y=0;target.health=10;target.floor=key=='stomp';target.knock=key=='stomp';target.nativeFloor=key=='stomp';target.front=false
   function target:getForwardDirection()return {getX=function()return 1 end,getY=function()return 0 end}end
   function target:isOnFloor()return self.nativeFloor==true end
   function target:isKnockedDown()return self.knock==true end
   local profile=key=='stomp'and''or key=='katana'and'blade'or key
   if key~='stomp'then
    local item={data={},getCondition=function()return 10 end,getMinDamage=function()return 1 end,getMaxDamage=function()return 1 end}
    function item:getFullType()return key=='bat'and'Base.BaseballBat'or key=='knife'and'Base.HuntingKnife'or'Base.Katana'end
    function item:getModData()return self.data end;owner.hand=item
   end
   local view=key=='stomp'and base or PY.Weapons.views[base.id][profile];local move=view.actions[key=='stomp'and'groundHeat'or'heatAction'];local request=95000+index
   local function neutral(heat,extra)
    local a={style=base.id,weaponProfile=profile,clip='',move=view.lightAttacks[1].nodeValue,swing=95000+index,rightAim=true,comboBusy=false,heat=heat,fuel=heat,extreme=false}
    for k,v in pairs(extra or {})do a[k]=v end;snapshot(owner,a)
   end
   local cost=move.heatStocks*PY.HeatRules.stockSize(view)
   local args={zombie=target.id,request=request,groundHeat=key=='stomp',weaponHeat=key~='stomp'}
   neutral(cost-.01);command('heatRushBegin',args,owner);verify(not rush.leases[owner],'server rejects insufficient fractional Heat')
   neutral(cost);command('heatRushBegin',args,owner);local lease=rush.leases[owner];verify(lease and lease.move==move and lease.motion==R.motion(move),'server grants Akiyama own original scene at exact threshold: '..key)
   verify(not owner.invincible and not target.useless,'reservation has no premature animation locks')
   command('heatRushReady',{action=lease.action},owner);verify(lease.started and owner.invincible and target.vars.ProjectYakuzaPairedVictimClip==move.targetAnimation,'server starts isolated paired target playback')
   command('heatRushHit',{action=lease.action,index=#move.contacts},owner);verify(target.health==10,'early final contact is rejected')
   for i,contact in ipairs(move.contacts)do
    clock=lease.started+contact.atMs;neutral(0,{clip=move.animation,move=move.nodeValue});local before=target.health;command('heatRushHit',{action=lease.action,index=i,damage=9999},owner);local health=target.health
    command('heatRushHit',{action=lease.action,index=i,damage=9999},owner);verify(health<before and target.health==health,'original contact is applied once with replay-safe native damage: '..key..'/'..i)
   end
   clock=lease.started+move.duration*1000;neutral(0,{clip=move.animation,move=move.nodeValue});command('heatRushEnd',{action=lease.action,completed=true},owner)
   verify(not rush.leases[owner]and not owner.invincible and not target.ignore and not target.useless,'completion restores movement and target AI: '..key)
  end
 else
  local H=PY.HeatRush;verify(PY.getActionHandler(base.id,'heatAction')~=nil,'generic cinematic handler is available to added styles')
  for _,key in ipairs({'stomp','bat','knife','katana'})do
   PY.cancelAction(p,'test');H.clear(p);PY.HeatActions.clear();PY.resetPlayer(p,'akiyama_heat');clock=clock+2000;p.data.ProjectYakuzaStyle=base.id;p.isLocalPlayer=function()return true end;p.x=0;p.y=0;p.attacking=false;mouse[1]=true;phase=nil
   p.held=key=='stomp'and token or weapon(key=='bat'and'Base.BaseballBat'or key=='knife'and'Base.HuntingKnife'or'Base.Katana')
   function z:getForwardDirection()return {getX=function()return 1 end,getY=function()return 0 end}end
   z.x=.8;z.y=0;z.health=10;z.useless=false;z.ignore=false;z.knock=false;z.front=false;z.nativeFloor=key=='stomp';z.isOnFloor=function(self)return self.nativeFloor==true end
   PY.Weapons.sync(p);local view=PY.getPlayerStyle(p);local kind=key=='stomp'and'groundHeat'or'heatAction';local move=view.actions[kind];local cost=move.heatStocks*PY.Heat.stockSize(p)
   PY.setHeat(p,cost-.01);verify(not PY.requestAction(p,kind,nil,{z=z}),'insufficient Heat cannot start or consume action')
   PY.setHeat(p,cost);verify(PY.requestAction(p,kind,nil,{z=z}),'Akiyama scene starts from ordinary Heat input handler')
   local context=PY.activeActions[p];local action=context.timedAction;fire('OnPlayerUpdate',p);verify(not context.heatPaid,'pending native playback does not spend Heat')
   phase=.01;fire('OnPlayerUpdate',p);verify(action.seen and context.heatPaid and PY.getHeat(p)<.000001,'visible paired playback spends exact fractional cost once')
   local paid=PY.getHeat(p);fire('OnPlayerUpdate',p);verify(PY.getHeat(p)==paid,'repeated native update cannot charge twice')
   local hits=z.hits
   for i,contact in ipairs(move.contacts)do phase=contact.atMs/1000+.001;fire('OnPlayerUpdate',p);local health=z.health;fire('OnPlayerUpdate',p);verify(z.health==health and action.success[i],'source phase commits contact once')end
   verify(z.hits==hits,'paired damage never invokes a standing native reaction')
   phase=move.duration;fire('OnPlayerUpdate',p);verify(action.cleaned and not p.blocked and not z.useless,'native recovery releases pair')
  end
 end
 return 'PASS '..added..' Akiyama generic Heat Action cost, source clock, registration, playback and ownership checks'
end
