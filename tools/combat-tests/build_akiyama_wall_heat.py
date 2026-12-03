from pathlib import Path
import sys,json,hashlib,math,xml.etree.ElementTree as E,importlib.util,subprocess
from mathutils import Matrix,Vector,Quaternion

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_retarget import convert,provenance
from locomotion_math import read,locals_at,world,blocks,write
from native_body_geometry import load_body
from heat_ground_support import support_points
from paired_paths import bridge_scene_cuts
from read_heat_scene import read_scene

mod=root/'combat/ProjectYakuzaAkiyama';core=root/'combat/ProjectYakuza';media=mod/'42/media';folder=root/'extracted/akiyama-wall-heat-candidates/H2680_wall_kick';cache=root/'tools/akiyama-wall-heat';cache.mkdir(exist_ok=True)
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
body=load_body('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x');scene=read_scene(folder/'cmn.par/cmn.bin');frames=list(range(382))+list(range(405,521));jobs=[];clips=[];rawPaths=[]
mirror=Matrix.Diagonal((1,1,-1,1));normal=None;origin=None
for role in range(2):
    name='ProjectYakuza_Akiyama_'+('VictimHeatWall'if role else'HeatWall');source=folder/'000.par'/('h2680_000_'+('3'if role else'1')+'.gmt');temp=cache/(name+'.x');ctx,raw=convert('Export_'+name,source,temp);text,bones,anim,spans=read(temp)
    if normal is None:
        q=ctx['sample'](ctx['a'].bones['center_n'].rotation,0,Quaternion((1,0,0,0)),True);v=q@Vector((0,0,1));yaw=math.atan2(v.x,v.z);normal=mirror@Matrix.Rotation(-yaw,4,'Y')@mirror;origin=ctx['sample'](ctx['a'].bones['center_n'].location,0,Vector((0,0,0)))+ctx['srcposes'][0]['ketu_n'].translation;origin.y=0
    duplicateChecks=0
    for duplicate,original,last in [(382,374,389),(390,367,404)]:
        for i in range(last-duplicate+1):
            a=locals_at(bones,anim,(duplicate+i)*160);b=locals_at(bones,anim,(original+i)*160)
            aw,bw=world(bones,a),world(bones,b)
            for nameBone in bones:assert(aw[nameBone].translation-bw[nameBone].translation).length<.00003,(role,duplicate+i,nameBone);duplicateChecks+=1
    poses=[];path=[];lifts=[]
    for f in frames:
        center=ctx['sample'](ctx['a'].bones['center_n'].location,f,Vector((0,0,0)));v=center+ctx['srcposes'][f]['ketu_n'].translation-origin;v.y=0;point=normal@(mirror@v)*ctx['scale'];path.append([-point.z*1.5,point.x*1.5]);pose=locals_at(bones,anim,f*160);w=world(bones,pose);parent=bones['Bip01']['parent'];p=w[parent]if parent else Matrix.Identity(4);pose['Bip01']=p.inverted()@normal@w['Bip01'];w=world(bones,pose);lift=max(0,.01-min(v.y for v in support_points(body,w)));lifts.append(lift);pose['Bip01'].translation+=p.inverted().to_3x3()@Vector((0,lift,0));poses.append(pose)
    output=media/'anims_X/Bob'/(name+'.x');write(output,text,spans,blocks(bones,poses,[i*160 for i in range(len(frames))],None),name);rawPaths.append(path);jobs.append({'bones':bones,'poses':poses})
    clips.append({'animation':name,'source':str(source),'sourceSha256':sha(source),'retarget':str(raw),'retargetSha256':sha(raw),'adapted':str(temp),'adaptedSha256':sha(temp),'output':output.relative_to(mod).as_posix(),'sha256':sha(output),'frames':len(frames),'sourceFrames':frames,'fps':30,'groundLiftY':lifts,'verifiedReplayBoneSamples':duplicateChecks})
paths,cuts=bridge_scene_cuts(rawPaths);contacts=[{'sourceFrame':n['element']['start'],'atMs':frames.index(int(n['element']['start']))/30*1000,'weight':n['damage']['damage']}for n in scene['nodes']if'damage'in n and n['role']=='victim'];contacts.sort(key=lambda c:c['atMs']);wallDepth=max(paths[1][frames.index(int(c['sourceFrame']))][0]-world(jobs[1]['bones'],jobs[1]['poses'][frames.index(int(c['sourceFrame']))])['Bip01_Spine1'].translation.z*1.5 for c in contacts[:7])+.12
def literal(v):
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,(int,float)):return format(v,'.12g')
    if isinstance(v,list):return '{'+','.join(literal(x)for x in v)+'}'
    return '{'+','.join('['+literal(k)+']='+literal(x)for k,x in v.items())+'}'
