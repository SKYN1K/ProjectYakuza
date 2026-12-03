from pathlib import Path
import sys,json,hashlib,struct,math,xml.etree.ElementTree as E,runpy

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
from y5_retarget import convert,provenance
from locomotion_math import read,locals_at,world,blocks,write
mod=root/'combat/ProjectYakuzaAkiyama';core=root/'combat/ProjectYakuza';media=mod/'42/media';game=Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media')
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/BattlePlayerAkiyama.par');cache=root/'extracted/akiyama-weapons';cache.mkdir(exist_ok=True)
grips=json.loads((core/'docs/locomotion-assets.json').read_text())['nativeGrips'];records=[];profiles={};sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()

def literal(v):
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,(int,float)):return format(v,'.12g')
    if isinstance(v,list):return '{'+','.join(literal(x)for x in v)+'}'
    return '{'+','.join('['+json.dumps(k)+']='+literal(x)for k,x in v.items())+'}'

def put(n,k,v):E.SubElement(n,k).text=str(v).lower()if isinstance(v,bool)else str(v)
def condition(n,k,v):
    c=E.SubElement(n,'m_Conditions')
    for key,value in [('m_Name',k),('m_Type','BOOL'if isinstance(v,bool)else'STRING'),('m_Value',v)]:put(c,key,value)
def event(n,key,value,time):
    e=E.SubElement(n,'m_Events');put(e,'m_EventName',key);put(e,'m_ParameterValue',value);put(e,'m_Time'if isinstance(time,str)else'm_TimePc',time)
def node(name,clip,family,loop=False):
    n=E.Element('animNode')
    for k,v in [('m_Name',name),('m_AnimName',clip),('m_Priority',6),('m_ConditionPriority',190),('m_Looped',loop),('m_SpeedScale',1),('m_BlendTime',.14),('m_BlendOutTime',.14),('m_EarlyTransitionOut',False),('m_StopAnimOnExit',True),('m_SyncTrackingEnabled',False)]:put(n,k,v)
    w=E.SubElement(n,'m_SubStateBoneWeights');put(w,'boneName','Bip01');put(w,'includeDescendants',True);put(w,'weight',1)
    condition(n,'ProjectYakuzaStyle','akiyama_y5');condition(n,'ProjectYakuzaWeaponProfile',family)
    return n
def save(n,group):
    path=media/'AnimSets/player'/group/(n.findtext('m_Name')+'.xml');path.parent.mkdir(parents=True,exist_ok=True);E.indent(n,space='  ');E.ElementTree(n).write(path,encoding='utf-8',xml_declaration=True)

