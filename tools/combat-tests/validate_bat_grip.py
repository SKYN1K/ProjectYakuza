from pathlib import Path
import sys,json,hashlib,zipfile,re,math
root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(root/'tools/combat-tests'))
from locomotion_math import read,locals_at,world
from mathutils import Matrix,Vector
r=root;mod=r/'combat/ProjectYakuza';folder=r/'tools/bat-grip-1211';folder.mkdir(exist_ok=True)
name='ProjectYakuza_DD_BatHeat.x';current=mod/'42/media/anims_X/Bob'/name
with zipfile.ZipFile(r/'dist/ProjectYakuza-B42-v1.2.10.zip')as z:(folder/'previous.x').write_bytes(z.read('ProjectYakuza/42/media/anims_X/Bob/'+name))
_,bones,anim,_=read(current);_,oldBones,old,_=read(folder/'previous.x')
g=Matrix(json.loads((mod/'docs/prop-attachment-repair.json').read_text())['nativeGrips']['bat']['authoredOffsets']['Bip01_Prop1']);anchor=g.inverted()@Vector((0,0,0));newErr=oldErr=body=0;leftOld=[];leftNew=[]
text=Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/weapons/2handed/Baseballbat.x').read_text();m=re.search(r'\bMesh\s+\w+\s*\{\s*(\d+)\s*;',text);pts=[list(map(float,v))for v in re.findall(r'([-+\d.eE]+);\s*([-+\d.eE]+);\s*([-+\d.eE]+);',text[m.end():])[:int(m[1])]];lo=min(p[1]for p in pts);hi=max(p[1]for p in pts)
for f in range(103):
 a=locals_at(bones,anim,f*160);b=locals_at(oldBones,old,f*160);aw=world(bones,a);bw=world(oldBones,b)
 for n in a:
  if n!='Bip01_Prop1':body=max(body,max(abs(a[n][i][j]-b[n][i][j])for i in range(4)for j in range(4)))
 newErr=max(newErr,(aw['Bip01_Prop1']@anchor-aw['Bip01_R_Hand'].translation).length);oldErr=max(oldErr,(bw['Bip01_Prop1']@anchor-bw['Bip01_R_Hand'].translation).length)
 for w,out in [(aw,leftNew),(bw,leftOld)]:
  local=w['Bip01_Prop1'].inverted()@w['Bip01_L_Hand'].translation;q=Vector((0,max(lo,min(hi,local.y)),0));out.append((local-q).length)
assert body<1e-8 and newErr<1e-5 and newErr<oldErr*.1,(body,newErr,oldErr)
d={'frames':103,'sourceSha256':hashlib.sha256(current.read_bytes()).hexdigest(),'maximumNonPropMatrixChange':body,'previousGripError':oldErr,'maximumGripError':newErr,'leftShaftMeanBefore':sum(leftOld)/103,'leftShaftMeanAfter':sum(leftNew)/103,'operation':'Canonical native grip point remains at the retargeted right hand throughout the original animated source rotation; only Prop1 samples change.'};(mod/'docs/bat-grip-1.2.11.json').write_text(json.dumps(d,indent=2)+'\n');print(json.dumps(d))
