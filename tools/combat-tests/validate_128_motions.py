from pathlib import Path
import json,hashlib,math,sys
from mathutils import Matrix
root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from locomotion_math import read,locals_at,world
from y5_source_assets import entry
mod=root/'combat/ProjectYakuzaAkiyama';sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
main=json.loads((mod/'docs/akiyama-y5-assets.json').read_text())
c=next(c for c in main['clips']if c['label']=='Launcher')
_,bones,anim,_=read(mod/c['output']);_,rawBones,raw,_=read(c['retarget'])
lifts=[]
for frame in range(c['frames']):
    pose=world(bones,locals_at(bones,anim,frame*160));original=world(rawBones,locals_at(rawBones,raw,frame*160))
    delta=pose['Bip01'].translation-original['Bip01'].translation
    assert abs(delta.x)+abs(delta.z)<1e-5 and delta.y>=-1e-6
    lifts.append(delta.y)
d=json.loads((mod/'docs/grounding.json').read_text());r=next(r for r in d['clips']if r['label']=='Launcher')
assert r['frames']==len(lifts) and max(abs(a-b)for a,b in zip(r['liftY'],lifts))<1e-6
grab=json.loads((mod/'docs/y5-grab-assets.json').read_text());checks=0
for c in grab['clips']:
    _,actual=entry(c['source']['archive'],c['source']['name']);assert actual==c['source']
    assert sha(c['retarget'])==c['retargetSha256'] and sha(mod/c['output'])==c['sha256']
    _,bones,anim,_=read(mod/c['output']);_,rawBones,raw,_=read(c['retarget'])
    for keys in anim.values():
        for frames in keys.values():assert len(frames)==c['frames'] and all(t==i*160 and all(math.isfinite(v)for v in values)for i,(t,values)in enumerate(frames))
    for frame in range(c['frames']):
        pose=locals_at(bones,anim,frame*160);original=locals_at(rawBones,raw,frame*160)
        if c['victimRuntimeHeadingNormalization']:
            parent=bones['Bip01']['parent'];pw=world(rawBones,original)[parent]if parent else Matrix.Identity(4)
            original['Bip01']=pw.inverted()@Matrix.Rotation(math.pi,4,'Y')@pw@original['Bip01']
        for name in pose:
            if any(n in name for n in ['Clavicle','UpperArm','Forearm','Hand','Finger']):continue
            if name=='Bip01':
                assert max(abs(pose[name][i][j]-original[name][i][j])for i in range(3)for j in range(3))<1e-5
                delta=world(bones,pose)[name].translation-world(rawBones,original)[name].translation
                assert abs(delta.x)+abs(delta.z)<1e-5 and delta.y>=-1e-5
            else:assert max(abs(pose[name][i][j]-original[name][i][j])for i in range(4)for j in range(4))<1e-5,(c['label'],frame,name)
            checks+=1
        assert min(world(bones,pose)[name].translation.y for name in ['Bip01_L_Foot','Bip01_L_Toe0','Bip01_R_Foot','Bip01_R_Toe0'])>=.0099
print('PASS',checks,'original paired grab body/frame/heading checks; launcher support provenance verified')
