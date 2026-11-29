import java.nio.file.*;
import java.util.*;
import javax.xml.parsers.*;
import org.w3c.dom.*;
import jassimp.*;

public class NativeLocomotionProbe {
 public static void main(String[]args)throws Exception{
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
  int imports=0;
  for(String mod:new String[]{"ProjectYakuza","ProjectYakuzaAkiyama"})for(String suffix:new String[]{"Run","Sprint","RunSlow"}){
   String prefix=mod.equals("ProjectYakuza")?"ProjectYakuza_DD_":"ProjectYakuza_Akiyama_",name=prefix+suffix;
   Object skeleton=LimbImpactProbe.process(Path.of(args[0],mod,"42/media/anims_X/Bob",name+".x").toString(),null);var clips=(Map<?,?>)LimbImpactProbe.field(skeleton,"clips");Object clip=clips.get(name);
   if(clip==null||clips.size()!=1)throw new AssertionError("Native clip name "+name);
   float duration=(Float)clip.getClass().getMethod("getDuration").invoke(clip);if(!Float.isFinite(duration)||duration<=0)throw new AssertionError("Native clip duration "+name);
   var bones=(Map<?,?>)LimbImpactProbe.field(skeleton,"boneIndices");Object[] keys=(Object[])clip.getClass().getMethod("getBoneFramesAt",int.class).invoke(clip,bones.get("Translation_Data"));
   if(keys.length<2)throw new AssertionError("Missing native travel "+name);imports++;
  }
  var node=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimNode");var state=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimState");var vars=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimationVariableSource");var source=Class.forName("zombie.core.skinnedmodel.advancedanimation.IAnimationVariableSource");var set=vars.getMethod("setVariable",String.class,String.class);var select=state.getMethod("getAnimNodes",source,List.class);int checks=0;
  for(String mod:new String[]{"ProjectYakuza","ProjectYakuzaAkiyama"})for(String group:new String[]{"run","sprint"}){
   Path folder=Path.of(args[0],mod,"42/media/AnimSets/player",group);String prefix=mod.equals("ProjectYakuza")?"ProjectYakuza_DD_":"ProjectYakuza_Akiyama_";Path path=folder.resolve(prefix+"Locomotion"+(group.equals("run")?"Run":"Sprint")+".xml");
   Object parsed=node.getMethod("Parse",String.class).invoke(null,path.toAbsolutePath().toString());Object s=state.getConstructor().newInstance();state.getMethod("addNode",node).invoke(s,parsed);Object v=vars.getConstructor().newInstance();var doc=DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(path.toFile());var conditions=doc.getElementsByTagName("m_Conditions");
   if(!node.getField("syncTrackingEnabled").getBoolean(parsed)||Math.abs(Double.parseDouble(doc.getElementsByTagName("m_BlendTime").item(0).getTextContent())-.18)>.00001)throw new AssertionError("Native stride synchronization or smooth run fade is missing "+path);
   for(int i=0;i<conditions.getLength();i++){Element c=(Element)conditions.item(i);set.invoke(v,c.getElementsByTagName("m_Name").item(0).getTextContent(),c.getElementsByTagName("m_Value").item(0).getTextContent());}
   for(String angle:new String[]{"0","45","90","135","180"})for(String speed:new String[]{"0.2","0.5","0.8","1"})for(String turning:new String[]{"false","true"}){
    set.invoke(v,"targetTwist",angle);set.invoke(v,"WalkSpeed",speed);set.invoke(v,"isTurningAround",turning);set.invoke(v,"isTurning90",turning);
    if(((List<?>)select.invoke(s,v,new ArrayList<>())).size()!=1)throw new AssertionError("Corner fallback "+path+" "+angle+" "+speed+" "+turning);checks++;
   }
   for(String[]flag:new String[][]{{"Aim","true"},{"WalkInjury","0.5"},{"ProjectYakuzaRestedRun","false"},{"ProjectYakuzaActive","false"},{"ProjectYakuzaWeaponProfile","bat"}}){
    String old="";for(int i=0;i<conditions.getLength();i++){Element c=(Element)conditions.item(i);if(c.getElementsByTagName("m_Name").item(0).getTextContent().equals(flag[0]))old=c.getElementsByTagName("m_Value").item(0).getTextContent();}
    set.invoke(v,flag[0],flag[1]);if(!((List<?>)select.invoke(s,v,new ArrayList<>())).isEmpty())throw new AssertionError("Guard leak "+path+" "+flag[0]);set.invoke(v,flag[0],old);checks++;
   }
  }
  System.out.println("PASS "+imports+" native animation imports and "+checks+" native run/sprint corner, speed and isolation selections");
 }
}
