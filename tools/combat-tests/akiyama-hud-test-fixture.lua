local count=0
local additive=true
SpriteRenderer={instance={setDoAdditive=function(self,value)additive=value end}}
for _,size in ipairs({{320,240},{640,480},{960,540},{1280,720},{1920,1080},{2560,1080},{3840,2160}})do
 for _,requested in ipairs({.5,.65,1,1.5,2})do
  requestedScale=requested;screenWidth,screenHeight=size[1],size[2]
  local panel={layout=ProjectYakuza.HeatUI.layout}
  local emblem,rows,blocks,flames,plates={}, {}, {}, {}, {}
  local function onPlate(x,y,w,h)
   for _,plate in pairs(plates)do
    if x>=plate.x-.001 and y>=plate.y-.001 and x+w<=plate.right+.001 and y+h<=plate.bottom+.001 then return true end
   end
   return false
  end
  local function bounds(x,y,w,h)
   assert(not additive and x==x and y==y and w==w and h==h and x>=0 and y>=0 and w>=0 and h>0)
   assert(x+w+12<=size[1] and y+h+12<=size[2]);count=count+1
  end
  function panel:drawRect(x,y,w,h,a,r,g,b)
   bounds(x,y,w,h)
   if r==.025 and g==.03 and b==.03 then
    local key=tostring(y)..':'..tostring(h)
    local plate=plates[key]or{x=x,y=y,right=x+w,bottom=y+h}
    plate.x=math.min(plate.x,x);plate.right=math.max(plate.right,x+w);plates[key]=plate
   end
   if r==.98 and g==.84 and b==.27 or r==.40 and g==.86 and b==.95 or r==.92 and g==.29 and b==.26 then assert(onPlate(x,y,w,h),'stat strips fit their background')end
  end
  function panel:drawTextureScaled(t,x,y,w,h,a,r,g,b)
   bounds(x,y,w,h)
   if t.name:find('emblem',1,true)then emblem={x=x,y=y,w=w,h=h}end
   if not t.name:find('emblem',1,true)then assert(onPlate(x,y,w,h),'health and fire fit their background')end
   if t.name:find('ExtremeHeat_flame_',1,true)then
    assert(r<g and g<=b and a>0 and a<1)
    flames[#flames+1]={path=t.name,x=x,y=y,w=w,h=h}
   end
  end
  function panel:drawSubTexture(t,sx,sy,sw,sh,x,y,w,h)
   bounds(x,y,w,h)
   local atlas=t.name:find('OriginalY5Atlas',1,true)
   assert(sx>=0 and sy>=0 and sx+sw<=(atlas and 128 or 64)+.000001 and sy+sh<=(atlas and 128 or 16)+.000001,"source rectangle "..t.name.." "..tostring(sx)..","..tostring(sy)..","..tostring(sw)..","..tostring(sh))
   if not onPlate(x,y,w,h)then local info='';for _,o in pairs(plates)do info=info..' plate '..o.x..','..o.y..','..o.right..','..o.bottom end;assert(false,'Heat row '..x..','..y..','..w..','..h..info)end
   if not atlas then
    rows[#rows+1]={x=x,y=y,w=w,h=h}
    if sy==0 then blocks[#blocks+1]={x=x,y=y,w=w,h=h}end
   end
  end
  function panel:cooldownText(t,x,y)if self.cooldownY then assert(y+32*self.factor<self.cooldownY)end end
  function panel:drawCooldowns()
   local f=self.factor
   assert(math.abs(self.cooldownY-156.54*f)<.001)
   assert(self.cooldownX+self.cooldownWidth+12<=size[1])
   assert(self.cooldownY+2*(self.cooldownRowHeight+5*f)+12<=size[2])
  end
  local hp=75
  local p={getPlayerNum=function()return 0 end,getBodyDamage=function()return{getOverallBodyHealth=function()return hp end}end}
  local c={panel=panel,player=p,heat=100,maxStocks=3,time=0,texture=function(name)return{name=name,isReady=function()return true end}end}
  assert(render(c,{})==true)
  local f=panel.factor
  local ownScale=styleScale;styleScale=.9;panel:layout(p)
  assert(math.abs(f-panel.factor*.9)<.000001,'all HUD geometry uses ten-percent reduction at every resolution and shared scale')
  styleScale=ownScale;panel:layout(p)
  assert(emblem.w==math.floor(44*1.6*f+.5) and math.abs(panel.healthBarWidth-527.34375*f)<.001)
  assert(#blocks==7 and blocks[1].w>blocks[2].w*9 and math.abs(blocks[2].w-blocks[7].w)<.001,'main Heat block is long and extra blocks are equally short')
  assert(rows[1].x>=rows[2].x and rows[1].y<rows[2].y,'heat cuts slope upward to the right')
  assert(#flames>0 and #flames<=36,'bounded original flame tiles cover filled stocks')
  local original=flames[1].path;c.time=.1;flames={};render(c,{})
  assert(flames[1].path~=original,'original flame sequence animates on UI clock')
  local frozen=flames[1].path;flames={};render(c,{});assert(flames[1].path==frozen,'unchanged paused clock keeps flame frame stable')
  for _,value in ipairs({0,100/3,50,100})do
   c.heat=value;flames={};blocks={};render(c,{})
   if value==0 then assert(#flames==0 and #blocks==0,'empty heat never emits fire')end
   if value==100/3 then assert(#blocks==1,'first stock fills only long main block')end
   if value==50 then assert(#blocks==3,'partial second stock fills two small sections')end
   if value==100 then assert(#blocks==7,'all three stocks fill the long section and six small sections')end
  end
  for _,health in ipairs({0,1,24,100})do
   hp=health
   for _,heat in ipairs({0,1,33,66,100})do c.heat=heat;assert(render(c,{})==true)end
  end
  c.texture=function(name)return{name=name,isReady=function()return not name:find('ExtremeHeat_flame_',1,true)end}end
  flames={};assert(render(c,{})and #flames==0,'pending flame texture does not hide the gauge or draw errors')
  c.texture=function()return nil end;assert(render(c,{})==true)
 end
end
return 'PASS '..count..' ten-percent HUD reduction, Heat/fire/stat background containment, partial stocks and pause across 35 viewport/scale combinations'
