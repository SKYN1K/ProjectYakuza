from pathlib import Path
import sys,json,hashlib,subprocess,wave,math

root=Path(__file__).resolve().parents[2];work=Path(__file__).parent;sys.path.insert(0,str(work));mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media';cache=root/'tools/akiyama-heat-data';cache.mkdir(exist_ok=True)
from read_heat_scene import read_scene
from y5_source_assets import entry
from heat_scene_timing import mapped_frame,cmn_contacts,cmn_events,impact_node
namespace={'__file__':str(work/'build_heat_scenes.py')};exec((work/'build_heat_scenes.py').read_text().split('for key,(folder,bankName,animation)in scenes.items():')[0],namespace);namespace['work']=cache
def extract_bank(game,name):
    archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/soundpar/sound.par');data,metadata=entry(archive,name);path=cache/('y5-'+name);path.write_bytes(data);return path,metadata
namespace['extract_bank']=extract_bank
load_bank=namespace['load_bank'];literal=namespace['literal'];vgm=namespace['vgm'];sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
report=json.loads((mod/'docs/y5-heat-actions.json').read_text());actions={};sounds={};scripts=[];audioRecords=[]
wall=mod/'docs/y5-wall-heat-assets.json'
if wall.exists():report['scenes'].append(json.loads(wall.read_text())['scene'])
command=['F:/SteamLibrary/steamapps/common/ProjectZomboid/jre64/bin/java.exe','-Xms16m','-Xmx128m','-XX:+UseSerialGC','-XX:ActiveProcessorCount=2','--enable-native-access=ALL-UNNAMED','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','LimbImpactProbe']
for row in report['scenes']:
    for clip in row['clips']:command.extend([str(mod/clip['output']),str(cache/(clip['animation']+'.json'))])
floor=Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media/anims_X/Zombie/Zombie_Idle_FloorOnBack.x');command.extend([str(floor),str(cache/'floor-native.json')])
result=subprocess.run(command,cwd=work,capture_output=True,text=True);assert result.returncode==0,result.stdout[-2000:]+result.stderr[-2000:]
nativePoses={clip['animation']:json.loads((cache/(clip['animation']+'.json')).read_text())for row in report['scenes']for clip in row['clips']}
floorPose=json.loads((cache/'floor-native.json').read_text());groundData={};alignment=None
for row in report['scenes']:
    if row['key']=='wall':continue
    motion={'fps':30,'duration':row['duration'],'actorAnimation':row['actorAnimation'],'targetAnimation':row['targetAnimation'],'actor':row['paths'][0],'victim':row['paths'][1]}
    if row['key']=='stomp':
        actor=nativePoses[row['actorAnimation']];victim=nativePoses[row['targetAnimation']];contact=cmn_contacts(row,read_scene(row['scene']))[0];frame=round(contact['atMs']*.12);index=round(contact['atMs']*.03)
        foot=[(actor['frames'][frame][10][i]+actor['frames'][frame][11][i])/2 for i in range(3)];head=victim['frames'][frame][16];af,ar=row['paths'][0][index];vf,vr=row['paths'][1][index]
        motion['contactOffset']=row['soleFit']['contactOffset']if row.get('soleFit')else {'forward':af-vf-(foot[2]-head[2])*1.5,'right':ar-vr+(foot[0]-head[0])*1.5};assert math.hypot(*motion['contactOffset'].values())<.4
        reference=[floorPose['frames'][0][16][i]-floorPose['frames'][0][20][i]for i in range(3)]
        for field,f in [('entryFacing',0),('victimFacing',len(victim['frames'])-1)]:
            v=[victim['frames'][f][16][i]-victim['frames'][f][20][i]for i in range(3)];yaw=math.atan2(v[0],v[2])-math.atan2(reference[0],reference[2]);motion[field]={'forward':math.cos(yaw),'right':-math.sin(yaw)}
        alignment={'operation':'Original CMN source frame 10 drives visible native sole/scalp planar alignment. Constant victim placement and recorded native right-leg two-bone retarget fitting prevent head penetration while preserving root motion, the planted left leg, native segment lengths and original ankle orientation. Initial prone heading is matched to the native face-up idle; entry anchors the current zombie root and blends only residual actor travel before contact. Ending heading uses the same native reference.','sourceSceneSha256':row['sceneSha256'],'contact':contact,'footPoint':foot,'headPoint':head,'soleFit':row.get('soleFit'),'contactOffset':motion['contactOffset'],'entryFacing':motion['entryFacing'],'victimFacing':motion['victimFacing'],'floorReference':str(floor),'floorSha256':sha(floor),'actorSha256':row['clips'][0]['sha256'],'victimSha256':row['clips'][1]['sha256']}
    groundData[row['motionId']]=motion
