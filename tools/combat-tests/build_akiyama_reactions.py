from pathlib import Path
import sys,json,hashlib,xml.etree.ElementTree as E
root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
from y5_retarget import convert,provenance
from locomotion_math import read,locals_at,world
mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media';work=root/'extracted/akiyama-feedback';work.mkdir(exist_ok=True)
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/BattleCommon.par')
clips=[];nodes=[]
for label,source,kind in [('HeadLeft','C_DAM_head_lv01_L','flinch'),('HeadRight','C_DAM_head_lv01_R','flinch'),('Body','C_DAM_body_lv01_F','flinch'),('Leg','C_DAM_leg_lv01_F','flinch'),('StaggerLeft','C_DAM_head_lv02_L','stagger'),('StaggerRight','C_DAM_head_lv02_R','stagger')]:
    data,record=entry(archive,source+'.gmt');src=work/(source+'.gmt');src.write_bytes(data)
    name='ProjectYakuza_Akiyama_Reaction'+label;dest=media/'anims_X/Bob'/(name+'.x');context,raw=convert(name,src,dest)
    text,bones,anim,_=read(dest);end=context['a'].end_frame;lowest=min(world(bones,locals_at(bones,anim,f*40))[foot].translation.y for f in range(end*4+1)for foot in ['Bip01_L_Foot','Bip01_R_Foot','Bip01_L_Toe0','Bip01_R_Toe0']);assert lowest>.0099,(label,lowest)
    clipId='akiyama_y5_reaction_'+label.lower()
    for group in (['hitreaction','hitreaction-hit']if kind=='flinch'else['staggerback','hitreaction']):
        if kind=='flinch':
            template=root/'combat/ProjectYakuza/42/media/AnimSets/zombie/hitreaction/ProjectYakuza_EnemyHit01.xml'
            n=E.parse(template).getroot()
            for child in list(n):
                if child.tag=='m_Conditions':n.remove(child)
        else:n=E.Element('animNode')
        def put(k,v):
            child=n.find(k)
            if child is None:child=E.SubElement(n,k)
            child.text=str(v)
        for k,v in [('m_Name',name),('m_AnimName',name),('m_ConditionPriority',190),('m_Priority',6),('m_Looped','false'),('m_SpeedScale',1),('m_BlendTime',.07),('m_BlendOutTime',.15),('m_EarlyTransitionOut','true')]:put(k,v)
        conditions=[('ProjectYakuzaEnemyReaction','BOOL','true'),('ProjectYakuzaEnemyHitClip','STRING',clipId)]
        if kind=='flinch':conditions.append(('hitreaction','STRING','HeadLeft'))
        for key,t,value in conditions:
            c=E.SubElement(n,'m_Conditions')
            for k,v in [('m_Name',key),('m_Type',t),('m_Value',value)]:E.SubElement(c,k).text=v
        if kind=='stagger':
            event=E.SubElement(n,'m_Events')
            for k,v in [('m_EventName','SetState'),('m_ParameterValue',''),('m_Time','Start')]:E.SubElement(event,k).text=v
        path=media/'AnimSets/zombie'/group/(name+'.xml');path.parent.mkdir(parents=True,exist_ok=True);E.indent(n,space='  ');E.ElementTree(n).write(path,encoding='utf-8',xml_declaration=True);nodes.append(path.relative_to(mod).as_posix())
    clips.append({'label':label,'kind':kind,'id':clipId,'source':record,'extracted':str(src),'animation':name,'frames':end+1,'fps':30,'retarget':str(raw),'retargetSha256':hashlib.sha256(raw.read_bytes()).hexdigest(),'output':dest.relative_to(mod).as_posix(),'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'native120HzFootMinimum':lowest})
(mod/'docs/y5-reactions.json').write_text(json.dumps({'operation':'Original Y5 common damage reactions at original speed and frame count, native-skeleton retarget with upward-only floor support. Native stagger physics remains authoritative; no victim tile teleport or extra damage.','retargetProvenance':provenance(),'clips':clips,'nodes':nodes},indent=2)+'\n')
print('PASS',len(clips),'original Y5 damage clips,',len(nodes),'isolated victim nodes, original timing and 120 Hz floor support')
