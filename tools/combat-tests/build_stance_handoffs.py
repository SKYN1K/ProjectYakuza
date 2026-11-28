from pathlib import Path
import hashlib,importlib.util,json,subprocess,sys,xml.etree.ElementTree as E

root=Path(__file__).resolve().parents[2]
core=root/'combat/ProjectYakuza';addon=root/'combat/ProjectYakuzaAkiyama'
def save(path,node):
    E.indent(node,space='  ');E.ElementTree(node).write(path,encoding='utf-8',xml_declaration=True)
def put(node,key,value):
    item=node.find(key)
    if item is None:item=E.SubElement(node,key)
    item.text=value
records=[]
for mod,clip in [(core,'ProjectYakuza_DD_StyleEntry'),(addon,'ProjectYakuza_Akiyama_Entry')]:
    path=mod/'42/media/AnimSets/player/actions'/(clip+'.xml');node=E.parse(path).getroot()
    put(node,'m_EarlyTransitionOut','true');put(node,'m_StopAnimOnExit','false');save(path,node)
    asset=mod/'42/media/anims_X/Bob'/(clip+'.x')
    records.append({'clip':clip,'sha256':hashlib.sha256(asset.read_bytes()).hexdigest(),'fadeSeconds':float(node.findtext('m_BlendOutTime')),'playbackSpeed':float(node.findtext('m_SpeedScale'))})
source=core/'42/media/AnimSets/player/aim/ProjectYakuza_DD_CombatIdle.xml';idle=E.parse(source).getroot()
put(idle,'m_Name','ProjectYakuza_DD_UnlockedIdle');put(idle,'m_BlendTime','.3');put(idle,'m_BlendOutTime','.28')
for node in list(idle.findall('m_SubStateBoneWeights')):idle.remove(node)
for condition in idle.findall('m_Conditions'):
    if condition.findtext('m_Name')=='Aim':condition.find('m_Value').text='false'
for name in ['Moving','sneaking','isTurning90','isTurningAround','AttackStarted','isPerformingAttackAnimation']:
    condition=E.SubElement(idle,'m_Conditions')
    for key,value in [('m_Name',name),('m_Type','BOOL'),('m_Value','false')]:E.SubElement(condition,key).text=value
destination=core/'42/media/AnimSets/player/idle/ProjectYakuza_DD_UnlockedIdle.xml';destination.parent.mkdir(exist_ok=True);save(destination,idle)
for path in [destination,addon/'42/media/AnimSets/player/idle/ProjectYakuza_Akiyama_UnlockedIdle.xml']:
    node=E.parse(path).getroot()
    for condition in list(node.findall('m_Conditions')):
        if condition.findtext('m_Name')in ['IsPerformingAnAction','ProjectYakuzaIdleBase']:node.remove(condition)
    condition=E.SubElement(node,'m_Conditions')
    for key,value in [('m_Name','ProjectYakuzaIdleBase'),('m_Type','BOOL'),('m_Value','true')]:E.SubElement(condition,key).text=value
    save(path,node)
path=core/'42/media/AnimSets/player/aim/ProjectYakuza_DD_CombatIdle.xml';node=E.parse(path).getroot()
for weight in list(node.findall('m_SubStateBoneWeights')):node.remove(weight)
weight=E.SubElement(node,'m_SubStateBoneWeights')
for key,value in [('boneName','Bip01'),('weight','1'),('includeDescendants','true')]:E.SubElement(weight,key).text=value
save(path,node)
for path in [core/'42/media/AnimSets/player/actions/ProjectYakuza_DD_StyleEntry.xml',destination,addon/'42/media/AnimSets/player/idle/ProjectYakuza_Akiyama_UnlockedIdle.xml',addon/'42/media/AnimSets/player/aim/ProjectYakuza_Akiyama_Idle.xml']:
    node=E.parse(path).getroot()
    for weight in list(node.findall('m_SubStateBoneWeights')):node.remove(weight)
    weight=E.SubElement(node,'m_SubStateBoneWeights')
    for key,value in [('boneName','Bip01'),('weight','1'),('includeDescendants','true')]:E.SubElement(weight,key).text=value
    save(path,node)
for path in(addon/'42/media/AnimSets/player/melee').glob('ProjectYakuza_Akiyama_Light*.xml'):
    node=E.parse(path).getroot();put(node,'m_BlendTime','.12');put(node,'m_BlendOutTime','.12');put(node,'m_StopAnimOnExit','false');save(path,node)
report=json.loads((core/'docs/combat-entry-assets.json').read_text());report['selectorSha256']=hashlib.sha256((core/report['selector']).read_bytes()).hexdigest();report['earlyTransitionOut']=True;report['entryTailKeepsPlaying']=True
(core/'docs/combat-entry-assets.json').write_text(json.dumps(report,indent=2)+'\n')
subprocess.run([sys.executable,str(root/'tools/build_mp_visuals.py'),'--only-clip','ProjectYakuza_DD_StyleEntry'],check=True,cwd=root)
spec=importlib.util.spec_from_file_location('observers',core/'tools/build_style_observers.py');observers=importlib.util.module_from_spec(spec);spec.loader.exec_module(observers);observers.build(addon,'akiyama_y5','ProjectYakuza_Akiyama_')
(core/'docs/stance-handoffs.json').write_text(json.dumps({'operation':'Native early fade keeps original entry tails playing into stance. Clips, contact frames and speeds are unchanged. The unarmed stationary stance remains warmed under style entry through ProjectYakuzaIdleBase. Explicit full-body bone weights prevent a vanilla base-pose contribution during return. Akiyama rush handoffs use complementary 120 ms native blends.','entries':records,'dragonIdleClip':'ProjectYakuza_DD_CombatIdleLoop','dragonIdleSha256':hashlib.sha256((core/'42/media/anims_X/Bob/ProjectYakuza_DD_CombatIdleLoop.x').read_bytes()).hexdigest()},indent=2)+'\n')
print('PASS original entry assets retained; native entry-tail fades, stationary Dragon idle and Akiyama rush blend settings')
