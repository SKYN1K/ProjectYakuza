from pathlib import Path
import sys,json,hashlib,struct,xml.etree.ElementTree as E
from mathutils import Vector

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
from y5_retarget import convert,provenance
from locomotion_math import read,locals_at,world,blocks,write
mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media';out=root/'extracted/akiyama-air-128';out.mkdir(exist_ok=True)
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/BattleCommon.par');main=json.loads((mod/'docs/akiyama-y5-assets.json').read_text());rows=[];heightRows=[];details=[]
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
for label,stem in [('VictimLaunch','C_DWN_UPR_air_F'),('VictimAirHead','C_DWN_air_DNB'),('VictimAirBody','C_DWN_air_DNF'),('VictimLand','C_DWN_air_DNB')]:
    data,record=entry(archive,stem+'.gmt');src=out/(stem+'.gmt');src.write_bytes(data);name='ProjectYakuza_Akiyama_'+label;dest=media/'anims_X/Bob'/(name+'.x');context,raw=convert(name,src,dest)
    text,bones,anim,spans=read(dest);sourceCount=context['a'].end_frame+1;indices=list(range(sourceCount));poses=[locals_at(bones,anim,i*160)for i in indices];worlds=[world(bones,p)for p in poses];heights=[p['Bip01_Pelvis'].translation.y for p in worlds]
    if label=='VictimLaunch':
        peak=max(range(len(heights)),key=heights.__getitem__);indices=indices[:peak+1];poses=poses[:peak+1];hang=heights[peak]
    if label in ['VictimAirHead','VictimAirBody']:
        indices=indices[:19];poses=poses[:19]
    offsets=[]
    for i,pose in enumerate(poses):
        if label in ['VictimAirHead','VictimAirBody']:height=hang-heights[0]
        elif label=='VictimLand':height=(hang-heights[0])*(1-i/(len(poses)-1))**2
        else:height=0
        parent=bones['Bip01']['parent'];delta=Vector((0,height,0))
        if parent:delta=world(bones,pose)[parent].inverted().to_3x3()@delta
        pose['Bip01'].translation+=delta;offsets.append(height)
    times=[i*160 for i in range(len(poses))];write(dest,text,spans,blocks(bones,poses,times,None),name)
    r={'label':label,'source':str(src),'sourceSha256':sha(src),'output':dest.relative_to(mod).as_posix(),'sha256':sha(dest),'retarget':str(raw),'retargetSha256':sha(raw),'frames':len(poses),'fps':30,'sourceFrames':sourceCount,'sourceIndices':indices}
    rows.append(r);heightRows.append({'label':label,'originalClip':str(raw),'originalSha256':sha(raw),'output':r['output'],'sha256':r['sha256'],'rootHeightY':offsets,'sourceIndices':indices});details.append({'label':label,'source':record,'sourceFrames':sourceCount,'usedFrames':len(poses),'sourcePelvisY':[min(heights),max(heights)],'endPelvisY':world(bones,poses[-1])['Bip01_Pelvis'].translation.y})
    if record not in main['archiveEntries']:main['archiveEntries'].append(record)
for phase,label in [('launch','Launch'),('1','Air01'),('2','Air02'),('3','Air03'),('4','Air04'),('land','Land')]:
    for group in ['idle','hitreaction','hitreaction-hit','staggerback']:
        path=media/'AnimSets/zombie'/group/('ProjectYakuza_Akiyama_Victim'+label+'.xml')
        if path.exists():continue
        n=E.Element('animNode')
        for key,value in [('m_Name',path.stem),('m_AnimName',path.stem),('m_Priority','5'),('m_ConditionPriority','600'),('m_Looped','false'),('m_SpeedScale','1'),('m_BlendTime','.16'),('m_BlendOutTime','.16'),('m_EarlyTransitionOut','false'),('m_SyncTrackingEnabled','false')]:E.SubElement(n,key).text=value
        weight=E.SubElement(n,'m_SubStateBoneWeights')
        for key,value in [('boneName','Bip01'),('weight','1'),('includeDescendants','true')]:E.SubElement(weight,key).text=value
        for key,value in [('ProjectYakuzaAerialVictim',phase),('ProjectYakuzaAerialStyle','akiyama_y5')]:
            c=E.SubElement(n,'m_Conditions')
            for k,v in [('m_Name',key),('m_Type','STRING'),('m_Value',value)]:E.SubElement(c,k).text=v
        e=E.SubElement(n,'m_Events')
        for k,v in [('m_EventName','SetVariable'),('m_ParameterValue','ProjectYakuzaAerialVictimDone='+phase),('m_Time','End')]:E.SubElement(e,k).text=v
        path.parent.mkdir(parents=True,exist_ok=True);E.indent(n,space='  ');E.ElementTree(n).write(path,encoding='utf-8',xml_declaration=True)
for phase,clip in [('launch','VictimLaunch'),('1','VictimAirHead'),('2','VictimAirBody'),('3','VictimAirHead'),('4','VictimAirBody'),('land','VictimLand')]:
    for path in(media/'AnimSets/zombie').rglob('ProjectYakuza_Akiyama_Victim*.xml'):
        n=E.parse(path).getroot();conditions={c.findtext('m_Name'):c.findtext('m_Value')for c in n.findall('m_Conditions')}
        if conditions.get('ProjectYakuzaAerialVictim')!=phase:continue
        n.find('m_AnimName').text='ProjectYakuza_Akiyama_'+clip;n.find('m_BlendTime').text='.16';n.find('m_BlendOutTime').text='.16';E.indent(n,space='  ');E.ElementTree(n).write(path,encoding='utf-8',xml_declaration=True)
