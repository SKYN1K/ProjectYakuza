from pathlib import Path
import sys,json,hashlib,struct,math,xml.etree.ElementTree as E
root=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
from y5_retarget import convert,provenance
from locomotion_math import read,locals_at,world
mod=root/'combat/ProjectYakuzaAkiyama'
media=mod/'42/media'
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/BattlePlayerAkiyama.par')
out=root/'extracted/akiyama-y5'
out.mkdir(exist_ok=True)
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
records=[];entries={};moves={};prefix='ProjectYakuza_Akiyama_';style='akiyama_y5'

def literal(v):
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,(int,float)):return format(v,'.12g')
    if isinstance(v,list):return '{'+','.join(literal(x)for x in v)+'}'
    return '{'+','.join('['+json.dumps(k)+']='+literal(x)for k,x in v.items())+'}'

def put(n,k,v):
    child=n.find(k)
    if child is None:child=E.SubElement(n,k)
    child.text=str(v).lower()if isinstance(v,bool)else str(v)

def condition(n,k,v):
    c=E.SubElement(n,'m_Conditions');put(c,'m_Name',k);put(c,'m_Type','BOOL'if isinstance(v,bool)else'STRING');put(c,'m_Value',v)

def event(n,k,v,t):
    c=E.SubElement(n,'m_Events');put(c,'m_EventName',k);put(c,'m_ParameterValue',v);put(c,'m_Time'if isinstance(t,str)else'm_TimePc',t)

def node(label,clip,group,loop=False,speed=1,upper=False):
    n=E.Element('animNode');put(n,'m_Name',prefix+label);put(n,'m_AnimName',clip);put(n,'m_Priority',4 if upper else 6);put(n,'m_ConditionPriority',180)
    for k,v in [('m_Looped',loop),('m_SpeedScale',speed),('m_BlendTime',.1),('m_BlendOutTime',.16),('m_EarlyTransitionOut',True),('m_SyncTrackingEnabled',False)]:put(n,k,v)
    for bone in (['Bip01_Spine1','Bip01_Prop1','Bip01_Prop2']if upper else['Bip01']):
        w=E.SubElement(n,'m_SubStateBoneWeights');put(w,'boneName',bone);put(w,'weight',1);put(w,'includeDescendants',True)
    return n

def save(n,group):
    p=media/'AnimSets'/group/(n.findtext('m_Name')+'.xml');p.parent.mkdir(parents=True,exist_ok=True);E.indent(n,space='  ');E.ElementTree(n).write(p,encoding='utf-8',xml_declaration=True)

def source(stem,suffix):
    name=stem+suffix
    if name not in entries:
        data,record=entry(archive,name);entries[name]=record;(out/name).write_bytes(data)
    return out/name

def clip(label,stem,attack=False):
    p=source(stem,'.gmt');name=prefix+label;dest=media/'anims_X/Bob'/(name+'.x');ns,raw=convert(name,p,dest);end=ns['a'].end_frame
    assert ns['a'].frame_rate==30 and end>0
    r={'label':label,'source':str(p),'sourceSha256':sha(p),'output':dest.relative_to(mod).as_posix(),'sha256':sha(dest),'retarget':str(raw),'retargetSha256':sha(raw),'frames':end+1,'fps':30}
    if attack:
        mep=source(stem,'.mep');b=mep.read_bytes();pos=16;windows=[]
        while pos+48<=len(b):
            kind,size=struct.unpack_from('>II',b,pos+16)
            if size==0:break
            assert pos+32+size<=len(b)
            if kind in (26,28):
                start,finish=struct.unpack_from('>ff',b,pos+36)
                if 0<=start<finish<=end:windows.append({'kind':kind,'start':start,'end':finish})
            pos+=32+size
        if windows:
            impact=max(1,math.ceil(min(w['start']for w in windows)));method='First original MEP attack-window frame; one native collision per strike.'
        else:
            _,bones,anim,_=read(dest);poses=[world(bones,locals_at(bones,anim,f*160))for f in range(end+1)]
            scores=[(max((poses[f][foot].translation-poses[f-1][foot].translation).length for foot in ['Bip01_L_Foot','Bip01_R_Foot']),f)for f in range(max(3,round(end*.15)),max(4,round(end*.6)))]
            impact=max(scores)[1];method='Native foot-speed maximum in the original committed 15..60 percent interval; calibrated contact, not an original damage marker.'
        r.update(mep=str(mep),mepSha256=sha(mep),attackWindows=windows,contactFrame=impact,contactPolicy=method)
    records.append(r);return name,end,r

