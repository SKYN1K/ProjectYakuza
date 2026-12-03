from pathlib import Path
import sys,json,hashlib,importlib.util,xml.etree.ElementTree as E
from mathutils import Vector

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from y5_source_assets import entry
from y5_retarget import convert,provenance

mod=root/'combat/ProjectYakuzaAkiyama';media=mod/'42/media';cache=root/'tools/akiyama-grab-attempt-1219';cache.mkdir(exist_ok=True)
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/motion/BattlePlayerAkiyama.par')
data,source=entry(archive,'P_seize_miss.gmt');native=cache/'P_seize_miss.gmt';native.write_bytes(data)
name='ProjectYakuza_Akiyama_GrabAttempt';output=media/'anims_X/Bob'/(name+'.x');ctx,raw=convert(name,native,output)
count=ctx['a'].end_frame+1;assert count==41 and ctx['a'].frame_rate==30
bone=next(b for b in ctx['sb']if b.name=='center_n');curve=ctx['a'].bones['center_n'].location
roots=[ctx['sample'](curve,f,Vector(bone.local_pos[:3])).z for f in range(count)]
scale=ctx['scale']*1.5;reach=[];maximum=0
for value in roots:
    maximum=max(maximum,(value-roots[0])*scale);reach.append(maximum)
peak=roots.index(max(roots));assert peak==10 and .5<maximum<1.6
path=media/'lua/shared/ProjectYakuza/AkiyamaGrab.lua';text=path.read_text()
start=text.index('["attemptAnimation"]=');end=text.index(',["distance"]=',start)
values={'attemptAnimation':name,'attemptContactMs':6/30*1000,'attemptContactEndMs':10/30*1000,'attemptDurationMs':40/30*1000,'attemptMoveDurationMs':peak/30*1000,'attemptMotion':{'fps':30,'frames':reach}}
def literal(v):
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,(int,float)):return format(v,'.12g')
    if isinstance(v,list):return '{'+','.join(literal(x)for x in v)+'}'
    return '{'+','.join('['+literal(k)+']='+literal(x)for k,x in v.items())+'}'
replacement=literal(values)[1:-1];path.write_text(text[:start]+replacement+text[end:])
node=media/'AnimSets/player/actions'/ (name+'.xml');tree=E.parse(node);tree.getroot().find('m_AnimName').text=name;E.indent(tree,space='  ');tree.write(node,encoding='utf-8',xml_declaration=True)
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
report={'source':source,'provenance':provenance(),'animation':name,'output':output.relative_to(mod).as_posix(),'sha256':sha(output),'retarget':str(raw),'retargetSha256':sha(raw),'frames':count,'fps':30,'sourceForward':roots,'reach':reach,'nativeToTileScale':scale,'contactFrames':[6,10],'movementEndFrame':peak,'operation':'Complete original Yakuza 5 P_seize_miss from Akiyama battle archive, original 30 FPS and limb poses with native upward-only floor support. Shared attempt logic plays the full missed-reach recovery or hands off to the existing Y5 paired hold. Forward placement follows the original root curve until its maximum reach at frame 10; recovery never drags the player backward. Contact interval spans the reaching hand approach to maximum forward extension; no matching MEP is present in the supplied archive.'}
(mod/'docs/y5-grab-attempt-assets.json').write_text(json.dumps(report,indent=2)+'\n')
spec=importlib.util.spec_from_file_location('observers',root/'combat/ProjectYakuza/tools/build_style_observers.py');builder=importlib.util.module_from_spec(spec);spec.loader.exec_module(builder);builder.build(mod,'akiyama_y5','ProjectYakuza_Akiyama_')
print('PASS original Y5 missed grab:',count,'frames; forward reach',maximum,'tiles through source frame',peak)
