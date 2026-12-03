import java.nio.file.*;
import java.util.*;
import jassimp.*;
import org.lwjgl.util.vector.Matrix4f;
public class AkiyamaMovingProbe {
 static Matrix4f matrix(GrabBlendProbe.Player p,String name)throws Exception{return new Matrix4f((Matrix4f)p.ap.getMethod("getModelTransformAt",int.class).invoke(p.player,GrabBlendProbe.indices.get(name)));}
 static Matrix4f relative(GrabBlendProbe.Player p,String name)throws Exception{return Matrix4f.mul(matrix(p,name),Matrix4f.invert(matrix(p,"Bip01_Spine"),null),null);}
 static double difference(Matrix4f a,Matrix4f b)throws Exception{double max=0;for(int r=0;r<4;r++)for(int c=0;c<4;c++)max=Math.max(max,Math.abs(LimbImpactProbe.component(a,"m"+r+c)-LimbImpactProbe.component(b,"m"+r+c)));return max;}
 public static void main(String[] args)throws Exception{
 Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load("F:/SteamLibrary/steamapps/common/ProjectZomboid/jassimp64.dll");}});
 Object body=LimbImpactProbe.process("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/models_X/Skinned/MaleBody.x",null);
 for(var c:GrabBlendProbe.type("zombie.core.skinnedmodel.model.SkinningData").getConstructors())if(c.getParameterCount()==6)GrabBlendProbe.rig=c.newInstance(LimbImpactProbe.field(body,"clips"),LimbImpactProbe.field(body,"bindPose"),LimbImpactProbe.field(body,"invBindPose"),LimbImpactProbe.field(body,"skinOffsetMatrices"),LimbImpactProbe.field(body,"skeletonHierarchy"),LimbImpactProbe.field(body,"boneIndices"));
 GrabBlendProbe.indices=(Map<String,Integer>)LimbImpactProbe.field(body,"boneIndices");var p=new GrabBlendProbe.Player(GrabBlendProbe.indices.size());Path mod=Path.of(args[0]),game=Path.of("F:/SteamLibrary/steamapps/common/ProjectZomboid/media/anims_X/Bob");int checks=0;double worst=0,minTravel=10;
 for(String family:new String[]{"Bat","Knife","Blade"}){
 String idle="ProjectYakuza_Akiyama_"+family+"Idle";Path clip=mod.resolve("42/media/anims_X/Bob/"+idle+".x"),node=mod.resolve("42/media/AnimSets/player/aim-strafe/"+idle+"_Strafe.xml"),stationary=mod.resolve("42/media/AnimSets/player/aim/"+idle+".xml");
 var type=GrabBlendProbe.type("zombie.core.skinnedmodel.advancedanimation.AnimNode");var state=GrabBlendProbe.type("zombie.core.skinnedmodel.advancedanimation.AnimState");var varsType=GrabBlendProbe.type("zombie.core.skinnedmodel.advancedanimation.AnimationVariableSource");var source=GrabBlendProbe.type("zombie.core.skinnedmodel.advancedanimation.IAnimationVariableSource");Object st=state.getConstructor().newInstance(),vars=varsType.getConstructor().newInstance();state.getMethod("addNode",type).invoke(st,type.getMethod("Parse",String.class).invoke(null,stationary.toString()));var set=varsType.getMethod("setVariable",String.class,String.class);for(String[] v:new String[][]{{"ProjectYakuzaStyle","akiyama_y5"},{"ProjectYakuzaWeaponProfile",family.toLowerCase().equals("blade")?"blade":family.toLowerCase()},{"ProjectYakuzaActive","true"},{"Aim","true"},{"isMoving","true"}})set.invoke(vars,v[0],v[1]);
 if(!((List<?>)state.getMethod("getAnimNodes",source,List.class).invoke(st,vars,new ArrayList<>())).isEmpty())throw new AssertionError("stationary stance selected during motion "+family);
 double travel=0;double[] first=null;
 for(int frame=0;frame<=30;frame++){
 float time=frame/30f;Path walk=game.resolve(family.equals("Knife")?"Bob_WalkAim1Hand.x":"Bob_WalkAimBat.x");p.add(walk,null,time,1,family.equals("Knife")?0:4);p.point("Bip01_L_Foot",new double[3]);Map<String,Matrix4f> ref=new HashMap<>();for(String n:new String[]{"Bip01_L_Thigh","Bip01_L_Calf","Bip01_L_Foot","Bip01_R_Thigh","Bip01_R_Calf","Bip01_R_Foot"})ref.put(n,relative(p,n));p.clear();
 p.add(walk,null,time,1,family.equals("Knife")?0:4);p.add(clip,node,time,1,4);double[] foot=p.point("Bip01_L_Foot",new double[3]);if(first==null)first=foot;else{double sum=0;for(int i=0;i<3;i++)sum+=Math.pow(foot[i]-first[i],2);travel=Math.max(travel,Math.sqrt(sum));}
 for(var e:ref.entrySet()){float weight=((Number)p.tt.getMethod("getBoneWeight",int.class).invoke(p.live.get(1),GrabBlendProbe.indices.get(e.getKey()))).floatValue();if(weight!=0)throw new AssertionError("moving stance masks leg "+e.getKey());double error=difference(relative(p,e.getKey()),e.getValue());worst=Math.max(worst,error);if(error>.00001)throw new AssertionError("moving stance changes native gait "+family+" "+e.getKey()+" "+error);checks++;}
 if(args.length>1&&(frame==0||frame==8||frame==16||frame==24)){var out=new StringBuilder("{");boolean firstBone=true;for(var e:GrabBlendProbe.indices.entrySet()){if(!firstBone)out.append(',');firstBone=false;Matrix4f m=matrix(p,e.getKey());out.append('"').append(e.getKey()).append("\":[");for(int r=0;r<4;r++){if(r>0)out.append(',');out.append('[');for(int c=0;c<4;c++){if(c>0)out.append(',');out.append(LimbImpactProbe.component(m,"m"+r+c));}out.append(']');}out.append(']');}out.append('}');Files.writeString(Path.of(args[1]).resolve(family+"-walk-"+frame+".json"),out.toString());}
 p.clear();
 }
 if(travel<.1)throw new AssertionError("frozen moving foot "+family+" "+travel);minTravel=Math.min(minTravel,travel);System.out.println("PASS "+family+" moving foot travel="+travel);
 }
 System.out.println("PASS "+checks+" native moving gait matrices, stationary selector exclusion, XML priority4, zero leg mask; max native gait error="+worst+", minimum foot travel="+minTravel);
 }
}
