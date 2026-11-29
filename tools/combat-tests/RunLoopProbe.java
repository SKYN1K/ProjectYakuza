import java.nio.file.*;
import java.util.*;
import jassimp.*;

public class RunLoopProbe {
 public static void main(String[]args)throws Exception{
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
  Object body=LimbImpactProbe.process("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x",null),rig=null;Class<?> skin=Class.forName("zombie.core.skinnedmodel.model.SkinningData");
  for(var c:skin.getConstructors())if(c.getParameterCount()==6)rig=c.newInstance(LimbImpactProbe.field(body,"clips"),LimbImpactProbe.field(body,"bindPose"),LimbImpactProbe.field(body,"invBindPose"),LimbImpactProbe.field(body,"skinOffsetMatrices"),LimbImpactProbe.field(body,"skeletonHierarchy"),LimbImpactProbe.field(body,"boneIndices"));
  Class<?> tt=Class.forName("zombie.core.skinnedmodel.animation.AnimationTrack"),axis=Class.forName("zombie.core.skinnedmodel.animation.BoneAxis"),vector=Class.forName("zombie.iso.Vector2");Object bone=skin.getMethod("getBone",String.class).invoke(rig,"Translation_Data");
  for(String file:args){
   Object imported=LimbImpactProbe.process(file,rig),clip=((Map<?,?>)LimbImpactProbe.field(imported,"clips")).values().iterator().next(),track=tt.getMethod("alloc").invoke(null),movement=vector.getConstructor().newInstance();
   tt.getMethod("startClip",clip.getClass(),boolean.class,float.class).invoke(track,clip,true,0f);tt.getMethod("setDeferredBone",bone.getClass(),axis).invoke(track,bone,Enum.valueOf((Class)axis,"Y"));tt.getMethod("setUseDeferredMovement",boolean.class).invoke(track,true);tt.getMethod("setUseDeferredRotation",boolean.class).invoke(track,false);tt.getMethod("setSpeedDelta",float.class).invoke(track,Path.of(file).getFileName().toString().contains("Sprint")?.768f:.832f);
   tt.getMethod("UpdateKeyframes",float.class).invoke(track,0f);double min=Double.MAX_VALUE,max=0;int zero=0;
   for(int i=0;i<600;i++){tt.getMethod("UpdateKeyframes",float.class).invoke(track,1f/60);tt.getMethod("getDeferredMovementDiff",vector).invoke(track,movement);double x=vector.getField("x").getFloat(movement),y=vector.getField("y").getFloat(movement),length=Math.hypot(x,y);min=Math.min(min,length);max=Math.max(max,length);if(length<.00001)zero++;}
   if(zero>0)throw new AssertionError("zero movement during native running loop "+file);
   System.out.println(Path.of(file).getFileName()+" min="+min+" max="+max+" zero="+zero);
  }
 }
}
