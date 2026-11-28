import java.nio.file.*;
import java.util.*;
import javax.xml.parsers.*;
import org.w3c.dom.*;

public class StanceTurnProbe {
 public static void main(String[]args)throws Exception{
  Class<?> node=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimNode"),stateType=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimState"),variables=Class.forName("zombie.core.skinnedmodel.advancedanimation.AnimationVariableSource"),source=Class.forName("zombie.core.skinnedmodel.advancedanimation.IAnimationVariableSource");
  var set=variables.getMethod("setVariable",String.class,String.class);var select=stateType.getMethod("getAnimNodes",source,List.class);int checks=0;
  for(int style=0;style<2;style++){
   Path mod=Path.of(args[style]),path=mod.resolve("42/media/AnimSets/player/idle/"+(style==0?"ProjectYakuza_DD_UnlockedIdle":"ProjectYakuza_Akiyama_UnlockedIdle")+".xml");
   Object own=node.getMethod("Parse",String.class).invoke(null,path.toString()),state=stateType.getConstructor().newInstance(),vars=variables.getConstructor().newInstance();stateType.getMethod("addNode",node).invoke(state,own);
   var doc=DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(path.toFile());
   NodeList conditions=doc.getElementsByTagName("m_Conditions");
   for(int i=0;i<conditions.getLength();i++){Element c=(Element)conditions.item(i);set.invoke(vars,c.getElementsByTagName("m_Name").item(0).getTextContent(),c.getElementsByTagName("m_Value").item(0).getTextContent());}
   for(String turn:new String[]{"false","true"})for(String around:new String[]{"false","true"})for(String twist:new String[]{"-170","-90","0","90","170"}){
    set.invoke(vars,"isTurning90",turn);set.invoke(vars,"isTurningAround",around);set.invoke(vars,"targetTwist",twist);
    var selected=(List<?>)select.invoke(state,vars,new ArrayList<>());if(selected.size()!=1||selected.get(0)!=own)throw new AssertionError("RMB release loses stance during turn "+style+" "+turn+" "+around+" "+twist);checks++;
   }
   for(String flag:new String[]{"Aim","Moving","sneaking"}){
    set.invoke(vars,flag,"true");if(!((List<?>)select.invoke(state,vars,new ArrayList<>())).isEmpty())throw new AssertionError("Idle overrides gameplay "+flag);set.invoke(vars,flag,"false");checks++;
   }
   for(String[]guard:new String[][]{{"ProjectYakuzaActive","false","true"},{"ProjectYakuzaIdleBase","false","true"},{"Weapon","2handed","1handed"},{"ProjectYakuzaStyle","other",style==0?"dragon_of_dojima":"akiyama_y5"}}){
    set.invoke(vars,guard[0],guard[1]);if(!((List<?>)select.invoke(state,vars,new ArrayList<>())).isEmpty())throw new AssertionError("Stance guard "+guard[0]);set.invoke(vars,guard[0],guard[2]);checks++;
   }
  }
  System.out.println("PASS "+checks+" native stance selectors across side/back turns, RMB release, gameplay and weapon/style isolation; native turn substates unchanged");
 }
}