for family,sourcePrefix,tag in [('bat','P_WPD','Bat'),('knife','P_WPB','Knife'),('blade','P_WPE','Blade')]:
    moves=[];heavy=None;prefix='ProjectYakuza_Akiyama_'+tag
    for label,suffix in [('Light01','CMB_01'),('Light02','CMB_02'),('Light03','CMB_03'),('Heavy','ATK_heavy'),('Idle','stand_btl_lp'),('Entry','stand_btl_st'),('GuardEnter','guard_st'),('GuardLoop','guard_lp'),('GuardHit','guard'),('GuardExit','guard_en')]:
        stem=sourcePrefix+'_'+suffix;sourceArchive=archive
        if family=='bat'and label=='Idle':sourceArchive=archive.with_name('BattleCommon.par')
        data,origin=entry(sourceArchive,stem+'.gmt');src=cache/(stem+'.gmt');src.write_bytes(data);name=prefix+label;dest=media/'anims_X/Bob'/(name+'.x')
        context,raw=convert(name,src,dest);text,bones,anim,spans=read(dest);end=context['a'].end_frame;times=[i*160 for i in range(end+1)];poses=[locals_at(bones,anim,t)for t in times]
        finger=game/'anims_X/Bob'/('Bob_AttackKnife01_Hit.x'if family=='knife'else'Bob_AttackBat01_Hit.x');_,fb,fa,_=read(finger);fingers=locals_at(fb,fa,0)
        for pose in poses:
            for bone in pose:
                if '_Finger'in bone and bone in fingers:pose[bone]=fingers[bone].copy()
        write(dest,text,spans,blocks(bones,poses,times,grips['knife'if family=='knife'else'bat']),name)
        _,rb,ra,_=read(raw);lift=[world(bones,poses[i])['Bip01'].translation.y-world(rb,locals_at(rb,ra,t))['Bip01'].translation.y for i,t in enumerate(times)]
        row={'label':tag+label,'family':family,'source':origin,'extracted':str(src),'output':dest.relative_to(mod).as_posix(),'sha256':sha(dest),'retarget':str(raw),'retargetSha256':sha(raw),'frames':end+1,'fps':30,'fingerSource':str(finger),'fingerSha256':sha(finger),'grip':'knife'if family=='knife'else'bat','liftY':lift}
        if label.startswith('Light')or label=='Heavy':
            data,mepOrigin=entry(sourceArchive,stem+'.mep');mep=cache/(stem+'.mep');mep.write_bytes(data);pos=16;windows=[]
            while pos+48<=len(data):
                kind,size=struct.unpack_from('>II',data,pos+16)
                if not size:break
                assert pos+32+size<=len(data)
                if kind in (26,28):
                    start,finish=struct.unpack_from('>ff',data,pos+36)
                    if 0<=start<finish<=end:windows.append([start,finish])
                pos+=32+size
            if windows:contact=max(1,math.ceil(min(x[0]for x in windows)))
            else:
                native=[world(bones,p)for p in poses];contact=max(range(max(2,round(end*.15)),max(3,round(end*.65))),key=lambda i:(native[i]['Bip01_R_Hand'].translation-native[i-1]['Bip01_R_Hand'].translation).length)
            value='akiyama_y5_'+tag.lower()+label.lower();chain=min(end-1,contact+4)
            move={'animation':name,'nodeValue':value,'duration':end/30,'speed':1,'impact':contact/end,'damageMultiplier':1.15 if label=='Heavy'else .9,'hitResponse':False,'fullBody':True}
            if label=='Heavy':move['enabled']=True;heavy=move
            else:move.update(chainAt=chain/end,quickstepCancelAt=min(end-1,contact+1)/end);moves.append(move)
            n=node(name,name,family);n.find('m_StopAnimOnExit').text='false';n.find('m_EarlyTransitionOut').text='true';condition(n,'ProjectYakuzaActive',True);condition(n,'ProjectYakuzaMove',value);condition(n,'AimFloorAnim',False)
            for key,parameter,time in [('AttackAnim','TRUE','Start'),('SetVariable','ProjectYakuzaClipStarted='+value,'Start'),('SetVariable','ProjectYakuzaHitMarker='+value,contact/end),('AttackCollisionCheck','MeleeSwing',contact/end),('AttackAnim','FALSE','End'),('SetMeleeDelay','0','End')]:event(n,key,parameter,time)
            if label!='Heavy':event(n,'SetVariable','ProjectYakuzaChainReady='+value,chain/end);event(n,'SetVariable','ProjectYakuzaQuickstepCancelReady='+value,move['quickstepCancelAt'])
            save(n,'melee');row.update(node=value,contactFrame=contact,mepSource=mepOrigin,attackWindows=windows,contactPolicy='Original MEP attack window'if windows else'Original right-hand speed peak in the committed source interval')
        elif label.startswith('Guard'):
            phase={'GuardEnter':'enter','GuardLoop':'hold','GuardHit':'hit','GuardExit':'exit'}[label];n=node(name,name,family,loop=label=='GuardLoop');condition(n,'PerformingAction',prefix+'Guard');condition(n,'ProjectYakuzaDefensePhase',phase)
            event(n,'SetVariable','ProjectYakuzaDefenseMarker='+phase+'_started','Start')
            if phase!='hold':event(n,'SetVariable','ProjectYakuzaDefenseMarker='+phase+('_done'if phase=='exit'else'_ready'),.82 if phase!='exit'else'End')
            save(n,'actions')
        elif label=='Entry':
            n=node(name,name,family);condition(n,'PerformingAction',name);event(n,'SetVariable','ProjectYakuzaStyleEntry=started','Start');event(n,'SetVariable','ProjectYakuzaStyleEntry=done','End');save(n,'actions')
            entryMove={'enabled':True,'animation':name,'duration':end/30}
        else:
            for group in ['aim','aim-strafe']:
                n=node(name+('_Strafe'if group=='aim-strafe'else''),name,family,True);n.find('m_Priority').text='4';n.find('m_StopAnimOnExit').text='false';condition(n,'ProjectYakuzaActive',True);condition(n,'Aim',True)
                if group=='aim':condition(n,'isMoving',False)
                if group=='aim-strafe':
                    for w in list(n.findall('m_SubStateBoneWeights')):n.remove(w)
                    for bone in ['Bip01_Pelvis','Bip01_Spine','Bip01_Spine1','Bip01_Prop1','Bip01_Prop2']:
                        w=E.SubElement(n,'m_SubStateBoneWeights');put(w,'boneName',bone);put(w,'includeDescendants',bone not in ['Bip01_Pelvis','Bip01_Spine']);put(w,'weight',1)
                save(n,group)
        records.append(row)
    profiles[family]={'lightAttacks':moves,'heavy':heavy,'entry':entryMove,'guardAnimation':prefix+'Guard'}
