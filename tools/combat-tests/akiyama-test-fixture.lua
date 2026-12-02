local style=PY.getStyle('akiyama_y5')
local function empty(values)for _ in pairs(values)do return false end;return true end
local held=weapon(PY.TOKEN);p.held=held
function held:getMaxHitCount()return 3 end
function held:getWeaponSprite()return 'ProjectYakuza_EmptyHand'end
function held:getPushBackMod()return self.push or .3 end
function held:setPushBackMod(v)self.push=v end
function held:getKnockdownMod()return self.knock or 1 end
function held:setKnockdownMod(v)self.knock=v end
function held:isKnockBackOnNoDeath()return self.knockback~=false end
function held:setKnockBackOnNoDeath(v)self.knockback=v end
function held:isAlwaysKnockdown()return self.always==true end
function held:setAlwaysKnockdown(v)self.always=v end
check(style and PY.validateStyle(style),'optional style registers with the production schema')
check(style.sounds.heavyImpact=='ProjectYakuza_Akiyama_Special','launcher impact excludes the long fight-finishing cue')
local listed=false
for _,entry in ipairs(PY.listStyles())do if entry.id==style.id then listed=entry.name==style.name end end
check(listed,'registered Akiyama appears in the shared settings and phone style list')
for _,side in ipairs({'left','right'})do
 check(PY.StyleSlots.assign(p,side,style.id)and PY.StyleSlots.id(p,side)==style.id,'Akiyama can be assigned to the '..side..' selector slot')