for i in range(1,5):(media/'anims_X/Bob'/('ProjectYakuza_Akiyama_VictimAir%02d.x'%i)).unlink(missing_ok=True)
main['clips']=[r for r in main['clips']if not r['label'].startswith('Victim')]+rows
aki=archive.with_name('BattlePlayerAkiyama.par');stem='P_AKI_ATK_heavy_f_air';source,record=entry(aki,stem+'.gmt');src=out/(stem+'.gmt');src.write_bytes(source);name='ProjectYakuza_Akiyama_Launcher';dest=media/'anims_X/Bob'/(name+'.x');context,raw=convert(name,src,dest);end=context['a'].end_frame
mep,mepRecord=entry(aki,stem+'.mep');mepPath=out/(stem+'.mep');mepPath.write_bytes(mep);pos=16;events=[]
while pos+48<=len(mep):
    kind,size=struct.unpack_from('>II',mep,pos+16)
    if not size:break
    if kind in [26,28]:
        start,finish=struct.unpack_from('>ff',mep,pos+36)
        if 0<=start<finish<=end:events.append({'kind':kind,'start':start,'end':finish})
    pos+=32+size
contact=min(r['start']for r in events);row=next(r for r in main['clips']if r['label']=='Launcher');row.update(source=str(src),sourceSha256=sha(src),retarget=str(raw),retargetSha256=sha(raw),sha256=sha(dest),frames=end+1,fps=30,contactFrame=contact,mep=str(mepPath),mepSha256=sha(mepPath),events=events)
for r in [record,mepRecord]:
    if r not in main['archiveEntries']:main['archiveEntries'].append(r)
path=media/'AnimSets/player/melee/ProjectYakuza_Akiyama_Launcher.xml';node=E.parse(path).getroot()
for e in node.findall('m_Events'):
    if e.findtext('m_EventName')=='AttackCollisionCheck'or(e.findtext('m_ParameterValue')or'').startswith('ProjectYakuzaHitMarker='):e.find('m_TimePc').text=str(contact/end)
E.indent(node,space='  ');E.ElementTree(node).write(path,encoding='utf-8',xml_declaration=True)
path=media/'lua/shared/ProjectYakuza/AkiyamaMoves.lua';code=path.read_text(encoding='utf-8');import re
match=re.search(r'\["Launcher"\]=\{.*?\},\[',code);assert match
move=match[0];move=re.sub(r'\["duration"\]=[0-9.]+','["duration"]='+str(end/30),move);move=re.sub(r'\["impact"\]=[0-9.]+','["impact"]='+str(contact/end),move);code=code[:match.start()]+move+code[match.end():];path.write_text(code,encoding='utf-8')
_,bones,anim,_=read(dest);_,rawBones,rawAnim,_=read(raw)
groundingPath=mod/'docs/grounding.json';grounding=json.loads(groundingPath.read_text())
lifts=[world(bones,locals_at(bones,anim,i*160))['Bip01'].translation.y-world(rawBones,locals_at(rawBones,rawAnim,i*160))['Bip01'].translation.y for i in range(end+1)]
groundingRow=next(r for r in grounding['clips']if r['label']=='Launcher');groundingRow.update(frames=end+1,liftY=lifts,maximumLift=max(lifts),originalRetargetSha256=sha(raw))
groundingPath.write_text(json.dumps(grounding,indent=2)+'\n',encoding='utf-8')
(mod/'docs/akiyama-y5-assets.json').write_text(json.dumps(main,indent=2)+'\n',encoding='utf-8')
(mod/'docs/airborne-root-height.json').write_text(json.dumps({'operation':'User-approved original Y5 common airborne damage and landing motions replace actor recovery clips. Launch retains the original rise up to its highest original pelvis frame, then holds. Original airborne front/back knockback segments receive constant root height to join the original rise; the original down-back landing returns to ground. Limb rotations and original source samples remain unchanged. No floor-Z teleport.','clips':heightRows},indent=2)+'\n',encoding='utf-8')
(mod/'docs/y5-air-victims.json').write_text(json.dumps({'operation':'Approved replacement with original Y5 airborne enemy knockback motions and a different full original Akiyama heavy-air launch kick. Native bone samples and original frame ranges determine rise/hold/landing; source files and exact frame selection are recorded.','provenance':provenance(),'victims':details,'launcher':row,'landingMs':(rows[-1]['frames']-1)/30*1000},indent=2)+'\n',encoding='utf-8')
print('PASS original enemy rise/head/body/landing instead of actor recovery; launch frames',rows[0]['frames'],'hang pelvis',hang,'new actor contact',contact,'/',end)

exec(compile((root/'tools/combat-tests/build_akiyama_aerial_entry.py').read_text(),'build_akiyama_aerial_entry.py','exec'))

exec(compile((root/'tools/combat-tests/build_akiyama_mobility.py').read_text(),'build_akiyama_mobility.py','exec'))

exec(compile((root/'tools/combat-tests/build_juggle_playback.py').read_text(),'build_juggle_playback.py','exec'))