pathCode='require "ProjectYakuza/Registry"\nProjectYakuza.PairedMotions=ProjectYakuza.PairedMotions or {}\n'
for key,value in groundData.items():pathCode+='ProjectYakuza.PairedMotions['+literal(key)+']='+literal(value)+'\n'
(media/'lua/shared/ProjectYakuza/AkiyamaHeatPaths.lua').write_text(pathCode)
(mod/'docs/y5-stomp-alignment.json').write_text(json.dumps(alignment,indent=2)+'\n')
timelines=[]
boneNames={'face':'Bip01_Head','_lip_top':'Bip01_Head','mune_n':'Bip01_Spine1','kosi_n':'Bip01_Pelvis','asi3_l_n':'Bip01_L_Foot','asi3_r_n':'Bip01_R_Foot','asi2_l_n':'Bip01_L_Calf','asi2_r_n':'Bip01_R_Calf','ude3_l_n':'Bip01_L_Hand','ude3_r_n':'Bip01_R_Hand','kou_l':'Bip01_L_Hand','kou_r':'Bip01_R_Hand'}
def anchor(row,node,time):
    clip=row['targetAnimation']if node['role']=='victim'else row['actorAnimation'];data=nativePoses[clip];bone=boneNames.get(node.get('bone'))
    if bone not in data['bones']:return None
    frame=min(len(data['frames'])-1,max(0,round(time*.12)));return data['frames'][frame][data['bones'].index(bone)]

mapped=mapped_frame
for row in report['scenes']:
    scene=read_scene(row['scene']);key=row['key'];first=row['sourceFrames'][0];last=row['sourceFrames'][-1];audio=[];voices=[];events=[]
    row['contacts']=cmn_contacts(row,scene);timelines.append({'key':key,'scene':row['scene'],'sceneSha256':scene['sha256'],'sourceFrames':row['sourceFrames'],'events':cmn_events(row,scene),'contacts':row['contacts']})
    total=sum(c['weight']for c in row['contacts']);contacts=[{'atMs':c['atMs'],'damageMultiplier':(4.5 if key in ['stomp','wall']else 1.5)*c['weight']/total,'cue':'heavyImpact','strong':i==len(row['contacts'])-1}for i,c in enumerate(row['contacts'])]
    for node in sorted([n for n in scene['nodes']if'sound'in n],key=lambda n:n['element']['start']):
        sound=node['sound'];frame=node['element']['start'];index=mapped(row,frame)
        if index is None:continue
        at=index/30*1000
        if frame>last:continue
        if sound['fighter']:
            if node['role']=='actor'and at>=0:voices.append({'atMs':at,'entry':'CombatHeavyAttack'if any(t in node['name'].upper()for t in ['ATTACK_L','ATTACK_XL'])else'CombatLightAttack'})
            continue
        bankName=format(sound['cueSheet'],'04x')+'.acb';bank,metadata,names,streams=load_bank('y5',bankName);name=names[sound['cueId']]
        if name.startswith(('Kiryu_','Akiyama_','btl_kiryu_','btl_akiyama_'))or '_voice_'in name:
            if node['role']=='actor'and at>=0:voices.append({'atMs':at,'entry':'CombatHeavyAttack'})
            continue
        candidates=streams.get(name);assert candidates,(key,name);cue='akiyamaHeat'+key.title()+str(sound['cueId']);soundName='ProjectYakuza_Akiyama_Heat'+key.title()+str(sound['cueId'])
        if cue not in sounds:
            clips=[]
            for variant,(index,info)in enumerate(candidates):
                output=media/'sound/ProjectYakuza'/(soundName+'_'+str(variant+1)+'.wav');output.parent.mkdir(parents=True,exist_ok=True)
                subprocess.run([vgm,'-s',str(index),'-i','-o',str(output),str(bank)],check=True,capture_output=True)
                with wave.open(str(output))as wav:rate,channels,width,count=wav.getframerate(),wav.getnchannels(),wav.getsampwidth(),wav.getnframes()
                assert(rate,channels,width,count)==(info['sampleRate'],info['channels'],2,info['numberOfSamples'])
                audioRecords.append({**metadata,'bankSha256':metadata['sha256'],'cueSheet':sound['cueSheet'],'cueId':sound['cueId'],'streamIndex':index,'stream':name,'output':output.relative_to(mod).as_posix(),'sha256':sha(output),'sampleRate':rate,'channels':channels,'samples':count})
                clips.append('clip\n{\nfile = media/sound/ProjectYakuza/'+output.name+',\ndistanceMin = 1,\ndistanceMax = 16,\nvolume = 0.65,\n}')
            sounds[cue]=soundName;scripts.append('sound '+soundName+'\n{\ncategory = ProjectYakuza_Effects,\nis3D = true,\nloop = false,\n'+'\n'.join(clips)+'\n}')
        if at<0:
            events.append({'sourceFrame':frame,'policy':'Original pre-window cue omitted rather than shifted to the impact.'});continue
        event={'atMs':at,'cue':cue,'target':'victim'if node['role']=='victim'else'actor'};point=anchor(row,node,at)
        if point is not None:event['point']=point
        audio.append(event);events.append({'node':node['offset'],'sourceFrame':frame,'atMs':at,'cue':cue,'cueSheet':sound['cueSheet'],'cueId':sound['cueId'],'bone':node.get('bone'),'point':point})
    action={'enabled':True,'syncPaired':True,'requiresTarget':True,'animation':row['actorAnimation'],'targetAnimation':row['targetAnimation'],'nodeValue':'akiyama_heat_'+key,'motionId':row['motionId'],'duration':row['duration'],'speed':1,'heatStocks':2/3 if key=='stomp'else 4/3,'noCombo':True,'noKnockback':True,'hitResponse':False,'contacts':contacts,'audioEvents':audio,'voiceEvents':voices}
    if key=='stomp':action.update(groundHeat=True,requiresFloor=True,groundFacing='up',entryBlendMs=100)
    elif key=='wall':action.update(grabHeat=True,requiresWall=True,heatStocks=1,entryBlendMs=650,wallMaxShift=2.25)
    else:action['weaponHeat']=True
    actions[key]=action;row['audioMapping']=events
