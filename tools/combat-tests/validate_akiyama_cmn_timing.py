from pathlib import Path
import sys,json,hashlib,subprocess

root=Path(__file__).resolve().parents[2];w=Path(__file__).parent;sys.path.insert(0,str(w));mod=root/'combat/ProjectYakuzaAkiyama';core=root/'combat/ProjectYakuza'
from read_heat_scene import read_scene
from cri_cue_table import cue_names
from heat_scene_timing import mapped_frame,cmn_contacts,cmn_events,impact_node

rows=json.loads((mod/'docs/y5-heat-actions.json').read_text())['scenes']+[json.loads((mod/'docs/y5-wall-heat-assets.json').read_text())['scene']]
timing=json.loads((mod/'docs/y5-heat-timing.json').read_text());audio=json.loads((mod/'docs/y5-heat-sounds.json').read_text());effects=json.loads((mod/'docs/y5-heat-effects.json').read_text());alignment=json.loads((mod/'docs/y5-stomp-alignment.json').read_text());expected=[];count=0
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
for row in rows:
    scene=read_scene(row['scene']);record=next(t for t in timing['scenes']if t['key']==row['key']);assert scene['sha256']==record['sceneSha256']==row['sceneSha256']
    assert record['events']==cmn_events(row,scene)and record['contacts']==cmn_contacts(row,scene)
    actual=next(a for a in audio['sceneEvents']if a['key']==row['key'])['audioMapping'];nodes={n['offset']:n for n in scene['nodes']};contacts=cmn_contacts(row,scene);total=sum(c['weight']for c in contacts)
    for event in actual:
        node=nodes[event['node']];sound=node['sound'];assert event['sourceFrame']==node['element']['start']and event['cueSheet']==sound['cueSheet']and event['cueId']==sound['cueId'];assert abs(event['atMs']-mapped_frame(row,event['sourceFrame'])/30*1000)<1e-8;count+=1
    fx=next(f for f in effects['scenes']if f['animation']==row['actorAnimation']);events=[]
    for i,contact in enumerate(contacts):
        node=impact_node(row,scene,contact)
        if node:events.append({'index':i+1,'atMs':mapped_frame(row,node['element']['start'])/30*1000})
    assert len(events)==len(fx['effects'])
    for a,b in zip(events,fx['effects']):assert a['index']==b['index']and abs(a['atMs']-b['atMs'])<1e-8;count+=1
    voices=[];mappedNodes={a['node']for a in actual}
    for event in record['events']:
        if event['kind']!='sound'or 'atMs'not in event:continue
        sound=event['sound'];isVoice=sound['fighter']
        if not isVoice:
            bank=root/'tools/akiyama-heat-data'/('y5-'+format(sound['cueSheet'],'04x')+'.acb');name=cue_names(bank.read_bytes())[sound['cueId']]
            isVoice=name.startswith(('Kiryu_','Akiyama_','btl_kiryu_','btl_akiyama_'))or '_voice_'in name
        if isVoice:
            if event['role']=='actor':voices.append(event['atMs'])
        else:assert event['node']in mappedNodes,'Missing original CMN SFX node: '+str(event['node'])

    expected.append({'key':row['key'],'duration':row['duration'],'contacts':[{'atMs':c['atMs'],'damageMultiplier':(4.5 if row['key']in ['stomp','wall']else 1.5)*c['weight']/total}for c in contacts],'audio':actual,'voices':voices,'effects':events})
assert sha(alignment['floorReference'])==alignment['floorSha256']
stomp=next(r for r in rows if r['key']=='stomp');actor=json.loads((root/'tools/akiyama-heat-data'/(stomp['actorAnimation']+'.json')).read_text());victim=json.loads((root/'tools/akiyama-heat-data'/(stomp['targetAnimation']+'.json')).read_text());assert actor['sourceSha256']==stomp['clips'][0]['sha256']==alignment['actorSha256']and victim['sourceSha256']==stomp['clips'][1]['sha256']==alignment['victimSha256']
assert stomp['sourceFrames']==list(range(81))and alignment['contact']['sourceFrame']==10
floor=json.loads((root/'tools/akiyama-heat-data/floor-native.json').read_text());sourceAxis=[victim['frames'][0][16][i]-victim['frames'][0][20][i]for i in range(3)];floorAxis=[floor['frames'][0][16][i]-floor['frames'][0][20][i]for i in range(3)]

def literal(v):
    if isinstance(v,bool):return str(v).lower()
    if v is None:return 'nil'
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,(int,float)):return format(v,'.15g')
    if isinstance(v,list):return '{'+','.join(literal(x)for x in v)+'}'
    return '{'+','.join('['+literal(k)+']='+literal(x)for k,x in v.items())+'}'

