from pathlib import Path
import sys,json,hashlib,math,subprocess,xml.etree.ElementTree as E

root=Path(__file__).resolve().parents[2];w=Path(__file__).parent;sys.path.insert(0,str(w));mod=root/'combat/ProjectYakuzaAkiyama';report=json.loads((mod/'docs/y5-grab-attempt-assets.json').read_text())
from y5_source_assets import entry
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
_,source=entry(report['source']['archive'],report['source']['name']);assert source==report['source']and source['name']=='P_seize_miss.gmt'and 'Yakuza 5'in source['archive']
for p in report['provenance']:assert sha(p['path'])==p['sha256']
assert sha(mod/report['output'])==report['sha256']and sha(report['retarget'])==report['retargetSha256']
assert report['frames']==41 and report['fps']==30 and report['movementEndFrame']==10 and report['contactFrames']==[6,10]
assert all(a<=b for a,b in zip(report['reach'],report['reach'][1:]))and len(report['reach'])==41
for i,value in enumerate(report['reach']):assert abs(value-max(report['sourceForward'][:i+1])*report['nativeToTileScale'])<1e-8
node=E.parse(mod/'42/media/AnimSets/player/actions/ProjectYakuza_Akiyama_GrabAttempt.xml').getroot();assert node.findtext('m_AnimName')==report['animation']and node.findtext('m_SpeedScale')=='1'
if '--inside-blender'in sys.argv:
    from locomotion_math import read,locals_at,world
    _,bones,anim,_=read(mod/report['output']);_,oldBones,original,_=read(report['retarget']);checks=0
    for channels in anim.values():
        for keys in channels.values():assert len(keys)==41 and all(t==i*160 and all(math.isfinite(v)for v in values)for i,(t,values)in enumerate(keys))
    for frame in range(41):
        pose=locals_at(bones,anim,frame*160);raw=locals_at(oldBones,original,frame*160)
        for name,value in pose.items():
            if any(part in name for part in ['Clavicle','UpperArm','Forearm','Hand','Finger']):continue
            if name=='Bip01':
                assert max(abs(value[a][b]-raw[name][a][b])for a in range(3)for b in range(3))<1e-5
                delta=world(bones,pose)[name].translation-world(oldBones,raw)[name].translation;assert abs(delta.x)<1e-5 and abs(delta.z)<1e-5 and delta.y>=-1e-5
            else:assert max(abs(value[a][b]-raw[name][a][b])for a in range(4)for b in range(4))<1e-5
            checks+=1
    lowest=min(world(bones,locals_at(bones,anim,f*40))[n].translation.y for f in range(161)for n in ['Bip01_L_Foot','Bip01_R_Foot','Bip01_L_Toe0','Bip01_R_Toe0']);assert lowest>-.005,lowest
    print('PASS',checks,'original Y5 body samples, 41 finite native frames and 120 Hz floor envelope',lowest)
else:
    run=subprocess.run(['F:/SteamLibrary/steamapps/common/Blender/blender.exe','-b','--factory-startup','-t','2','--python-exit-code','1','--python',str(Path(__file__).resolve()),'--','--inside-blender'],cwd=root,capture_output=True,text=True,errors='replace');assert run.returncode==0,run.stdout[-1800:]+run.stderr[-800:];print('\n'.join(x for x in run.stdout.splitlines()if 'PASS'in x))
    subprocess.run(['F:/SteamLibrary/steamapps/common/ProjectZomboid/jre64/bin/java.exe','-Xms16m','-Xmx128m','-XX:+UseSerialGC','-XX:ActiveProcessorCount=2','--enable-native-access=ALL-UNNAMED','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','AnimationProbe',str(mod/report['output'])],cwd=w,check=True)
print('PASS original Y5 grab miss provenance, source root curve, contact interval and full recovery duration')
