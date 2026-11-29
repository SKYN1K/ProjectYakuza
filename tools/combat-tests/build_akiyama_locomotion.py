from pathlib import Path
import sys,json,hashlib,xml.etree.ElementTree as E

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
from y5_retarget import convert,provenance
from locomotion_math import read,locals_at,world
mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media'
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/Common.par')
cache=root/'extracted/akiyama-locomotion-1211';cache.mkdir(parents=True,exist_ok=True)
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
records=[]
for label,stem,group in [('Run','P_AKI_MOV_run','run'),('Sprint','P_MOV_run_dash','sprint')]:
    data,source=entry(archive,stem+'.gmt');path=cache/(stem+'.gmt');path.write_bytes(data)
    name='ProjectYakuza_Akiyama_'+label;dest=media/'anims_X/Bob'/(name+'.x')
    context,raw=convert(name,path,dest);frames=context['a'].end_frame+1
    assert context['a'].frame_rate==30
    _,bones,animation,_=read(dest);_,rawBones,rawAnimation,_=read(raw)
    poses=[world(bones,locals_at(bones,animation,i*160))for i in range(frames)]
    original=[world(rawBones,locals_at(rawBones,rawAnimation,i*160))for i in range(frames)]
    lifts=[poses[i]['Bip01'].translation.y-original[i]['Bip01'].translation.y for i in range(frames)]
    contacts=[min(range(frames-1),key=lambda i:original[i][foot].translation.y)/(frames-1)for foot in ['Bip01_L_Foot','Bip01_R_Foot']]
    node=E.parse(Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/AnimSets/player')/group/('default'+label+'.xml')).getroot()
    node.find('m_Name').text='ProjectYakuza_Akiyama_Locomotion'+label
    node.find('m_AnimName').text=name
    for blend in node.findall('m_2DBlends'):
        if float(blend.findtext('m_XPos'))==0 and float(blend.findtext('m_YPos'))==1:blend.find('m_AnimName').text=name
    for item in list(node.findall('m_Conditions')):node.remove(item)
    for key,value,kind in [('ProjectYakuzaActive','true','BOOL'),('ProjectYakuzaStyle','akiyama_y5','STRING'),('ProjectYakuzaWeaponProfile','','STRING'),('ProjectYakuzaRestedRun','true','BOOL'),('Aim','false','BOOL'),('sneaking','false','BOOL'),('isTurningAround','false','BOOL'),('inTrees','false','BOOL'),('isOverEncumbered','false','BOOL'),('WalkInjury','0','EQU')]:
        c=E.SubElement(node,'m_Conditions')
        for k,v in [('m_Name',key),('m_Type',kind),('m_Value',value)]:E.SubElement(c,k).text=v
    for key,value in [('m_ConditionPriority','180'),('m_Priority','5'),('m_Looped','true'),('m_BlendOutTime','.25')]:
        e=node.find(key)
        if e is None:e=E.SubElement(node,key)
        e.text=value
    events=[e for e in node.findall('m_Events')if e.findtext('m_EventName')=='Footstep']
    for i,e in enumerate(events):e.find('m_TimePc').text=str(contacts[i%2])
    target=media/'AnimSets/player'/group/(node.findtext('m_Name')+'.xml');target.parent.mkdir(parents=True,exist_ok=True)
    E.indent(node,space='  ');E.ElementTree(node).write(target,encoding='utf-8',xml_declaration=True)
    records.append({'label':label,'source':source,'extracted':str(path),'retarget':str(raw),'retargetSha256':sha(raw),'output':dest.relative_to(mod).as_posix(),'sha256':sha(dest),'frames':frames,'fps':30,'liftY':lifts,'footstepFractions':contacts,'selector':target.relative_to(mod).as_posix()})
(mod/'docs/y5-locomotion.json').write_text(json.dumps({'operation':'Original Akiyama street run and original Y5 common dash converted from installed Common.par. Original source frames and body rotations are retained. Upward-only foot support and source-foot low points are recorded. Native PZ movement/injury blends and speeds remain; tired movement falls back through shared core gating.','provenance':provenance(),'clips':records},indent=2)+'\n',encoding='utf-8')
print('PASS original Y5 Akiyama run and common dash; frames',[r['frames']for r in records])

exec(compile((root/'tools/combat-tests/build_native_locomotion.py').read_text(),'build_native_locomotion.py','exec'))
