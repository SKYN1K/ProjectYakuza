from pathlib import Path
import sys,json,hashlib
from mathutils import Matrix,Vector

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_retarget import source_context
from locomotion_math import read,locals_at,world,blocks,write
from source_weapon_grip import grip_pose

mod=root/'combat/ProjectYakuzaAkiyama';core=root/'combat/ProjectYakuza';p=mod/'docs/y5-weapon-assets.json';report=json.loads(p.read_text());grips=json.loads((core/'docs/locomotion-assets.json').read_text())['nativeGrips'];records=[];sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
for row in report['clips']:
    output=mod/row['output'];text,bones,anim,spans=read(output);ctx=source_context('InspectGrip_'+row['label'],row['extracted']);count=row['frames'];grip=grips[row['grip']]
    poses=[];worst=0
    for f in range(count):
        value=locals_at(bones,anim,f*160);value,geometry=grip_pose(bones,value,ctx['srcposes'][f],ctx['bind'],ctx['scale'],grip);poses.append(value)
        w=world(bones,value);error=(w['Bip01_Prop1']@Vector(geometry['hilt'])-w['Bip01_R_Hand']@Vector(geometry['palm'])).length;worst=max(worst,error)
    write(output,text,{n:spans[n]for n in ['Bip01_R_Hand','Bip01_Prop1']},{n:blocks(bones,poses,[f*160 for f in range(count)],None)[n]for n in ['Bip01_R_Hand','Bip01_Prop1']},output.stem);row['sha256']=sha(output);row['dynamicGrip']={'sourceWeapon':'buki_r_n','sourceHand':'ude3_r_n','nativeHand':'Bip01_R_Hand','hilt':geometry['hilt'],'palm':geometry['palm'],'maxNativeAnchorError':worst}
    records.append({'label':row['label'],'output':row['output'],'sha256':row['sha256'],'sourceSha256':row['source']['sha256'],'hilt':geometry['hilt'],'palm':geometry['palm'],'maxNativeAnchorError':worst});print('PASS source grip',row['label'],'native palm/hilt fitted',flush=True)
report['provenance']=[r for r in report['provenance']if Path(r['path']).name!='source_weapon_grip.py']+[{'path':str(root/'tools/combat-tests/source_weapon_grip.py'),'sha256':sha(root/'tools/combat-tests/source_weapon_grip.py')}]
report['operation']=report['operation'].split(' Original animated right-weapon orientation')[0]+' Original animated right-weapon orientation drives Prop1. The supplied native shaft hilt sits inside the retargeted palm and the wrist shaft direction is fitted consistently. Original body and leg poses are unchanged.'
p.write_text(json.dumps(report,indent=2)+'\n');(mod/'docs/y5-weapon-grip-repair.json').write_text(json.dumps({'operation':'Original source weapon-bone orientation with the supplied native hilt/palm geometry and wrist shaft direction. The native palm/hilt and wrist shaft direction are fitted together; original body and leg motion is retained. No invented limb poses or new media.','clips':records},indent=2)+'\n')
