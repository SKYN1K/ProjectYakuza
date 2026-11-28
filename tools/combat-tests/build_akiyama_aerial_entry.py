from pathlib import Path
import json,sys,re,hashlib,xml.etree.ElementTree as E
root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
from y5_retarget import convert
from locomotion_math import read,locals_at,world,blocks,write
mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media';cache=root/'extracted/akiyama-air-129';cache.mkdir(exist_ok=True)
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/BattlePlayerAkiyama.par');stem='P_AKI_CMB_air_00'
data,record=entry(archive,stem+'.gmt');src=cache/(stem+'.gmt');src.write_bytes(data)
name='ProjectYakuza_Akiyama_Air01';dest=media/'anims_X/Bob'/(name+'.x');context,raw=convert(name,src,dest)
text,bones,anim,spans=read(dest);indices=list(range(19));poses=[locals_at(bones,anim,i*160)for i in indices];worlds=[world(bones,p)for p in poses]
contact=max(range(4,18),key=lambda i:max(worlds[i][foot].translation.y for foot in ['Bip01_L_Foot','Bip01_R_Foot']))
write(dest,text,spans,blocks(bones,poses,[i*160 for i in indices],None),name)
mep,mepRecord=entry(archive,stem+'.mep');mepPath=cache/(stem+'.mep');mepPath.write_bytes(mep)
p=mod/'docs/akiyama-y5-assets.json';main=json.loads(p.read_text());row=next(c for c in main['clips']if c['label']=='Air01')
row.update(source=str(src),sourceSha256=sha(src),retarget=str(raw),retargetSha256=sha(raw),output=dest.relative_to(mod).as_posix(),sha256=sha(dest),frames=19,sourceFrames=context['a'].end_frame+1,sourceIndices=indices,fps=30,contactFrame=contact,mep=str(mepPath),mepSha256=sha(mepPath),events=[{'kind':28,'start':4,'end':17}],contactMethod='Original highest striking-foot sample inside original 4..17 MEP window; original jump segment 0..18 precedes sustained airborne kicks.')
for r in [record,mepRecord]:
    if r not in main['archiveEntries']:main['archiveEntries'].append(r)
keep={Path(c['source']).name for c in main['clips']}|{Path(c['mep']).name for c in main['clips']if 'mep'in c}
main['archiveEntries']=[e for e in main['archiveEntries']if e['name']in keep]
main['operation']='Original Y5 source frame order and 30 fps retained, with explicitly recorded original frame ranges for airborne phases and the jump-in. Existing retarget proportions and original body poses; root-only support/height adjustments and native blends. No invented limb poses or AI assets.'
p.write_text(json.dumps(main,indent=2)+'\n')
p=media/'lua/shared/ProjectYakuza/AkiyamaMoves.lua';code=p.read_text(encoding='utf-8');match=re.search(r'\["Air01"\]=\{.*?\},\[',code);assert match
move=match[0]
for key,value in [('duration',.6),('impact',contact/18),('chainAt',17/18),('quickstepCancelAt',16/18)]:move=re.sub(r'\["'+key+r'"\]=[0-9.]+','["'+key+'"]='+str(value),move)
code=code[:match.start()]+move+code[match.end():];p.write_text(code,encoding='utf-8')
p=media/'AnimSets/player/melee'/(name+'.xml');node=E.parse(p).getroot()
for e in node.findall('m_Events'):
    param=e.findtext('m_ParameterValue')or'';time=contact/18 if e.findtext('m_EventName')=='AttackCollisionCheck'or param.startswith('ProjectYakuzaHitMarker=')else 17/18 if param.startswith('ProjectYakuzaChainReady=')else 16/18 if param.startswith('ProjectYakuzaQuickstepCancelReady=')else None
    if time is not None:e.find('m_TimePc').text=str(time)
node.find('m_BlendOutTime').text='.08'
E.indent(node,space='  ');E.ElementTree(node).write(p,encoding='utf-8',xml_declaration=True)
p=media/'AnimSets/player/melee/ProjectYakuza_Akiyama_Launcher.xml';node=E.parse(p).getroot()
for old in list(node.findall('m_Events')):
    if(old.findtext('m_ParameterValue')or'').startswith('ProjectYakuzaAerialReady='):node.remove(old)
e=E.SubElement(node,'m_Events')
for key,value in [('m_EventName','SetVariable'),('m_ParameterValue','ProjectYakuzaAerialReady=akiyama_y5_launcher'),('m_TimePc',str(8/48))]:E.SubElement(e,key).text=value
E.indent(node,space='  ');E.ElementTree(node).write(p,encoding='utf-8',xml_declaration=True)
p=mod/'docs/grounding.json';ground=json.loads(p.read_text());r=next(r for r in ground['clips']if r['label']=='Air01');_,rawBones,rawAnim,_=read(raw)
lifts=[worlds[i]['Bip01'].translation.y-world(rawBones,locals_at(rawBones,rawAnim,i*160))['Bip01'].translation.y for i in indices]
r.update(frames=19,liftY=lifts,maximumLift=max(lifts),originalRetargetSha256=sha(raw));p.write_text(json.dumps(ground,indent=2)+'\n')
(mod/'docs/aerial-entry-1.2.9.json').write_text(json.dumps({'operation':'User-requested original jump into aerial attacks; first 19 original source samples only, with original airborne tail omitted to blend into the next original kick. No invented poses. Launcher can blend after original contact plus two source frames.','source':record,'mep':mepRecord,'sourceIndices':indices,'contactFrame':contact,'output':row['output'],'sha256':sha(dest),'launcherCancelFrame':8},indent=2)+'\n')
print('PASS original Akiyama jump-in segment: 19 source frames, contact',contact,'launcher cancel 8/48')
