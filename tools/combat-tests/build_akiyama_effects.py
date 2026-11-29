from pathlib import Path
import json,hashlib,math,xml.etree.ElementTree as E,re
root=Path(__file__).resolve().parents[2];mod=root/'combat/ProjectYakuzaAkiyama';out=root/'tools/akiyama-effects-native';rows=json.loads((out/'moves.json').read_text());code=['require "ProjectYakuza/AttackEffects"','local T=ProjectYakuza.AttackTracks','local C={};ProjectYakuza.AttackEffectCatalog.akiyama_y5=C'];records=[]
for row in rows:
 a=row['animation'];d=json.loads((out/(a+'.json')).read_text());frames=d['frames'];time=float(row['impact'])*d['duration'];frame=round(time*120);scores=[]
 for limb in [(6,7,8,14),(9,10,11,15)]:
  _,foot,_,hip=limb;score=0
  for i in range(max(1,frame-6),min(len(frames),frame+7)):
   score+=math.dist([frames[i][foot][j]-frames[i][hip][j]for j in range(3)],[frames[i-1][foot][j]-frames[i-1][hip][j]for j in range(3)])
  scores.append(score)
 side=0 if row['id']=='RunRight'else max(range(2),key=lambda i:scores[i]);limb=[(6,7,8,14),(9,10,11,15)][side];name=['leftLeg','rightLeg'][side];key='akiyama_'+row['id'].lower()
 code.append('T['+json.dumps(key)+']=(function()return {animation='+json.dumps(a)+',fps=120,limb='+json.dumps(name)+',duration='+str(d['duration'])+',frames={')
 for pose in frames:code.append('{'+','.join(format(v,'.8g')for index in limb[:3]for v in pose[index])+'},')
 code.append('},upperFrames={')
 for pose in frames:code.append('{'+','.join(format(v,'.8g')for v in pose[limb[3]])+'},')
 code.append('}}end)()');start=max(0,time-.18);end=min(d['duration'],time+.17)
 color='{1,.16,.08}'if row['id']=='Launcher'or row['id'].startswith('Air')else'{.24,.62,1}'
 extra=',trailMs=220,ribbon=true'if row['id']=='Launcher'else''
 code.append('C['+json.dumps(a)+']={track='+json.dumps(key)+',duration='+str(d['duration'])+',from='+str(start)+',to='+str(end)+',color='+color+extra+',inertia={intervalMs=40,scale=.16,color='+color+'}}')
 records.append({'animation':a,'sourceSha256':d['sourceSha256'],'samples':len(frames),'contact':time,'limb':name,'scores':scores})
p=mod/'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua';p.parent.mkdir(parents=True,exist_ok=True);p.write_text('\n'.join(code)+'\n',encoding='utf-8')
p=mod/'42/media/lua/client/ProjectYakuza_Akiyama_Effects.lua';p.write_text('require "ProjectYakuza/Styles/Akiyama"\nrequire "ProjectYakuza/AkiyamaEffects"\nrequire "ProjectYakuza/AkiyamaHUD"\nrequire "ProjectYakuza/AkiyamaWeaponEffects"\n',encoding='utf-8')
(mod/'docs/limb-effects.json').write_text(json.dumps({'operation':'Numeric FK sampled from ground-supported original Akiyama clips at 120 Hz; contact-local relative foot movement selects striking leg; existing smoke and spark textures only; normal hit trails use blue, launcher and aerial trails/sparks use red, launcher line lingers 220 ms and own grab hits use their original striking legs; RunRight explicitly follows the left striking leg rather than the retracting right leg','clips':records,'output':'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua','sha256':hashlib.sha256((mod/'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua').read_bytes()).hexdigest()},indent=2)+'\n')
