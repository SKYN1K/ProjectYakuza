import java.nio.file.*;
import java.util.*;
import jassimp.*;

public class AkiyamaWeaponBlendProbe {
 public static void main(String[]args)throws Exception{
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
  Object body=LimbImpactProbe.process("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x",null);
  for(var c:GrabBlendProbe.type("zombie.core.skinnedmodel.model.SkinningData").getConstructors())if(c.getParameterCount()==6)GrabBlendProbe.rig=c.newInstance(LimbImpactProbe.field(body,"clips"),LimbImpactProbe.field(body,"bindPose"),LimbImpactProbe.field(body,"invBindPose"),LimbImpactProbe.field(body,"skinOffsetMatrices"),LimbImpactProbe.field(body,"skeletonHierarchy"),LimbImpactProbe.field(body,"boneIndices"));
  GrabBlendProbe.indices=(Map<String,Integer>)LimbImpactProbe.field(body,"boneIndices");int count=((List<?>)LimbImpactProbe.field(body,"skeletonHierarchy")).size();var player=new GrabBlendProbe.Player(count);
  Path mod=Path.of(args[0]),game=Path.of("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/anims_X/Bob");
  double worst=0;int checks=0;
  for(String family:new String[]{"Bat","Blade","Knife"}){
   player.add(game.resolve(family.equals("Knife")?"Bob_AttackKnife01_Hit.x":"Bob_AttackBat01_Hit.x"),null,0,1,0);double[] h=player.point("Bip01_R_Hand",new double[3]),o=player.point("Bip01_Prop1",new double[3]),u=player.point("Bip01_Prop1",new double[]{0,1,0}),axis=new double[3],palm=new double[3];double y=0,den=0;for(int k=0;k<3;k++){axis[k]=u[k]-o[k];y+=(h[k]-o[k])*axis[k];den+=axis[k]*axis[k];}y/=den;double[] grip={0,y,0},point=player.point("Bip01_Prop1",grip);Object handMatrix=player.ap.getMethod("getModelTransformAt",int.class).invoke(player.player,GrabBlendProbe.indices.get("Bip01_R_Hand"));for(int c=0;c<3;c++)for(int r=0;r<3;r++)palm[c]+=(point[r]-h[r])*LimbImpactProbe.component(handMatrix,"m"+r+c);player.clear();
   for(String group:new String[]{"aim","aim-strafe"}){
    String name="ProjectYakuza_Akiyama_"+family+"Idle";Path clip=mod.resolve("42/media/anims_X/Bob/"+name+".x"),node=mod.resolve("42/media/AnimSets/player/"+group+"/"+name+(group.equals("aim-strafe")?"_Strafe":"")+".xml");double max=0;
    for(String base:new String[]{"Bob_IdleAimBat","Bob_WalkAimBat"})for(int f=0;f<31;f++){
     player.add(game.resolve(base+".x"),null,f/30f,1,0);player.add(clip,node,f/30f,1,4);double[] hand=player.point("Bip01_R_Hand",palm),prop=player.point("Bip01_Prop1",grip);double distance=0;for(int k=0;k<3;k++)distance+=Math.pow(prop[k]-hand[k],2);max=Math.max(max,Math.sqrt(distance));player.clear();checks++;
    }
    worst=Math.max(worst,max);if(max>.00001)throw new AssertionError("native shaft hilt misses fitted palm "+family+" "+group+" "+max);System.out.println("PASS "+family+" "+group+" native mesh-axis hilt/palm gap="+max);
   }
  }
  System.out.println("CHECKED "+checks+" native masked weapon poses; maximum gap="+worst);
 }
}
