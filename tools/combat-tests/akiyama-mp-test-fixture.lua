do
 local function run()
 local PY=ProjectYakuza;local style=PY.getStyle('akiyama_y5');local J=PY.Juggling
 local owner=player(70,0);owner.data.ProjectYakuzaStyle=style.id
 local move=style.actions.finisher.variants.air_1
 local target=zombie(470,.7);target.health=10
 snapshot(owner,{style=style.id,clip=move.animation,move=move.nodeValue,swing=7001})
 local state=server.players[owner.id]
 check(state.packet.style==style.id,'server accepts the optional style catalog')
 local hits=target.hits
 check(not server.damage(owner,target,.1,false,false,state,move,style.id,nil,7001)and target.hits==hits,'server rejects aerial supplemental damage without an owned window')
 command('impact',{swing=7001,zombie=target.id},owner)
 check(not state.swings[7001].seen[target.id],'unlaunched primary report cannot confirm an aerial target')
 local launcher=style.actions.finisher.variants.default
 J.hit(owner,target,J.plan(style,launcher),7002)
 check(J.canHit(owner,target,style.id,move),'authoritative launch enables same-owner aerial damage')
 check(server.damage(owner,target,.1,false,false,state,move,style.id,nil,7003)and target.hits==hits+1,'server applies eligible aerial damage once')
 local other=player(71,0);other.data.ProjectYakuzaStyle=style.id
 snapshot(other,{style=style.id,clip=move.animation,move=move.nodeValue,swing=7101})
 check(not server.damage(other,target,.1,false,false,server.players[other.id],move,style.id,nil,7101)and target.hits==hits+1,'another player cannot damage through the owned aerial move')
 J.finish(target,'timeout',false)
 check(not server.damage(owner,target,.1,false,false,state,move,style.id,nil,7004)and target.hits==hits+1,'expired aerial window cannot authorize supplemental damage')
 PY.AerialCombat.clear()
 check(not target.ignore and not target.useless and target.deferred,'server presentation cleanup restores captured victim flags')
 local first=style.actions.finisher.variants.after_4;local second=style.actions.finisher.variants.double_after_4;local third=style.actions.finisher.variants.triple_after_4
 local accepted=state.seq
 snapshot(owner,{style=style.id,clip=third.animation,move=third.nodeValue,swing=7203})
 check(state.seq==accepted,'production server rejects a skipped third finisher state')
 for i,stage in ipairs({first,second,third})do
  snapshot(owner,{style=style.id,clip=stage.animation,move=stage.nodeValue,swing=7200+i})
  check(state.packet.move==stage.nodeValue,'production server accepts ordered finisher stage '..i)
 end
 local clean=player(72,0);clean.data.ProjectYakuzaStyle=style.id
 local light=style.lightAttacks[1]
 snapshot(clean,{style=style.id,clip=light.animation,move=light.nodeValue,swing=7300})
 local cleanState=server.players[clean.id]
 snapshot(clean,{style=style.id,clip=first.animation,move=first.nodeValue,swing=7301,attackHeatSpeed=999})
 check(not cleanState.finisherProof,'invalid state cannot prime an authoritative finisher sequence')
 style.hitResponses.netDaze={kind='stun',force=0,durationMs=900,maxDurationMs=1500,presentation='tests.net_daze'}
 local savedResponse=light.hitResponse;light.hitResponse='netDaze'
 local stunned=zombie(471,.75);stunned.health=10
 check(server.damage(clean,stunned,.1,false,false,cleanState,light,style.id,nil,7302),'server settles a configured stun hit')
 local packet
 for i=#replies,1,-1 do if replies[i].command=='damage'and replies[i].args.player==clean.id then packet=replies[i].args;break end end
 check(packet and packet.responseDurationMs==900 and packet.responseMaxDurationMs==1500 and packet.responsePresentation=='tests.net_daze','server relays bounded stun presentation metadata')
 PY.HitResponses.releaseStun(stunned,'fixture')
 client.command(P.module,'damage',packet);R.tick()
 check(PY.HitResponses.stuns[stunned]and PY.HitResponses.stuns[stunned].remaining==900,'client confirmed hit restores the configured stun duration')
 PY.HitResponses.clearStuns();light.hitResponse=savedResponse
 do
  local H=PY.HitResponses;local A=PY.AerialCombat;local sync=PY.VictimSync
  local actor=player(88,0);actor.data.ProjectYakuzaStyle=style.id
  snapshot(actor,{style=style.id,clip=light.animation,move=light.nodeValue,swing=8800})
  local victim=zombie(488,.7);victim.health=10
  local launch=J.hit(actor,victim,J.plan(style,launcher),8801)
  clock=clock+200;local late=J.snapshot(victim)
  check(late.seq==launch.seq and late.remaining==launch.remaining-200,'late aerial snapshot preserves revision and remaining deadline')
  local before=#replies;server.syncVictims(actor,p)
  check(#replies==before+1 and replies[#replies].command=='juggle'and replies[#replies].args.session==server.players[actor.id].session,'late observer receives current authoritative victim snapshot')
  J.finish(victim,'fixture',false);A.clear();J.cooldowns[victim]=nil
  H.stun(victim,{style=style.id,presentation='tests.net_daze',durationMs=900,maxDurationMs=1500},actor)
  local stun=H.snapshot(victim);clock=clock+100;local lateStun=H.snapshot(victim)
  check(lateStun.seq==stun.seq and lateStun.remaining==800,'late stun snapshot does not restart its duration')
  J.hit(actor,victim,J.plan(style,launcher),8802);local fresh=J.snapshot(victim)
  check(not H.stuns[victim]and fresh.seq>stun.seq,'authoritative launch supersedes prior stun in a shared revision order')
  J.finish(victim,'fixture',false);A.clear();J.cooldowns[victim]=nil
  local originalServer=isServer;isServer=function()return false end
  actor.data.ProjectYakuzaStyle='none';actor.equipped=false
  check(J.receive(actor,victim,fresh),'pure client receives server launch before actor style/equipment')
  J.tick();check(J.states[victim]and J.states[victim].remote,'client cannot expire server launch using stale local equipment')
  local remaining=J.states[victim].expires-clock;clock=clock+100
  J.receive(actor,victim,fresh)
  check(J.states[victim].expires-clock==remaining-100,'duplicate launch cannot extend aerial deadline')
  H.receive(actor,victim,stun)
  check(J.states[victim]and not H.stuns[victim],'late older stun cannot override newer launch')
  sync.resetOwner(actor.id);A.clear()
  local hit={};for key,value in pairs(fresh)do hit[key]=value end;hit.phase='hit';hit.hits=1
  check(J.receive(actor,victim,hit)and A.targets[actor]==victim,'missed launch recovers aerial target from a follow-up packet')
  actor.data.ProjectYakuzaStyle=style.id;actor.equipped=true
  check(PY.getPlayerStyle(actor).combatMode==style.id..':air','recovered follow-up selects the shared aerial view')
  local newer={};for key,value in pairs(stun)do newer[key]=value end;newer.seq=fresh.seq+1
  check(H.receive(actor,victim,newer)and not J.states[victim]and not A.victims[victim],'newer stun releases aerial presentation before taking movement ownership')
  J.receive(actor,victim,hit)
  check(H.stuns[victim]and not J.states[victim],'older aerial packet cannot resurrect over newer stun')
  actor.data.ProjectYakuzaStyle='none';actor.equipped=false;H.tickStuns()
  check(H.stuns[victim]and H.stuns[victim].remote,'client stun survives delayed actor equipment update')
  sync.resetOwner(actor.id);A.clear()
  check(not H.stuns[victim]and not victim.ignore and not victim.useless and victim.deferred,'session reset restores captured native movement')
  check(J.receive(actor,victim,fresh,300)and J.states[victim].expires-clock==fresh.remaining-300,'queued aerial packet subtracts its deferred age')
  sync.resetOwner(actor.id);A.clear()
  check(not J.receive(actor,victim,fresh,fresh.remaining+1)and not J.states[victim],'expired deferred launch cannot restart aerial state')
  sync.resetOwner(actor.id);A.clear()
  check(H.receive(actor,victim,stun,250)and H.stuns[victim].remaining==650,'queued stun subtracts its deferred age')
  actor.localPlayer=true;actor.equipped=true;actor.data.ProjectYakuzaStyle=style.id
  local oldHitResponse=light.hitResponse;light.hitResponse='netDaze'
  local combo=PY.stateFor(actor);combo.active=true;combo.activeLightMove=light;combo.multiHitToken={}
  R.onHit(actor,victim,actor:getPrimaryHandItem(),.1);R.tick()
  check(H.stuns[victim].remote and H.stuns[victim].sequence==stun.seq and H.stuns[victim].remaining==650,'client native hit cannot overwrite the authoritative stun timer')
  light.hitResponse=oldHitResponse;actor.localPlayer=false
  sync.resetOwner(actor.id)
  check(not H.receive(actor,victim,stun,1000)and not H.stuns[victim],'expired deferred stun remains inactive')
  sync.resetOwner(actor.id);isServer=originalServer;actor.equipped=true;actor.data.ProjectYakuzaStyle=style.id
  H.stun(victim,{style=style.id,presentation='tests.net_daze',durationMs=900},actor)
  server.syncVictims(actor,p);local delivery=replies[#replies].args
  H.releaseStun(victim,'fixture');isServer=function()return false end
  actors[actor.id]=nil;client.command(P.module,'stun',delivery)
  local deferredKey='stun:'..actor.id..':'..delivery.event
  check(client.deferred[deferredKey]~=nil,'network command queues a victim snapshot until the actor streams in')
  clock=clock+300;actors[actor.id]=actor;client.nextDeferred=0;client.tick()
  check(H.stuns[victim]and H.stuns[victim].remaining==600 and not client.deferred[deferredKey],'network retry applies the remaining authoritative stun time')
  local revision=H.stuns[victim].sequence;clock=clock+100;client.command(P.module,'stun',delivery)
  check(H.stuns[victim].sequence==revision and H.stuns[victim].untilAt-clock==500,'network snapshot deduplication cannot restart the timer')
  client.acceptSession(actor.id,delivery.session+1)
  check(not H.stuns[victim]and not victim.ignore,'network session replacement cleans replica movement ownership')
  isServer=originalServer
 end
 end
 run()
end
do
 local st=ProjectYakuza.getStyle('akiyama_y5');local H=ProjectYakuza.HitResponses;local R=ProjectYakuza.Reactions
 local actor=player(991,0);actor.localPlayer=true;actor.data.ProjectYakuzaStyle=st.id;actor.equipped=true
 local victim=zombie(9991,actor.x+1);victim.health=10
 function victim:isStaggerBack()return self.stagger==true end
 local move=st.actions.finisher.variants.after_1;local combo=ProjectYakuza.stateFor(actor)
 combo.active=true;combo.finisherMove=move;combo.multiHitToken={}
 local previousClient=isClient;isClient=function()return false end
 R.clearAll();local health=victim.health;local hits=victim.hits
 R.onHit(actor,victim,actor:getPrimaryHandItem(),.2)
 check(R.pending[victim]and not victim.stagger,'Akiyama native contact waits for damage before the authored stagger')
 victim.health=health-.2;victim.state='StaggerBackState';R.tick()
 local clip=victim.vars.ProjectYakuzaEnemyHitClip
 check(victim.stagger and victim.force==.55 and clip and clip:find('akiyama_y5_reaction_stagger',1,true),'Akiyama finishing hit combines native stumble physics and original Y5 stagger motion')
 check(victim.health==health-.2 and victim.hits==hits and victim.x==actor.x+1,'original victim animation cannot add damage or teleport the victim')
 local started=R.states[victim].startedAt;R.onHit(actor,victim,actor:getPrimaryHandItem(),.2);check(not R.pending[victim]and R.states[victim].startedAt==started,'same-swing duplicate cannot restart Akiyama stumble')
 R.update(victim,clock+100);check(R.states[victim]~=nil,'authored stumble persists while the native stagger state is active')
 victim.state='idle';victim.stagger=false;R.update(victim,clock+200);R.update(victim,clock+300);check(not R.states[victim]and victim.vars.ProjectYakuzaEnemyHitClip=='','authored stumble cleans up after the native state exits')
 R.clearAll();isClient=previousClient;client.acceptSession(actor.id,7654321)
 local packet={player=actor.id,session=7654321,event=999191,zombie=victim.id,style=st.id,reaction=H.reaction(st,move,7),responseKind='stagger',responseForce=.55}
 client.command(P.module,'impact',packet);R.tick()
 check(victim.stagger and victim.vars.ProjectYakuzaEnemyHitClip==packet.reaction,'network-confirmed Akiyama stumble selects the same original clip')
 local active=R.states[victim];client.command(P.module,'impact',packet);check(R.states[victim]==active,'duplicate network impact cannot restart the original reaction')
 R.clearAll();combo.active=false;combo.finisherMove=nil
end
do
 local st=ProjectYakuza.getStyle('akiyama_y5');local R=ProjectYakuza.Reactions;local J=ProjectYakuza.Juggling;local A=ProjectYakuza.AerialCombat
 local actor=player(993,0);actor.localPlayer=true;actor.equipped=true;actor.data.ProjectYakuzaStyle=st.id
 local victim=zombie(9993,actor.x+1);victim.health=10
 function victim:isStaggerBack()return self.stagger==true end
 function victim:isKnockedDown()return self.knock==true end
 function victim:isOnFloor()return self.floor==true end
 local combo=ProjectYakuza.stateFor(actor);combo.active=true;combo.activeLightMove=st.lightAttacks[1];combo.step=1;combo.finisherMove=nil;combo.multiHitToken={}
 local savedClient=isClient;isClient=function()return false end
 R.clearAll();R.onHit(actor,victim,actor:getPrimaryHandItem(),.1)
 victim.health=victim.health-.1;victim.stagger=true;victim.state='ZombieHitReactionState'
 local events=victim.events or 0;R.tick()
 check(not victim.stagger and R.states[victim]and victim.vars.ProjectYakuzaEnemyHitClip:find('akiyama_y5_reaction_',1,true),'post-native stagger flag cannot suppress an authenticated regular flinch')
 check((victim.events or 0)==events,'regular flinch already in native hit-reaction state does not dispatch a second wasHit event')
 R.clearAll();victim.state='idle';combo.activeLightMove=nil;combo.finisherMove=st.actions.finisher.variants.default;combo.multiHitToken={}
 R.onHit(actor,victim,actor:getPrimaryHandItem(),.1);victim.health=victim.health-.1;victim.knock=true;victim.stagger=true;victim.state='StaggerBackState'
 local oldIdle=ZombieIdleState;ZombieIdleState={instance=function()return 'fixture_idle'end}
 function victim:changeState(state)self.state='ZombieIdleState';self.changed=state end
 local health=victim.health;R.tick()
 check(J.get(victim)and A.victims[victim]and not victim.knock and not victim.stagger,'standing-before-hit proof supersedes a new native knockdown and starts the launcher')
 check(victim.state=='ZombieIdleState'and victim.vars.ProjectYakuzaAerialVictim=='launch'and victim.ignore and not victim.deferred,'launch presents its original pose in an owned idle state')
 check(victim.health==health,'launcher presentation never adds damage')
 victim.knock=true;victim.stagger=true;clock=clock+20;J.tick();A.tick()
 check(J.get(victim)and not victim.knock and not victim.stagger,'held airborne presentation survives late native hit flags')
 local packet=J.snapshot(victim);J.finish(victim,'fixture_end',false);victim.knock=true
 check(not select(2,J.hit(actor,victim,J.plan(st,st.actions.finisher.variants.default),{},true))and victim.knock,'launch cooldown does not clear a legitimate knockdown')
 check(not J.receive(actor,victim,packet,packet.remaining+1)and victim.knock,'expired aerial snapshot cannot clear a later legitimate knockdown')
 victim.knock=false;victim.floor=true
 check(not select(2,J.hit(actor,victim,J.plan(st,st.actions.finisher.variants.default),{},true))and victim.floor,'standing-before proof cannot lift a victim already on the floor')
 victim.floor=false;ZombieIdleState=oldIdle;isClient=savedClient;R.clearAll();A.clear();combo.active=false;combo.finisherMove=nil
end
do
 local savedClient=isClient;isClient=function()return false end
 local PY=ProjectYakuza;local st=PY.getStyle('akiyama_y5');local owner=player(99,0);owner.localPlayer=true;owner.data.ProjectYakuzaStyle=st.id
 local victim=zombie(999,.7);victim.health=10;local endReason;PY.on('juggleEnded',function(p,z,a)if z==victim then endReason=a.reason end end)
 local launcher=st.actions.finisher.variants.default
 PY.Juggling.hit(owner,victim,PY.Juggling.plan(st,launcher),9900)
 local move=PY.StyleViews.styles[st.id].views.air.lightAttacks[1]
 snapshot(owner,{style=st.id,clip=move.animation,move=move.nodeValue,swing=9901})
 check(PY.Juggling.states[victim].pendingAttack.stamp==9901,'validated MP attack state creates a server-owned aerial miss deadline')
 clock=clock+math.ceil(move.duration*1000)+151;PY.Juggling.tick();PY.AerialCombat.tick()
 check(not PY.Juggling.get(victim)and victim.vars.ProjectYakuzaAerialVictim=='land','server starts the original fall when an aerial swing hits nothing')
 check(endReason=='missed_attack','server fall preserves the ordered missed-attack result')
 PY.AerialCombat.clear();isClient=savedClient
end
do
 local savedClient=isClient;isClient=function()return false end
 local PY=ProjectYakuza;local st=PY.getStyle('akiyama_y5');local R,J,A=PY.Reactions,PY.Juggling,PY.AerialCombat
 local owner=player(1210,0);owner.localPlayer=true;owner.data.ProjectYakuzaStyle=st.id
 local victim=zombie(12101,.7);victim.health=10;victim.knock=true;victim.stagger=true;victim.state='StaggerBackState';victim.deferred=false
 function victim:isKnockedDown()return self.knock==true end
 function victim:isOnFloor()return self.floor==true end
 function victim:changeState(v)self.state='ZombieIdleState';self.deferred=true end
 local oldIdle=ZombieIdleState;ZombieIdleState={instance=function()return 'fixture_idle'end}
 local combo=PY.stateFor(owner);combo.active=true;combo.finisherMove=st.actions.finisher.variants.default;combo.multiHitToken={}
 snapshot(owner,{style=st.id,clip=combo.finisherMove.animation,move=combo.finisherMove.nodeValue,swing=12100})
 for fn in pairs(Events.OnWeaponHitCharacter)do if type(fn)=="function"then fn(owner,victim,owner:getPrimaryHandItem())end end
 check(server.players[owner.id].evidence[victim.id].standing,'native MP hit evidence accepts an upright staggering victim')
 R.onHit(owner,victim,owner:getPrimaryHandItem(),.1)
 check(R.pending[victim]~=nil,'stumbling victim with a native knock flag still accepts a launcher contact')
 victim.health=victim.health-.1;R.tick()
 check(J.get(victim)and A.victims[victim]and not victim.knock,'authenticated stumble launch opens the original rise')
 check(not victim.deferred,'native stagger-state exit cannot re-enable deferred movement during the rise')
 J.finish(victim,'fixture_end',false)
 check(victim.deferred,'release restores the native post-stagger movement state')
 victim.knock=true;victim.stagger=true;victim.state='StaggerBackState'
 check(not select(2,J.hit(owner,victim,J.plan(st,combo.finisherMove),{}))and victim.knock,'stumbling cannot bypass a launch cooldown')
 local ground=zombie(12102,.7);ground.health=10;ground.state='StaggerBackState'
 function ground:isKnockedDown()return true end;function ground:isOnFloor()return true end
 check(not select(2,J.hit(owner,ground,J.plan(st,combo.finisherMove),{}))and ground:isOnFloor(),'grounded stumble cannot launch')
 victim.state='ZombieFallDownState';clock=clock+801;combo.multiHitToken={};R.onHit(owner,victim,owner:getPrimaryHandItem(),.1)
 check(not R.pending[victim],'real falling knockdown remains protected from the stumble exception')
 ZombieIdleState=oldIdle;R.clearAll();J.clearAll();A.clear();isClient=savedClient
end
do
 local PY=ProjectYakuza
 for i,pair in ipairs({{'bat','Base.BaseballBat'},{'knife','Base.HuntingKnife'},{'blade','Base.Katana'}})do
  local owner=player(130+i,0);local item={}
  function item:getID()return 990+i end;function item:getFullType()return pair[2]end
  function item:getCondition()return 10 end;function item:getMinDamage()return .8 end;function item:getMaxDamage()return 1.2 end
  function item:getMaxRange()return 1.25 end;function item:isTwoHandWeapon()return pair[1]~='knife'end
  owner.inventoryItems[#owner.inventoryItems+1]=item;owner:setPrimaryHandItem(item);owner.data.ProjectYakuzaStyle='akiyama_y5'
  server.command(P.module,'equip',owner,{style='akiyama_y5',weaponProfile=pair[1],item=item:getID(),request=1})
  local view=PY.Weapons.views.akiyama_y5[pair[1]]
  for step,move in ipairs(view.lightAttacks)do
   local serial=90000+i*100+step
   snapshot(owner,{style='akiyama_y5',weaponProfile=pair[1],clip=move.animation,move=move.nodeValue,swing=serial})
   local state=server.players[owner.id]
   check(state.packet.equipped and state.packet.weaponProfile==pair[1]and state.packet.move==move.nodeValue,'server accepts each original Akiyama weapon combo step')
   check(PY.NetworkProtocol.supports(view,PY.NetworkProtocol.clip('akiyama_y5',move.animation)),'MP playback resolves the weapon-specific original clip')
  end
 end
end
do
 local PY=ProjectYakuza;local J=PY.Juggling
 local owner=player(95,0);owner.data.ProjectYakuzaStyle='akiyama_y5'
 local style=PY.getStyle('akiyama_y5');local launcher=style.actions.finisher.variants.default;local cost=PY.HeatRules.stockSize(style)
 snapshot(owner,{style=style.id,clip='',move='',swing=0,heat=cost-.01})
 local state=server.players[owner.id];local before=state.seq
 snapshot(owner,{style=style.id,clip=launcher.animation,move=launcher.nodeValue,swing=95001,heat=cost-.01})
 check(state.seq==before,'server rejects a launcher below one main Heat bar')
 local regular=style.actions.finisher.variants.regularHeavy
 snapshot(owner,{style=style.id,clip='ProjectYakuza_Akiyama_Heavy',move=regular.nodeValue,swing=95003,heat=0})
 check(state.packet.move==regular.nodeValue and state.packet.heat==0,'server accepts the regular heavy at zero Heat')
 local clip=PY.NetworkProtocol.clip(style.id,'ProjectYakuza_Akiyama_Heavy');local move=PY.NetworkProtocol.move(style.id,regular.nodeValue)
 check(clip.animation==regular.animation and move==regular and not J.plan(style,regular),'remote regular heavy remains grounded and resolves independently of the first finisher')
 snapshot(owner,{style=style.id,clip='',move='',swing=0,heat=cost})
 snapshot(owner,{style=style.id,clip=launcher.animation,move=launcher.nodeValue,swing=95002,heat=cost})
 check(state.packet.move==launcher.nodeValue and math.abs(state.packet.heat)<.000001,'server charges one main bar when accepting the launch')
 snapshot(owner,{style=style.id,clip=launcher.animation,move=launcher.nodeValue,swing=95002,heat=0})
 check(state.packet.move==launcher.nodeValue and state.packet.heat==0,'repeated launch snapshot never charges twice')
end
do
 clock=clock+1500;local serverActor=player(299,0);local owner=player(299,0);owner.localPlayer=true;owner.data.ProjectYakuzaStyle='akiyama_y5'
 client.equip(owner,'akiyama_y5',false,false);local request=outgoing[#outgoing].args
 check(request.item==-1,'Akiyama does not reuse the previous Dragon item in an MP equipment request')
 server.command(P.module,'equip',serverActor,request);local issued=serverActor:getPrimaryHandItem()
 check(issued and issued:getFullType()=='ProjectYakuza.Akiyama_Y5_Style','server provisions the unique supplied Akiyama item type')
 local ack=replies[#replies].args;client.command(P.module,'equipReady',ack)
 check(owner:getPrimaryHandItem()~=issued,'new style item waits for native inventory replication')
 owner.inventoryItems[#owner.inventoryItems+1]=issued
 check(ProjectYakuza.isEquipped(owner)and owner:getPrimaryHandItem()==issued,'client resolves and equips the exact acknowledged Akiyama item')
 actors[299]=nil;server.players[299]=nil
end
return 'PASS '..count..' MP authority checks including optional Akiyama owned aerial contacts'
