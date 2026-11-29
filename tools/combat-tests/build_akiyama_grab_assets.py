from pathlib import Path
import sys,json,math,hashlib,importlib.util,xml.etree.ElementTree as E
from mathutils import Matrix,Vector

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from locomotion_math import read,locals_at,world,blocks,write
from y5_retarget import convert,source_context,provenance
from y5_source_assets import entry
from animation_support import ground_poses
mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media';cache=root/'tools/akiyama-128'
cache.mkdir(exist_ok=True)
rows={r['label']:r for r in json.loads((cache/'candidates.json').read_text())}if(cache/'candidates.json').exists()else{}
clips={};records=[]
labels=['Enter','Hold','Walk','Exit','Strike01','Strike02','Throw']
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/BattlePlayerAkiyama.par')
for label,stem in [('Enter','P_SYNC_lapel_st'),('Hold','P_SYNC_lapel_lp'),('Walk','P_SYNC_lapel_walk'),('Exit','P_SYNC_lapel_off'),('Strike01','P_AKI_SYNC_lapel_CMB_01'),('Strike02','P_AKI_SYNC_lapel_CMB_02'),('Throw','P_AKI_SYNC_lapel_nage')]:
    for role in ['', 'Victim']:
        key=role+'Grab'+label
        if key in rows and Path(rows[key]['output']).exists():continue
        native=stem.replace('SYNC_','SYNC1_')if role else stem
        data,source=entry(archive,native+'.gmt');src=cache/(native+'.gmt');src.write_bytes(data)
        output=cache/('ProjectYakuza_Akiyama_'+key+'.x');context,raw=convert(output.stem,src,output)
        rows[key]={'source':source,'extracted':str(src),'output':str(output),'retarget':str(raw),'frames':context['a'].end_frame+1,'fps':30}
for role in ['', 'Victim']:
    for label in labels:
        key=role+'Grab'+label;r=rows[key];src=Path(r['output']);text,bones,anim,spans=read(src);times=[i*160 for i in range(r['frames'])];poses=[locals_at(bones,anim,t)for t in times]
        if role:
            rotation=Matrix.Rotation(math.pi,4,'Y');parent=bones['Bip01']['parent']
            for pose in poses:
                parentWorld=world(bones,pose)[parent]if parent else Matrix.Identity(4)
                pose['Bip01']=parentWorld.inverted()@rotation@parentWorld@pose['Bip01']
        lifts=ground_poses(bones,poses)
        output=media/'anims_X/Bob'/src.name;write(output,text,spans,blocks(bones,poses,times,None),output.stem)
        clips[key]={'bones':bones,'poses':poses,'world':[world(bones,p)for p in poses],'duration':(len(poses)-1)/30,'path':output}
        records.append({'label':key,'source':r['source'],'extracted':r['extracted'],'retarget':r['retarget'],'retargetSha256':hashlib.sha256(Path(r['retarget']).read_bytes()).hexdigest(),'output':output.relative_to(mod).as_posix(),'sha256':hashlib.sha256(output.read_bytes()).hexdigest(),'frames':len(poses),'fps':30,'victimRuntimeHeadingNormalization':math.pi if role else 0,'groundLiftY':lifts})

def offset(actor,victim):
    hand=actor['Bip01_L_Hand'].translation;collar=victim['Bip01_Neck'].translation
    return [-1.5*(hand.z+collar.z),1.5*(hand.x+collar.x)]
hold=offset(clips['GrabHold']['world'][0],clips['VictimGrabHold']['world'][0])
assert .05<hold[0]<1.5 and abs(hold[1])<.75,hold
def literal(v):
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,(int,float)):return format(v,'.10g')
    if isinstance(v,list):return '{'+','.join(literal(x)for x in v)+'}'
    return '{'+','.join('['+literal(k)+']='+literal(x)for k,x in v.items())+'}'
