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
code+='''local inventory,loot
getPlayerInventory=function()return inventory end;getPlayerLoot=function()return loot end
local function window(x,y,w,h,collapsed)
 return{isVisible=function()return true end,getAbsoluteX=function()return x end,getAbsoluteY=function()return y end,getWidth=function()return w end,getHeight=function()return h end,isCollapsed=collapsed,titleBarHeight=function()return 24 end}
end
local p={getPlayerNum=function()return 0 end}
local panel={layout=H.layout,setX=function(self,x)self.x=x end,setY=function(self,y)self.y=y end}
for _,size in ipairs({{640,480},{1280,720},{1920,1080}})do
 sw,sh=size[1],size[2];left=0;inventory=nil;loot=nil;panel:layout(p)
 check(not panel.inventoryHidden and panel.x==12 and panel.y==12,'empty inventory restores the top-left HUD')
 inventory=window(0,0,sw*.5,180);loot=window(sw*.5,0,sw*.5,180);panel:layout(p)
 check(not panel.inventoryHidden and panel.y>=188,'HUD fits below two open inventory windows')
 check(panel.x+panel.layoutWidth<=sw-12 and panel.y+panel.layoutHeight<=sh-12,'moved HUD remains inside viewport')
 inventory=window(0,0,sw,300,true);loot=nil;panel:layout(p)
 check(not panel.inventoryHidden and panel.y>=32 and panel.y<180,'collapsed inventory reserves only its title bar')
 inventory=window(0,0,sw,sh);panel:layout(p)
 check(panel.inventoryHidden,'a full-screen inventory temporarily hides the obstructed HUD')
 inventory=nil;panel:layout(p);check(not panel.inventoryHidden and panel.x==12 and panel.y==12,'closing inventory restores the HUD')
end
left=1280;sw=1280;sh=720;inventory=window(left,0,640,180);loot=window(left+640,0,640,180);panel:layout(p)
check(not panel.inventoryHidden and panel.x>=left+12 and panel.x+panel.layoutWidth<=left+sw-12 and panel.y>=188,'split-screen uses absolute inventory bounds within its own viewport')
return 'PASS '..checks..' production inventory/loot avoidance, collapsed/full-screen windows, restoration and split-screen checks'
'''
(work/'hud-inventory-tests.lua').write_text(code,encoding='utf-8',newline='\n')