def strike(label,stem,damage=1,ground=False,juggle=None):
    name,end,r=clip(label,stem,True);value='akiyama_y5_'+label.lower();impact=r['contactFrame'];chain=min(end-1,max(impact+(2 if label.startswith('Light')else 3),round(end*(.32 if label.startswith('Light')else .4))))
    move={'animation':name,'nodeValue':value,'duration':end/30,'speed':1,'impact':impact/end,'damageMultiplier':damage,'fullBody':True,'kick':True,'hitResponse':'light'if damage<1.2 else'finisher'}
    if juggle:
        move['juggle']={'kind':juggle}
        if juggle!='launch':move['juggle']['requiresWindow']=True
        if juggle!='ender':move['noKnockback']=True;move['hitResponse']=False
    if ground:move['groundAttack']=True
    n=node(label,name,'player/melee',speed=1);n.find('m_EarlyTransitionOut').text='false';condition(n,'ProjectYakuzaActive',True);condition(n,'ProjectYakuzaStyle',style);condition(n,'ProjectYakuzaMove',value);condition(n,'AimFloorAnim',ground)
    event(n,'AttackAnim','TRUE','Start');event(n,'SetVariable','ProjectYakuzaClipStarted='+value,'Start')
    event(n,'SetVariable','ProjectYakuzaHitMarker='+value,impact/end);event(n,'AttackCollisionCheck','MeleeSwing',impact/end)
    event(n,'AttackAnim','FALSE','End');event(n,'SetMeleeDelay','0','End')
    if label.startswith(('Light','Air'))and label!='AirEnd':
        move.update(chainAt=chain/end,quickstepCancelAt=min(end-1,impact+1)/end)
        event(n,'SetVariable','ProjectYakuzaChainReady='+value,chain/end);event(n,'SetVariable','ProjectYakuzaQuickstepCancelReady='+value,move['quickstepCancelAt'])
    if label.startswith(('Finisher','Double','Reverse','Triple')):event(n,'SetVariable','ProjectYakuzaDoubleReady='+value,max(impact/end+.1,.65))
    n.find('m_BlendTime').text='.08';n.find('m_BlendOutTime').text='.22'if label=='Launcher'else'.10'
    if label=='Launcher':n.find('m_EarlyTransitionOut').text='true'
    save(n,'player/melee')
    if ground:
        n.find('m_Name').text=name+'_Stomp';save(n,'player/stomp')
    moves[label]=move;r['node']=value;return move,n,end

for i in range(1,9):strike('Light%02d'%i,'P_AKI_CMB_%02d'%i,.7)
for i in range(1,5):
    move,n,end=strike('Finisher%02d'%i,'P_AKI_CMB_%02d_fin'%i,1.25);move.update(enabled=True,afterLight=i)
    move,n,end=strike('Double%02d'%i,'P_AKI_CMB_%02d_finW'%i,1.4);move.update(enabled=True,afterLight=i,double=True)
    move,n,end=strike('Reverse%02d'%i,'P_AKI_CMB_%02d_finB'%i,1.25);move.update(enabled=True,afterLight=i,reverseFinisher=True)
strike('Launcher','P_AKI_ATK_heavy_f_air_00',1.25,juggle='launch')[0].update(enabled=True,neutralHeavy=True,hitResponse=False)
strike('Triple04','P_AKI_CMB_04_finWW',1.6)[0].update(enabled=True,afterLight=4,double=True)
strike('Ground','P_AKI_ATK_down',1,ground=True)
for i in range(1,5):strike('Air%02d'%i,'P_AKI_CMB_air_%02d'%i,.7,juggle='followup')
strike('AirEnd','P_AKI_CMB_air_fin',1.5,juggle='ender')[0].update(enabled=True,neutralHeavy=True)
for i,direction in enumerate(['f','b','l','r'],1):
    label='Quickstep%02d'%i;name,end,r=clip(label,'P_AKI_sway_'+direction)
    move={'enabled':True,'animation':name,'nodeValue':'akiyama_y5_quickstep%02d'%i,'duration':end/30,'speed':1,'distance':.6,'direction':{'f':'forward','b':'backward','l':'left','r':'right'}[direction],'fullBody':True}
    moves[label]=move
    n=node(label,name,'player/actions',speed=.7 if label=='Entry'else 1);condition(n,'PerformingAction',name);condition(n,'ProjectYakuzaStyle',style)
    event(n,'SetVariable','ProjectYakuzaQuickstepStarted='+move['nodeValue'],'Start');event(n,'SetVariable','ProjectYakuzaQuickstepDone='+move['nodeValue'],'End')
    for step in range(13):event(n,'SetVariable','ProjectYakuzaQuickstepProgress='+str(step/12),step*.05)
    save(n,'player/actions')
    m,n,end=strike('QuickstepAttack%02d'%i,'P_AKI_ATK_sway_'+direction,1.1);m.update(enabled=True,quickstepAttack=True,direction=move['direction'])
