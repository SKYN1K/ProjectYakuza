from pathlib import Path
import hashlib,json,re,xml.etree.ElementTree as E

root=Path(__file__).resolve().parents[2]
mod=root/'combat/ProjectYakuzaAkiyama'
version=re.search(r'^version=(.+)$',(mod/'42/mod.info').read_text(),re.M)[1]
style=(mod/'42/media/lua/shared/ProjectYakuza/Styles/Akiyama.lua').read_text(encoding='utf-8')
window=int(re.search(r'juggling=\{enabled=true,windowMs=(\d+)',style)[1])/1000
clips={c['label']:c for c in json.loads((mod/'docs/akiyama-y5-assets.json').read_text())['clips']}
rows=[]
for path in sorted((mod/'42/media/AnimSets/zombie').rglob('ProjectYakuza_Akiyama_Victim*.xml')):
    node=E.parse(path).getroot()
    phase=next((c.findtext('m_Value')for c in node.findall('m_Conditions')if c.findtext('m_Name')=='ProjectYakuzaAerialVictim'),None)
    if phase is None:continue
    label=node.findtext('m_AnimName').removeprefix('ProjectYakuza_Akiyama_')
    clip=clips[label];duration=(clip['frames']-1)/clip['fps']
    speed=1 if phase=='land'else duration/window
    assert 0<speed<=1
    node.find('m_SpeedScale').text=str(speed)
    E.indent(node,space='  ');E.ElementTree(node).write(path,encoding='utf-8',xml_declaration=True)
    asset=mod/clip['output'];digest=hashlib.sha256(asset.read_bytes()).hexdigest()
    assert digest==clip['sha256']
    rows.append({'selector':path.relative_to(mod).as_posix(),'clip':clip['output'],'sha256':digest,'phase':phase,'sourceSeconds':duration,'speed':speed,'playbackSeconds':duration/speed})
(mod/('docs/juggle-playback-'+version+'.json')).write_text(json.dumps({'operation':'Native selector rates stretch existing rise and airborne hit clips across the unchanged juggle window. Landing retains its source speed. Original animation bytes, samples and poses are unchanged.','windowSeconds':window,'selectors':rows},indent=2)+'\n',encoding='utf-8')
print('PASS',len(rows),'original-clip juggle playback selectors; moving phases fill',window,'seconds')