def native(name,clip,phase,role=False,loop=False,moving=None,marker=None,at='End'):
    n=E.Element('animNode')
    def put(k,v):E.SubElement(n,k).text=str(v).lower()if isinstance(v,bool)else str(v)
    for k,v in [('m_Name',name),('m_AnimName',clip),('m_Priority',6),('m_ConditionPriority',250),('m_Looped',loop),('m_SpeedScale',1),('m_BlendTime',.28 if phase=='hold'else .18),('m_BlendOutTime',.28 if phase.startswith('strike')else .24),('m_StopAnimOnExit',False),('m_EarlyTransitionOut',phase.startswith('strike')),('m_SyncTrackingEnabled',False)]:put(k,v)
    weight=E.SubElement(n,'m_SubStateBoneWeights')
    for k,v in [('boneName','Bip01'),('weight','1'),('includeDescendants','true')]:E.SubElement(weight,k).text=v
    conditions=[('ProjectYakuzaGrabbed','BOOL','true'),('ProjectYakuzaGrabStyle','STRING','akiyama_y5'),('ProjectYakuzaGrabPhase','STRING',phase)]if role else [('PerformingAction','STRING','ProjectYakuza_Akiyama_Grab'),('ProjectYakuzaStyle','STRING','akiyama_y5'),('ProjectYakuzaDefensePhase','STRING',phase)]
    if moving is not None:conditions.append(('ProjectYakuzaGrabMoving','BOOL',str(moving).lower()))
    for name,kind,value in conditions:
        c=E.SubElement(n,'m_Conditions')
        for k,v in [('m_Name',name),('m_Type',kind),('m_Value',value)]:E.SubElement(c,k).text=v
    def event(value,when):
        e=E.SubElement(n,'m_Events')
        for k,v in [('m_EventName','SetVariable'),('m_ParameterValue',('ProjectYakuzaGrabMarker='if role else'ProjectYakuzaDefenseMarker=')+value),('m_Time'if isinstance(when,str)else'm_TimePc',str(when))]:E.SubElement(e,k).text=v
    event(phase+'_started','Start')
    if marker:event(marker,at)
    paths=[]
    for group in (['zombie/idle','zombie/hitreaction','zombie/hitreaction-hit']if role else['player/actions']):
        path=media/'AnimSets'/group/(n.findtext('m_Name')+'.xml');path.parent.mkdir(parents=True,exist_ok=True);E.indent(n,space='  ');E.ElementTree(n).write(path,encoding='utf-8',xml_declaration=True);paths.append(path.relative_to(mod).as_posix())
    return paths

for path in(media/'AnimSets/player/actions').glob('ProjectYakuza_Akiyama_*Shared*.xml'):path.unlink()
nodes=[];prefix='ProjectYakuza_Akiyama_';strikes=[]
for role in ['', 'Victim']:
    victim=bool(role);tag='Victim'if victim else''
    nodes+=native(prefix+tag+'GrabAttempt',prefix+'GrabEnter','attempt',False,marker='attempt_done')if not victim else[]
    nodes+=native(prefix+tag+'GrabEnter',prefix+('VictimGrabEnter'if victim else'GrabHold'),'enter',victim,marker='enter_ready',at=.9 if victim else .16)
    nodes+=native(prefix+tag+'GrabHold',prefix+role+'GrabHold','hold',victim,True,False)
    nodes+=native(prefix+tag+'GrabWalk',prefix+role+'GrabWalk','hold',victim,True,True)
    nodes+=native(prefix+tag+'GrabEscape',prefix+role+'GrabExit','escape',victim,marker='escape_done')
    nodes+=native(prefix+tag+'GrabThrow',prefix+role+'GrabThrow','throw',victim,marker='throw_impact',at=.96)
    for index in [1,2]:
        name='GrabStrike%02d'%index;data=clips[name];duration=data['duration'];pair=clips['Victim'+name]
        if not victim:
            foot=max(['Bip01_L_Foot','Bip01_R_Foot'],key=lambda bone:max(p[bone].translation.y for p in data['world']))
            contact=max(range(1,math.ceil((len(data['world'])-1)*.8)),key=lambda f:data['world'][f][foot].translation.y)
            def error(f):return sum((data['world'][f][b].translation-clips['GrabHold']['world'][0][b].translation).length_squared for b in ['Bip01_L_Hand','Bip01_R_Foot','Bip01_L_Foot','Bip01_Spine1'])
            returnFrame=min(range(min(contact+2,len(data['world'])-2),max(contact+3,len(data['world'])-math.ceil(.24*30)-1)),key=error)
            motion=[offset(a,b)for a,b in zip(data['world'],pair['world'])]
            motion=[[max(.16,min(1.35,x)),max(-.7,min(.7,y))]for x,y in motion]
            strikes.append({'animation':prefix+name,'targetAnimation':prefix+'Victim'+name,'duration':duration,'contactMs':contact/30*1000,'returnAtMs':returnFrame/30*1000,'damageMultiplier':.65,'grabStrike':True,'pairMotion':{'fps':30,'frames':motion}})
        row=strikes[index-1]
        nodes+=native(prefix+tag+'GrabStrike%02d'%index,prefix+role+name,'strike'+str(index),victim,marker='strike'+str(index)+'_done',at=row['returnAtMs']/1000/duration)

