from mathutils import Vector

def support_points(mesh,pose):
    result=[]
    for point,weights in zip(mesh['points'],mesh['weights']):
        if any('Dress'in bone and weight>0 for bone,weight,_ in weights):continue
        value=Vector((0,0,0))
        for bone,weight,offset in weights:value+=(pose[bone]@offset@point)*weight
        result.append(value)
    assert result
    return result
