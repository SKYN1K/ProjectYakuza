from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]
style=(root/'combat/ProjectYakuzaAkiyama/42/media/lua/shared/ProjectYakuza/Styles/Akiyama.lua').read_text(encoding='utf-8')
healthLength=float(re.search(r'hudHealthLength=([.0-9]+)',style)[1])
styleScale=float(re.search(r'heatHud="yakuza5",hudScale=([.0-9]+)',style)[1])
code='require=function()end\nUIFont={Small=1,Medium=2,SdfBoldItalic=3}\nlocal render\nlocal requestedScale,screenWidth,screenHeight,styleScale=1,1920,1080,1\ngetPlayerScreenWidth=function()return screenWidth end\ngetPlayerScreenHeight=function()return screenHeight end\nlocal manager={MeasureStringX=function(self,font,text)return #text*17 end,getFontHeight=function()return 16 end}\ngetTextManager=function()return manager end\nProjectYakuza={HeatUI={healthLength=421.875},Heat={rules=function()return{maxStocks=3}end},HUDSettings={scale=function()return requestedScale end},getPlayerStyle=function()return{hudScale=styleScale,hudHealthLength=421.875}end,registerStyleUI=function(id,provider)render=provider.render end}\n'
heat=(root/'combat/ProjectYakuza/42/media/lua/client/ProjectYakuza/HeatUI.lua').read_text()
code=code.replace('styleScale=1,1920,1080,1','styleScale=1,1920,1080,'+str(styleScale)).replace('hudHealthLength=421.875','hudHealthLength='+str(healthLength))
code+='do local H=ProjectYakuza.HeatUI\nfunction H.heatSegments'+heat.split('function H.heatSegments',1)[1].split('function H.loadAssets',1)[0]+'\nfunction H:layout'+heat.split('function H:layout',1)[1].split('function H:cooldownText',1)[0]+'end\n'
code+=(root/'combat/ProjectYakuzaAkiyama/42/media/lua/client/ProjectYakuza/AkiyamaHUD.lua').read_text(encoding='utf-8')
code+='\n'+(Path(__file__).parent/'akiyama-hud-test-fixture.lua').read_text(encoding='utf-8')
(Path(__file__).parent/'akiyama-hud-tests.lua').write_text(code,encoding='utf-8',newline='\n')
