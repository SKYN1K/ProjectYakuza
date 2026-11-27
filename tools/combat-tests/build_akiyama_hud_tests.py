from pathlib import Path
root=Path(__file__).resolve().parents[2]
code='''require=function()end
local render
local requestedScale,screenWidth,screenHeight,styleScale=1,1920,1080,.85
getPlayerScreenWidth=function()return screenWidth end
getPlayerScreenHeight=function()return screenHeight end
ProjectYakuza={HeatUI={healthLength=337.5},Heat={rules=function()return{maxStocks=3}end},HUDSettings={scale=function()return requestedScale end},getPlayerStyle=function()return{hudScale=styleScale}end,registerStyleUI=function(id,provider)render=provider.render end}
'''
heat=(root/'combat/ProjectYakuza/42/media/lua/client/ProjectYakuza/HeatUI.lua').read_text()
code+='do local H=ProjectYakuza.HeatUI\nfunction H.heatSegments'+heat.split('function H.heatSegments',1)[1].split('function H.loadAssets',1)[0]+'\nfunction H:layout'+heat.split('function H:layout',1)[1].split('function H:cooldownText',1)[0]+'end\n'
code+=(root/'combat/ProjectYakuzaAkiyama/42/media/lua/client/ProjectYakuza/AkiyamaHUD.lua').read_text()
code+='''
local count=0
for _,value in ipairs({0,5,11.111111111,33.333333333,66.666666667,100,150,-10})do
 local segments=ProjectYakuza.HeatUI.heatSegments(value,9);local sum=0
 assert(#segments==9)
 for _,fraction in ipairs(segments)do assert(fraction>=0 and fraction<=1);sum=sum+fraction end
 assert(math.abs(sum-math.max(0,math.min(100,value))*9/100)<.00001);count=count+1
end
for _,size in ipairs({{320,240},{640,480},{960,540},{1280,720},{1920,1080},{2560,1080},{3840,2160}})do
 for _,requested in ipairs({.5,.65,1,1.5,2})do
  requestedScale=requested;screenWidth,screenHeight=size[1],size[2]
  local panel={layout=ProjectYakuza.HeatUI.layout}
  local rectangles,emblem,frame,labelBottom={},nil,nil,0
  function panel:drawRect(x,y,w,h)assert(x>=0 and y>=0 and w>=0 and h>=0 and x+w+12<=size[1]and y+h+12<=size[2]);rectangles[#rectangles+1]={x=x,y=y,w=w,h=h};count=count+1 end
  function panel:drawTextureScaled(t,x,y,w,h)
   assert(t and x>=0 and y>=0 and x+w+12<=size[1]and y+h+12<=size[2]);count=count+1
   if t.name:find('emblem',1,true)then emblem={x=x,y=y,w=w,h=h}end
   if t.name:find('life_gauge_life02',1,true)then frame={x=x,y=y,w=w,h=h}end
  end
  function panel:cooldownText(t,x,y)assert(x<size[1]and y<size[2]);labelBottom=y+18*self.factor;count=count+1 end
  function panel:drawCooldowns()
   local f=self.factor
   assert(math.abs(self.cooldownX-52.4*f)<.001 and math.abs(self.cooldownY-112.54*f)<.001)
   assert(labelBottom+12*f<self.cooldownY)
   assert(self.cooldownX+self.cooldownWidth+12<=size[1])
   assert(self.cooldownY+2*(self.cooldownRowHeight+5*f)+12<=size[2])
   count=count+1
  end
  local p={getPlayerNum=function()return 0 end,getBodyDamage=function()return{getOverallBodyHealth=function()return 75 end}end}
  local c={panel=panel,player=p,heat=66,maxStocks=3,time=0,texture=function(name)return{name=name,isReady=function()return true end}end}
  assert(render(c,{})==true)
  local f=panel.factor
  assert(math.abs(frame.x-(100.4-1)*f)<.001 and math.abs(frame.y-(45.54-1)*f)<.001)
  assert(math.abs(frame.w-(383.1+2)*f)<.001 and math.abs(frame.h-10*f)<.001)
  assert(emblem and math.abs(emblem.w-44*f)<.001 and math.abs(emblem.x-52.4*f)<.001)
  assert(labelBottom>95*f and labelBottom<100*f)
  for _,health in ipairs({0,1,24,100})do
   p.getBodyDamage=function()return{getOverallBodyHealth=function()return health end}end
   for _,heat in ipairs({0,1,100})do c.heat=heat;assert(render(c,{})==true)end
  end
  local originalFactor=f;styleScale=1;ProjectYakuza.Heat.rules=function()return{maxStocks=6}end;panel:layout(p)
  assert(math.abs(originalFactor/panel.factor-.85)<.00001)
  styleScale=.85;ProjectYakuza.Heat.rules=function()return{maxStocks=3}end
  c.texture=function()return nil end;assert(render(c,{})==true)
 end
end
return 'PASS '..count..' Y5 HUD geometry using the real core layout, 15 percent shrink even at viewport limits, compact Y5 bars/abbreviations, 35 viewport/scale combinations and pending-texture guards'
'''
(Path(__file__).parent/'akiyama-hud-tests.lua').write_text(code)
