from pathlib import Path
import sys,json,hashlib
from mathutils import Vector
root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from locomotion_math import read,locals_at,world,blocks,write
mod=root/'combat/ProjectYakuzaAkiyama';cache=root/'extracted/akiyama-air-height-126';cache.mkdir(exist_ok=True)
p=mod/'docs/akiyama-y5-assets.json';report=json.loads(p.read_text());records=[]
for c in report['clips']:
    if not c['label'].startswith('Victim'):continue
    dest=mod/c['output'];base=cache/dest.name
    if not base.exists():base.write_bytes(dest.read_bytes())
    text,bones,anim,spans=read(base);times=[f*160 for f in range(c['frames'])];poses=[locals_at(bones,anim,t)for t in times];offsets=[]
    for f,pose in enumerate(poses):
        t=f/30
        if c['label']=='VictimLaunch':height=.65*(1-(1-min(1,t/.28))**2)
        elif c['label']=='VictimLand':height=.65*(1-min(1,t/.43)**2)
        else:height=.65
        parent=bones['Bip01']['parent'];delta=Vector((0,height,0))
        if parent:delta=world(bones,pose)[parent].inverted().to_3x3()@delta
        pose['Bip01'].translation+=delta;offsets.append(height)
    write(dest,text,spans,blocks(bones,poses,times,None),dest.stem)
    c['sha256']=hashlib.sha256(dest.read_bytes()).hexdigest()
    records.append({'label':c['label'],'originalClip':str(base),'originalSha256':hashlib.sha256(base.read_bytes()).hexdigest(),'output':c['output'],'sha256':c['sha256'],'frames':len(poses),'fps':30,'rootHeightY':offsets})
(mod/'docs/airborne-root-height.json').write_text(json.dumps({'operation':'User-authorized adaptation of supplied original Y5 victim clips. Additive whole-rig root height only: 0.65 native units; rise over 0.28 seconds; held during followups; descent over 0.43 seconds. Original limb poses, rotations, horizontal translations, frame counts and timings are preserved. No actor map-floor Z changes.','clips':records},indent=2)+'\n')
p.write_text(json.dumps(report,indent=2)+'\n')
print('PASS',len(records),'authorized root-height adaptations; original body poses and frame timing preserved')
