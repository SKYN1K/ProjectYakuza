require "ProjectYakuza/StyleUI"
require "ProjectYakuza/HeatUI"
local PY=ProjectYakuza
local base="media/textures/ProjectYakuza/AkiyamaHUD/"
PY.registerStyleUI("ProjectYakuza.akiyamaY5Heat",{render=function(c,state)
    local panel,p=c.panel,c.player
    panel:layout(p)
    if panel.setWidth then panel:setWidth(panel.layoutWidth)end
    local scale=panel.factor
    local hp=math.max(0,math.min(100,p:getBodyDamage():getOverallBodyHealth()))/100
    local heat=math.max(0,math.min(1,c.heat/100))
    local fill=c.texture(base.."2d_cf_life_gauge_life.png")
    local frame=c.texture(base.."2d_cf_life_gauge_life02.png")
    local tip=c.texture(base.."2d_cf_life_gauge_life_end.png")
    local energy=c.texture(base.."2d_cf_heat.png")
    local heatBegin=c.texture(base.."2d_cf_heat_begin.png")
    local heatEnd=c.texture(base.."2d_cf_heat_end.png")
    local emblem=c.texture(base.."2d_jm_life02_emblem.png")
    if not(fill and frame and tip and energy and heatBegin and heatEnd and emblem)then return true end
    for _,texture in ipairs({fill,frame,tip,energy,heatBegin,heatEnd,emblem})do if texture.isReady and not texture:isReady()then return true end end
    local x=PY.HeatUI.originX-64*PY.HeatUI.scale
    local y=PY.HeatUI.originY-79.4*PY.HeatUI.scale
    local start=x+48*scale
    local right=PY.HeatUI.originX+40*PY.HeatUI.scale+panel.healthBarWidth
    local w=right-start;local healthY=y+17*scale
    panel:drawRect(x-8*scale,y+7*scale,right-x+12*scale,35*scale,.72,.025,.03,.035)
    panel:drawTextureScaled(frame,start-scale,healthY-scale,w+2*scale,10*scale,1,1,1,1)
    panel:drawRect(start,healthY,w,8*scale,1,.035,.035,.035)
    if hp>0 then
        local filled=(w-2*scale)*hp;local cap=math.min(6*scale,filled)
        if filled>cap then panel:drawTextureScaled(fill,start+scale,healthY+scale,filled-cap,6*scale,1,1,1,1)end
        panel:drawTextureScaled(tip,start+scale+filled-cap,healthY+scale,cap,6*scale,1,1,.5,0)
    end
    if hp<.25 then panel:drawRect(start,healthY,w,8*scale,.24+.20*math.sin(c.time*9),1,.12,.04)end
    local hy=healthY+14*scale;local hw=w*.84
    panel:drawRect(start-scale,hy-scale,hw+2*scale,8*scale,1,.15,.22,.24)
    panel:drawRect(start,hy,hw,6*scale,1,.025,.045,.055)
    if heat>0 then
        local filled=hw*heat;local cap=math.min(6*scale,filled*.5)
        panel:drawTextureScaled(heatBegin,start,hy,cap,6*scale,1,.50,1,1)
        if filled>2*cap then panel:drawTextureScaled(energy,start+cap,hy,filled-2*cap,6*scale,1,.50,1,1)end
        panel:drawTextureScaled(heatEnd,start+filled-cap,hy,cap,6*scale,1,.50,1,1)
    end
    local segments=PY.HeatUI.heatSegments(c.heat,c.maxStocks*3)
    local gap=3*scale;local sw=(hw-gap*(#segments-1))/#segments;local sy=hy+10*scale
    for i,fraction in ipairs(segments)do
        local sx=start+(i-1)*(sw+gap)
        panel:drawRect(sx,sy,sw,3*scale,.8,.08,.16,.18)
        if fraction>0 then panel:drawTextureScaled(energy,sx,sy,sw*fraction,3*scale,1,.50,1,1)end
    end
    panel:drawTextureScaled(emblem,x,y,44*scale,44*scale,1,1,1,1)
    local manager=getTextManager and getTextManager()
    local textY=y+51*scale;local fontScale=scale*.9
    local labels={{"Str",1,.85,.35},{"Fcs",.45,.92,1},{"Spr",1,.40,.35}}
    local tx=start
    local widths={}
    for i,label in ipairs(labels)do widths[i]=(manager and manager.MeasureStringX and manager:MeasureStringX(UIFont.Small,label[1])or #label[1]*8)*.9*scale end
    local stripWidth=widths[1]+widths[2]+widths[3]+78*scale
    panel:drawRect(start-2*scale,textY-2*scale,stripWidth,20*scale,.72,.035,.04,.045)
    for i,label in ipairs(labels)do
        if manager and manager.DrawString and panel.getAbsoluteX then
            manager:DrawString(UIFont.Small,panel:getAbsoluteX()+tx,panel:getAbsoluteY()+textY,fontScale,label[1],.96,.96,.92,1)
        else panel:cooldownText(label[1],tx,textY,.96,.96,.92)end
        panel:drawRect(tx+widths[i]+4*scale,textY+9*scale,16*scale,2*scale,1,label[2],label[3],label[4])
        tx=tx+widths[i]+26*scale
    end
    panel.cooldownX=x;panel.cooldownY=y+84*scale
    panel:drawCooldowns(p)
    return true
end})
