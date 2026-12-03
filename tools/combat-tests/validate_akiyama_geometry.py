from pathlib import Path
import hashlib,json,subprocess,sys

root=Path(__file__).resolve().parents[2];work=Path(__file__).parent;mod=root/'combat/ProjectYakuzaAkiyama';cache=root/'tools/akiyama-geometry-1222';cache.mkdir(exist_ok=True)
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
report=json.loads((mod/'docs/y5-heat-actions.json').read_text());scenes=[r for r in report['scenes']if r['key']in ['stomp','knife']]
if '--inside-blender'not in sys.argv:
    jobs=[]
    for row in scenes:
        for clip in row['clips']:jobs.append(str(mod/clip['output'])+'\t'+','.join(str(f/30)for f in range(clip['frames']))+'\t'+str(cache/(clip['animation']+'.json')))
    (cache/'jobs.tsv').write_text('\n'.join(jobs))
    commands=[['E:/Java/bin/javac.exe','-encoding','UTF-8','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','AkiyamaNativeRenderProbe.java','GrabBlendProbe.java','LimbImpactProbe.java'],['F:/SteamLibrary/steamapps/common/ProjectZomboid/jre64/bin/java.exe','--enable-native-access=ALL-UNNAMED','-Xms16m','-Xmx128m','-XX:+UseSerialGC','-XX:ActiveProcessorCount=2','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','AkiyamaNativeRenderProbe',str(cache/'jobs.tsv')],['F:/SteamLibrary/steamapps/common/Blender/blender.exe','-b','--factory-startup','-t','2','--python-exit-code','1','--python',str(Path(__file__).resolve()),'--','--inside-blender']]
    for command in commands:
        result=subprocess.run(command,cwd=work if 'java'in Path(command[0]).name else root,capture_output=True,text=True,errors='replace');assert result.returncode==0,result.stdout[-4000:]+result.stderr[-2000:];print('\n'.join(line for line in result.stdout.splitlines()if 'PASS'in line))
    raise SystemExit(0)
