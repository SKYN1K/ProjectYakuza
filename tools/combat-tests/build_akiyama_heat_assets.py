from pathlib import Path
import sys,json,uuid,hashlib,math,xml.etree.ElementTree as E,importlib.util
from mathutils import Matrix,Vector,Quaternion

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_retarget import convert,read_gmt,provenance
from locomotion_math import read,locals_at,world,blocks,write
from native_body_geometry import load_body,skin_part
from heat_ground_support import support_points
from bat_prop_motion import prop_offsets
from paired_paths import bridge_scene_cuts
from read_heat_scene import read_scene
from scene_resource import resource

mod=root/'combat/ProjectYakuzaAkiyama';core=root/'combat/ProjectYakuza';media=mod/'42/media';cache=root/'tools/akiyama-heat-build';cache.mkdir(exist_ok=True)
body=load_body('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x')
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
mirror=Matrix.Diagonal((1,1,-1,1));records=[];paired={}

def literal(v):
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,(int,float)):return format(v,'.12g')
    if isinstance(v,list):return '{'+','.join(literal(x)for x in v)+'}'
    return '{'+','.join('['+literal(k)+']='+literal(x)for k,x in v.items())+'}'

for key,sceneName in [('stomp','H1500_oi_trample_ao'),('bat','H3220_bat'),('knife','H3120_stick_knife_body'),('katana','h3105_1katana_slash')]:
    folder=root/'extracted/akiyama-generic-heat-candidates'/sceneName;scene=read_scene(folder/'cmn.par/cmn.bin');first,last=0 if key=='stomp'else int(scene['start']),int(scene['end']);frames=list(range(first,last+1));count=len(frames)
    prefix='ProjectYakuza_Akiyama_';actor=prefix+'Heat'+key.title();victim=prefix+'VictimHeat'+key.title();jobs=[]
    for role,char in enumerate(n for n in scene['nodes']if n['category']==5):
        motion=next(n for n in scene['nodes']if n['category']==6 and n['parent']==char['offset']);stem=resource(folder/'000.par/res.bin',uuid.UUID(motion['guid']).bytes_le.hex());source=folder/'000.par'/(stem+'.gmt');name=victim if role else actor
        temp=cache/(name+'.x');ctx,raw=convert('Export_'+name,source,temp);text,bones,anim,spans=read(temp);values=[locals_at(bones,anim,f*160)for f in frames]
        jobs.append({'ctx':ctx,'raw':raw,'text':text,'bones':bones,'anim':anim,'spans':spans,'poses':values,'source':source,'name':name})
    ctx=jobs[0]['ctx'];q=ctx['sample'](ctx['a'].bones['center_n'].rotation,first,Quaternion((1,0,0,0)),True);heading=q@Vector((0,0,1));yaw=math.atan2(heading.x,heading.z);normal=mirror@Matrix.Rotation(-yaw,4,'Y')@mirror
    origin=ctx['sample'](ctx['a'].bones['center_n'].location,first,Vector((0,0,0)))+ctx['srcposes'][first]['ketu_n'].translation;origin.y=0
    rawPaths=[]
    for job in jobs:
        c=job['ctx'];path=[];lifts=[]
        for i,f in enumerate(frames):
            center=c['sample'](c['a'].bones['center_n'].location,f,Vector((0,0,0)));relative=center+c['srcposes'][f]['ketu_n'].translation-origin;relative.y=0;point=normal@(mirror@relative)*c['scale'];path.append([-point.z*1.5,point.x*1.5])
            pose=job['poses'][i];parent=job['bones']['Bip01']['parent'];w=world(job['bones'],pose);p=w[parent]if parent else Matrix.Identity(4);pose['Bip01']=p.inverted()@normal@w['Bip01']
            w=world(job['bones'],pose);minimum=min(v.y for v in(support_points(body,w)if key=='stomp'else skin_part(body,w,['Bip01'])));lift=max(0,.01-minimum);lifts.append(lift);delta=Vector((0,lift,0));pose['Bip01'].translation+=p.inverted().to_3x3()@delta
        job['lifts']=lifts;rawPaths.append(path)
    paths,cuts=bridge_scene_cuts(rawPaths)
    prop=None
    if key!='stomp':
        job=jobs[0];c=job['ctx'];side='l'if key=='bat'else'r';hand='Bip01_'+side.upper()+'_Hand';sourceHand='ude3_'+side+'_n';weapon='buki_'+side+'_n'
        grip=json.loads((core/'docs'/({'bat':'bat','knife':'knife','katana':'katana'}[key]+'-heat-assets.json')).read_text())['nativeGrip'];native=Matrix(grip['authoredOffsets']['Bip01_Prop1'])
        for pose in c['srcposes']:pose['mune_c_n']=pose['mune_n']
        offsets,_=prop_offsets(c,job['bones'],job['anim'],c['a'].end_frame+1,None,sourceHand,weapon,hand);correction=Quaternion((1,0,0,0));anchor=native.inverted()@Vector((0,0,0));held=[]
        for i,f in enumerate(frames):
            w=world(job['bones'],job['poses'][i]);rotation=offsets[f].to_quaternion()@correction;offset=rotation.to_matrix().to_4x4();offset.translation=-(rotation@anchor);held.append(w[hand]@offset)
        release=None
        if key=='knife':
            independent=folder/'000.par/h3120_000_7.gmt';a=read_gmt(str(independent)).animation;bone=a.bones['anim_dosu'];release=17-first;vctx=jobs[1]['ctx'];relative=[]
            for f in frames:
                location=c['sample'](bone.location,f,Vector((0,0,0)));rotation=c['sample'](bone.rotation,f,Quaternion((1,0,0,0)),True);knife=Matrix.Translation(location)@rotation.to_matrix().to_4x4();center=vctx['sample'](vctx['a'].bones['center_n'].location,f,Vector((0,0,0)));chest=vctx['srcposes'][f]['mune_n'].copy();chest.translation+=Vector((center.x,0,center.z));value=mirror@(chest.inverted()@knife)@mirror;value.translation*=c['scale'];relative.append(value)
            actorPoint=lambda i:Vector((paths[0][i][1]/1.5,0,-paths[0][i][0]/1.5))
            victimPoint=lambda i:Vector((paths[1][i][1]/1.5,0,-paths[1][i][0]/1.5))
            def projected(i):
                value=world(jobs[1]['bones'],jobs[1]['poses'][i])['Bip01_Spine1']@relative[i];value.translation+=victimPoint(i)-actorPoint(i);return value
            calibration=projected(release).inverted()@held[release]
            for i in range(release,count):held[i]=projected(i)@calibration
        for i,transform in enumerate(held):
            pose=job['poses'][i];w=world(job['bones'],pose);pose['Bip01_Prop1']=w[job['bones']['Bip01_Prop1']['parent']].inverted()@transform
        prop={'sourceHand':sourceHand,'sourceWeapon':weapon,'nativeHand':hand,'grip':grip,'releaseFrame':None if release is None else release,'independentSource':str(independent)if release is not None else None,'independentSha256':sha(independent)if release is not None else None,'operation':'Source weapon orientation with native model grip pinned to the original holding hand. Knife switches continuously at the first stab to the original anim_dosu motion relative to the retargeted victim chest.'}
    clips=[]
    for job in jobs:
        output=media/'anims_X/Bob'/(job['name']+'.x');write(output,job['text'],job['spans'],blocks(job['bones'],job['poses'],[i*160 for i in range(count)],None),job['name'])
        clips.append({'animation':job['name'],'source':str(job['source']),'sourceSha256':sha(job['source']),'retarget':str(job['raw']),'retargetSha256':sha(job['raw']),'output':output.relative_to(mod).as_posix(),'sha256':sha(output),'frames':count,'sourceFrames':frames,'fps':30,'groundLiftY':job['lifts']})
    duration=(count-1)/30;motionId='akiyama_'+key;paired[motionId]={'fps':30,'duration':duration,'actorAnimation':actor,'targetAnimation':victim,'actor':paths[0],'victim':paths[1]}
    nodes=[]
    for group,filename in [('player/actions','ProjectYakuza_DD_BatHeat.xml'),('player/actions','ProjectYakuza_PVP_BatHeatVictim.xml'),('player/hitreactionpvp','ProjectYakuza_PVP_BatHeatVictim.xml'),('zombie/idle','ProjectYakuza_DD_BatHeatVictim.xml'),('zombie/hitreaction','ProjectYakuza_DD_BatHeatVictim.xml'),('zombie/hitreaction-hit','ProjectYakuza_DD_BatHeatVictim.xml')]:
        n=E.parse(core/'42/media/AnimSets'/group/filename).getroot();isVictim='Victim'in filename;name='ProjectYakuza_PVP_Akiyama_Heat'+key.title()+'Victim'if'PVP'in filename else victim if isVictim else actor
        n.find('m_Name').text=name;n.find('m_AnimName').text=victim if isVictim else actor
        for condition in n.findall('m_Conditions'):
            label=condition.findtext('m_Name');value=condition.find('m_Value')
            if label=='ProjectYakuzaStyle':value.text='akiyama_y5'
            elif label=='ProjectYakuzaWeaponProfile':
                if key=='stomp':n.remove(condition)
                else:value.text='blade'if key=='katana'else key
            elif label=='PerformingAction':value.text=actor
            elif label=='ProjectYakuzaPairedVictimClip':value.text=victim
        path=media/'AnimSets'/group/(name+'.xml');path.parent.mkdir(parents=True,exist_ok=True);E.indent(n,space='  ');E.ElementTree(n).write(path,encoding='utf-8',xml_declaration=True);nodes.append(path.relative_to(mod).as_posix())
    damage=sorted([n for n in scene['nodes']if'damage'in n and n['role']=='victim'],key=lambda n:n['element']['start'])
    row={'key':key,'scene':str(folder/'cmn.par/cmn.bin'),'sceneSha256':scene['sha256'],'sourceFrames':frames,'duration':duration,'motionId':motionId,'actorAnimation':actor,'targetAnimation':victim,'contacts':[{'sourceFrame':n['element']['start'],'atMs':(n['element']['start']-first)/30*1000,'weight':n['damage']['damage']}for n in damage],'clips':clips,'paths':paths,'rawPaths':rawPaths,'sceneCuts':cuts,'floorSupport':'visible-body'if key=='stomp'else'full-mesh','headingNormalization':yaw,'prop':prop,'nodes':nodes}
    records.append(row);print('PASS ORIGINAL HEAT',key,count,'frames',len(damage),'contacts',len(cuts),'scene cuts',flush=True)
