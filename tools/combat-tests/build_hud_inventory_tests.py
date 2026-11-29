from pathlib import Path

root=Path(__file__).resolve().parents[2];work=Path(__file__).parent
source=(root/'combat/ProjectYakuza/42/media/lua/client/ProjectYakuza/HeatUI.lua').read_text(encoding='utf-8')
code='''local checks=0
local function check(value,message)checks=checks+1;assert(value,message)end
local sw,sh,left=1280,720,0
getPlayerScreenWidth=function()return sw end;getPlayerScreenHeight=function()return sh end
getPlayerScreenLeft=function()return left end;getPlayerScreenTop=function()return 0 end
UIFont={Small=1}
ProjectYakuza={HUDSettings={scale=function()return 1 end},Heat={rules=function()return{maxStocks=3}end},getPlayerStyle=function()return{hudScale=.81,hudHealthLength=527.34375}end}
local H={healthLength=421.875}
'''
code+='function H:layout'+source.split('function H:layout',1)[1].split('function H:cooldownText',1)[0]
code+="local calls={}\n"
code+='function H.create'+source.split('function H.create',1)[1].split('function H.activate',1)[0]
code+='''ProjectYakuza.getPlayerStyle=function()return{hudScale=.81,hudHealthLength=527.34375,hudOffsetY=-16}end
local p={getPlayerNum=function()return 0 end}
local panel={layout=H.layout,setX=function(self,x)self.x=x end,setY=function(self,y)self.y=y end}
getPlayerInventory=function()error('HUD must not query or avoid inventory bounds')end
getPlayerLoot=function()error('HUD must not query or avoid loot bounds')end
for _,size in ipairs({{320,240},{640,480},{1280,720},{1920,1080},{3840,2160}})do
 sw,sh=size[1],size[2]
 for _,offset in ipairs({0,sw})do
  left=offset;panel:layout(p)
  check(math.abs(H.originY-84*panel.factor)<.00001,'Dragon frame and cooldown origin move upward together')
  local shift=math.max(0,math.min(20*panel.factor,sw-24-panel.layoutWidth))
  check(math.abs(panel.x-left-12-shift)<.00001 and panel.y==12,'HUD shifts right with scale and remains pinned behind inventory')
  check(panel.x+panel.layoutWidth<=left+sw-12.0001+.001 and panel.y+panel.layoutHeight<=sh-12+.001,'scaled HUD remains inside its viewport')
 end
end
H.loadAssets=function()end
ProjectYakuza.StyleUI={renderOnly=function()calls[#calls+1]='renderOnly'end}
function H:new()return self end
for _,name in ipairs({'initialise','setWantMouseEvents','addToUIManager','setAlwaysOnTop','backMost'})do
 H[name]=function(self,value)calls[#calls+1]=name;if name=='setAlwaysOnTop'then check(value==false,'HUD is not an always-on-top window')end end
end
H.create();check(calls[#calls]=='backMost','HUD moves behind inventory after registration')
local count=#calls;H.create();check(#calls==count,'HUD registration and layer insertion occur once')
return 'PASS '..checks..' pinned viewport HUD, native back-most registration and no inventory-driven layout changes'
'''
(work/'hud-inventory-tests.lua').write_text(code,encoding='utf-8',newline='\n')
