require "ProjectYakuza/StyleUI"
require "ProjectYakuza/HeatUI"
local PY=ProjectYakuza
local base="media/textures/ProjectYakuza/AkiyamaHUD/"
PY.registerStyleUI("ProjectYakuza.akiyamaY5Heat",{render=function(c,state)
    local panel,p=c.panel,c.player
    panel:layout(p)
    if panel.setWidth then panel:setWidth(panel.layoutWidth)end
    local scale=panel.factor;local hp=math.max(0,math.min(100,p:getBodyDamage():getOverallBodyHealth()))/100
    local heat=math.max(0,math.min(1,c.heat/100))
    local fill=c.texture(base.."2d_cf_life_gauge_life2.png")
    local energy=c.texture(base.."2d_cf_heat.png")
    local emblem=c.texture(base.."2d_jm_life02_emblem.png")
    if not(fill and energy and emblem)then return true end
    for _,texture in ipairs({fill,energy,emblem})do if texture.isReady and not texture:isReady()then return true end end
    local x=PY.HeatUI.originX-64*PY.HeatUI.scale
    local y=PY.HeatUI.originY-79.4*PY.HeatUI.scale
    local start=PY.HeatUI.originX+40*PY.HeatUI.scale;local w=panel.healthBarWidth
    local healthY=PY.HeatUI.originY-32*PY.HeatUI.scale
    panel:drawRect(start-2*scale,healthY-2*scale,w+4*scale,22*scale,1,.38,.39,.40)
    panel:drawRect(start,healthY,w,18*scale,1,.045,.04,.025)
    if hp>0 then panel:drawTextureScaled(fill,start+scale,healthY+scale,(w-2*scale)*hp,16*scale,1,1,1,1)end
    if hp<.25 then panel:drawRect(start,healthY,w,18*scale,.24+.20*math.sin(c.time*9),1,.12,.04)end
    local hy=healthY+29*scale;local hw=w*.72
    panel:drawRect(start-scale,hy-scale,hw+2*scale,14*scale,1,.30,.34,.37)
    panel:drawRect(start,hy,hw,12*scale,1,.025,.045,.075)
    if heat>0 then panel:drawTextureScaled(energy,start,hy,hw*heat,12*scale,1,.38,.80,1)end
    local segments=PY.HeatUI.heatSegments(c.heat,c.maxStocks*3)
    local gap=4*scale;local sw=(hw-gap*(#segments-1))/#segments;local sy=hy+22*scale
    for i,fraction in ipairs(segments)do
        local sx=start+(i-1)*(sw+gap)
        panel:drawRect(sx-scale,sy-scale,sw+2*scale,12*scale,.95,.26,.39,.46)
        panel:drawRect(sx,sy,sw,10*scale,1,.025,.055,.085)
        if fraction>0 then panel:drawTextureScaled(energy,sx,sy,sw*fraction,10*scale,1,.38,.80,1)end
    end
    panel:drawTextureScaled(emblem,x,y,90*scale,90*scale,1,1,.25,.20)
    local manager=getTextManager and getTextManager()
    local textY=hy+46*scale
    if manager and manager.DrawString and panel.getAbsoluteX then
        local tx=panel:getAbsoluteX()+start;local ty=panel:getAbsoluteY()+textY
        local fontScale=scale*1.1
        for _,label in ipairs({{"Strength",1,.87,.42},{"Focus",.44,.90,1},{"Spirit",1,.34,.30}})do
            manager:DrawString(UIFont.Small,tx,ty,fontScale,label[1],label[2],label[3],label[4],1)
            tx=tx+(manager:MeasureStringX(UIFont.Small,label[1])+9)*fontScale
        end
    else panel:cooldownText("Strength - Focus - Spirit",start,textY,.85,.90,.95)end
    panel:drawCooldowns(p)
    return true
end})