code='require "ProjectYakuza/Registry"\nProjectYakuza.PairedMotions=ProjectYakuza.PairedMotions or {}\n'
for key,value in paired.items():code+='ProjectYakuza.PairedMotions['+literal(key)+']='+literal(value)+'\n'
(media/'lua/shared/ProjectYakuza/AkiyamaHeatPaths.lua').write_text(code,encoding='utf-8')
report={'operation':'User-selected original generic Yakuza 5 Heat Actions. Native 30 FPS limb poses and CMN active scene windows retained, shared initial heading normalized to runtime facing, original paired root travel retained with cinematic shared cuts bridged. Upward-only native body surface support prevents floor penetration. No new artwork or synthesized audio.','provenance':provenance()+[{'path':str(p),'sha256':sha(p)}for p in [root/'tools/combat-tests/bat_prop_motion.py',root/'tools/combat-tests/native_body_geometry.py',root/'tools/combat-tests/heat_ground_support.py']],'scenes':records}
(mod/'docs/y5-heat-actions.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
spec=importlib.util.spec_from_file_location('observers',core/'tools/build_style_observers.py');builder=importlib.util.module_from_spec(spec);spec.loader.exec_module(builder);builder.build(mod,'akiyama_y5','ProjectYakuza_Akiyama_')
