from pathlib import Path
import subprocess,sys

root=Path(__file__).resolve().parents[2];w=Path(__file__).parent;core=root/'combat/ProjectYakuza/42/media/lua';addon=root/'combat/ProjectYakuzaAkiyama/42/media/lua'
subprocess.run([sys.executable,str(w/'build_heat_rush_tests.py')],check=True)
subprocess.run([sys.executable,str(w/'build_akiyama_tests.py')],check=True)
source=(w/'heat-rush-tests.lua').read_text().rsplit("return true,'PASS ",1)[0]
for path in [core/'shared/ProjectYakuza/FinisherChains.lua',core/'shared/ProjectYakuza/StyleViews.lua',core/'shared/ProjectYakuza/SoundVariety.lua',addon/'shared/ProjectYakuza/AkiyamaMoves.lua',addon/'shared/ProjectYakuza/AkiyamaGrab.lua',addon/'shared/ProjectYakuza/AkiyamaHeatPaths.lua',addon/'shared/ProjectYakuza/AkiyamaWallHeatPaths.lua',addon/'shared/ProjectYakuza/AkiyamaHeatActions.lua',addon/'shared/ProjectYakuza/Styles/Akiyama.lua',addon/'shared/ProjectYakuza/AkiyamaWeapons.lua']:
    source+='\ndo\n'+path.read_text()+'\nend\n'
fixture='return (function()\n'+(w/'akiyama-heat-test-fixture.lua').read_text()+'\nend)()\n';(w/'akiyama-heat-tests.lua').write_text(source+'\n'+fixture)
mp=(w/'akiyama-mp-tests.lua').read_text().rsplit("return 'PASS ",1)[0];(w/'akiyama-heat-mp-tests.lua').write_text(mp+'\n'+fixture)

wall='return (function()\n'+(w/'akiyama-wall-heat-test-fixture.lua').read_text()+'\nend)()\n'
(w/'akiyama-wall-heat-tests.lua').write_text(source+'\n'+wall)
(w/'akiyama-wall-heat-mp-tests.lua').write_text(mp+'\n'+wall)
