require "ProjectYakuza/StyleUI"
require "ProjectYakuza/HeatUI"
local PY=ProjectYakuza
local base="media/textures/ProjectYakuza/AkiyamaHUD/"
PY.registerStyleUI("ProjectYakuza.akiyamaY5Heat",{render=function(c,state)
    local panel,p=c.panel,c.player
    panel:layout(p)
    local scale=panel.factor;local hp=math.max(0,math.min(100,p:getBodyDamage():getOverallBodyHealth()))/100
    local heat=math.max(0,math.min(1,c.heat/100))
    local fill=c.texture(base.."2d_cf_life_gauge_life2.png")
    local energy=c.texture(base.."2d_cf_heat.png")
    local emblem=c.texture(base.."2d_jm_life02_emblem.png")
    if not(fill and energy and emblem)then return true end
    for _,texture in ipairs({fill,energy,emblem})do if texture.isReady and not texture:isReady()then return true end end
    local x=PY.HeatUI.originX-64*PY.HeatUI.scale
    local y=PY.HeatUI.originY-79.4*PY.HeatUI.scale
    local start=x+24*scale;local w=panel.healthBarWidth+44*scale
    panel:drawRect(start-scale,y+7*scale,w+2*scale,9*scale,1,.38,.39,.40)
    panel:drawRect(start,y+8*scale,w,7*scale,1,.045,.04,.025)
    if hp>0 then panel:drawTextureScaled(fill,start,y+9*scale,w*hp,5*scale,1,1,1,1)end
    if hp<.25 then panel:drawRect(start,y+8*scale,w,7*scale,.24+.20*math.sin(c.time*9),1,.12,.04)end
    local hy=y+19*scale;local hw=w*.36
    panel:drawRect(start-scale,hy-scale,hw+2*scale,7*scale,1,.30,.34,.37)
    panel:drawRect(start,hy,hw,5*scale,1,.025,.045,.075)
    if heat>0 then panel:drawTextureScaled(energy,start,hy,hw*heat,5*scale,1,.38,.80,1)end
    local segments=PY.HeatUI.heatSegments(c.heat,c.maxStocks*3)
    local gap=3*scale;local sw=(hw-gap*(#segments-1))/#segments;local sy=hy+10*scale
    for i,fraction in ipairs(segments)do
        local sx=start+(i-1)*(sw+gap)
        panel:drawRect(sx-scale,sy-scale,sw+2*scale,6*scale,.95,.26,.39,.46)
        panel:drawRect(sx,sy,sw,4*scale,1,.025,.055,.085)
        if fraction>0 then panel:drawTextureScaled(energy,sx,sy,sw*fraction,4*scale,1,.38,.80,1)end
    end
    panel:drawTextureScaled(emblem,x,y,26*scale,26*scale,1,1,.25,.20)
    local manager=getTextManager and getTextManager()
    local textY=y+39*scale
    if manager and manager.DrawString and panel.getAbsoluteX then
        local tx=panel:getAbsoluteX()+start;local ty=panel:getAbsoluteY()+textY
        local fontScale=scale*.8
        for _,label in ipairs({{"Strength",1,.87,.42},{"Focus",.44,.90,1},{"Spirit",1,.34,.30}})do
            manager:DrawString(UIFont.Small,tx,ty,fontScale,label[1],label[2],label[3],label[4],1)
            tx=tx+(manager:MeasureStringX(UIFont.Small,label[1])+9)*fontScale
        end
    else panel:cooldownText("Strength - Focus - Spirit",start,textY,.85,.90,.95)end
    panel.cooldownX=x;panel.cooldownY=y+67*scale;panel.cooldownWidth=w+24*scale
    panel:drawCooldowns(p)
    return true
end})
