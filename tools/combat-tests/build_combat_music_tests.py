from pathlib import Path
import re
w=Path(__file__).parent;r=w.parents[1]
style=(r/'combat/ProjectYakuzaAkiyama/42/media/lua/shared/ProjectYakuza/Styles/Akiyama.lua').read_text(encoding='utf-8')
playlist=re.search(r'music=(.*?),sounds=',style)[1]
code=(w/'combat-music-test-fixture.lua').read_text().replace('AKIYAMA_PLAYLIST',playlist)
code=code.replace('COMBAT_MUSIC_MODULE',(r/'combat/ProjectYakuza/42/media/lua/client/ProjectYakuza/CombatMusic.lua').read_text(encoding='utf-8'))
(w/'combat-music-tests.lua').write_text(code,encoding='utf-8')
