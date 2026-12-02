from mathutils import Matrix,Vector
from locomotion_math import locals_at,world

def prop_offsets(context,bones,animation,count,grip=None,source_hand='ude3_r_n',source_weapon='buki1_r_n',target_hand='Bip01_R_Hand'):
    mirror=Matrix.Diagonal((1,1,-1,1));offsets=[];source=[]
    for frame in range(count):
        pose=context['srcposes'][frame]
        relative=mirror@(pose[source_hand].inverted()@pose[source_weapon])@mirror
        native=world(bones,locals_at(bones,animation,frame*160));hand=native[target_hand]
        chest=(mirror@pose['mune_c_n']@mirror).to_quaternion()@context['bind']['Bip01_Spine1'].to_quaternion()
        adapt=native['Bip01_Spine1'].to_quaternion()@chest.inverted()
        weapon=(mirror@pose[source_weapon]@mirror).to_quaternion()
        result=(hand.to_quaternion().inverted()@adapt@weapon).to_matrix().to_4x4()
        result.translation=hand.to_quaternion().inverted()@(adapt@(mirror@(pose[source_weapon].translation-pose[source_hand].translation)))*context['scale']
        offsets.append(result);source.append(relative)
    if grip:
        native=Matrix(grip['authoredOffsets']['Bip01_Prop1'])
        correction=offsets[0].to_quaternion().inverted()@native.to_quaternion()
        anchor=native.inverted()@Vector((0,0,0))
        for index,value in enumerate(offsets):
            rotation=value.to_quaternion()@correction
            result=rotation.to_matrix().to_4x4();result.translation=-(rotation@anchor)
            offsets[index]=result
    return offsets,source