lua=['require=function()end','ProjectYakuza={}','local PY=ProjectYakuza','local count=0','local function verify(v,m)count=count+1;assert(v,m)end','local function near(a,b)return math.abs(a-b)<.000001 end']
for name in ['AkiyamaHeatPaths','AkiyamaWallHeatPaths','AkiyamaHeatActions']:lua.append('do\n'+(mod/'42/media/lua/shared/ProjectYakuza'/(name+'.lua')).read_text()+'\nend')
lua.append('local expected='+literal(expected))
lua.append('''for _,e in ipairs(expected)do
 local move=PY.AkiyamaHeatActions[e.key];verify(near(move.duration,e.duration)and move.speed==1,'original scene duration and playback speed')
 verify(#move.contacts==#e.contacts and #move.audioEvents==#e.audio,'all original CMN damage and SFX cues are retained')
 for i,c in ipairs(e.contacts)do verify(near(move.contacts[i].atMs,c.atMs)and near(move.contacts[i].damageMultiplier,c.damageMultiplier),'runtime damage follows original CMN source frames and weights')end
 for i,a in ipairs(e.audio)do local b=move.audioEvents[i];verify(near(a.atMs,b.atMs)and a.cue==b.cue,'runtime SFX uses its exact CMN cue ID and fractional start');if a.point then for axis=1,3 do verify(near(a.point[axis],b.point[axis]),'sound follows its original native attachment bone')end end end
 for _,voice in ipairs(move.voiceEvents)do local found=false;for _,at in ipairs(e.voices)do if near(at,voice.atMs)then found=true end end;verify(found,'voice callback retains an original actor CMN sound start')end
end
local R={};PY.NetworkProtocol={path=function()return true end};R.space=function()return true end;R.clearance=function()return true end
''')
source=(core/'42/media/lua/shared/ProjectYakuza/HeatRushRules.lua').read_text()
for first,last in [('function R.motion','function R.qte'),('function R.sample','function R.captureEntry'),('function R.point','function R.targetKind'),('function R.placement','function R.amount')]:lua.append(source[source.index(first):source.index(last)])
lua.extend(['local foot='+literal(alignment['footPoint']),'local head='+literal(alignment['headPoint']),'local sourceAxis='+literal(sourceAxis),'local floorAxis='+literal(floorAxis),'local contactTime='+literal(alignment['contact']['atMs']/1000)])
lua.append('''local move=PY.AkiyamaHeatActions.stomp;local motion=R.motion(move)
for i=0,71 do
 local angle=i*math.pi/36;local zf,zy=math.cos(angle),math.sin(angle);local entry=motion.entryFacing;local fx,fy=zf*entry.forward-zy*entry.right,zy*entry.forward+zf*entry.right
 local vf,vr=R.sample(motion.victim,0);vf,vr=vf+motion.contactOffset.forward,vr+motion.contactOffset.right
 local px,py=-fx*vf-fy*vr,-fy*vf+fx*vr
 local p={getX=function()return px end,getY=function()return py end,getForwardDirection=function()return {getX=function()return 1 end,getY=function()return 0 end}end}
 local z={getX=function()return 0 end,getY=function()return 0 end,getForwardDirection=function()return {getX=function()return zf end,getY=function()return zy end}end}
 local job=R.placement(p,z,move);verify(job~=nil,'stomp placement exists at every heading');local x,y=R.point(job,motion.victim,0);verify(near(x,0)and near(y,0),'initial placement preserves the downed victim root')
 local ax,ay=R.point(job,motion.actor,contactTime);local zx,zy=R.point(job,motion.victim,contactTime)
 local x1,y1=ax-job.fx*foot[3]*1.5+job.fy*foot[1]*1.5,ay-job.fy*foot[3]*1.5-job.fx*foot[1]*1.5
 local x2,y2=zx-job.fx*head[3]*1.5+job.fy*head[1]*1.5,zy-job.fy*head[3]*1.5-job.fx*head[1]*1.5
 verify(near(x1,x2)and near(y1,y2),'right sole and victim head meet at the original CMN impact at every heading')
 local sx,sy=-job.fx*sourceAxis[3]+job.fy*sourceAxis[1],-job.fy*sourceAxis[3]-job.fx*sourceAxis[1]
 local nx,ny=-zf*floorAxis[3]+math.sin(angle)*floorAxis[1],-math.sin(angle)*floorAxis[3]-zf*floorAxis[1]
 verify(math.abs(sx*ny-sy*nx)<.000001 and sx*nx+sy*ny>0,'source initial pose matches the existing native prone heading')
end
return 'PASS '..count..' runtime CMN sound/damage/voice checks and 72 rotated native stomp placements'
''')
output=w/'akiyama-cmn-runtime-tests.lua';output.write_text('\n'.join(lua)+'\n')
subprocess.run(['F:/SteamLibrary/steamapps/common/ProjectZomboid/jre64/bin/java.exe','-Xms16m','-Xmx192m','-XX:+UseSerialGC','-XX:ActiveProcessorCount=2','-cp','.;F:/SteamLibrary/steamapps/common/ProjectZomboid/*','LuaRunner',str(output)],cwd=w,check=True)
print('PASS',count,'direct CMN cue/impact provenance checks; all five original scene timelines match retained source frames')
