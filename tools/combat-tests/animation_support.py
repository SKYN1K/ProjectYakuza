from mathutils import Vector,Matrix
from locomotion_math import world

def ground_poses(bones,poses,minimum=.01):
    lifts=[]
    for pose in poses:
        joints=world(bones,pose)
        lowest=min(joints[name].translation.y for name in ['Bip01_L_Foot','Bip01_L_Toe0','Bip01_R_Foot','Bip01_R_Toe0'])
        lift=max(0,minimum-lowest);lifts.append(lift)
        if lift:
            parent=bones['Bip01']['parent'];delta=Vector((0,lift,0))
            if parent:delta=joints[parent].inverted().to_3x3()@delta
            pose['Bip01'].translation+=delta
    for _ in range(3):
        extra=[0.0]*len(poses)
        for index,(left,right)in enumerate(zip(poses,poses[1:])):
            for t in [.25,.5,.75]:
                sample={}
                for name,a in left.items():
                    b=right[name];q=a.to_quaternion().slerp(b.to_quaternion(),t)
                    sample[name]=Matrix.Translation(a.translation.lerp(b.translation,t))@q.to_matrix().to_4x4()@Matrix.Diagonal((*a.to_scale().lerp(b.to_scale(),t),1))
                joints=world(bones,sample)
                lowest=min(joints[name].translation.y for name in ['Bip01_L_Foot','Bip01_L_Toe0','Bip01_R_Foot','Bip01_R_Toe0'])
                lift=max(0,minimum-lowest)
                extra[index]=max(extra[index],lift);extra[index+1]=max(extra[index+1],lift)
        if max(extra)<1e-6:break
        for index,lift in enumerate(extra):
            if lift:
                joints=world(bones,poses[index]);parent=bones['Bip01']['parent'];delta=Vector((0,lift,0))
                if parent:delta=joints[parent].inverted().to_3x3()@delta
                poses[index]['Bip01'].translation+=delta;lifts[index]+=lift
    return lifts
