from pathlib import Path
import sys,json,hashlib
from mathutils import Matrix,Vector

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_retarget import source_context
from locomotion_math import read,locals_at,world,blocks,write
from bat_prop_motion import prop_offsets

mod=root/'combat/ProjectYakuzaAkiyama';core=root/'combat/ProjectYakuza';p=mod/'docs/y5-weapon-assets.json';report=json.loads(p.read_text());grips=json.loads((core/'docs/locomotion-assets.json').read_text())['nativeGrips'];records=[];mirror=Matrix.Diagonal((1,1,-1,1));sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
for row in report['clips']:
    output=mod/row['output'];text,bones,anim,spans=read(output);ctx=source_context('InspectGrip_'+row['label'],row['extracted']);count=row['frames'];grip=grips[row['grip']];anchor=Matrix(grip['authoredOffsets']['Bip01_Prop1']).inverted()@Vector((0,0,0))
    for pose in ctx['srcposes']:pose['mune_c_n']=pose['mune_n']
    offsets,_=prop_offsets(ctx,bones,anim,count,None,'ude3_r_n','buki_r_n','Bip01_R_Hand');poses=[];support=[];worst=0
    for f in range(count):
        value=locals_at(bones,anim,f*160);w=world(bones,value);hand=w['Bip01_R_Hand'];rotation=hand.to_quaternion()@offsets[f].to_quaternion();source=ctx['srcposes'][f];local=source['buki_r_n'].inverted()@source['ude3_l_n'].translation;delta=w['Bip01_L_Hand'].translation-hand.translation;two=row['family']!='knife'and(local.x*local.x+local.z*local.z)**.5<.16 and -.08<local.y<1.1 and delta.length>.035
        if two:
            sourcePoint=source['buki_r_n']@Vector((0,local.y,0));sourceOffset=source['ude3_l_n'].inverted()@sourcePoint;nativeOffset=ctx['bind']['Bip01_L_Hand'].to_quaternion().inverted()@(mirror@sourceOffset)*ctx['scale'];contact=w['Bip01_L_Hand']@nativeOffset
            for _ in range(3):
                base=hand.translation+rotation@(Vector((0,anchor.y,0))-anchor);axis=rotation@Vector((0,1,0));target=(contact-base).normalized()
                if axis.dot(target)>0:rotation=axis.rotation_difference(target)@rotation
            support.append(f)
        prop=rotation.to_matrix().to_4x4();prop.translation=hand.translation-rotation@anchor;value['Bip01_Prop1']=w[bones['Bip01_Prop1']['parent']].inverted()@prop;poses.append(value);worst=max(worst,(prop@anchor-hand.translation).length)
    write(output,text,{'Bip01_Prop1':spans['Bip01_Prop1']},{'Bip01_Prop1':blocks(bones,poses,[f*160 for f in range(count)],None)['Bip01_Prop1']},output.stem);row['sha256']=sha(output);row['dynamicGrip']={'sourceWeapon':'buki_r_n','sourceHand':'ude3_r_n','nativeHand':'Bip01_R_Hand','supportedFrames':support,'maxNativeAnchorError':worst}
    records.append({'label':row['label'],'output':row['output'],'sha256':row['sha256'],'sourceSha256':row['source']['sha256'],'supportedFrames':support,'maxNativeAnchorError':worst});print('PASS source grip',row['label'],len(support),'two-hand frames',flush=True)
report['operation']=report['operation'].split(' Original animated right-weapon orientation')[0]+' Original animated right-weapon orientation now drives Prop1, with the supplied native model grip point pinned to the hand. Two-hand source frames align the shaft through the retargeted support hand; source body and leg poses are unchanged.'
p.write_text(json.dumps(report,indent=2)+'\n');(mod/'docs/y5-weapon-grip-repair.json').write_text(json.dumps({'operation':'Original source weapon-bone orientation and source two-hand contact detection; native grip-point pinning and support-hand shaft alignment. Only Prop1 channels change. No invented limb poses or new media.','clips':records},indent=2)+'\n')
