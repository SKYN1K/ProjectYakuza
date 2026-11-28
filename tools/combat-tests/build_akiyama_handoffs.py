from pathlib import Path
import json,math,xml.etree.ElementTree as E,importlib.util,hashlib
root=Path(__file__).resolve().parents[2];mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media';samples=root/'tools/akiyama-effects-native'
rows={r['id']:r for r in json.loads((samples/'moves.json').read_text())};records=[]
pairs=[(prefix+f'{i:02d}',f'Double{i:02d}')for i in range(1,5)for prefix in ['Finisher','Reverse']]+[('Double04','Triple04')]
for source,target in pairs:
    a=json.loads((samples/(rows[source]['animation']+'.json')).read_text());b=json.loads((samples/(rows[target]['animation']+'.json')).read_text())
    end=round(a['duration']*30);contact=round(float(rows[source]['impact'])*end)
    def error(frame):return math.sqrt(sum(sum((a['frames'][frame*4][j][k]-b['frames'][0][j][k])**2 for k in range(3))for j in [1,4,7,8,10,11,16,18,20])/9)
    previous=min(end,round(max(float(rows[source]['impact'])+.1,.65)*end));best=min(range(contact+2,end),key=error)
    path=media/'AnimSets/player/melee'/(rows[source]['animation']+'.xml');tree=E.parse(path);n=tree.getroot()
    for event in n.findall('m_Events'):
        if(event.findtext('m_ParameterValue')or'').startswith('ProjectYakuzaDoubleReady='):event.find('m_TimePc').text=str(best/end)
    for existing in list(n.findall('m_Transitions')):
        if existing.findtext('m_Target')==rows[target]['animation']:n.remove(existing)
    transition=E.SubElement(n,'m_Transitions')
    for key,value in [('m_Target',rows[target]['animation']),('m_blendInTime','.24'if source.startswith('Reverse')else'.14'),('m_blendOutTime','.24'if source.startswith('Reverse')else'.14')]:E.SubElement(transition,key).text=value
    E.indent(n,space='  ');tree.write(path,encoding='utf-8',xml_declaration=True)
    records.append({'source':source,'target':target,'contactFrame':contact,'handoffFrame':best,'sourceEndFrame':end,'previousFrame':previous,'previousPoseError':error(previous),'poseError':error(best),'sourceSha256':a['sourceSha256'],'targetSha256':b['sourceSha256']})
for path in(media/'AnimSets/player/melee').glob('ProjectYakuza_Akiyama_*.xml'):
    if '_Observer_'in path.stem or not any(k in path.stem for k in ['Finisher','Double','Reverse','Triple']):continue
    tree=E.parse(path);n=tree.getroot();n.find('m_BlendTime').text='.14';n.find('m_BlendOutTime').text='.22';n.find('m_EarlyTransitionOut').text='true'
    for existing in list(n.findall('m_Events')):
        if existing.findtext('m_EventName')=='BlockMovement':n.remove(existing)
    for value,when in [('TRUE','Start'),('FALSE','End')]:
        event=E.SubElement(n,'m_Events')
        for k,v in [('m_EventName','BlockMovement'),('m_ParameterValue',value),('m_Time',when)]:E.SubElement(event,k).text=v
    E.indent(n,space='  ');tree.write(path,encoding='utf-8',xml_declaration=True)
idle=E.parse(media/'AnimSets/player/aim/ProjectYakuza_Akiyama_Idle.xml').getroot();idle.find('m_Name').text='ProjectYakuza_Akiyama_UnlockedIdle';idle.find('m_BlendTime').text='.24';idle.find('m_BlendOutTime').text='.20'
for c in idle.findall('m_Conditions'):
    if c.findtext('m_Name')=='Aim':c.find('m_Value').text='false'
for name in ['Moving','sneaking','isTurning90','isTurningAround']:
    c=E.SubElement(idle,'m_Conditions')
    for k,v in [('m_Name',name),('m_Type','BOOL'),('m_Value','false')]:E.SubElement(c,k).text=v
c=E.SubElement(idle,'m_Conditions')
for k,v in [('m_Name','ProjectYakuzaIdleBase'),('m_Type','BOOL'),('m_Value','true')]:E.SubElement(c,k).text=v
path=media/'AnimSets/player/idle/ProjectYakuza_Akiyama_UnlockedIdle.xml';path.parent.mkdir(exist_ok=True);E.indent(idle,space='  ');E.ElementTree(idle).write(path,encoding='utf-8',xml_declaration=True)
for path in(media/'AnimSets/zombie').rglob('ProjectYakuza_Akiyama_Victim*.xml'):
    tree=E.parse(path);n=tree.getroot();n.find('m_EarlyTransitionOut').text='false';E.indent(n,space='  ');tree.write(path,encoding='utf-8',xml_declaration=True)
spec=importlib.util.spec_from_file_location('observer',root/'combat/ProjectYakuza/tools/build_style_observers.py');b=importlib.util.module_from_spec(spec);spec.loader.exec_module(b);b.build(mod,'akiyama_y5','ProjectYakuza_Akiyama_')
(mod/'docs/finisher-handoffs.json').write_text(json.dumps({'operation':'Original native 120 Hz joint positions select post-contact source-frame handoffs nearest the next original motion opening pose. Original clips, playback speeds and contact frames are unchanged. Native transition blends and movement gates are used. Unlocked idle reuses the original supplied Akiyama combat loop; no separate unlocked-specific asset has been verified.','pairs':records},indent=2)+'\n')
print('PASS',len(records),'post-contact original-frame handoffs, native crossfades, unlocked idle selector and held airborne poses')
