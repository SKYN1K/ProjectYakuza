from pathlib import Path
root=Path(__file__).resolve().parents[2]
code='require=function()end\nlocal render\nProjectYakuza={HeatUI={},registerStyleUI=function(id,provider)render=provider.render end}\n'
code+=(root/'combat/ProjectYakuzaAkiyama/42/media/lua/client/ProjectYakuza/AkiyamaHUD.lua').read_text()
code+='''
local count=0
for _,size in ipairs({{640,480},{1280,720},{1920,1080},{3840,2160}})do
 for _,requested in ipairs({.65,1,1.5,2})do
  local f=math.min(requested,(size[1]-24)/500,(size[2]-24)/320)
  local panel={factor=f,healthBarWidth=337.5*f}
  function panel:layout()ProjectYakuza.HeatUI.originX=110*f;ProjectYakuza.HeatUI.originY=100*f;ProjectYakuza.HeatUI.scale=.9*f end
  function panel:drawRect(x,y,w,h)assert(x>=0 and y>=0 and w>=0 and h>=0 and x+w<size[1]and y+h<size[2]);count=count+1 end
  function panel:drawTextureScaled(t,x,y,w,h)assert(t and x>=0 and y>=0 and x+w<size[1]and y+h<size[2]);count=count+1 end
  function panel:cooldownText(t,x,y)assert(x<size[1]and y<size[2]);count=count+1 end
  function panel:drawCooldowns()assert(math.abs(self.cooldownX-52.4*f)<.001 and self.cooldownY>75*f);count=count+1 end
  local p={getBodyDamage=function()return{getOverallBodyHealth=function()return 75 end}end}
  local c={panel=panel,player=p,heat=66,maxStocks=3,time=0,texture=function()return{isReady=function()return true end}end}
  assert(render(c,{})==true)
  c.texture=function()return nil end;assert(render(c,{})==true)
 end
end
return 'PASS '..count..' original Y5 HUD geometry, shared Kiryu anchor, cooldown spacing, scale combinations and pending-texture guards'
'''
(Path(__file__).parent/'akiyama-hud-tests.lua').write_text(code)
