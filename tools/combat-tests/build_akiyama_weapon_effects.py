from pathlib import Path
import json,subprocess,hashlib

root=Path(__file__).resolve().parents[2];mod=root/'combat/ProjectYakuzaAkiyama';work=Path(__file__).parent;cache=root/'tools/akiyama-weapon-fk';cache.mkdir(exist_ok=True)
clips=json.loads((mod/'docs/y5-weapon-assets.json').read_text())['clips'];clips=[c for c in clips if 'contactFrame'in c]
command=['F:/SteamLibrary/steamapps/common/ProjectZomboid/jre64/bin/java.exe','-Xms16m','-Xmx128m','-XX:+UseSerialGC','-XX:ActiveProcessorCount=2','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','LimbImpactProbe']
for c in clips:command.extend([str(mod/c['output']),str(cache/(Path(c['output']).stem+'.json'))])
result=subprocess.run(command,cwd=work,capture_output=True,text=True);assert result.returncode==0,result.stdout[-2000:]+result.stderr[-2000:]
code=['require "ProjectYakuza/AkiyamaEffects"','local T=ProjectYakuza.AttackTracks','local C=ProjectYakuza.AttackEffectCatalog.akiyama_y5'];records=[]
for row in clips:
    name=Path(row['output']).stem;data=json.loads((cache/(name+'.json')).read_text());assert data['sourceSha256']==row['sha256']
    key='akiyama_weapon_'+row['label'].lower();frames=data['frames'];time=row['contactFrame']/30
    code.append('T['+json.dumps(key)+']={animation='+json.dumps(name)+',fps=120,limb="rightArm",duration='+str(data['duration'])+',frames={')
    for pose in frames:code.append('{'+','.join(format(v,'.8g')for bone in [3,4,5]for v in pose[bone])+'},')
    code.append('},upperFrames={')
    for pose in frames:code.append('{'+','.join(format(v,'.8g')for v in pose[13])+'},')
    code.append('}}')
    code.append('C['+json.dumps(name)+']={track='+json.dumps(key)+',duration='+str(data['duration'])+',from='+str(max(0,time-.18))+',to='+str(min(data['duration'],time+.17))+',color={.24,.62,1},impactOnlyParticles=true}')
    records.append({'clip':row['output'],'sha256':row['sha256'],'samples':len(frames),'fps':120,'contactFrame':row['contactFrame'],'limb':'rightArm'})
output=mod/'42/media/lua/client/ProjectYakuza/AkiyamaWeaponEffects.lua';output.write_text('\n'.join(code)+'\n')
(mod/'docs/y5-weapon-effects.json').write_text(json.dumps({'operation':'Native 120 Hz FK of approved original weapon clips supplies blue right-arm smoke. Loose sparks emit at victim impact only. No images or audio produced.','clips':records,'output':output.relative_to(mod).as_posix(),'sha256':hashlib.sha256(output.read_bytes()).hexdigest()},indent=2)+'\n')
print('PASS',len(records),'original weapon contact tracks and blue limb-smoke registrations')