code='require "ProjectYakuza/Registry"\nrequire "ProjectYakuza/Weapons"\nrequire "ProjectYakuza/Styles/DragonOfDojima"\nlocal PY=ProjectYakuza\nlocal data='+literal(profiles)+'\nlocal base=PY.getStyle("akiyama_y5")\nfor id,definition in pairs(data)do\n local original=PY.Weapons.profiles.dragon_of_dojima[id];local sounds={};for key,value in pairs(original.sounds)do sounds[key]=value end\n PY.Weapons.register(base.id,{id=id,items=original.items,lightAttacks=definition.lightAttacks,attackSpeed=1,standaloneHeavy=true,quickstepCancelLights=true,enemyReactions=true,impactFeedback=id=="bat"and "blunt"or "blade",sounds=sounds,actions={finisher={enabled=true,variants={default=definition.heavy}},block={enabled=true,animation=definition.guardAnimation,staminaPerHit=.08},quickstep=base.actions.quickstep,styleEntry=definition.entry}})\nend\n'
code=code.replace('local data=', 'require "ProjectYakuza/AkiyamaHeatActions"\nlocal data=').replace(' PY.Weapons.register(base.id,', ' for key,value in pairs(PY.AkiyamaHeatSounds)do sounds[key]=value end\n local heat=PY.AkiyamaHeatActions[id=="blade"and"katana"or id];heat.weaponItems=original.actions.heatAction.weaponItems\n PY.Weapons.register(base.id,').replace('actions={finisher=', 'actions={heatAction=heat,finisher=')
(media/'lua/shared/ProjectYakuza/AkiyamaWeapons.lua').write_text(code,encoding='utf-8')
(mod/'docs/y5-weapon-assets.json').write_text(json.dumps({'operation':'Approved original Y5 weapon attack, stance, entry and guard motions from Akiyama battle archive and original common bat idle. Original source frames/body motion retained, existing native finger and hand-prop grips applied. No new models, artwork or audio. MEP attack windows drive contacts where present.','provenance':provenance(),'clips':records,'profiles':profiles},indent=2)+'\n')
print('PASS',len(records),'original Y5 weapon clips and three isolated weapon profiles')

runpy.run_path(str(root/'tools/combat-tests/build_akiyama_weapon_grips.py'))
