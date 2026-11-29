import java.nio.file.*;
import java.util.*;
import java.util.regex.*;
import jassimp.*;

public class AkiyamaGrabReturnProbe {
 public static void main(String[]args)throws Exception{
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
  Object body=LimbImpactProbe.process("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x",null);
  for(var c:GrabBlendProbe.type("zombie.core.skinnedmodel.model.SkinningData").getConstructors())if(c.getParameterCount()==6)GrabBlendProbe.rig=c.newInstance(LimbImpactProbe.field(body,"clips"),LimbImpactProbe.field(body,"bindPose"),LimbImpactProbe.field(body,"invBindPose"),LimbImpactProbe.field(body,"skinOffsetMatrices"),LimbImpactProbe.field(body,"skeletonHierarchy"),LimbImpactProbe.field(body,"boneIndices"));
  GrabBlendProbe.indices=(Map<String,Integer>)LimbImpactProbe.field(body,"boneIndices");int count=((List<?>)LimbImpactProbe.field(body,"skeletonHierarchy")).size(),checks=0;double leakage=0,step=0;
  Path mod=Path.of(args[0]),anims=mod.resolve("42/media/anims_X/Bob"),nodes=mod.resolve("42/media/AnimSets"),game=Path.of("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/anims_X/Bob");
  Matcher matcher=Pattern.compile("\\[\"returnAtMs\"\\]=([0-9.]+)").matcher(Files.readString(mod.resolve("42/media/lua/shared/ProjectYakuza/AkiyamaGrab.lua")));List<Float> times=new ArrayList<>();while(matcher.find())times.add(Float.parseFloat(matcher.group(1))/1000f);
  if(times.size()!=2)throw new AssertionError("Two original return markers required");
  var player=new GrabBlendProbe.Player(count);
  for(String role:new String[]{"","Victim"})for(int strike=1;strike<=2;strike++)for(String bone:new String[]{"Bip01_L_Hand","Bip01_R_Hand","Bip01_L_Foot","Bip01_R_Foot"}){
   double[] previous=null;
   for(int frame=0;frame<=28;frame++){
    float elapsed=frame/100f,weight=frame/28f;double[] reference=null;
    String prefix="ProjectYakuza_Akiyama_"+role,hit=prefix+String.format("GrabStrike%02d",strike),hold=prefix+"GrabHold",group=role.isEmpty()?"player/actions":"zombie/hitreaction";
    for(String base:new String[]{"Bob_Idle","Bob_Walk"}){
     player.add(game.resolve(base+".x"),null,0,1,0);player.add(anims.resolve(hit+".x"),nodes.resolve(group+"/"+hit+".xml"),times.get(strike-1)+elapsed,1-weight,1000);player.add(anims.resolve(hold+".x"),nodes.resolve(group+"/"+hold+".xml"),elapsed,weight,1000);
     double[] point=player.point(bone,new double[3]);if(reference==null)reference=point;else for(int k=0;k<3;k++)leakage=Math.max(leakage,Math.abs(reference[k]-point[k]));player.clear();checks++;
    }
    if(previous!=null){double distance=0;for(int k=0;k<3;k++)distance+=Math.pow(reference[k]-previous[k],2);step=Math.max(step,Math.sqrt(distance));}previous=reference;
   }
  }
  if(leakage>.00001||step>.18)throw new AssertionError("Native grab return discontinuity "+leakage+" "+step);
  Files.writeString(Path.of(args[1]),"{\"nativePoseChecks\":"+checks+",\"blendSeconds\":0.28,\"maximumBasePoseLeakage\":"+leakage+",\"maximumTenMillisecondLimbStep\":"+step+"}\n");
  System.out.println("PASS "+checks+" native actor/victim grab return poses; base leakage "+leakage+", maximum 10 ms limb step "+step);
 }
}
