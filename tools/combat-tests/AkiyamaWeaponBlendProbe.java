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
  String[]values=Files.readString(Path.of(args[1])).trim().split(",");double[]grip={Double.parseDouble(values[0]),Double.parseDouble(values[1]),Double.parseDouble(values[2])};double worst=0;int checks=0;
  for(String family:new String[]{"Bat","Blade"})for(String group:new String[]{"aim","aim-strafe"}){
   String name="ProjectYakuza_Akiyama_"+family+"Idle";Path clip=mod.resolve("42/media/anims_X/Bob/"+name+".x"),node=mod.resolve("42/media/AnimSets/player/"+group+"/"+name+(group.equals("aim-strafe")?"_Strafe":"")+".xml");double max=0;
   for(String base:new String[]{"Bob_IdleAimBat","Bob_WalkBat"})for(int f=0;f<20;f++){
    player.add(game.resolve(base+".x"),null,f/60f,1,0);player.add(clip,node,f/60f,1,1000);double[]hand=player.point("Bip01_R_Hand",new double[3]),point=player.point("Bip01_Prop1",grip);double distance=0;for(int k=0;k<3;k++)distance+=Math.pow(point[k]-hand[k],2);max=Math.max(max,Math.sqrt(distance));player.clear();checks++;
   }
   worst=Math.max(worst,max);System.out.println(family+" "+group+" native grip gap="+max);
  }
  if(args.length>2&&worst>.0001)throw new AssertionError("native masked hand/weapon separation "+worst);
  System.out.println("CHECKED "+checks+" native masked weapon poses; maximum gap="+worst);
 }
}
