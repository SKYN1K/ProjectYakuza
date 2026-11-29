public class VoiceContextProbe {
 public static void main(String[]args)throws Exception{
  Class<?> emitter=Class.forName("zombie.audio.BaseSoundEmitter");
  emitter.getMethod("isPlaying",String.class);emitter.getMethod("stopSoundByName",String.class);
  System.out.println("PASS native name-scoped emitter query/stop API for relief-voice suppression; no audio played");
 }
}
