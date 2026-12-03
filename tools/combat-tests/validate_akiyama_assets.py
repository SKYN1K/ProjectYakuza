from pathlib import Path
import sys,json,hashlib,subprocess,math,xml.etree.ElementTree as E
root=Path(__file__).resolve().parents[2];work=Path(__file__).parent;mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media'
report=json.loads((mod/'docs/akiyama-y5-assets.json').read_text())
reactions=json.loads((mod/'docs/y5-reactions.json').read_text())
locomotion=json.loads((mod/'docs/y5-locomotion.json').read_text())
locomotionClips=[dict(c,source=c['extracted'],sourceSha256=c['source']['sha256'])for c in locomotion['clips']]
weapons=json.loads((mod/'docs/y5-weapon-assets.json').read_text())
weaponClips=[dict(c,source=c['extracted'],sourceSha256=c['source']['sha256'])for c in weapons['clips']]

airHeight=json.loads((mod/'docs/airborne-root-height.json').read_text())
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
sys.path.insert(0,str(work))
from y5_source_assets import entry
for r in report['archiveEntries']:
    data,actual=entry(r['archive'],r['name']);assert actual==r
for r in report['retargetProvenance']:assert sha(r['path'])==r['sha256']
for r in report['targetProvenance']:assert sha(r['path'])==r['sha256']
for c in locomotion['clips']+weapons['clips']:
    _,actual=entry(c['source']['archive'],c['source']['name']);assert actual==c['source']
    if 'mepSource'in c:
        _,actual=entry(c['mepSource']['archive'],c['mepSource']['name']);assert actual==c['mepSource']
for c in report['clips']+locomotionClips+weaponClips:
    assert sha(c['source'])==c['sourceSha256']and sha(c['retarget'])==c['retargetSha256']and sha(mod/c['output'])==c['sha256']
    if 'mep'in c:assert sha(c['mep'])==c['mepSha256']
    if 'fingerSource'in c:assert sha(c['fingerSource'])==c['fingerSha256']
for c in reactions['clips']:
    _,actual=entry(c['source']['archive'],c['source']['name']);assert actual==c['source']
    assert sha(c['extracted'])==c['source']['sha256']and sha(c['retarget'])==c['retargetSha256']and sha(mod/c['output'])==c['sha256']
for r in reactions['retargetProvenance']:assert sha(r['path'])==r['sha256']
for r in airHeight['clips']:assert sha(r['originalClip'])==r['originalSha256']and sha(mod/r['output'])==r['sha256']
owners=[];observers=[];victims=[]
for path in(media/'AnimSets').rglob('*.xml'):
    node=E.parse(path).getroot();name=node.findtext('m_AnimName');assert (media/'anims_X/Bob'/(name+'.x')).is_file()or (root/'combat/ProjectYakuza/42/media/anims_X/Bob'/(name+'.x')).is_file()
    events=node.findall('m_Events');conditions={c.findtext('m_Name'):c.findtext('m_Value')for c in node.findall('m_Conditions')}
    if '_Observer_'in path.name:
        assert not events and not node.findall('m_Transitions')and conditions['ProjectYakuzaRemoteObserver']=='true';observers.append(path)
    elif 'zombie'in path.parts:
        if path.relative_to(mod).as_posix()in reactions['nodes']:assert conditions['ProjectYakuzaEnemyReaction']=='true'and conditions['ProjectYakuzaEnemyHitClip'].startswith('akiyama_y5_reaction_')
        elif 'VictimHeat'in path.name:assert conditions.get('ProjectYakuzaHeatRushVictim')=='true'and conditions.get('ProjectYakuzaPairedVictimClip')==name
        elif 'VictimGrab'in path.name:assert conditions.get('ProjectYakuzaGrabStyle')=='akiyama_y5' and conditions.get('ProjectYakuzaGrabbed')=='true'
        else:assert 'ProjectYakuzaAerialVictim'in conditions and conditions.get('ProjectYakuzaAerialStyle')=='akiyama_y5'
        assert not any(e.findtext('m_EventName')=='AttackCollisionCheck'for e in events);victims.append(path)
    else:
        if path.name.startswith('ProjectYakuza_PVP_Akiyama_'):assert conditions.get('ProjectYakuzaHeatRushVictim')=='true'and conditions.get('ProjectYakuzaPairedVictimClip')==name
        else:assert conditions['ProjectYakuzaStyle']=='akiyama_y5'
        owners.append(path)
        if name=='ProjectYakuza_Akiyama_Idle':assert int(node.findtext('m_Priority'))==4 and 'ProjectYakuzaMove'not in conditions
        elif name.endswith(('BatIdle','KnifeIdle','BladeIdle')):assert int(node.findtext('m_Priority'))==4
        elif name.startswith('ProjectYakuza_Akiyama_'):assert int(node.findtext('m_Priority'))>4
        if path.parent.name in ['melee','stomp']:
            collisions=[e for e in events if e.findtext('m_EventName')=='AttackCollisionCheck'];assert len(collisions)==1
            c=next(c for c in report['clips']+weaponClips if c['output'].endswith('/'+name+'.x'))
            assert abs(float(collisions[0].findtext('m_TimePc'))-c['contactFrame']/(c['frames']-1))<1e-10
