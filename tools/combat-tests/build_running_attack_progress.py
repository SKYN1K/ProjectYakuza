from pathlib import Path
import json,xml.etree.ElementTree as E

root=Path(__file__).resolve().parents[2];mod=root/'combat/ProjectYakuzaAkiyama'
clips=json.loads((mod/'docs/akiyama-y5-assets.json').read_text())['clips'];records=[]
for path in sorted((mod/'42/media/AnimSets/player/melee').glob('ProjectYakuza_Akiyama_Run*.xml')):
    if '_Observer_'in path.name:continue
    node=E.parse(path).getroot();clip=next(c for c in clips if c['output'].endswith('/'+node.findtext('m_AnimName')+'.x'))
    end=clip['frames']-1;limit=min(end,clip['contactFrame']+6)
    for event in list(node.findall('m_Events')):
        if(event.findtext('m_ParameterValue')or'').startswith('ProjectYakuzaRunProgress='):node.remove(event)
    for frame in range(limit+1):
        value=frame/limit;value=value*value*(3-2*value);event=E.SubElement(node,'m_Events')
        for key,text in [('m_EventName','SetVariable'),('m_ParameterValue','ProjectYakuzaRunProgress='+str(value)),('m_TimePc',str(frame/end))]:E.SubElement(event,key).text=text
    E.indent(node,space='  ');E.ElementTree(node).write(path,encoding='utf-8',xml_declaration=True)
    records.append({'selector':path.relative_to(mod).as_posix(),'motionEndFrame':limit,'sourceEndFrame':end,'distance':.5})
(mod/'docs/running-attack-motion.json').write_text(json.dumps({'operation':'Native progress markers drive the existing collision-checked half-tile running attack step. Smooth progress reaches its endpoint six source frames after the original contact; attack poses and speed are unchanged.','selectors':records},indent=2)+'\n')
print('PASS',len(records),'running attack progress event curves')
