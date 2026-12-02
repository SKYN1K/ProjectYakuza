import java.nio.file.*;
import java.util.*;
import javax.xml.parsers.*;
import org.w3c.dom.*;
import jassimp.*;

public class AkiyamaWeaponPoseProbe {
 static int priority(Path xml)throws Exception{return Integer.parseInt(DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(xml.toFile()).getElementsByTagName("m_Priority").item(0).getTextContent());}
 static double distance(double[]a,double[]b){double sum=0;for(int k=0;k<3;k++)sum+=Math.pow(a[k]-b[k],2);return Math.sqrt(sum);}
 public static void main(String[]args)throws Exception{
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
  Object body=LimbImpactProbe.process("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x",null);
  for(var c:GrabBlendProbe.type("zombie.core.skinnedmodel.model.SkinningData").getConstructors())if(c.getParameterCount()==6)GrabBlendProbe.rig=c.newInstance(LimbImpactProbe.field(body,"clips"),LimbImpactProbe.field(body,"bindPose"),LimbImpactProbe.field(body,"invBindPose"),LimbImpactProbe.field(body,"skinOffsetMatrices"),LimbImpactProbe.field(body,"skeletonHierarchy"),LimbImpactProbe.field(body,"boneIndices"));
  GrabBlendProbe.indices=(Map<String,Integer>)LimbImpactProbe.field(body,"boneIndices");int count=((List<?>)LimbImpactProbe.field(body,"skeletonHierarchy")).size();var p=new GrabBlendProbe.Player(count);Path mod=Path.of(args[0]),anims=mod.resolve("42/media/anims_X/Bob"),nodes=mod.resolve("42/media/AnimSets/player");int checks=0;double worst=0,oldError=0;
  for(String family:new String[]{"Bat","Knife","Blade"})for(String label:new String[]{"Light01","Light02","Light03","Heavy","Heat"}){
   String idle="ProjectYakuza_Akiyama_"+family+"Idle",name=label.equals("Heat")?"ProjectYakuza_Akiyama_Heat"+(family.equals("Blade")?"Katana":family):"ProjectYakuza_Akiyama_"+family+label;Path attack=anims.resolve(name+".x"),xml=nodes.resolve(label.equals("Heat")?"actions":"melee").resolve(name+".xml"),idleXml=nodes.resolve("aim/"+idle+".xml");
   double duration=((Number)GrabBlendProbe.type("zombie.core.skinnedmodel.animation.AnimationClip").getMethod("getDuration").invoke(GrabBlendProbe.clip(attack))).doubleValue();double motion=0;double[] first=null;
   for(int f=0;f<=24;f++){
    float time=(float)(duration*f/24);p.add(attack,xml,time,1,priority(xml));double[] reference=p.point("Bip01_L_Foot",new double[3]),hand=p.point("Bip01_R_Hand",new double[3]),origin=p.point("Bip01_Prop1",new double[3]),tip=p.point("Bip01_Prop1",new double[]{0,.4,0});p.clear();
    if(first==null)first=reference;else motion=Math.max(motion,distance(first,reference));
    for(boolean after:new boolean[]{false,true}){
     if(!after)p.add(anims.resolve(idle+".x"),idleXml,time,1,priority(idleXml));p.add(attack,xml,time,1,priority(xml));if(after)p.add(anims.resolve(idle+".x"),idleXml,time,1,priority(idleXml));double error=distance(reference,p.point("Bip01_L_Foot",new double[3]));worst=Math.max(worst,error);if(error>.00001)throw new AssertionError("Aim stance masks attack legs "+name+" "+error);double gap=distance(hand,p.point("Bip01_R_Hand",new double[3]));if(gap>.00001)throw new AssertionError("Aim stance moves attack hand "+name+" "+gap);if(distance(origin,p.point("Bip01_Prop1",new double[3]))>.00001||distance(tip,p.point("Bip01_Prop1",new double[]{0,.4,0}))>.00001)throw new AssertionError("Aim stance moves weapon model "+name);p.clear();checks+=4;
    }
    p.add(attack,xml,time,1,priority(xml));p.add(anims.resolve(idle+".x"),idleXml,time,1,6);oldError=Math.max(oldError,distance(reference,p.point("Bip01_L_Foot",new double[3])));p.clear();
   }
   if(motion<.03)throw new AssertionError("Missing source foot motion "+name);System.out.println("PASS "+name+" native foot travel "+motion);
  }
  if(oldError<.01)throw new AssertionError("Previous equal/higher stance priority must reproduce interference");System.out.println("PASS "+checks+" live native weapon attack/aim poses in both track orders; fixed error="+worst+", previous interference="+oldError);
 }
}
