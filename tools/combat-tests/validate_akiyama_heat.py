from pathlib import Path
import sys,json,hashlib,math,wave,subprocess

root=Path(__file__).resolve().parents[2];work=Path(__file__).parent;mod=root/'combat/ProjectYakuzaAkiyama';sys.path.insert(0,str(work))
from read_heat_scene import read_scene
from y5_source_assets import entry
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
report=json.loads((mod/'docs/y5-heat-actions.json').read_text());audio=json.loads((mod/'docs/y5-heat-sounds.json').read_text());effects=json.loads((mod/'docs/y5-heat-effects.json').read_text());checks=0
for r in report['provenance']:assert sha(r['path'])==r['sha256']
for row in report['scenes']:
    folder=Path(row['scene']).parents[1];index=json.loads((folder/'source-index.json').read_text());assert sha(index['archive'])==index['archiveSha256']
    for r in index['entries']:assert sha(folder/r['entry'])==r['sha256']
    scene=read_scene(row['scene']);assert scene['sha256']==row['sceneSha256'];assert row['sourceFrames']==list(range(0 if row['key']=='stomp'else int(scene['start']),int(scene['end'])+1))
    damage=sorted((n['element']['start'],n['damage']['damage'])for n in scene['nodes']if'damage'in n and n['role']=='victim');assert damage==[(c['sourceFrame'],c['weight'])for c in row['contacts']]
    for c in row['clips']:
        assert sha(c['source'])==c['sourceSha256']and sha(c['retarget'])==c['retargetSha256']and sha(mod/c['output'])==c['sha256'];checks+=1
    fx=next(x for x in effects['scenes']if x['animation']==row['actorAnimation']);assert fx['actorSha256']==row['clips'][0]['sha256']and fx['victimSha256']==row['clips'][1]['sha256']
    for contact,anchor in zip(row['contacts'],fx['contacts']):assert contact['atMs']==anchor['atMs']and len(anchor['point'])==3
for r in audio['sounds']:
    data,metadata=entry(r['archive'],r['name']);assert all(r[k]==v for k,v in metadata.items()if k!='sha256')and metadata['sha256']==r['bankSha256'];assert sha(mod/r['output'])==r['sha256']
    with wave.open(str(mod/r['output']))as wav:assert(wav.getframerate(),wav.getnchannels(),wav.getsampwidth(),wav.getnframes())==(r['sampleRate'],r['channels'],2,r['samples'])
    checks+=1
if '--inside-blender'in sys.argv:
    from mathutils import Matrix,Vector
    from locomotion_math import read,locals_at,world
    from native_body_geometry import load_body,skin_part
    from heat_ground_support import support_points
    body=load_body('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x');samples=0;grips=0
    for row in report['scenes']:
        normal=Matrix.Diagonal((1,1,-1,1))@Matrix.Rotation(-row['headingNormalization'],4,'Y')@Matrix.Diagonal((1,1,-1,1))
        for role,c in enumerate(row['clips']):
            _,bones,anim,_=read(mod/c['output']);_,oldBones,original,_=read(root/'tools/akiyama-heat-build'/(c['animation']+'.x'));assert len(anim)==35
            for channels in anim.values():
                for keys in channels.values():assert len(keys)==c['frames']and all(t==i*160 and all(math.isfinite(v)for v in values)for i,(t,values)in enumerate(keys))
            for i,f in enumerate(row['sourceFrames']):
                pose=locals_at(bones,anim,i*160);old=locals_at(oldBones,original,f*160);w=world(bones,pose);previous=world(oldBones,old);parent=bones['Bip01']['parent'];p=previous[parent]if parent else Matrix.Identity(4);expected=p.inverted()@normal@previous['Bip01'];expected.translation+=p.inverted().to_3x3()@Vector((0,c['groundLiftY'][i],0))
                for name,value in pose.items():
                    if not role and row['prop']and name in ['Bip01_Prop1',row['prop']['nativeHand']]:continue
                    if not role and row.get('soleFit')and name in row['soleFit']['channels']:
                        assert (value.translation-old[name].translation).length<1e-6
                        continue
                    target=expected if name=='Bip01'else old[name];assert max(abs(value[a][b]-target[a][b])for a in range(4)for b in range(4))<3e-5,(c['animation'],i,name);samples+=1
                minimum=min(v.y for v in(support_points(body,w)if row.get('floorSupport')=='visible-body'else skin_part(body,w,['Bip01'])));assert minimum>=.0099,(c['animation'],i,minimum)
                if role==0 and row['prop']and(row['prop']['releaseFrame']is None or i<=row['prop']['releaseFrame']):
                    grip=Matrix(row['prop']['grip']['authoredOffsets']['Bip01_Prop1']);anchor=grip.inverted()@Vector((0,0,0));hilt=Vector((0,anchor.y,0));palm=grip@hilt;g=row['prop']['geometry'][i];departure=Vector(g['departure']);error=(w['Bip01_Prop1']@hilt-w[row['prop']['nativeHand']]@palm).length
                    if departure.length<1e-7:assert error<1e-5,(c['animation'],i,error)
                    assert (w['Bip01_Prop1'].to_quaternion()@Vector((0,1,0))).dot(w[row['prop']['nativeHand']].to_quaternion()@grip.to_quaternion()@Vector((0,1,0)))>.99999
                    grips+=1
    print('PASS',samples,'unaltered native source poses, native body floor support,',grips,'original-hand prop anchors')
else:
    result=subprocess.run(['F:/SteamLibrary/steamapps/common/Blender/blender.exe','-b','--factory-startup','-t','2','--python-exit-code','1','--python',str(Path(__file__).resolve()),'--','--inside-blender'],cwd=root,capture_output=True,text=True,errors='replace');assert result.returncode==0,result.stdout[-2500:]+result.stderr[-1500:];print('\n'.join(x for x in result.stdout.splitlines()if'PASS'in x))
print('PASS',checks,'original archive/clip/PCM provenance checks, source CMN weights and native contact anchors')