for i,key in enumerate(['left','right','knee'],1):
    m,n,end=strike('Run'+key.title(),'P_AKI_CMB_run_kick_%02d'%i,1.15);m.update(enabled=True,runningAttack=True,variant=key,distance=.5)
    event(n,'SetVariable','ProjectYakuzaRunRecover='+m['nodeValue'],min(.9,m['impact']+.2));save(n,'player/melee')
for label,stem,phase,marker,loop in [('GuardEnter','P_AKI_guard_st','enter','enter_started',False),('GuardLoop','P_AKI_guard_lp','hold','hold_started',True),('GuardHit','P_AKI_guard','hit','hit_started',False),('GuardExit','P_AKI_guard_en','exit','exit_started',False)]:
    name,end,r=clip(label,stem);n=node(label,name,'player/actions',loop=loop,upper=True);condition(n,'PerformingAction',prefix+'Guard');condition(n,'ProjectYakuzaStyle',style);condition(n,'ProjectYakuzaDefensePhase',phase)
    event(n,'SetVariable','ProjectYakuzaDefenseMarker='+marker,'Start')
    if not loop:event(n,'SetVariable','ProjectYakuzaDefenseMarker='+phase+('_done'if phase=='exit'else'_ready'),.82 if phase!='exit'else'End')
    save(n,'player/actions')
for label,stem,variable in [('Taunt','P_AKI_provoke','ProjectYakuzaTaunt'),('CrouchedTaunt','P_AKI_provoke_down','ProjectYakuzaTaunt'),('Entry','P_AKI_stand_btl_st','ProjectYakuzaStyleEntry')]:
    name,end,r=clip(label,stem);moves[label]={'enabled':True,'animation':name,'duration':end/30/(.7 if label=='Entry'else 1)}
    n=node(label,name,'player/actions',speed=.7 if label=='Entry'else 1);condition(n,'PerformingAction',name);condition(n,'ProjectYakuzaStyle',style);event(n,'SetVariable',variable+'=started','Start');event(n,'SetVariable',variable+'=done','End');save(n,'player/actions')
name,end,r=clip('Idle','P_AKI_stand_btl_lp')
for group in ['aim','aim-strafe']:
    n=node('Idle',name,'player/'+group,loop=True,upper=group=='aim-strafe');n.find('m_Priority').text='4';condition(n,'ProjectYakuzaActive',True);condition(n,'ProjectYakuzaStyle',style);condition(n,'Aim',True);condition(n,'Weapon','1handed');n.find('m_BlendTime').text='.18';save(n,'player/'+group)
for label,stem,value in [('VictimLaunch','P_AKI_CMB_air_00_en','launch')]+[('VictimAir%02d'%i,'P_AKI_CMB_air_%02d_en'%i,str(i))for i in range(1,5)]+[('VictimLand','P_AKI_CMB_air_fin_en','land')]:
    name,end,r=clip(label,stem)
    for group in ['idle','hitreaction','hitreaction-hit','staggerback']:
        n=node(label,name,'zombie/'+group);put(n,'m_ConditionPriority',600);condition(n,'ProjectYakuzaAerialVictim',value);condition(n,'ProjectYakuzaAerialStyle',style);event(n,'SetVariable','ProjectYakuzaAerialVictimDone='+value,'End');save(n,'zombie/'+group)
(media/'lua/shared/ProjectYakuza/AkiyamaMoves.lua').write_text('require "ProjectYakuza/Registry"\nProjectYakuza.AkiyamaMoves='+literal(moves)+'\n',encoding='utf-8')
report={'operation':'Original supplied Yakuza 5 Akiyama motions, all source frames in order at original 30 fps. Existing Y5 skeleton retarget and native limb lengths. No generated art, audio or body motion. Contacts use original MEP windows where present and documented foot-speed calibration otherwise. Air Strike uses original attacker/victim animation above the native ground plane; no floor-Z or ragdoll physics changes.','archiveEntries':list(entries.values()),'retargetProvenance':provenance(),'clips':records}
targetSources=[Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x'),Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/anims_X/Bob/Bob_AttackBat01_Hit.x'),Path('C:/Users/Nik/Documents/Codex/2026-10-19/wo/work/bind.json'),Path(__file__).resolve()]
report['targetProvenance']=[{'path':str(path),'sha256':sha(path)}for path in targetSources]
(mod/'docs').mkdir(exist_ok=True)
(mod/'docs/akiyama-y5-assets.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print('PASS',len(records),'original Akiyama clips and scoped native owner nodes')
