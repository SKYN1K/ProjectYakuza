from pathlib import Path
import sys,subprocess,json,hashlib,wave
root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
mod=root/'combat/ProjectYakuzaAkiyama';work=root/'extracted/akiyama-feedback';work.mkdir(exist_ok=True)
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/soundpar/sound.par');vgm=root/'tools/vgmstream/vgmstream-cli.exe'
groups=[('Impact','266d.acb',list(range(1,7)),.85),('Special','266d.acb',[7,8,9],.9),('Swing','266c.acb',[31,32,33],.85),('Guard','266c.acb',[9,10],.8),('Grab','266c.acb',[35],.8),('Throw','266c.acb',[5,6,7,8],.85)]
records=[];scripts=[];labels={};banks={};metadata='--metadata-only'in sys.argv;verify='--validate'in sys.argv or metadata
for group,bank,indices,volume in groups:
    if bank not in banks:
        data,source=entry(archive,bank);path=work/bank;path.write_bytes(data);banks[bank]=(path,source)
    path,source=banks[bank];clips=[]
    for number,index in enumerate(indices,1):
        info=json.loads(subprocess.check_output([str(vgm),'-I','-m','-s',str(index),str(path)],text=True));name=group+str(number)+'.wav';output=mod/'42/media/sound/ProjectYakuzaAkiyama'/name
        decoded=work/('check-'+name)if verify else output
        subprocess.run([str(vgm),'-s',str(index),'-i','-o',str(decoded),str(path)],check=True,capture_output=True)
        if verify:assert decoded.read_bytes()==output.read_bytes()
        with wave.open(str(output))as audio:assert(audio.getframerate(),audio.getnchannels(),audio.getsampwidth(),audio.getnframes())==(info['sampleRate'],info['channels'],2,info['numberOfSamples'])
        records.append({'source':source,'group':group,'streamIndex':index,'cue':info['streamInfo']['name'],'samples':info['numberOfSamples'],'sampleRate':info['sampleRate'],'channels':info['channels'],'output':output.relative_to(mod).as_posix(),'sha256':hashlib.sha256(output.read_bytes()).hexdigest()})
        clips.append('        clip\n        {\n            file = media/sound/ProjectYakuzaAkiyama/'+name+',\n            volume = '+str(volume)+',\n            distanceMin = 1,\n            distanceMax = 18,\n        }')
    cue='ProjectYakuza_Akiyama_'+group;scripts.append('    sound '+cue+'\n    {\n        category = ProjectYakuza_Effects,\n        is3D = true,\n        loop = false,\n'+'\n'.join(clips)+'\n    }');labels['GameSound_'+cue]='Akiyama '+{'Impact':'punch and kick impacts','Special':'special kick impacts','Swing':'kick swings','Guard':'guard impacts','Grab':'grab reach','Throw':'body falls'}[group]
text='module Base\n{\n'+'\n'.join(scripts)+'\n}\n';script=mod/'42/media/scripts/ProjectYakuza_Akiyama_CombatSounds.txt'
report={'operation':'Unmixed original Yakuza 5 Akiyama battle-impact bank 266d and common combat bank 266c decoded to original-rate PCM. No voice assets, synthesized sound, mixing or resampling.','sounds':records,'scriptSha256':hashlib.sha256(text.encode()).hexdigest()}
if verify and not metadata:assert script.read_text()==text and json.loads((mod/'docs/y5-combat-sounds.json').read_text())==report
else:
    script.write_text(text);(mod/'docs/y5-combat-sounds.json').write_text(json.dumps(report,indent=2)+'\n');p=mod/'42/media/lua/shared/Translate/EN/GameSound.json';p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(labels,indent=4)+'\n')
print('PASS',len(records),'original Y5 PCM waveforms and',len(groups),'native positional combat cues')