end
check(style.previewImage=='media/textures/ProjectYakuza/AkiyamaPreview.png','phone preview resolves the supplied optimized portrait')
check(PY.getStyle('dragon_of_dojima')==baseline and #baseline.lightAttacks==4,'core reference style is preserved')
check(#style.lightAttacks==8 and style.finisherBranches==4,'eight grounded kicks and four finisher branches')
check(style.actions.grab and style.actions.grab.enabled and style.actions.heatActivation==nil and style.combatVoices,'Akiyama uses selected-character voice hooks without inheriting Kiryu controllers')
for _,move in ipairs(style.lightAttacks)do check(move.kick and move.fullBody and PY.NetworkProtocol.move(style.id,move.nodeValue)==move,'full-body kick is known to the authoritative catalog')end
for key,move in pairs(style.actions.finisher.variants)do check(PY.NetworkProtocol.move(style.id,move.nodeValue)==move,'finisher/air variant resolves on server: '..key)end
local network=PY.NetworkCatalog[style.id]
check(style.actions.grab==PY.AkiyamaGrab and #style.actions.grab.strikes==2,'original Akiyama grab set is registered')
check(style.tauntReactions.requireThreat and style.tauntReactions.radius==5,'Akiyama uses shared threat-gated attraction')
check(style.actions.finisher.variants.default.heatAuraColor[1]==1,'launcher switches to red heat')
check(network and #network==89,'optional style registers its scoped native playback catalog')
for _,entry in ipairs(network)do local view=style;for _,c in ipairs(entry.conditions)do if c.name=='ProjectYakuzaWeaponProfile'and c.value~=''then view=PY.Weapons.views[style.id][c.value]end end;check(PY.NetworkProtocol.supports(view,entry),'configured observer clip is authorized: '..entry.id)end
local function finish()
 p.attacking=false;fire('OnPlayerAttackFinished',p,p:getPrimaryHandItem())
end
local function swing()
 mouse[0]=true;p.attacking=true;fire('OnWeaponSwing',p,p:getPrimaryHandItem());mouse[0]=false
 return PY.stateFor(p).activeLightMove
end
PY.selectStyle(p,style.id)
for i=1,8 do
 local state=PY.stateFor(p);state.lastDown=false
 local move=swing();check(move==style.lightAttacks[i],'actual native swing selects grounded kick '..i)
 finish();clock=clock+20
 check(p:GetVariable('ProjectYakuzaMove')=='','finished kick cannot re-arm a stale attack selector during the native return to stance')
end
PY.resetPlayer(p,'test_launcher')
local regular=style.actions.finisher.variants.regularHeavy
check(regular.neutralHeavy and not regular.afterLight and not regular.juggle and not regular.heatStocks,'regular heavy has no launcher, combo or Heat requirement')
for _,heat in ipairs({0,1,PY.Heat.stockSize(p)-.01})do
 PY.setHeat(p,heat)
 check(PY.queueFinisher(p),'Heavy remains available below the launcher threshold')
 check(PY.stateFor(p).finisherMove==regular and PY.activeActions[p].variant=='regularHeavy','low Heat selects the regular heavy through the shared action resolver')
 check(math.abs(PY.getHeat(p)-heat)<.000001,'regular heavy spends no Heat')
 finish();PY.resetPlayer(p,'test_launcher')
end
PY.setHeat(p,PY.Heat.stockSize(p));p.reject=true
check(not PY.queueFinisher(p)and math.abs(PY.getHeat(p)-PY.Heat.stockSize(p))<.000001,'rejected native launcher spends no Heat')
p.reject=false
local savedFallback=style.actions.finisher.variants.default.heatFallback
style.actions.finisher.variants.default.heatFallback='missing'
check(not PY.validateStyle(style),'invalid Heat fallback reference is rejected')
style.actions.finisher.variants.default.heatFallback=savedFallback
PY.setHeat(p,PY.Heat.stockSize(p))
check(PY.queueFinisher(p),'neutral heavy starts the original launcher')
check(PY.stateFor(p).finisherMove==style.actions.finisher.variants.default,'launcher reaches the production native controller')
check(math.abs(PY.getHeat(p))<.000001,'launcher spends exactly one main bar once')
finish()
check(p:GetVariable('ProjectYakuzaMove')=='','launcher completion cannot briefly select the first rush attack')
local function zombie()
 local z={vars={},x=.7,y=0,useless=false,ignore=false,deferred=true,target=p,health=10}
 function z:setVariable(k,v)self.vars[k]=v end
 function z:GetVariable(k)return self.vars[k]end
 function z:isDead()return self.dead==true end
 function z:isOnFloor()return self.floor==true end
 function z:isKnockedDown()return self.down==true end
 function z:setKnockedDown(v)self.down=v end
 function z:setOnFloor(v)self.floor=v end
 function z:setFallOnFront(v)self.front=v end
 function z:setHitForce(v)self.force=v end
 function z:setReanimateTimer(v)self.reanimate=v end
 function z:getReanimateTimer()return self.reanimate or 0 end
 function z:setStaggerBack(v)self.stagger=v end
 function z:getX()return self.x end;function z:getY()return self.y end;function z:getZ()return 0 end
 function z:isUseless()return self.useless end;function z:setUseless(v)self.useless=v end
 function z:getIgnoreMovement()return self.ignore end;function z:setIgnoreMovement(v)self.ignore=v end
 function z:isDeferredMovementEnabled()return self.deferred end;function z:setDeferredMovementEnabled(v)self.deferred=v end
 function z:getTarget()return self.target end;function z:setTarget(v)self.target=v end
 function z:setHitFromBehind(v)self.behind=v end;function z:setHitReaction(v)self.reaction=v end
 function z:reportEvent(v)self.event=v end
 return z
end
local J=PY.Juggling;local A=PY.AerialCombat;local z=zombie()
check(not J.canHit(p,z,style.id,style.actions.finisher.variants.air_1),'aerial server contact requires a confirmed owned window')
local function launch(victim)
 victim.floor=false;victim.down=false
 local result,active=J.hit(p,victim,J.plan(style,style.actions.finisher.variants.default),{})
 check(result and active,'confirmed source launcher opens a bounded juggle window')
 return result
end
launch(z)
check(J.canHit(p,z,style.id,style.actions.finisher.variants.air_1),'confirmed owned window authorizes an aerial contact')
check(not J.canHit({},z,style.id,style.actions.finisher.variants.air_1),'another attacker cannot reuse the aerial window')
check(not J.canHit(p,z,'other_style',style.actions.finisher.variants.air_1),'another style cannot reuse the aerial window')
check(z.ignore and z.useless and not z.deferred and z:GetVariable('ProjectYakuzaAerialVictim')=='launch','supplied launch pose owns movement overrides')
check(PY.getPlayerStyle(p).combatMode==style.id..':air','nearby owned confirmed launch selects the aerial view')
for i=1,4 do
 local view=PY.getPlayerStyle(p);PY.stateFor(p).lastDown=false
 local move=swing();check(move==view.lightAttacks[i]and move.juggle.kind=='followup','production combo selects aerial strike '..i)
 local stamp={};local result,active=J.hit(p,z,J.plan(view,move),stamp)
 check(result and active and z:GetVariable('ProjectYakuzaAerialVictim')==tostring(i),'confirmed aerial hit selects original victim motion '..i)
 local duplicate,same=J.hit(p,z,J.plan(view,move),stamp);check(duplicate==nil and same and J.get(z).hits==i,'duplicate contact cannot add an aerial hit')
 finish();clock=clock+30
end
local view=PY.getPlayerStyle(p);PY.stateFor(p).lastDown=false;local ender=swing();check(ender==view.lightAttacks[5]and ender.juggle.kind=='ender','fifth aerial input selects the supplied ender')
J.hit(p,z,J.plan(view,ender),{})
check(not J.get(z)and PY.getPlayerStyle(p)==style and z:GetVariable('ProjectYakuzaAerialVictim')=='land','ender closes gameplay window and plays landing')
finish();clock=clock+1535;A.tick()
check(not z.useless and not z.ignore and z.deferred and z.target==p and empty(A.victims),'landing restores captured AI and movement state')
check(z.floor and z.down,'completed original aerial landing enters native ground state')
clock=clock+1000;launch(z);pausedTest=true
isGamePaused=function()return pausedTest end
clock=clock+3000;J.tick();A.tick();check(J.get(z)~=nil,'pause does not consume the juggle window')
pausedTest=false;clock=clock+1401;J.tick();check(not J.get(z),'soft timeout ends the aerial view')
clock=clock+1535;A.tick();check(not z.ignore and not z.useless,'timeout landing cleans overrides')
clock=clock+1000;launch(z);PY.selectStyle(p,'dragon_of_dojima')
check(not J.get(z)and not z.ignore and not z.useless and PY.getPlayerStyle(p)==baseline,'style change restores victim and default gameplay')
PY.selectStyle(p,style.id);clock=clock+1000;launch(z);z.dead=true;J.tick();A.tick()
check(not z.ignore and not A.victims[z],'death cancels supplied presentation without reviving victim')
z=zombie();clock=clock+1000;launch(z);fire('OnSave')
check(empty(A.victims)and not z.ignore and not A.targets[p],'save cleanup restores presentation resources')
check(not pcall(PY.StyleViews.register,style.id,'bad',{id='another_style'}),'view cannot replace style identity')
PY.StyleViews.provider(style.id,function()error('failed selector')end)
check(PY.getPlayerStyle(p)==style,'failed provider safely returns base style')
PY.StyleViews.provider(style.id,function()return 'missing' end)
check(PY.getPlayerStyle(p)==style,'unknown provider view safely returns base style')
A.register(style.id,{view='air',range=1.5,landingMs=1534,landingKnockdown=true,groundSeconds=2,hitPhases={'1','2','3','4'}})
do
 local F=PY.FinisherChains
 check(F.valid(style),'framework accepts the supplied three-stage finisher sequence')
 local bad={};for key,value in pairs(style)do bad[key]=value end;bad.finisherChains={loop={'after_4','after_4'}}
 check(not PY.validateStyle(bad),'framework rejects repeated finisher stages')
 PY.resetPlayer(p,'triple_test')
 for i=1,4 do PY.stateFor(p).lastDown=false;swing();finish();clock=clock+10 end
 check(PY.queueFinisher(p),'first finisher queues after the fourth light')
 fire('OnPlayerUpdate',p)
 check(PY.stateFor(p).finisherMove==style.actions.finisher.variants.after_4,'production update starts the first finisher stage')
 check(PY.queueFinisher(p),'fresh heavy queues stage two')
 finish();fire('OnPlayerUpdate',p)
 check(PY.stateFor(p).finisherMove==style.actions.finisher.variants.double_after_4,'production update starts the double finisher')
 check(PY.queueFinisher(p),'fresh heavy queues stage three while the double plays')
 finish();fire('OnPlayerUpdate',p)
 check(PY.stateFor(p).finisherMove==style.actions.finisher.variants.triple_after_4,'production update starts the supplied third finisher')
 check(not PY.queueFinisher(p),'exhausted sequence cannot queue a fourth finisher')
 finish();PY.resetPlayer(p,'triple_end')
 local s=PY.stateFor(p);s.step=4;s.finishedAt=clock
 check(not PY.requestAction(p,'finisher','triple_after_4'),'direct third-stage request cannot skip prior native completions')
 local proof={};local first=style.actions.finisher.variants.after_4;local second=style.actions.finisher.variants.double_after_4;local third=style.actions.finisher.variants.triple_after_4
 check(not F.allowSwing(proof,style,third,3,clock),'server proof cannot start at the third finisher')
 check(F.allowSwing(proof,style,first,1,clock)and F.allowSwing(proof,style,second,2,clock+50)and F.allowSwing(proof,style,third,3,clock+100),'framework accepts ordered server finisher stages')
 check(not F.allowSwing(proof,style,second,2,clock+150),'stale sequence stage cannot rewind the server proof')
 proof={};F.allowSwing(proof,style,first,1,clock)
 check(not F.allowSwing(proof,style,second,2,clock+first.duration*1000+style.comboResetMs+251),'expired server finisher proof cannot advance')
end
do
 local H=PY.HitResponses
 style.hitResponses.daze={kind='stun',force=0,durationMs=900,maxDurationMs=1500,presentation='tests.daze'}
 check(PY.validateStyle(style),'framework accepts a configurable stun profile')
 local response=H.resolve(style,{hitResponse='daze'})
 check(response.durationMs==900 and response.maxDurationMs==1500 and response.style==style.id,'stun metadata resolves from the shared style')
 local target=zombie()
 function target:setStaggerBack(v)self.stagger=v end
 function target:setHitForce(v)self.force=v end
 function target:setAttackOutcome(v)self.outcome=v end
 check(H.apply(p,target,response)and target.ignore and target.useless and target.vars.ProjectYakuzaStunned,'configured stun captures native movement flags')
 check(target.vars.ProjectYakuzaStunStyle==style.id and target.vars.ProjectYakuzaStunPresentation=='tests.daze','native stun selectors expose style and presentation')
 clock=clock+600;H.apply(p,target,response);clock=clock+600;H.apply(p,target,response)
 check(H.stuns[target].remaining==300,'repeated stuns respect the configured absolute cap')
 clock=clock+301;H.tickStuns()
 check(not H.stuns[target]and not target.ignore and not target.useless and target.deferred,'stun expiry restores captured native state')
 H.apply(p,target,response);pausedTest=true;clock=clock+2000;H.tickStuns();pausedTest=false
 check(H.stuns[target].remaining==900,'paused stun keeps its remaining duration')
 clock=clock+901;H.tickStuns();check(not target.ignore and not target.vars.ProjectYakuzaStunned,'paused stun eventually restores presentation flags')
 check(not H.stun(target,{durationMs=0/0},p)and not H.stun(target,{durationMs=5001},p),'invalid remote stun durations cannot change native state')
 H.apply(p,target,response);PY.selectStyle(p,'dragon_of_dojima');H.tickStuns()
 check(not target.ignore and not H.stuns[target],'stun ownership is released after a style change')
 PY.selectStyle(p,style.id)
 local saved=style.hitResponses.daze.durationMs;style.hitResponses.daze.durationMs=6000
 check(not PY.validateStyle(style),'style schema rejects an unbounded stun duration');style.hitResponses.daze.durationMs=saved
end
do
 local future={id='tests.future_aerial',name='Future style',lightAttacks={{animation='Bob_AttackPunch01_Hit',nodeValue='future_light',duration=1}},actions={},heat=false,
  juggling={windowMs=500,maxDurationMs=1500,maxHits=2,presentation='tests.future_air'}}
 PY.registerStyle(future);PY.StyleViews.register(future.id,'air',{lightAttacks=future.lightAttacks})
 PY.AerialCombat.register(future.id,{view='air',range=1.25,landingMs=500,launchPhase='rise',hitPhases={'kick'},landingPhase='fall'})
 PY.selectStyle(p,future.id)
 local target=zombie();J.hit(p,target,J.plan(future,{juggle={kind='launch'}}),{})
 check(PY.getPlayerStyle(p).combatMode==future.id..':air'and target.vars.ProjectYakuzaAerialStyle==future.id and target.vars.ProjectYakuzaAerialVictim=='rise','core aerial controller supports another style without Akiyama logic')
 PY.selectStyle(p,'dragon_of_dojima')
 check(not target.ignore and not target.useless and not PY.AerialCombat.victims[target],'future style uses the same shared aerial interruption cleanup')
end
do
 PY.selectStyle(p,style.id);PY.resetPlayer(p,'cancel_regression')
 local s=PY.stateFor(p);local move=style.lightAttacks[1]
 s.active=true;s.step=1;s.activeLightMove=move;s.queued=0
 p:setVariable('ProjectYakuzaHitMarker',move.nodeValue);p:setVariable('ProjectYakuzaChainReady',move.nodeValue)
 check(not PY.tryRecoveryCancel(p,style,s),'unchained Akiyama attacks cannot be cut off by the early marker')
 s.queued=1;p:setVariable('ProjectYakuzaHitMarker','')
 check(not PY.tryRecoveryCancel(p,style,s),'queued followups cannot skip the original contact')
 p:setVariable('ProjectYakuzaHitMarker',move.nodeValue)
 check(PY.tryRecoveryCancel(p,style,s)and s.recoveryReleased,'queued post-contact Akiyama followup uses the shared recovery-cancel controller')
 check(move.speed==1 and style.attackSpeed==1 and move.chainAt<.5,'earlier handoffs preserve original playback speed')
 check(style.actions.runningAttack.variants.dropkick.nodeValue=='akiyama_y5_runheavy'and style.actions.runningAttack.variants.dropkick.damageMultiplier>PY.AkiyamaMoves.RunKnee.damageMultiplier,'running heavy has a distinct move ID and stronger knee damage')
 PY.resetPlayer(p,'cancel_regression_end')
end
do
 local tint=style.heatAuraColor
 check(tint[1]==.38 and tint[2]==.74 and tint[3]==1,'Akiyama config supplies the requested light-blue aura')
 style.heatAuraColor={1,0/0,1};check(not PY.validateStyle(style),'invalid non-finite aura components are rejected')
 style.heatAuraColor=tint;check(PY.validateStyle(style),'restored source palette validates')
end
do
 local R=PY.RunningAttacks;local aiming=p.isAiming;local getX=p.getX
 function p:isAiming()return false end
 function p:isRunning()return self.running==true end
 function p:isSprinting()return false end
 function p:setMoving(v)self.moving=v end
 function p:setForwardDirection(x,y)self.forwardX=x;self.forwardY=y end
 function p:DirectionFromVector()end
 function p:getCurrentActionContextStateName()return 'movement' end
 function p:getX()return self.runx or 0 end
 ZombRand=function()return 0 end
 for _,id in ipairs({'dragon_of_dojima',style.id})do
  PY.resetPlayer(p,'switch_running_test');p.attacking=false;mouse[0]=false;mouse[1]=false;mouse[2]=false
  check(PY.selectStyle(p,id),'running regression changes the equipped style')
  p.running=true;p.runx=0;R.players[p]=nil;R.update(p)
  for i=1,2 do clock=clock+80;p.runx=p.runx+.1;R.update(p)end
  mouse[2]=true;clock=clock+20;p.runx=p.runx+.03;R.update(p)
  check(not PY.stateFor(p).active and not R.active[p],'a brief run cannot trigger a running heavy: '..id)
  mouse[2]=false
  for i=1,8 do clock=clock+80;p.runx=p.runx+.1;R.update(p)end
  mouse[2]=true;clock=clock+20;p.runx=p.runx+.03;R.update(p)
  local selected=PY.getStyle(id).actions.runningAttack.variants.dropkick
  check(PY.stateFor(p).finisherMove==selected and PY.stateFor(p).active,'first Heavy after a style switch starts its running heavy instead of M1: '..id..' move='..tostring(p:GetVariable('ProjectYakuzaMove'))..' active='..tostring(PY.stateFor(p).active)..' run='..tostring(R.players[p].runMs)..' pending='..tostring(R.players[p].pending~=nil)..' ticket='..tostring(R.tickets[p]~=nil)..' ready='..tostring(R.ready(p)))
  check(p:GetVariable('ProjectYakuzaMove')==selected.nodeValue and R.active[p]and R.active[p].move==selected,'running heavy primes the correct native selector and movement ticket: '..id)
  finish();check(not R.active[p]and not R.tickets[p],'running-heavy completion releases its movement ticket')
 end
 p.isAiming=aiming;p.getX=getX;mouse[2]=false;PY.resetPlayer(p,'switch_running_end')
end
do
 local H=PY.HitResponses;local st=style
 check(st.enemyReactions and st.soundVariety and st.hudScale==.81 and st.bloodEffects=='yakuza6','Akiyama opts into original enemy reactions, matched contact blood, varied sounds and compact HUD')
 check(baseline.inertialParticles and baseline.inertialParticles.color[1]==1 and baseline.inertialParticles.color[2]==1 and baseline.inertialParticles.color[3]==1,'Dragon opts into shared white inertial particles')
 for i,move in ipairs(st.lightAttacks)do
  check(move.speed==1 and move.chainAt>move.impact and move.chainAt-move.impact<.08,'rush handoff follows contact by one source frame '..i)
  check(PY.NetworkProtocol.reaction(st.id,H.reaction(st,move,i)),'server authorizes the style-owned original light reaction '..i)
 end
 check(H.resolve(st,st.actions.finisher.variants.after_1).kind=='stagger','finishing kicks retain native stumble physics')
 check(H.resolve(st,st.actions.runningAttack.variants.dropkick).kind=='knockdown','running Heavy has native knockdown payoff')
 check(not H.reaction(st,st.actions.runningAttack.variants.dropkick,1),'knockdowns cannot be overwritten by cosmetic standing reactions')
 for _,move in pairs(st.actions.runningAttack.variants)do
  if move.variant~='dropkick'then check(H.resolve(st,move).kind=='stagger','running lights explicitly stumble victims')end
 end
 local V=PY.SoundVariety;local last
 ZombRand=function(n)return math.max(0,n-1)end
 for _,key in ipairs({'kickImpact','kickSwing','finisher','guardHit','throwImpact'})do
  local name=st.sounds[key];local seen={};last=nil
  for i=1,V.pools[name]*2 do
   local index=V.next(p,st,name);check(index and index~=last,'Akiyama original sound bag avoids adjacent repeats '..key);last=index;seen[index]=true
  end
  local n=0;for _ in pairs(seen)do n=n+1 end;check(n==V.pools[name],'Akiyama original sound bag covers every supplied waveform '..key)
 end
end
do
 check(baseline.sounds.heatStart=='ProjectYakuza_Y6_ChargeStart' and baseline.sounds.heatOnA=='ProjectYakuza_Y6_HeatOnA' and baseline.sounds.heatOnB=='ProjectYakuza_Y6_HeatOnB','Dragon activation uses original Y6 cues')
 check(not baseline.sounds.heatStartLayer and not baseline.sounds.heatIgnition and not baseline.sounds.heatSurge,'Dragon activation omits unrelated Kiwami 2 overlays')
 local R=PY.TauntReactions;local target=zombie();local oldCell,oldInstance,oldPath=getCell,instanceof,PY.NetworkProtocol.path
 function target:isAttacking()return false end
 function target:addAggro(actor,amount)self.aggro=amount end
 function target:getOnlineID()return 999 end
 target.x=p:getX()+1;target.y=p:getY();target.target=nil
 instanceof=function(z,kind)return z==target and kind=='IsoZombie'end
 local list={size=function()return 1 end,get=function()return target end}
 getCell=function()return{getGridSquare=function()return{getMovingObjects=function()return list end}end}end
 PY.NetworkProtocol.path=function()return true end
 check(not R.canTaunt(p,style),'production Akiyama taunt rejects unthreatened surroundings')
 target.target=p;check(R.canTaunt(p,style),'production Akiyama taunt accepts a nearby pursuing threat')
 target.target=nil;check(#R.react(p,style)==1 and target.target==p and target.aggro==3,'production Akiyama taunt attracts eligible nearby zombies')
 target.x=p:getX()+10;check(not R.canTaunt(p,style),'distant zombies cannot authorize Akiyama taunt')
 getCell,instanceof,PY.NetworkProtocol.path=oldCell,oldInstance,oldPath
end
do
 check(style.hudScale==.81,'Akiyama keeps shared HUD settings with a ten-percent smaller base')
 check(math.abs(style.lightAttacks[1].damageMultiplier-.63)<.00001 and style.lightAttacks[1].damageMultiplier<baseline.lightAttacks[1].damageMultiplier,'Akiyama light damage is slightly below Dragon')
 for direction,move in pairs(style.actions.quickstep.variants)do
  local reference=baseline.actions.quickstep.variants[direction]
  check(math.abs(move.duration-reference.duration)<.000001 and move.distance==reference.distance,'Akiyama quickstep matches Dragon movement '..direction)
 end
end
do
 PY.selectStyle(p,style.id);PY.resetPlayer(p,'aerial_buffer_test');clock=clock+1000
 PY.setHeat(p,PY.Heat.stockSize(p))
 check(PY.queueFinisher(p),'launcher starts for early aerial input')
 local state=PY.stateFor(p);local launcher=state.finisherMove
 mouse[0]=true;fire('OnPlayerUpdate',p);mouse[0]=false
 check(state.aerialQueued and state.queued==1,'light input buffers during launcher before its impact')
 p:setVariable('ProjectYakuzaHitMarker',launcher.nodeValue);p:setVariable('ProjectYakuzaAerialReady',launcher.nodeValue)
 check(not PY.tryRecoveryCancel(p,PY.getPlayerStyle(p),state),'early handoff requires a confirmed airborne target')
 local victim=zombie();launch(victim)
 check(PY.tryRecoveryCancel(p,PY.getPlayerStyle(p),state),'confirmed launch releases recovery at the original post-contact marker')
 finish();check(state.queued==1 and not state.active,'launcher completion preserves buffered aerial input')
 state.lastDown=false;local jump=swing()
 check(jump==PY.getPlayerStyle(p).lightAttacks[1] and jump.duration==.6 and jump.impact> .7,'first aerial followup uses the original jump-in segment')
 finish();clock=clock+151;J.tick();A.tick()
 check(not J.get(victim)and victim:GetVariable('ProjectYakuzaAerialVictim')=='land','missed aerial input starts the original fall')
 clock=clock+1535;A.tick()
 check(victim.floor and victim.reanimate>=60,'finished fall remains prone for at least two native seconds')
 PY.resetPlayer(p,'aerial_confirm_test');clock=clock+1000;victim=zombie();launch(victim)
 state=PY.stateFor(p);state.lastDown=false;local move=swing();local stamp=state.multiHitToken
 J.hit(p,victim,J.plan(PY.getPlayerStyle(p),move),stamp)
 J.beginAttack(p,PY.getPlayerStyle(p),move,stamp)
 check(not J.states[victim].pendingAttack,'late attack snapshot cannot rearm a confirmed aerial hit as a miss')
 finish();clock=clock+151;J.tick();A.tick()
 check(J.get(victim)and victim:GetVariable('ProjectYakuzaAerialVictim')~='land','confirmed aerial hit cancels the miss deadline')
 J.finish(victim,'timeout',false);victim.floor=true;A.tick()
 check(not A.victims[victim]and victim.reanimate>=60,'native floor detection during landing preserves prone recovery')
 A.clear();J.clearAll()
end
do
 check(style.actions.runningAttack.runupMs==650 and baseline.actions.runningAttack.runupMs==650,'both styles require sustained running')
 check(style.locomotion and baseline.locomotion,'styles opt into shared fatigue-aware locomotion')
 check(style.hitEffectColor[3]==1 and style.hitEffectColor[1]<style.hitEffectColor[2]and not baseline.hitEffectColor,'Akiyama blue impacts are isolated from Dragon')
 local R,Q=PY.RunningAttacks,PY.Quicksteps;PY.selectStyle(p,style.id);PY.resetPlayer(p,'forward_step_test')
 local oldMove,oldCan=p.moveUnmodded,Q.canMove;local moved=0
 function p:moveUnmodded(dx,dy)moved=moved+math.sqrt(dx*dx+dy*dy)end
 Q.canMove=function()return true end
 R.active[p]={move=style.actions.runningAttack.variants.right,moved=0,dx=1,dy=0,oldIgnore=false,oldBlock=false}
 p:setVariable('ProjectYakuzaRunProgress','1');p:setVariable('ProjectYakuzaRunRecover','')
 for i=1,12 do R.advance(p)end
 check(math.abs(moved-.5)<.000001,'running strike advances by its bounded half-tile step')
 R.finish(p);Q.canMove=function()return false end
 R.active[p]={move=style.actions.runningAttack.variants.right,moved=0,dx=1,dy=0,oldIgnore=false,oldBlock=false}
 p:setVariable('ProjectYakuzaRunProgress','1');R.advance(p)
 check(R.active[p].blocked and math.abs(moved-.5)<.000001,'running step stops at collision without teleporting')
 R.finish(p);Q.canMove=oldCan;p.moveUnmodded=oldMove
 local slot=style.actions.grab
 local pair={pairPhase='strike1',pairMoving=false,pairOffset={forward=1,right=.1},phaseAt=0}
 local first=PY.GrabRules.alignment(slot,'hold',pair,1000)
 check(math.abs(first.forward-1)<.000001 and pair.pairBlendMs==280,'grab return begins at the last paired pose and uses its full animation blend')
 local mid=PY.GrabRules.alignment(slot,'hold',pair,1140)
 check(mid.forward~=slot.holdOffset.forward,'grab position does not finish before the animation blend')
 local last=PY.GrabRules.alignment(slot,'hold',pair,1280)
 check(math.abs(last.forward-slot.holdOffset.forward)<.000001,'grab return reaches the holding offset at the end of the blend')
end
do
 local W=PY.Weapons
 for _,pair in ipairs({{'bat','Base.BaseballBat'},{'knife','Base.HuntingKnife'},{'blade','Base.Katana'}})do
  PY.resetPlayer(p,'weapon_profile_test');p.held=weapon(pair[2]);W.sync(p);p.data.ProjectYakuzaStyle=style.id
  local view=PY.getPlayerStyle(p)
  check(view.weaponProfile==pair[1]and #view.lightAttacks==3,'Akiyama has the original weapon combo '..pair[1])
  check(not view.finisherChains and not view.crouchedTaunts and not view.juggling,'weapon profiles cannot inherit incompatible unarmed controllers')
  for i=1,3 do
   PY.stateFor(p).lastDown=false;local move=swing();check(move==view.lightAttacks[i],'Akiyama weapon chain preserves each source swing')
   local token=PY.stateFor(p).multiHitToken;fire('OnWeaponSwing',p,p.held);check(PY.stateFor(p).multiHitToken==token,'replayed swing event cannot skip a weapon animation')
   check(PY.NetworkProtocol.move(style.id,move.nodeValue)==move,'weapon contact is registered for server authority')
   finish();clock=clock+20
  end
  check(PY.queueFinisher(p),'weapon heavy is available');check(PY.stateFor(p).finisherMove==view.actions.finisher.variants.default,'weapon heavy selects its original source move');finish()
  check(view.actions.block and view.actions.styleEntry,'weapon guard and entry are provided')
 end
 p.held=held;W.sync(p);PY.resetPlayer(p,'weapon_profile_test_end')
end
return 'PASS '..checks..' production style registration, native input, grounded/aerial chains, catalogs and interruption checks'
