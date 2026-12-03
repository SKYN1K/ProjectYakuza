from mathutils import Matrix,Vector
from locomotion_math import world


def grip_pose(bones,local,source,bind,scale,grip,hand='Bip01_R_Hand',weapon='buki_r_n',source_hand='ude3_r_n',source_transform=None,world_rotation=None):
    mirror=Matrix.Diagonal((1,1,-1,1));native=world(bones,local)
    chest=(mirror@source['mune_n']@mirror).to_quaternion()@bind['Bip01_Spine1'].to_quaternion()
    adapt=native['Bip01_Spine1'].to_quaternion()@chest.inverted()
    supplied=source_transform if source_transform is not None else source[weapon]
    rotation=adapt@(mirror@supplied@mirror).to_quaternion()
    if world_rotation is not None:rotation=world_rotation
    canonical=Matrix(grip['authoredOffsets']['Bip01_Prop1']);anchor=canonical.inverted()@Vector((0,0,0));hilt=Vector((0,anchor.y,0));palm=canonical@hilt
    original=native[hand].to_quaternion();shaft=original@canonical.to_quaternion()@Vector((0,1,0));target=rotation@Vector((0,1,0))
    fitted=shaft.rotation_difference(target)@original
    parent=bones[hand]['parent'];value=(native[parent].to_quaternion().inverted()@fitted).to_matrix().to_4x4();value.translation=local[hand].translation;local[hand]=value
    result=rotation.to_matrix().to_4x4();departure=Vector((0,0,0))
    if source_transform is not None:departure=(supplied.translation-source[weapon].translation)*scale
    result.translation=native[hand].translation+fitted@palm-rotation@hilt+adapt@(mirror@departure)
    local['Bip01_Prop1']=native[bones['Bip01_Prop1']['parent']].inverted()@result
    return local,{'hilt':list(hilt),'palm':list(palm),'departure':list(departure)}
