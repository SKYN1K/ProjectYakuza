import java.nio.file.*;
public class StyleEntryFadeProbe {
 static void set(Object o,String name,Object value)throws Exception{var f=o.getClass().getDeclaredField(name);f.setAccessible(true);f.set(o,value);}
 public static void main(String[]args)throws Exception{
  var node=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimNode");var live=Class.forName("zombie.core.skinnedmodel.advancedanimation.LiveAnimNode");var layer=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimLayer");var track=Class.forName("zombie.core.skinnedmodel.animation.AnimationTrack");int checks=0;
  for(int index=1;index<args.length;index++){
   Path path=Path.of(args[index]);Object parsed=node.getMethod("Parse",String.class).invoke(null,path.toAbsolutePath().toString());
   boolean early=node.getField("earlyTransitionOut").getBoolean(parsed),stops=node.getField("stopAnimOnExit").getBoolean(parsed);float fade=node.getField("blendOutTime").getFloat(parsed);
   if(args[0].equals("inspect")){System.out.println(path.getFileName()+" early="+early+" stopOnExit="+stops+" fade="+fade);continue;}
   boolean chain=args[0].equals("chain");
   if(!chain&&!early||stops||fade<=0||node.getField("isLooped").getBoolean(parsed))throw new AssertionError("Native source tail must remain alive during the fade: "+path);
   Object outgoing=live.getMethod("alloc",layer,node).invoke(null,null,parsed),source=track.getMethod("alloc").invoke(null);live.getMethod("addMainTrack",track).invoke(outgoing,source);
   if(!chain&&(!track.getField("triggerOnNonLoopedAnimFadeOutEvent").getBoolean(source)||Math.abs(track.getField("earlyBlendOutTime").getFloat(source)-fade)>.000001))throw new AssertionError("Native early-fade event not armed: "+path);
   Object incoming=null;
   if(chain){
    if(Math.abs(node.getField("blendTime").getFloat(parsed)-fade)>.000001)throw new AssertionError("Rush blend durations must match: "+path);
    incoming=live.getMethod("alloc",layer,node).invoke(null,null,parsed);Object next=track.getMethod("alloc").invoke(null);live.getMethod("addMainTrack",track).invoke(incoming,next);live.getMethod("setActive",boolean.class).invoke(incoming,true);
   }
   live.getMethod("setWeightsToFull").invoke(outgoing);set(outgoing,"wasActive",true);float previous=1;
   for(int frame=1;frame<=60;frame++){
    live.getMethod("update",float.class).invoke(outgoing,fade/60f);float weight=(Float)live.getMethod("getWeight").invoke(outgoing);
    if(!track.getField("isPlaying").getBoolean(source)||weight>previous+.000001||frame<59&&weight<=0)throw new AssertionError("Tail stopped or discontinuous fade: "+path+" / "+frame);
    if(previous-weight>.04)throw new AssertionError("Fade skipped intermediate weights: "+path);previous=weight;checks++;
    if(incoming!=null){live.getMethod("update",float.class).invoke(incoming,fade/60f);float next=(Float)live.getMethod("getWeight").invoke(incoming);if(Math.abs(weight+next-1)>.00001)throw new AssertionError("Rush handoff lost complementary native weights: "+path);checks++;}
   }
   if(previous>.00001)throw new AssertionError("Fade never reached stance: "+path);checks+=3;
  }
  if(!args[0].equals("inspect"))System.out.println("PASS "+checks+" native entry early-event and continuous live-tail fade checks");
 }
}