sys.path.insert(0,str(work))
import re
from mathutils import Matrix,Vector,Quaternion
from mathutils.bvhtree import BVHTree
from native_body_geometry import load_body,skin_part,number
from locomotion_math import read,locals_at,world
from y5_retarget import source_context,read_gmt
bodyPath=Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x');body=load_body(bodyPath);text=bodyPath.read_text();head=re.search(r'\bMesh\s+\w+\s*\{\s*(\d+)\s*;',text);tail=text[head.end():];rows=list(re.finditer('('+number+r');\s*('+number+r');\s*('+number+r');',tail))[:len(body['points'])];tail=tail[rows[-1].end():];count=re.match(r'\s*[,;]*\s*(\d+)\s*;',tail);faces=[tuple(map(int,m[2].split(',')))for m in re.finditer(r'(\d+);\s*([\d,]+);',tail[count.end():])][:int(count[1])]
native={};worst=0;matrixChecks=0
for row in scenes:
    for clip in row['clips']:
        data=json.loads((cache/(clip['animation']+'.json')).read_text())['frames'];native[clip['animation']]=[{n:Matrix(v)for n,v in frame.items()}for frame in data];_,bones,anim,_=read(mod/clip['output'])
        for frame,pose in enumerate(native[clip['animation']]):
            authored=world(bones,locals_at(bones,anim,frame*160))
            for name,matrix in pose.items():
                if name not in authored or name=='Translation_Data':continue
                error=max(abs(matrix[i][j]-authored[name][i][j])for i in range(4)for j in range(4));worst=max(worst,error);assert error<.00003,(clip['animation'],frame,name,error);matrixChecks+=1
knife=next(r for r in scenes if r['key']=='knife');actor=native[knife['actorAnimation']];victim=native[knife['targetAnimation']];model=json.loads((cache/'HuntingKnife.x.json').read_text());tip=Vector(max(model['vertices'],key=lambda x:x[1]));hilt=Vector(knife['prop']['geometry'][0]['hilt']);ctx=source_context('InspectGeometryKnife',knife['clips'][0]['source']);bone=read_gmt(knife['prop']['independentSource']).animation.bones['anim_dosu'];mirror=Matrix.Diagonal((1,1,-1,1));intersections=[];minimumDirection=1;contactFrames={round(c['sourceFrame'])for c in knife['contacts']};contacts=[]
for frame,(a,v)in enumerate(zip(actor,victim)):
    af,ar=knife['paths'][0][frame];vf,vr=knife['paths'][1][frame];shift=Vector(((vr-ar)/1.5,0,-(vf-af)/1.5));points=[p+shift for p in skin_part(body,v,['Bip01'])];tree=BVHTree.FromPolygons(points,faces);start=a['Bip01_Prop1']@hilt;end=a['Bip01_Prop1']@tip;delta=end-start;hit=tree.ray_cast(start,delta.normalized(),delta.length)
    rotation=ctx['sample'](bone.rotation,frame,Quaternion((1,0,0,0)),True);source=ctx['srcposes'][frame];chest=(mirror@source['mune_n']@mirror).to_quaternion()@ctx['bind']['Bip01_Spine1'].to_quaternion();adapt=a['Bip01_Spine1'].to_quaternion()@chest.inverted();expected=adapt@(mirror@(rotation@Vector((0,1,0))));actual=a['Bip01_Prop1'].to_quaternion()@Vector((0,1,0));agreement=expected.normalized().dot(actual.normalized());minimumDirection=min(minimumDirection,agreement);fit=next((x for x in knife['prop']['surfaceFit']['adjustedFrames']if x['frame']==frame),None)
    if fit:assert (Quaternion(fit['worldRotation'])@Vector((0,1,0))).dot(actual)>.99999 and fit['sourceAngleDegrees']<45,(frame,fit)
    else:assert agreement>.99999,(frame,agreement)
    entry=None
    if hit[0]is not None:
        bones=sorted(set(n for vertex in faces[hit[2]]for n,w,_ in body['weights'][vertex]if w>.1));entry={'frame':frame,'distance':hit[3],'point':list(hit[0]),'normalDotBlade':hit[1].dot(delta.normalized()),'bones':bones};intersections.append(entry)
    if frame in contactFrames:
        assert entry and entry['normalDotBlade']<0 and any(n in ['Bip01_Pelvis','Bip01_Spine','Bip01_Spine1']for n in entry['bones']),(frame,entry);contacts.append(entry)
    if frame in knife['prop']['surfaceFit']['nativeInsertionFrames']:
        assert entry and entry['normalDotBlade']<0 and any(n in ['Bip01_Pelvis','Bip01_Spine','Bip01_Spine1']for n in entry['bones']),(frame,'embedded phase',entry)
    if frame in [90,120,170,209]:assert entry is None,(frame,entry)
stomp=next(r for r in scenes if r['key']=='stomp');actor=native[stomp['actorAnimation']];victim=native[stomp['targetAnimation']];soleFit=stomp['soleFit'];gaps=[];lengthError=0;orientationError=0
_,oldBones,oldAnim,_=read(root/'tools/akiyama-heat-build'/ (stomp['actorAnimation']+'.x'));normal=Matrix.Diagonal((1,1,-1,1))@Matrix.Rotation(-stomp['headingNormalization'],4,'Y')@Matrix.Diagonal((1,1,-1,1))
for frame,(a,v)in enumerate(zip(actor,victim)):
    af,ar=stomp['paths'][0][frame];vf,vr=stomp['paths'][1][frame];offset=soleFit['contactOffset'];shift=Vector(((vr+offset['right']-ar)/1.5,0,-(vf+offset['forward']-af)/1.5));foot=skin_part(body,a,['Bip01_R_Foot','Bip01_R_Toe0']);head=[p+shift for p in skin_part(body,v,['Bip01_Head'])];bottom=min(p.y for p in foot);xmin,xmax=min(p.x for p in foot),max(p.x for p in foot);zmin,zmax=min(p.z for p in foot),max(p.z for p in foot);overlap=[p for p in head if xmin-.01<=p.x<=xmax+.01 and zmin-.01<=p.z<=zmax+.01]
    if overlap and soleFit['rawSurfaceLiftY'][frame]>0:
        gap=bottom-max(p.y for p in overlap);assert gap>.0019,(frame,gap);gaps.append({'frame':frame,'soleScalpVerticalGap':gap})
    previous=world(oldBones,locals_at(oldBones,oldAnim,frame*160));old=normal@previous['Bip01_R_Foot'];orientationError=max(orientationError,max(abs(a['Bip01_R_Foot'][i][j]-old[i][j])for i in range(3)for j in range(3)))
    for parent,child in [('Bip01_R_Thigh','Bip01_R_Calf'),('Bip01_R_Calf','Bip01_R_Foot')]:lengthError=max(lengthError,abs((a[child].translation-a[parent].translation).length-(previous[child].translation-previous[parent].translation).length))
assert orientationError<.00001 and lengthError<.000001
output={'operation':'Offline native B42 AnimationPlayer matrix export and original Jassimp weapon mesh geometry. Knife hilt-to-actual-tip segment is tested against every posed native victim body triangle at the unchanged CMN contact frames; negative outward-normal dot product proves entry. Withdrawal frames must have no intersection. The original independent knife axis is checked at every original sample, with explicitly recorded native torso surface-fit frames checked against their derived rotations. Every original CMN first-to-last-damage embedded frame must enter the native torso, with original withdrawal frames excluded from fitting. Stomp sole/scalp clearance, native leg segment lengths and original ankle orientation are checked independently of the IK solver.','sources':[{'path':str(p),'sha256':sha(p)}for p in [bodyPath,work/'AkiyamaNativeRenderProbe.java',Path(__file__).resolve(),work/'source_weapon_grip.py',work/'paired_sole_fit.py',work/'prop_surface_fit.py']],'clips':[{'path':c['output'],'sha256':c['sha256']}for row in scenes for c in row['clips']],'nativeMatrixChecks':matrixChecks,'maxNativeMatrixError':worst,'knife':{'nativeModel':'F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/weapons/1handed/HuntingKnife.x','nativeModelSha256':sha('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/weapons/1handed/HuntingKnife.x'),'actualNativeTipVertex':list(tip),'nativeHiltPoint':list(hilt),'minimumSourceAxisAgreement':minimumDirection,'surfaceFit':knife['prop']['surfaceFit'],'assertedEmbeddedFrames':knife['prop']['surfaceFit']['nativeInsertionFrames'],'CMNContactEntries':contacts,'withdrawalFramesWithoutIntersection':[90,120,170,209],'intersectionFrames':intersections},'stomp':{'surfaceClearances':gaps,'maximumSegmentLengthError':lengthError,'maximumOriginalAnkleOrientationError':orientationError,'maximumRetargetLift':max(soleFit['rightAnkleLiftY']),'maximumLiftChangePerFrame':max(abs(b-a)for a,b in zip(soleFit['rightAnkleLiftY'],soleFit['rightAnkleLiftY'][1:]))}}
sourceModels=[]
for filename in ['o_ay_dosu.gmd','o_ay_bat.gmd']:
    data=json.loads((root/'extracted/akiyama-weapon-models-1222'/(filename+'.json')).read_text());points=data['vertices'];sourceModels.append({'source':data['source'],'bounds':[[min(p[k]for p in points),max(p[k]for p in points)]for k in range(3)],'longAxis':[0,1,0]})
output['sourceWeaponModels']=sourceModels
(mod/'docs/y5-native-geometry-repair.json').write_text(json.dumps(output,indent=2)+'\n')
print('PASS',matrixChecks,'native matrices; knife enters torso at all original CMN contacts 17/39/60 and withdraws by90; source axis minimum dot',minimumDirection,'; stomp',len(gaps),'surface clearances, segment error',lengthError,'ankle rotation error',orientationError)
