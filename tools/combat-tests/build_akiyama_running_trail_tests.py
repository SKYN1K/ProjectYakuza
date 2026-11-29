from pathlib import Path
import json,hashlib

root=Path(__file__).resolve().parents[2];mod=root/'combat/ProjectYakuzaAkiyama'
source=mod/'42/media/lua/client/ProjectYakuza/AkiyamaEffects.lua'
sample=json.loads((root/'tools/akiyama-effects-native/ProjectYakuza_Akiyama_RunRight.json').read_text())
assert sample['sourceSha256']==hashlib.sha256((mod/'42/media/anims_X/Bob/ProjectYakuza_Akiyama_RunRight.x').read_bytes()).hexdigest()
code='require=function()end\nProjectYakuza={AttackTracks={},AttackEffectCatalog={}}\n'+source.read_text(encoding='utf-8')
code+='\nlocal count=0\nlocal t=ProjectYakuza.AttackTracks.akiyama_runright\nassert(t.limb=="leftLeg","running-right follows the left striking leg")\n'
for index,pose in enumerate(sample['frames'],1):
    values=[v for bone in [6,7,8]for v in pose[bone]]
    for axis,value in enumerate(values,1):code+='assert(math.abs(t.frames['+str(index)+']['+str(axis)+']-('+str(value)+'))<.000001,"native running-kick FK");count=count+1\n'
code+='for animation,entry in pairs(ProjectYakuza.AttackEffectCatalog.akiyama_y5)do local red=animation:find("Launcher",1,true)or animation:find("_Air",1,true);assert(red and entry.color[1]==1 and entry.color[3]<entry.color[2]or not red and entry.color[3]==1 and entry.color[1]<entry.color[2],"source move palette");assert(entry.inertia.color[1]==entry.color[1],"inertia matches the limb");count=count+1 end\n'
code+='return "PASS "..count.." source-matched running-right striking-leg anchors and blue trail palettes"\n'
(Path(__file__).parent/'akiyama-running-trail-tests.lua').write_text(code,encoding='utf-8',newline='\n')