throw=clips['GrabThrow'];throwPair=clips['VictimGrabThrow'];throwMotion=[offset(a,b)for a,b in zip(throw['world'],throwPair['world'])]
throwMotion=[[max(.12,min(1.35,x)),max(-.70,min(.70,y))]for x,y in throwMotion]
reach=[.30*(i/(rows['GrabEnter']['frames']-1))**.85 for i in range(rows['GrabEnter']['frames'])]
data={'enabled':True,'releaseOnAimLoss':False,'requiresTarget':False,'animation':prefix+'Grab','targetAnimation':prefix+'VictimGrabEnter','attemptAnimation':prefix+'GrabEnter','attemptContactMs':4/30*1000,'attemptContactEndMs':6/30*1000,'attemptDurationMs':clips['GrabEnter']['duration']*1000,'attemptMoveDurationMs':clips['GrabEnter']['duration']*1000,'attemptDistance':.3,'attemptMotion':{'fps':30,'frames':reach},'distance':max(.25,hold[0]),'lateral':hold[1],'holdOffset':{'forward':hold[0],'right':hold[1]},'walkOffset':{'forward':hold[0],'right':hold[1]},'entryBlendMs':230,'recoveryMs':280,'strikes':strikes,'throwAnimation':prefix+'GrabThrow','throwDuration':throw['duration'],'throwContactMs':throw['duration']*.96*1000,'throwMotion':{'fps':30,'frames':throwMotion},'throwCrowd':{'radius':1.1,'forward':.45,'maxTargets':4,'force':.65},'breakout':{'chance':.05,'intervalMs':1000,'firstCheckMs':1000,'animation':prefix+'GrabExit','targetAnimation':prefix+'VictimGrabExit','duration':clips['GrabExit']['duration']}}
dest=media/'lua/shared/ProjectYakuza/AkiyamaGrab.lua';dest.write_text('require "ProjectYakuza/Registry"\nProjectYakuza.AkiyamaGrab='+literal(data)+'\n',encoding='utf-8')
report={'operation':'User-approved original Y5 Akiyama lapel strikes 01/02 and throw, with Y5 common grab/hold/walk/release actor and paired victim motions. The third original combo drops the victim and is excluded from the repeatable hold loop. Original frames/speeds/limb poses are retained. Victim scene heading is normalized by 180 degrees because PZ supplies the opposing actor heading. Upward-only native foot support and numeric grip spacing are recorded. Contact timing is estimated from the striking foot height because the actor paired GMTs have no matching MEP in the supplied archives. No invented poses or AI assets. Pair offsets are clamped to collision-safe bounds: strike forward 0.16..1.35 tiles and lateral +/-0.7; throw forward 0.12..1.35. These are bounded placement data, not exact palm-surface pinning. Throw contact uses a late-source marker at 96 percent playback.','provenance':provenance(),'clips':records,'nodes':nodes,'holdOffset':hold,'output':dest.relative_to(mod).as_posix(),'sha256':hashlib.sha256(dest.read_bytes()).hexdigest()}
(mod/'docs/y5-grab-assets.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
spec=importlib.util.spec_from_file_location('observers',root/'combat/ProjectYakuza/tools/build_style_observers.py');builder=importlib.util.module_from_spec(spec);spec.loader.exec_module(builder);builder.build(mod,'akiyama_y5',prefix)
print('PASS',len(records),'original paired Y5 grab motions,',len(nodes),'isolated native nodes; hold offset',hold,'contacts',[r['contactMs']for r in strikes])