assert len(report['clips'])==51 and len(reactions['clips'])==6 and len(owners)==110 and len(observers)==278 and len(victims)==72
if '--inside-blender'in sys.argv:
    from locomotion_math import read,locals_at,world
    from y5_retarget import read_gmt
    grounding={r['label']:r for r in json.loads((mod/'docs/grounding.json').read_text())['clips']}
    grounding.update({c['label']:{'liftY':c['liftY']}for c in locomotionClips+weaponClips})
    offsets={r['label']:r['rootHeightY']for r in airHeight['clips']}
    samples=0;airHeights=[]
    for c in report['clips']+locomotionClips+weaponClips:
        source=read_gmt(c['source']).animation;assert source.end_frame+1==c.get('sourceFrames',c['frames'])and source.frame_rate==c['fps']==30
        _,bones,anim,_=read(mod/c['output']);_,rawBones,raw,_=read(c['retarget'])
        for channels in anim.values():
            for keys in channels.values():assert len(keys)==c['frames']and all(t==i*160 and all(math.isfinite(v)for v in values)for i,(t,values)in enumerate(keys))
        for frame in range(c['frames']):
            pose=locals_at(bones,anim,frame*160);original=locals_at(rawBones,raw,c.get('sourceIndices',list(range(c['frames'])))[frame]*160)
            if c['label']in offsets:
                from mathutils import Vector
                height=offsets[c['label']][frame];parent=bones['Bip01']['parent'];delta=Vector((0,height,0))
                if parent:delta=world(rawBones,original)[parent].inverted().to_3x3()@delta
                original['Bip01'].translation+=delta
            if c['label']in grounding:
                from mathutils import Vector
                lift=grounding[c['label']]['liftY'][frame];parent=bones['Bip01']['parent']
                correction=Vector((0,lift,0))
                if parent:correction=world(rawBones,original)[parent].inverted().to_3x3()@correction
                original['Bip01'].translation+=correction
                assert min(world(bones,pose)[name].translation.y for name in ['Bip01_L_Foot','Bip01_L_Toe0','Bip01_R_Foot','Bip01_R_Toe0'])>=.00999,(c['label'],frame,'floor')
            for name,matrix in pose.items():
                if name=='Translation_Data'and 'nativeTravel'in c:continue
                if 'grip'in c and name in ['Bip01_Prop1','Bip01_Prop2']:continue
                if any(part in name for part in ['Clavicle','UpperArm','Forearm','Hand','Finger']):continue
                assert max(abs(matrix[a][b]-original[name][a][b])for a in range(4)for b in range(4))<1e-5,(c['label'],frame,name)
                samples+=1
            if c['label']=='VictimLaunch':airHeights.append(world(bones,pose)['Bip01_Pelvis'].translation.y)
    assert max(airHeights)-min(airHeights)>.02
    print('PASS',samples,'source-frame/native-body preservation checks; original airborne pelvis track retained')
    from mathutils import Matrix
    grips=json.loads((root/'combat/ProjectYakuza/docs/locomotion-assets.json').read_text())['nativeGrips'];gripChecks=0;gripError=0
    for c in weaponClips:
        _,bones,animation,_=read(mod/c['output'])
        for frame in range(c['frames']):
            pose=world(bones,locals_at(bones,animation,frame*160))
            for hand,prop in [('Bip01_R_Hand','Bip01_Prop1'),('Bip01_L_Hand','Bip01_Prop2')]:
                expected=pose[hand]@Matrix(grips[c['grip']]['authoredOffsets'][prop])
                if prop=='Bip01_Prop1'and c.get('dynamicGrip'):
                    from mathutils import Vector
                    geometry=c['dynamicGrip'];hilt=Vector(geometry['hilt']);palm=Vector(geometry['palm']);error=(pose[prop]@hilt-pose[hand]@palm).length;assert error<.00001,(c['label'],frame,error)
                    shaft=Matrix(grips[c['grip']]['authoredOffsets'][prop]).to_quaternion()@Vector((0,1,0));assert(pose[prop].to_quaternion()@Vector((0,1,0))).dot(pose[hand].to_quaternion()@shaft)>.99999
                else:
                    error=max(abs(expected[i][j]-pose[prop][i][j])for i in range(4)for j in range(4));assert error<.00003 and (expected.translation-pose[prop].translation).length<.000001,(c['label'],frame,prop,error)
                gripError=max(gripError,error)
                gripChecks+=1
    print('PASS',gripChecks,'native weapon hand/prop matrix checks; maximum error',gripError)
    samples=0
    for c in reactions['clips']:
        source=read_gmt(c['extracted']).animation;assert source.end_frame+1==c.get('sourceFrames',c['frames'])and source.frame_rate==c['fps']==30
        _,bones,anim,_=read(mod/c['output']);_,rawBones,raw,_=read(c['retarget'])
        for channels in anim.values():
            for keys in channels.values():assert len(keys)==c['frames']and all(t==i*160 and all(math.isfinite(v)for v in values)for i,(t,values)in enumerate(keys))
        for frame in range(c['frames']):
            pose=locals_at(bones,anim,frame*160);original=locals_at(rawBones,raw,c.get('sourceIndices',list(range(c['frames'])))[frame]*160)
            for name,matrix in pose.items():
                if any(part in name for part in ['Clavicle','UpperArm','Forearm','Hand','Finger']):continue
                if name=='Bip01':
                    assert max(abs(matrix[a][b]-original[name][a][b])for a in range(3)for b in range(3))<1e-5
                    delta=world(bones,pose)[name].translation-world(rawBones,original)[name].translation
                    assert abs(delta.x)<1e-5 and abs(delta.z)<1e-5 and delta.y>=-1e-5
                else:assert max(abs(matrix[a][b]-original[name][a][b])for a in range(4)for b in range(4))<1e-5
                samples+=1
        lowest=min(world(bones,locals_at(bones,anim,t*40))[foot].translation.y for t in range((c['frames']-1)*4+1)for foot in ['Bip01_L_Foot','Bip01_R_Foot','Bip01_L_Toe0','Bip01_R_Toe0'])
        assert lowest>.0099 and abs(lowest-c['native120HzFootMinimum'])<1e-6
    print('PASS',samples,'original Y5 reaction body/rotation/frame checks and 120 Hz native support envelope')
else:
    commands=[['F:/SteamLibrary/steamapps/common/Blender/blender.exe','-b','--factory-startup','-t','1','--python-exit-code','1','--python',str(Path(__file__).resolve()),'--','--inside-blender'],['E:/Java/bin/javac.exe','-cp','F:/SteamLibrary/steamapps/common/ProjectZomboid/*',str(work/'AkiyamaAssetProbe.java')],['F:/SteamLibrary/steamapps/common/ProjectZomboid/jre64/bin/java.exe','-Xmx256m','--enable-native-access=ALL-UNNAMED','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','AkiyamaAssetProbe',str(media)]]
    for command in commands:
        result=subprocess.run(command,cwd=work if 'java' in Path(command[0]).name else root,capture_output=True,text=True,errors='replace')
        if result.returncode:print(result.stdout[-4000:]);print(result.stderr[-4000:]);raise SystemExit(result.returncode)
        print('\n'.join(line for line in result.stdout.splitlines()if 'PASS'in line))
    print('PASS original archive hashes, MEP collisions, event-free observers and add-on asset closure')