code='require "ProjectYakuza/AkiyamaHeatPaths"\nProjectYakuza.AkiyamaHeatActions='+literal(actions)+'\nProjectYakuza.AkiyamaHeatSounds='+literal(sounds)+'\n'
if wall.exists():code='require "ProjectYakuza/AkiyamaWallHeatPaths"\n'+code
(media/'lua/shared/ProjectYakuza/AkiyamaHeatActions.lua').write_text(code,encoding='utf-8');(media/'scripts/ProjectYakuza_Akiyama_Heat.txt').write_text('module Base\n{\n'+'\n'.join(scripts)+'\n}\n',encoding='utf-8')
(mod/'docs/y5-heat-sounds.json').write_text(json.dumps({'operation':'Unmodified original PCM decoded from the supplied original Y5 CMN cue sheets; source sample rate, channels and sample count verified. Voice calls route through the existing combat-voice integration; no Kiryu voice is substituted. Cues retain original source starts inside the active scene window.','sounds':audioRecords,'sceneEvents':[{k:r[k]for k in ['key','audioMapping']}for r in report['scenes']]},indent=2)+'\n',encoding='utf-8')
code=['require "ProjectYakuza/AkiyamaEffects"','require "ProjectYakuza/HeatActionPresentation"','local T=ProjectYakuza.AttackTracks','local C=ProjectYakuza.AttackEffectCatalog.akiyama_y5','local P=ProjectYakuza.HeatPresentationData.moves'];effects=[]
limbs={'leftArm':[0,1,2,12],'rightArm':[3,4,5,13],'leftLeg':[6,7,8,14],'rightLeg':[9,10,11,15]}
for row in report['scenes']:
    key=row['key'];actor=json.loads((cache/(row['actorAnimation']+'.json')).read_text());victim=json.loads((cache/(row['targetAnimation']+'.json')).read_text());windows=[];meta=[];particles=[]
    for i,contact in enumerate(row['contacts']):
        frame=round(contact['atMs']*.12);source=contact['sourceFrame'];time=contact['atMs']/1000
        if key=='stomp':limb='rightLeg';target=16
        elif key=='bat':limb='leftArm';target=16
        elif key=='katana':limb='rightArm';target=18
        elif key=='wall':
            target=16;index=round(time*30);af,ar=row['paths'][0][index];vf,vr=row['paths'][1][index];b=victim['frames'][frame][target]
            def distance(name):
                a=actor['frames'][frame][limbs[name][1]];return (af-a[2]*1.5-vf+b[2]*1.5)**2+(ar+a[0]*1.5-vr-b[0]*1.5)**2+((a[1]-b[1])*1.5)**2
            limb=min(['leftLeg','rightLeg'],key=distance)
        elif i==0:limb='rightArm';target=18
        else:
            av=actor['frames'][frame];vv=victim['frames'][frame];index=round(time*30);af,ar=row['paths'][0][index];vf,vr=row['paths'][1][index]
            def distance(entry):
                a=av[entry[1]];b=vv[18];return ((af-a[2]*1.5-vf+b[2]*1.5)**2+(ar+a[0]*1.5-vr-b[0]*1.5)**2+((a[1]-b[1])*1.5)**2)
            limb=min(limbs,key=lambda n:distance(limbs[n]));target=18
        indexes=limbs[limb];track='akiyama_heat_'+key+'_'+limb
        if not any(w['track']==track for w in windows):
            data={'animation':row['actorAnimation'],'fps':120,'duration':row['duration'],'limb':limb,'frames':[[v for bone in indexes[:3]for v in pose[bone]]for pose in actor['frames']],'upperFrames':[pose[indexes[3]]for pose in actor['frames']]};code.append('T['+literal(track)+']='+literal(data))
        windows.append({'index':i+1,'track':track,'from':max(0,time-.16),'to':min(row['duration'],time+.12),'color':[.24,.62,1],'impactOnlyParticles':True})
        point=victim['frames'][frame][target];feedback='unarmed'if key in ['stomp','wall']else'blunt'if key=='bat'else'blade';meta.append({'atMs':contact['atMs'],'index':i+1,'point':point,'bone':victim['bones'][target],'feedback':feedback,'impact':False})
        scene=read_scene(row['scene']);node=impact_node(row,scene,contact)
        if node:
            effectTime=mapped(row,node['element']['start'])/30*1000;effectPoint=anchor(row,node,effectTime)or point
            particles.append({'atMs':effectTime,'index':i+1,'point':effectPoint,'feedback':feedback,'impact':True})
    code.append('C['+literal(row['actorAnimation'])+']='+literal({'track':windows[0]['track'],'duration':row['duration'],'from':windows[0]['from'],'to':windows[-1]['to'],'windows':windows,'color':[.24,.62,1]}));definition={'contacts':meta,'effects':particles};code.append('P['+literal(row['actorAnimation'])+']='+literal(definition));effects.append({'animation':row['actorAnimation'],'contacts':meta,'effects':particles,'windows':windows,'actorSha256':row['clips'][0]['sha256'],'victimSha256':row['clips'][1]['sha256']})