wallDepth=max(wallDepth,max(v[0]for path in paths for v in path)+.18)
motion={'fps':30,'duration':(len(frames)-1)/30,'actorAnimation':clips[0]['animation'],'targetAnimation':clips[1]['animation'],'actor':paths[0],'victim':paths[1],'wallDepth':wallDepth}
floor=Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/anims_X/Zombie/Zombie_Idle_FloorOnBack.x');command=['F:/SteamLibrary/steamapps/common/ProjectZomboid/jre64/bin/java.exe','-Xms16m','-Xmx128m','-XX:+UseSerialGC','-XX:ActiveProcessorCount=2','--enable-native-access=ALL-UNNAMED','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','LimbImpactProbe',str(mod/clips[1]['output']),str(cache/'end-native.json'),str(floor),str(cache/'floor-native.json')];result=subprocess.run(command,cwd=root/'tools/combat-tests',capture_output=True,text=True);assert result.returncode==0,result.stdout[-1000:]+result.stderr[-1000:]
a=json.loads((cache/'end-native.json').read_text());b=json.loads((cache/'floor-native.json').read_text());src=[a['frames'][-1][16][i]-a['frames'][-1][20][i]for i in range(3)];dst=[b['frames'][0][16][i]-b['frames'][0][20][i]for i in range(3)];endingYaw=math.atan2(src[0],src[2])-math.atan2(dst[0],dst[2]);motion['victimFacing']={'forward':math.cos(endingYaw),'right':-math.sin(endingYaw)};endingReference={'path':str(floor),'sha256':sha(floor),'sourceHeadPelvis':src,'nativeHeadPelvis':dst,'yaw':endingYaw}
(media/'lua/shared/ProjectYakuza/AkiyamaWallHeatPaths.lua').write_text('require "ProjectYakuza/Registry"\nProjectYakuza.PairedMotions=ProjectYakuza.PairedMotions or {}\nProjectYakuza.PairedMotions.akiyama_wall='+literal(motion)+'\n')
nodes=[]
for group in ['player/actions','player/hitreactionpvp','zombie/idle','zombie/hitreaction','zombie/hitreaction-hit']:
    roles=[False,True]if group=='player/actions'else[True]
    for victim in roles:
        old=('ProjectYakuza_PVP_Akiyama_HeatStompVictim'if group.startswith('player')else'ProjectYakuza_Akiyama_VictimHeatStomp')if victim else'ProjectYakuza_Akiyama_HeatStomp';p=media/'AnimSets'/group/(old+'.xml');n=E.parse(p).getroot();name=old.replace('Stomp','Wall');n.find('m_Name').text=name;n.find('m_AnimName').text=clips[1 if victim else 0]['animation'];n.find('m_BlendTime').text='.22';n.find('m_BlendOutTime').text='.22'
        for c in n.findall('m_Conditions'):
            if c.findtext('m_Name')in ['PerformingAction','ProjectYakuzaPairedVictimClip']:c.find('m_Value').text=clips[1 if victim else 0]['animation']
        output=p.with_name(name+'.xml');E.indent(n,space='  ');E.ElementTree(n).write(output,encoding='utf-8',xml_declaration=True);nodes.append(output.relative_to(mod).as_posix())
row={'key':'wall','scene':str(folder/'cmn.par/cmn.bin'),'sceneSha256':scene['sha256'],'sourceFrames':frames,'duration':motion['duration'],'motionId':'akiyama_wall','actorAnimation':clips[0]['animation'],'targetAnimation':clips[1]['animation'],'contacts':contacts,'clips':clips,'paths':paths,'rawPaths':rawPaths,'sceneCuts':cuts,'headingNormalization':yaw,'prop':None,'nodes':nodes,'wallDepth':wallDepth,'victimFacing':motion['victimFacing']}
report={'floorSupport':'visible-body','supportProvenance':{'path':str(root/'tools/combat-tests/heat_ground_support.py'),'sha256':sha(root/'tools/combat-tests/heat_ground_support.py')},'operation':'User-selected original Akiyama H2680 wall kicks. Identical replay frames 382..389 and 390..404 are removed from actor and victim together; the original unique kick and continuous recovery remain at 30 FPS. All nine original damage events remain. Common cinematic world relocation is removed from both paths and their relative residual bridged. Original limb poses are retained with upward-only native body support. Runtime entry uses the actual grabbed positions and eases onto this shared scene path.','scene':row,'removedSourceRanges':[[382,389],[390,404]],'provenance':provenance()}
report['endingReference']=endingReference
(mod/'docs/y5-wall-heat-assets.json').write_text(json.dumps(report,indent=2)+'\n')
spec=importlib.util.spec_from_file_location('observers',core/'tools/build_style_observers.py');builder=importlib.util.module_from_spec(spec);spec.loader.exec_module(builder);builder.build(mod,'akiyama_y5','ProjectYakuza_Akiyama_')
print('PASS original Akiyama wall pair:',len(frames),'frames, nine contacts,',sum(c['verifiedReplayBoneSamples']for c in clips),'verified duplicated bone samples, wall depth',wallDepth)
