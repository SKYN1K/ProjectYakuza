from pathlib import Path
import sys,json,hashlib,math,subprocess

root=Path(__file__).resolve().parents[2];w=Path(__file__).parent;sys.path.insert(0,str(w));mod=root/'combat/ProjectYakuzaAkiyama';report=json.loads((mod/'docs/y5-wall-heat-assets.json').read_text());row=report['scene'];sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
assert row['sourceFrames']==list(range(382))+list(range(405,521))and len(row['contacts'])==9
assert row['wallDepth']>=max(p[0]for path in row['paths']for p in path)+.17999
ending=report['endingReference'];assert sha(ending['path'])==ending['sha256'];facing=row['victimFacing'];angle=math.atan2(-facing['right'],facing['forward']);source=ending['sourceHeadPelvis'];native=ending['nativeHeadPelvis'];assert abs(math.sin(math.atan2(source[0],source[2])-math.atan2(native[0],native[2])-angle))<1e-8
for r in report['provenance']:assert sha(r['path'])==r['sha256']
assert report['floorSupport']=='visible-body'and sha(report['supportProvenance']['path'])==report['supportProvenance']['sha256']
index=json.loads((Path(row['scene']).parents[1]/'source-index.json').read_text());assert sha(index['archive'])==index['archiveSha256']
for c in row['clips']:
    assert sha(c['source'])==c['sourceSha256']and sha(c['retarget'])==c['retargetSha256']and sha(c['adapted'])==c['adaptedSha256']and sha(mod/c['output'])==c['sha256']
    assert c['frames']==498 and c['verifiedReplayBoneSamples']>=805 and c['verifiedReplayBoneSamples']%23==0
assert [c['sourceFrame']for c in row['contacts']]==[33,106,131,172,196,227,253,313,376]
for path,raw in zip(row['paths'],row['rawPaths']):assert math.dist(path[30],path[31])<.08 and math.dist(raw[30],raw[31])>.6
if '--inside-blender'in sys.argv:
    from mathutils import Matrix,Vector
    from locomotion_math import read,locals_at,world
    from native_body_geometry import load_body
    from heat_ground_support import support_points
    body=load_body('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x');checks=0
    for c in row['clips']:
        _,bones,anim,_=read(mod/c['output']);_,oldBones,original,_=read(c['adapted']);normal=Matrix.Diagonal((1,1,-1,1))@Matrix.Rotation(-row['headingNormalization'],4,'Y')@Matrix.Diagonal((1,1,-1,1))
        for channels in anim.values():
            for keys in channels.values():assert len(keys)==498 and all(t==i*160 and all(math.isfinite(v)for v in values)for i,(t,values)in enumerate(keys))
        for i,f in enumerate(row['sourceFrames']):
            pose=locals_at(bones,anim,i*160);old=locals_at(oldBones,original,f*160);ow=world(oldBones,old);parent=bones['Bip01']['parent'];p=ow[parent]if parent else Matrix.Identity(4);expected=p.inverted()@normal@ow['Bip01'];expected.translation+=p.inverted().to_3x3()@Vector((0,c['groundLiftY'][i],0))
            for name,value in pose.items():assert max(abs(value[a][b]-(expected if name=='Bip01'else old[name])[a][b])for a in range(4)for b in range(4))<3e-5,(c['animation'],i,name);checks+=1
            native=world(bones,pose);assert min(v.y for v in support_points(body,native))>=.0099
        def distance(i,j):
            a=world(bones,locals_at(bones,anim,i*160));b=world(bones,locals_at(bones,anim,j*160));return math.sqrt(sum((a[n].translation-b[n].translation).length_squared for n in bones)/len(bones))
        assert distance(381,382)<.05,(c['animation'],'continuous unique kick to recovery')
    print('PASS',checks,'original wall limb samples, native body support, continuous replay splice and shared relocation removal')
else:
    run=subprocess.run(['F:/SteamLibrary/steamapps/common/Blender/blender.exe','-b','--factory-startup','-t','2','--python-exit-code','1','--python',str(Path(__file__).resolve()),'--','--inside-blender'],cwd=root,capture_output=True,text=True,errors='replace');assert run.returncode==0,run.stdout[-2500:]+run.stderr[-1500:];print('\n'.join(x for x in run.stdout.splitlines()if'PASS'in x))
print('PASS original H2680 archive, nine actual contacts, 23 removed replay frames, matching 498-frame paired clocks and wall-root bounds')
