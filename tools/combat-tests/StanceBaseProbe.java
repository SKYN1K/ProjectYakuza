import java.nio.file.*;
import java.util.*;
import jassimp.*;
public class StanceBaseProbe {
 public static void main(String[]args)throws Exception{
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
  Path game=Path.of("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/anims_X/Bob");Object body=LimbImpactProbe.process("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x",null);
  var skin=GrabBlendProbe.type("zombie.core.skinnedmodel.model.SkinningData");
  for(var c:skin.getConstructors())if(c.getParameterCount()==6)GrabBlendProbe.rig=c.newInstance(LimbImpactProbe.field(body,"clips"),LimbImpactProbe.field(body,"bindPose"),LimbImpactProbe.field(body,"invBindPose"),LimbImpactProbe.field(body,"skinOffsetMatrices"),LimbImpactProbe.field(body,"skeletonHierarchy"),LimbImpactProbe.field(body,"boneIndices"));
  GrabBlendProbe.indices=(Map<String,Integer>)LimbImpactProbe.field(body,"boneIndices");int count=((List<?>)LimbImpactProbe.field(body,"skeletonHierarchy")).size(),checks=0;double worst=0;
  var actor=new GrabBlendProbe.Player(count);
  for(int style=0;style<2;style++){
   Path mod=Path.of(args[style]),anims=mod.resolve("42/media/anims_X/Bob"),nodes=mod.resolve("42/media/AnimSets");String idle=style==0?"ProjectYakuza_DD_CombatIdleLoop":"ProjectYakuza_Akiyama_Idle",entry=style==0?"ProjectYakuza_DD_StyleEntry":"ProjectYakuza_Akiyama_Entry",selector=style==0?"ProjectYakuza_DD_CombatIdle":"ProjectYakuza_Akiyama_Idle";
   actor.add(anims.resolve(entry+".x"),null,0,1,1000);float duration=((Number)actor.tt.getMethod("getDuration").invoke(actor.live.get(0))).floatValue();actor.clear();
   for(String group:new String[]{"idle","aim"})for(int frame=0;frame<=30;frame++)for(String bone:new String[]{"Bip01_L_Hand","Bip01_R_Hand","Bip01_L_Foot","Bip01_R_Foot"}){
    double[] reference=null;float elapsed=frame/100f,weight=1-frame/30f;Path xml=nodes.resolve(group.equals("idle")?"player/idle/"+(style==0?"ProjectYakuza_DD_UnlockedIdle":"ProjectYakuza_Akiyama_UnlockedIdle")+".xml":"player/aim/"+selector+".xml");
    for(String base:new String[]{"Bob_Idle","Bob_Walk"}){
     actor.add(game.resolve(base+".x"),null,0,1,0);actor.add(anims.resolve(idle+".x"),xml,elapsed,1,900);actor.add(anims.resolve(entry+".x"),nodes.resolve("player/actions/"+entry+".xml"),Math.max(0,duration-.3f+elapsed),weight,1000);
     double[] point=actor.point(bone,new double[3]);if(reference==null)reference=point;else for(int k=0;k<3;k++){double error=Math.abs(reference[k]-point[k]);worst=Math.max(worst,error);}actor.clear();checks++;
    }
   }
  }
  if(worst>.00001)throw new AssertionError("Native idle leaks into entry return "+worst);
  System.out.println("PASS "+checks+" actual native stance/entry limb blends across idle and aiming; base-pose leakage "+worst);
 }
}
