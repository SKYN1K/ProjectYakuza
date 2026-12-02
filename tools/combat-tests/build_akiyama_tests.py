from pathlib import Path
import runpy
from fixture_markers import fixture_marker,module_source
root=Path(__file__).resolve().parents[2];work=Path(__file__).parent;core=root/'combat/ProjectYakuza/42/media/lua';addon=root/'combat/ProjectYakuzaAkiyama/42/media/lua'
source=(work/'weapon-test-fixture.lua').read_text().split('local W=PY.Weapons;')[0]
for marker,path in [('REGISTRY','shared/ProjectYakuza/Registry.lua'),('WEAPONS','shared/ProjectYakuza/Weapons.lua'),('COMBO','shared/ProjectYakuza/Combo.lua'),('STYLE','shared/ProjectYakuza/Styles/DragonOfDojima.lua'),('BINDINGS','shared/ProjectYakuza/Bindings.lua'),('HEAT','shared/ProjectYakuza/Heat.lua'),('RUNTIME','client/ProjectYakuza/Runtime.lua'),('QUICKSTEPS','client/ProjectYakuza/Quicksteps.lua'),('MULTIHIT','client/ProjectYakuza/MultiHit.lua')]:
    source=source.replace(fixture_marker(marker),'do local result=(function()\n'+module_source(core/path)+'\nend)()end\n')
menu=(core/'client/ProjectYakuza/Menu.lua').read_text().split('local function disable')[0]
source=source.replace(fixture_marker('MENU_EQUIP'),'do\n'+menu+'\nend\n')
source+='\nlocal baseline=PY.getStyle("dragon_of_dojima")\nPY.NetworkCatalog={}\n'
for path in [core/'shared/ProjectYakuza/FinisherChains.lua',core/'shared/ProjectYakuza/StyleViews.lua',core/'shared/ProjectYakuza/Juggling.lua',core/'shared/ProjectYakuza/NetworkExtensions.lua',core/'shared/ProjectYakuza/NetworkProtocol.lua',core/'shared/ProjectYakuza/SoundVariety.lua',addon/'shared/ProjectYakuza/AkiyamaMoves.lua',addon/'shared/ProjectYakuza/AkiyamaGrab.lua',addon/'shared/ProjectYakuza/AkiyamaHeatPaths.lua',addon/'shared/ProjectYakuza/AkiyamaWallHeatPaths.lua',addon/'shared/ProjectYakuza/AkiyamaHeatActions.lua',addon/'shared/ProjectYakuza/Styles/Akiyama.lua',addon/'shared/ProjectYakuza/AkiyamaWeapons.lua',core/'shared/ProjectYakuza/GrabRules.lua',core/'shared/ProjectYakuza/AerialCombat.lua',addon/'shared/ProjectYakuza/AkiyamaCombat.lua',addon/'shared/ProjectYakuza_Akiyama_Network.lua']:
    source+='do local result=(function()\n'+path.read_text(encoding='utf-8')+'\nend)()end\n'
source+='do\n'+(core/'shared/ProjectYakuza/StyleSlots.lua').read_text(encoding='utf-8')+'\nend\n'
source+='do\n'+(core/'client/ProjectYakuza/RunningAttacks.lua').read_text(encoding='utf-8')+'\nend\n'
source+='do\n'+(core/'shared/ProjectYakuza/TauntReactions.lua').read_text()+'\nend\n'
source+=(work/'akiyama-test-fixture.lua').read_text()
(work/'akiyama-tests.lua').write_text(source,encoding='utf-8')
print('Built production Akiyama/core/Kahlua lifecycle fixture')
runpy.run_path(str(work/'build_mp_tests.py'))
mp=(work/'mp-tests.lua').read_text(encoding='utf-8').rsplit("return 'PASS '",1)[0]
for path in [core/'shared/ProjectYakuza/FinisherChains.lua',core/'shared/ProjectYakuza/StyleViews.lua',core/'shared/ProjectYakuza/NetworkExtensions.lua',core/'shared/ProjectYakuza/SoundVariety.lua',addon/'shared/ProjectYakuza/AkiyamaMoves.lua',addon/'shared/ProjectYakuza/AkiyamaGrab.lua',addon/'shared/ProjectYakuza/AkiyamaHeatPaths.lua',addon/'shared/ProjectYakuza/AkiyamaWallHeatPaths.lua',addon/'shared/ProjectYakuza/AkiyamaHeatActions.lua',addon/'shared/ProjectYakuza/Styles/Akiyama.lua',addon/'shared/ProjectYakuza/AkiyamaWeapons.lua',core/'shared/ProjectYakuza/AerialCombat.lua',addon/'shared/ProjectYakuza/AkiyamaCombat.lua',addon/'shared/ProjectYakuza_Akiyama_Network.lua']:
    mp+='do local result=(function()\n'+path.read_text(encoding='utf-8')+'\nend)()end\n'
mp+=(work/'akiyama-mp-test-fixture.lua').read_text()
(work/'akiyama-mp-tests.lua').write_text(mp,encoding='utf-8')
print('Built production server/add-on authority fixture')
