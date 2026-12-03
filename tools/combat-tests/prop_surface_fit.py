from pathlib import Path
import re,math
from mathutils import Vector,Quaternion
from mathutils.bvhtree import BVHTree
from native_body_geometry import skin_part,number
from locomotion_math import world
from source_weapon_grip import grip_pose


def model_tip(path):
    text=Path(path).read_text();head=re.search(r'\bMesh\s+\w+\s*\{\s*(\d+)\s*;',text);points=[Vector(tuple(map(float,p)))for p in re.findall('('+number+r');\s*('+number+r');\s*('+number+r');',text[head.end():])[:int(head[1])]]
    return max(points,key=lambda p:p.y)


def body_faces(mesh):
    text=Path(mesh['path']).read_text();head=re.search(r'\bMesh\s+\w+\s*\{\s*(\d+)\s*;',text);tail=text[head.end():];rows=list(re.finditer('('+number+r');\s*('+number+r');\s*('+number+r');',tail))[:len(mesh['points'])];tail=tail[rows[-1].end():];count=re.match(r'\s*[,;]*\s*(\d+)\s*;',tail)
    return [tuple(map(int,m[2].split(',')))for m in re.finditer(r'(\d+);\s*([\d,]+);',tail[count.end():])][:int(count[1])]


def fit_blade(mesh,actor,victim,paths,grip,transforms,rotations,reference,tip,first_contact,last_contact):
    faces=body_faces(mesh);torso=[face for face in faces if all(sum(w for n,w,_ in mesh['weights'][i]if n in ['Bip01_Pelvis','Bip01_Spine','Bip01_Spine1'])>.6 for i in face)];records=[];ctx=actor['ctx'];base=[{n:v.copy()for n,v in pose.items()}for pose in actor['poses']];originalRotations=[world(actor['bones'],pose)['Bip01_Prop1'].to_quaternion()for pose in base]
    for i,local in enumerate(actor['poses']):
        if abs(rotations[i].dot(reference))<.9999999 or not first_contact<=actor['sourceFrames'][i]<=last_contact:continue
        v=world(victim['bones'],victim['poses'][i]);af,ar=paths[0][i];vf,vr=paths[1][i];shift=Vector(((vr-ar)/1.5,0,-(vf-af)/1.5));points=[p+shift for p in skin_part(mesh,v,['Bip01'])];tree=BVHTree.FromPolygons(points,torso);pose=world(actor['bones'],local);original=pose['Bip01_Prop1'].to_quaternion();hilt=Vector(actor['gripGeometry'][i]['hilt']);rotation=original.copy();changed=False
        for iteration in range(6):
            pose=world(actor['bones'],local);start=pose['Bip01_Prop1']@hilt;end=pose['Bip01_Prop1']@tip;delta=end-start;hit=tree.ray_cast(start,delta.normalized(),delta.length)
            if hit[0]is not None and hit[1].dot(delta.normalized())<0:break
            nearest=min((tree.find_nearest(start+delta*(j/24))for j in range(1,25)),key=lambda x:x[3]);target=nearest[0]-nearest[1]*.015;desired=(target-start).normalized();correction=(rotation@Vector((0,1,0))).rotation_difference(desired);rotation=correction@rotation
            local,g=grip_pose(actor['bones'],local,ctx['srcposes'][actor['sourceFrames'][i]],ctx['bind'],ctx['scale'],grip,source_transform=transforms[i],world_rotation=rotation);actor['gripGeometry'][i]=g;changed=True
        pose=world(actor['bones'],local);start=pose['Bip01_Prop1']@hilt;end=pose['Bip01_Prop1']@tip;delta=end-start;hit=tree.ray_cast(start,delta.normalized(),delta.length);assert hit[0]is not None,(i,'native torso insertion fit')
        actor['poses'][i]=local
        if changed:records.append({'frame':i,'worldRotation':list(rotation),'sourceAngleDegrees':math.degrees(original.rotation_difference(rotation).angle),'torsoEntryPoint':list(hit[0]),'torsoEntryDistance':hit[3]})
    raw=records;vectors=[Vector((0,0,0))for _ in base]
    for record in raw:
        i=record['frame'];q=Quaternion(record['worldRotation'])@originalRotations[i].inverted()
        if q.w<0:q.negate()
        vectors[i]=q.axis*q.angle
    records=[];finalCorrections=[];wrist=[]
    for i,local in enumerate(base):
        envelope=max(0,max(v.length-.075*abs(i-j)for j,v in enumerate(vectors)))if first_contact<=actor['sourceFrames'][i]<=last_contact else 0
        if envelope>0:
            axis=sum((vectors[j]*(3-abs(i-j))for j in range(max(0,i-2),min(len(base),i+3))),Vector((0,0,0)))
            if axis.length<.000001:axis=max(enumerate(vectors),key=lambda x:x[1].length-.075*abs(i-x[0]))[1]
            correction=Quaternion(axis.normalized(),envelope);rotation=correction@originalRotations[i]
            local,g=grip_pose(actor['bones'],local,ctx['srcposes'][actor['sourceFrames'][i]],ctx['bind'],ctx['scale'],grip,source_transform=transforms[i],world_rotation=rotation);actor['gripGeometry'][i]=g
            v=world(victim['bones'],victim['poses'][i]);af,ar=paths[0][i];vf,vr=paths[1][i];shift=Vector(((vr-ar)/1.5,0,-(vf-af)/1.5));points=[p+shift for p in skin_part(mesh,v,['Bip01'])];tree=BVHTree.FromPolygons(points,torso)
            for iteration in range(4):
                pose=world(actor['bones'],local);start=pose['Bip01_Prop1']@Vector(g['hilt']);end=pose['Bip01_Prop1']@tip;delta=end-start;hit=tree.ray_cast(start,delta.normalized(),delta.length)
                if hit[0]is not None and hit[1].dot(delta.normalized())<0:break
                nearest=min((tree.find_nearest(start+delta*(j/24))for j in range(1,25)),key=lambda x:x[3]);target=nearest[0]-nearest[1]*.015;rotation=(rotation@Vector((0,1,0))).rotation_difference((target-start).normalized())@rotation;local,g=grip_pose(actor['bones'],local,ctx['srcposes'][actor['sourceFrames'][i]],ctx['bind'],ctx['scale'],grip,source_transform=transforms[i],world_rotation=rotation);actor['gripGeometry'][i]=g
            assert hit[0]is not None,(i,'continuous native insertion')
            correction=rotation@originalRotations[i].inverted();records.append({'frame':i,'worldRotation':list(rotation),'sourceAngleDegrees':math.degrees(originalRotations[i].rotation_difference(rotation).angle),'torsoEntryPoint':list(hit[0]),'torsoEntryDistance':hit[3]})
        else:correction=Quaternion((1,0,0,0))
        actor['poses'][i]=local;finalCorrections.append(correction);wrist.append(world(actor['bones'],local)['Bip01_R_Hand'].to_quaternion())
    adjacent=max(math.degrees(a.rotation_difference(b).angle)for a,b in zip(finalCorrections,finalCorrections[1:]));assert adjacent<12,adjacent
    return {'operation':'Between the original first and last CMN damage events, within the independently measured constant-rotation source interval, a missed native torso intersection is repaired by a nearest-surface shaft rotation with a conservative smooth angular envelope into the posed pelvis/spine mesh, with the original hilt seated in the same palm and the wrist fitted consistently. Original source transforms, root paths, body/arm segment poses, CMN timing and withdrawal are retained. No permanent victim attachment is added.','nativeInsertionFrames':[i for i,q in enumerate(rotations)if first_contact<=actor['sourceFrames'][i]<=last_contact and abs(q.dot(reference))>=.9999999],'sourceConstantRotationFrames':[i for i,q in enumerate(rotations)if abs(q.dot(reference))>=.9999999],'nativeTipVertex':list(tip),'rawAdjustedFrames':raw,'maximumAdjacentCorrectionDegrees':adjacent,'maximumAdjacentWristDegrees':max(math.degrees(min(a.rotation_difference(b).angle,2*math.pi-a.rotation_difference(b).angle))for a,b in zip(wrist,wrist[1:])),'adjustedFrames':records}
