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
 side=max(range(2),key=lambda i:scores[i]);limb=[(6,7,8,14),(9,10,11,15)][side];name=['leftLeg','rightLeg'][side];key='akiyama_'+row['id'].lower()
 code.append('T['+json.dumps(key)+']=(function()return {animation='+json.dumps(a)+',fps=120,limb='+json.dumps(name)+',duration='+str(d['duration'])+',frames={')
 for pose in frames:code.append('{'+','.join(format(v,'.8g')for index in limb[:3]for v in pose[index])+'},')
 code.append('},upperFrames={')
 for pose in frames:code.append('{'+','.join(format(v,'.8g')for v in pose[limb[3]])+'},')
 code.append('}}end)()');start=max(0,time-.18);end=min(d['duration'],time+.17)
 code.append('C['+json.dumps(a)+']={track='+json.dumps(key)+',duration='+str(d['duration'])+',from='+str(start)+',to='+str(end)+',color={.38,.74,1},inertia={intervalMs=40,scale=.16,color={.38,.74,1}}}')
 records.append({'animation':a,'sourceSha256':d['sourceSha256'],'samples':len(frames),'contact':time,'limb':name,'scores':scores})
p=mod/'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua';p.parent.mkdir(parents=True,exist_ok=True);p.write_text('\n'.join(code)+'\n',encoding='utf-8')
p=mod/'42/media/lua/client/ProjectYakuza_Akiyama_Effects.lua';p.write_text('require "ProjectYakuza/Styles/Akiyama"\nrequire "ProjectYakuza/AkiyamaEffects"\nrequire "ProjectYakuza/AkiyamaHUD"\n',encoding='utf-8')
(mod/'docs/limb-effects.json').write_text(json.dumps({'operation':'Numeric FK sampled from ground-supported original Akiyama clips at 120 Hz; contact-local relative foot movement selects striking leg; existing smoke and spark textures only','clips':records,'output':'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua','sha256':hashlib.sha256((mod/'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua').read_bytes()).hexdigest()},indent=2)+'\n')
p=mod/'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua'
with p.open('a',encoding='utf-8')as handle:handle.write('\nfor animation,config in pairs(ProjectYakuza.AttackEffectCatalog.dragon_of_dojima or {})do\n    if animation:find("Grab",1,true)or animation:find("Throw",1,true)then\n        local view={}\n        for key,value in pairs(config)do view[key]=value end\n        view.color={.38,.74,1};view.inertia={intervalMs=40,scale=.16,color={.38,.74,1}}\n        C[animation]=view\n    end\nend\n')
p=mod/'docs/limb-effects.json';d=json.loads(p.read_text());d['sha256']=hashlib.sha256((mod/d['output']).read_bytes()).hexdigest();p.write_text(json.dumps(d,indent=2)+'\n')
print('PASS',len(rows),'ground-supported original-speed light-blue native limb tracks')
