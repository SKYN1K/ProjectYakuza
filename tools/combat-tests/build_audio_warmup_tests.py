from pathlib import Path
w=Path(__file__).parent;r=w.parents[1];m=r/'combat/ProjectYakuza/42/media/lua'
s=(w/'audio-warmup-test-fixture.lua').read_text()
for marker,path in [('SOUND_VARIETY','shared/ProjectYakuza/SoundVariety.lua'),('AUDIO_WARMUP','client/ProjectYakuza/AudioWarmup.lua')]:s=s.replace(marker,(m/path).read_text(encoding='utf-8'))
(w/'audio-warmup-tests.lua').write_text(s,encoding='utf-8')
