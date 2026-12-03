from mathutils import Vector
from locomotion_math import world
from native_body_geometry import skin_part


def mean(points):
    return sum(points,Vector((0,0,0)))/len(points)


def fit_leg(bones,local,target):
    pose=world(bones,local);names=['Bip01_R_Thigh','Bip01_R_Calf','Bip01_R_Foot'];hip,knee,ankle=[pose[n].translation for n in names]
    upper=(knee-hip).length;lower=(ankle-knee).length;delta=target-hip;distance=min(delta.length,upper+lower-.00001);direction=delta.normalized();plane=knee-hip-direction*(knee-hip).dot(direction)
    if plane.length<.00001:return local
    along=(upper*upper-lower*lower+distance*distance)/(2*distance);height=max(0,upper*upper-along*along)**.5;middle=hip+direction*along+plane.normalized()*height;rotations={}
    for name,start,end,old in [(names[0],hip,middle,knee-hip),(names[1],middle,target,ankle-knee)]:rotations[name]=old.rotation_difference(end-start)@pose[name].to_quaternion()
    rotations[names[2]]=pose[names[2]].to_quaternion()
    for name in names:
        parent=bones[name]['parent'];current=world(bones,local);value=(current[parent].to_quaternion().inverted()@rotations[name]).to_matrix().to_4x4();value.translation=local[name].translation;local[name]=value
    return local


def fit_sole(body,actor,victim,paths,contact):
    a=world(actor['bones'],actor['poses'][contact]);v=world(victim['bones'],victim['poses'][contact]);foot=skin_part(body,a,['Bip01_R_Foot','Bip01_R_Toe0']);head=skin_part(body,v,['Bip01_Head']);sole=mean([p for p in foot if p.y<min(v.y for v in foot)+.015]);scalp=mean([p for p in head if p.y>max(v.y for v in head)-.015]);af,ar=paths[0][contact];vf,vr=paths[1][contact];offset={'forward':af-vf-(sole.z-scalp.z)*1.5,'right':ar-vr+(sole.x-scalp.x)*1.5};corrections=[];contactSole=list(sole)
    for i,local in enumerate(actor['poses']):
        a=world(actor['bones'],local);v=world(victim['bones'],victim['poses'][i]);af,ar=paths[0][i];vf,vr=paths[1][i];shift=Vector(((vr+offset['right']-ar)/1.5,0,-(vf+offset['forward']-af)/1.5));foot=skin_part(body,a,['Bip01_R_Foot','Bip01_R_Toe0']);head=[p+shift for p in skin_part(body,v,['Bip01_Head'])];bottom=min(p.y for p in foot);sole=[p for p in foot if p.y<bottom+.015];xmin,xmax=min(p.x for p in foot),max(p.x for p in foot);zmin,zmax=min(p.z for p in foot),max(p.z for p in foot);overlap=[p for p in head if xmin-.01<=p.x<=xmax+.01 and zmin-.01<=p.z<=zmax+.01];lift=max(0,max(p.y for p in overlap)-bottom+.002)if overlap else 0
        corrections.append(lift)
    raw=corrections;corrections=[max(0,max(value-.035*abs(i-j)for j,value in enumerate(raw)))for i in range(len(raw))]
    for i,lift in enumerate(corrections):
        if lift>0:
            a=world(actor['bones'],actor['poses'][i]);target=a['Bip01_R_Foot'].translation+Vector((0,lift,0));actor['poses'][i]=fit_leg(actor['bones'],actor['poses'][i],target)
    return {'operation':'Native sole/scalp surface alignment at the original CMN contact. Original right-leg knee plane and native segment lengths solve the ankle elevation needed to keep the sole outside the head surface; original ankle world orientation, root, left leg and every other channel remain unchanged. No source frames are retimed.','contactOffset':offset,'solePoint':contactSole,'scalpPoint':list(scalp),'rawSurfaceLiftY':raw,'maximumLiftChangePerFrame':.035,'rightAnkleLiftY':corrections,'channels':['Bip01_R_Thigh','Bip01_R_Calf','Bip01_R_Foot']}