(media/'lua/client/ProjectYakuza/AkiyamaHeatEffects.lua').write_text('\n'.join(code)+'\n',encoding='utf-8');(mod/'docs/y5-heat-effects.json').write_text(json.dumps({'operation':'120 Hz native B42 FK supplies per-strike limb tracks and victim-local contact anchors. Original CMN damage times gate the matching existing supplied blue smoke and impact pixels. Source weapons use left arm for bat and right arm for katana; stomp uses right leg. Knife follow-up limbs selected by nearest native victim chest at the original contact.','scenes':effects},indent=2)+'\n',encoding='utf-8')
print('PASS',len(actions),'generic Heat Actions,',len(audioRecords),'original PCM cues and',sum(len(r['contacts'])for r in effects),'native contact anchors')

(mod/'docs/y5-heat-timing.json').write_text(json.dumps({'operation':'Damage, original cue-sheet IDs, fractional sound starts and impact markers are read directly from each supplied CMN. The retained original frame map drives all event times; removed replay shots are omitted together. Voice markers keep their authored starts through the optional combat-voice integration; CMN Kiryu waveform cues are not substituted for Akiyama. Original PCM cues are decoded without resampling. Impact markers use their native target bones and existing supplied PZ-compatible effect sprites.','scenes':timelines},indent=2)+'\n')
