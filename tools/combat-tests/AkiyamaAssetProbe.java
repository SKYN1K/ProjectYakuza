import java.nio.file.*;
import java.util.*;
import javax.xml.parsers.*;
import org.w3c.dom.*;
import jassimp.*;
public class AkiyamaAssetProbe {
 public static void main(String[]args)throws Exception {
  Path media=Path.of(args[0]);int clips=0,nodes=0;Map<String,Float> durations=new HashMap<>();int playbackChecks=0;
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
  Class<?> paramsType=Class.forName("zombie.core.skinnedmodel.model.jassimp.ProcessedAiSceneParams"),processedType=Class.forName("zombie.core.skinnedmodel.model.jassimp.ProcessedAiScene");
  Class mode=Class.forName("zombie.core.skinnedmodel.model.jassimp.JAssImpImporter$LoadMode");
  try(var paths=Files.walk(media.resolve("anims_X/Bob"))){for(Path path:paths.filter(p->p.toString().endsWith(".x")).toList()){
   AiScene scene=Jassimp.importFile(path.toString(),EnumSet.of(AiPostProcessSteps.MAKE_LEFT_HANDED,AiPostProcessSteps.REMOVE_REDUNDANT_MATERIALS));
   if(scene.getNumAnimations()!=1)throw new AssertionError(path);
   String name=path.getFileName().toString().replace(".x","");AiAnimation animation=scene.getAnimations().get(0);
   if(!animation.getName().equals(name)||animation.getDuration()<=0||animation.getNumChannels()!=35)throw new AssertionError(path);
   Object params=paramsType.getMethod("create").invoke(null);paramsType.getField("scene").set(params,scene);paramsType.getField("mode").set(params,Enum.valueOf(mode,"AnimationOnly"));
   Object processed=processedType.getMethod("process",paramsType).invoke(null,params);var skeletonField=processedType.getDeclaredField("skeleton");skeletonField.setAccessible(true);Object skeleton=skeletonField.get(processed);
   var clipsField=skeleton.getClass().getDeclaredField("clips");clipsField.setAccessible(true);Map<?,?> nativeClips=(Map<?,?>)clipsField.get(skeleton);
   if(nativeClips.size()!=1||!nativeClips.containsKey(name))throw new AssertionError("Native clip identity "+path);Class<?> trackType=Class.forName("zombie.core.skinnedmodel.animation.AnimationTrack");Object clip=nativeClips.get(name),track=trackType.getMethod("alloc").invoke(null);trackType.getMethod("startClip",clip.getClass(),boolean.class,float.class).invoke(track,clip,false,0f);durations.put(name,((Number)trackType.getMethod("getDuration").invoke(track)).floatValue());trackType.getMethod("reset").invoke(track);clips++;
  }}
  Class<?> nodeType=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimNode"),stateType=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimState"),variables=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimationVariableSource"),source=Class.forName("zombie.core.skinnedmodel.advancedanimation.IAnimationVariableSource");
  var set=variables.getMethod("setVariable",String.class,String.class);
  try(var paths=Files.walk(media.resolve("AnimSets"))){for(Path path:paths.filter(p->p.toString().endsWith(".xml")).toList()){
   Document doc=DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(path.toFile());
   Object parsed=nodeType.getMethod("Parse",String.class).invoke(null,path.toAbsolutePath().toString());if(parsed==null)throw new AssertionError(path);
   Object state=stateType.getConstructor().newInstance(),vars=variables.getConstructor().newInstance();stateType.getMethod("addNode",nodeType).invoke(state,parsed);
   NodeList conditions=doc.getElementsByTagName("m_Conditions");
   for(int i=0;i<conditions.getLength();i++){Element c=(Element)conditions.item(i);set.invoke(vars,c.getElementsByTagName("m_Name").item(0).getTextContent(),c.getElementsByTagName("m_Value").item(0).getTextContent());}
   if(((List<?>)stateType.getMethod("getAnimNodes",source,List.class).invoke(state,vars,new ArrayList<>())).size()!=1)throw new AssertionError("Matching selector "+path);
   if(path.getFileName().toString().equals("ProjectYakuza_Akiyama_Idle.xml")){
    for(String moving:new String[]{"false","true"}){
     set.invoke(vars,"Moving",moving);set.invoke(vars,"ProjectYakuzaMove","akiyama_y5_light01");
     if(((List<?>)stateType.getMethod("getAnimNodes",source,List.class).invoke(state,vars,new ArrayList<>())).size()!=1)throw new AssertionError("Idle requires empty queued move "+moving);
    }
    set.invoke(vars,"ProjectYakuzaMove","");
   }
   if(path.getFileName().toString().equals("ProjectYakuza_Akiyama_UnlockedIdle.xml")){
    for(String flag:new String[]{"Aim","Moving","sneaking"}){
     set.invoke(vars,flag,"true");
     if(!((List<?>)stateType.getMethod("getAnimNodes",source,List.class).invoke(state,vars,new ArrayList<>())).isEmpty())throw new AssertionError("Unlocked idle masks gameplay "+flag);
     set.invoke(vars,flag,"false");
    }
   }
   String phase=null;for(int i=0;i<conditions.getLength();i++){Element c=(Element)conditions.item(i);if(c.getElementsByTagName("m_Name").item(0).getTextContent().equals("ProjectYakuzaAerialVictim"))phase=c.getElementsByTagName("m_Value").item(0).getTextContent();}
   if(phase!=null){String animation=doc.getElementsByTagName("m_AnimName").item(0).getTextContent();double speed=Double.parseDouble(doc.getElementsByTagName("m_SpeedScale").item(0).getTextContent()),duration=durations.get(animation);if(phase.equals("land")){if(speed!=1)throw new AssertionError("Landing speed changed");}else if(speed>=1||Math.abs(duration/speed-1.4)>.001||1.3*speed>=duration)throw new AssertionError("Airborne clip holds before window ends "+path);playbackChecks++;}
   boolean observer=path.getFileName().toString().contains("_Observer_");
   boolean heat=doc.getElementsByTagName("m_Conditions").getLength()>0&&Files.readString(path).contains("ProjectYakuzaPairedVictimClip");
   if(heat){
    set.invoke(vars,"ProjectYakuzaPairedVictimClip","tests.other_scene");
    if(!((List<?>)stateType.getMethod("getAnimNodes",source,List.class).invoke(state,vars,new ArrayList<>())).isEmpty())throw new AssertionError("Heat victim selector leak "+path);
    nodes++;continue;
   }
   if(path.toString().contains("zombie")){
    boolean damage=path.getFileName().toString().contains("Reaction");boolean grab=path.getFileName().toString().contains("VictimGrab");String styleVar=damage?"ProjectYakuzaEnemyHitClip":grab?"ProjectYakuzaGrabStyle":"ProjectYakuzaAerialStyle";
    set.invoke(vars,styleVar,"tests.other_style");
    if(!((List<?>)stateType.getMethod("getAnimNodes",source,List.class).invoke(state,vars,new ArrayList<>())).isEmpty())throw new AssertionError("Aerial style leak "+path);
    if(!damage)set.invoke(vars,styleVar,"akiyama_y5");
   }
   set.invoke(vars,observer?"ProjectYakuzaRemoteClip":path.toString().contains("zombie")?(path.getFileName().toString().contains("VictimGrab")?"ProjectYakuzaGrabPhase":"ProjectYakuzaAerialVictim"):"ProjectYakuzaStyle",observer?"":"dragon_of_dojima");
   if(!((List<?>)stateType.getMethod("getAnimNodes",source,List.class).invoke(state,vars,new ArrayList<>())).isEmpty())throw new AssertionError("Style selector leak "+path);nodes++;
  }}
  Class<?> image=Class.forName("zombie.core.textures.ImageData");int textures=0;
  try(var paths=Files.list(media.resolve("textures/ProjectYakuza/AkiyamaHUD"))){for(Path path:paths.filter(p->p.toString().endsWith(".png")).toList()){
   Object pixels;try(var input=Files.newInputStream(path)){pixels=image.getConstructor(java.io.InputStream.class,boolean.class).newInstance(input,false);}
   if((Integer)image.getMethod("getWidth").invoke(pixels)<=0||(Integer)image.getMethod("getHeight").invoke(pixels)<=0||image.getMethod("getData").invoke(pixels)==null)throw new AssertionError("HUD PNG decode: "+path);
   image.getMethod("dispose").invoke(pixels);textures++;
  }}
  if(clips!=115||nodes!=460||textures!=9)throw new AssertionError("Incomplete add-on");
  System.out.println("PASS "+playbackChecks+" slowed native airborne/unchanged landing timing checks");
  System.out.println("PASS "+clips+" native animation imports, "+nodes+" native isolated owner/victim/observer selectors and "+textures+" native HUD texture decodes");
 }
}
