require "ProjectYakuza/Runtime"
require "ProjectYakuza/StyleUI"
require "ProjectYakuza/LowHealthFeedback"
require "ISUI/ISPanel"
local ProjectYakuza=ProjectYakuza
local H=ISPanel:derive("ProjectYakuzaHeatGauge")
ProjectYakuza.HeatUI=H
H.scale=.9
H.originX=110
H.originY=100
H.healthLength=421.875
H.glowColor={0.35,0.75,1}
H.extremeGlowColor={.52,.22,1}
function H.heatSegments(heat,count)
    local total=math.max(0,math.min(100,tonumber(heat)or 0))*count/100
    local segments={}
    for i=1,count do segments[i]=math.max(0,math.min(1,total-i+1))end
    return segments
end
function H.loadAssets()
    if H.assets then return H.assets end
    local base="media/textures/ProjectYakuza/HeatHUD/"
    local a={atlas=getTexture(base.."OriginalDragonAtlas.png"),combat=getTexture(base.."OriginalCombatAtlas.png"),healthFrame=getTexture(base.."BarFrame.png"),healthEmpty=getTexture(base.."BarEmpty.png")}

    a.body={121,160,118,138};a.head={130,38,129,121}
    a.glass={266,1,68,68};a.core={266,72,68,68}
    a.stockGlass={76,0,37,37};a.stockRing={0,0,37,37}
    a.connector={339,63,77,62};a.tail={416,63,92,62}
    a.kanji={205,36,68,68}

    a.extremeBody={0,160,118,138};a.extremeHead={0,38,129,121}
    a.extremeRing={38,0,37,37};a.extremeGlass={114,0,37,37}
    a.extremeConnector={339,0,77,62};a.extremeTail={416,0,92,62}
    H.assets=a
    return a
end
function H:drawOriginal(region,x,y,w,h,alpha,texture,color,snap)
    local left,top=H.originX+x*H.scale,H.originY+y*H.scale
    local right,bottom=left+w*H.scale,top+h*H.scale
    if snap then left=math.floor(left+.5);top=math.floor(top+.5);right=math.floor(right+.5);bottom=math.floor(bottom+.5) end
    self:drawSubTexture(texture or H.assets.atlas,region[1],region[2],region[3],region[4],
        left,top,right-left,bottom-top,alpha or 1,
        color and color[1] or 1,color and color[2] or 1,color and color[3] or 1)
end

function H:drawFill(region,x,y,size,fraction,alpha)
    local f=math.max(0,math.min(1,fraction))
    if f<=0 then return end
    local skip=1-f
    self:drawSubTexture(H.assets.atlas,region[1],region[2]+region[4]*skip,region[3],region[4]*f,
        H.originX+x*H.scale,H.originY+(y+size*skip)*H.scale,size*H.scale,size*f*H.scale,alpha,1,1,1)
end
function H:layout(p)
    local index=p:getPlayerNum();local width=getPlayerScreenWidth(index);local height=getPlayerScreenHeight and getPlayerScreenHeight(index)or 720
    local text=getTextManager and getTextManager();local font=text and text.getFontHeight and text:getFontHeight(UIFont.Small)or 16
    local margin=12;local rowHeight=math.max(29,font+12)
    local style=ProjectYakuza.getPlayerStyle and ProjectYakuza.getPlayerStyle(p)
    local healthLength=style and style.hudHealthLength or H.healthLength
    local capacity=(ProjectYakuza.Heat.rules and ProjectYakuza.Heat.rules(p)or ProjectYakuza.Heat.config).maxStocks
    local tail=330+77*(math.ceil(capacity/2)-3)
    local desiredWidth=math.max(110+40*.9+healthLength,110+tail*.9)+12
    local cooldownWidth=math.max(110+40*.9+healthLength,110+tail*.9)-(110-64*.9)
    local requiredText=text and text.MeasureStringX and text:MeasureStringX(UIFont.Small,"QUICKSTEP  3 / 3")+text:MeasureStringX(UIFont.Small,"15.0s")or font*15
    self.stackedCooldownText=requiredText>cooldownWidth-24
    if self.stackedCooldownText then rowHeight=math.max(rowHeight,font*2+12)end
    local desiredHeight=100+98*.9+12+2*(rowHeight+5)+4
    local requested=ProjectYakuza.HUDSettings and ProjectYakuza.HUDSettings.scale()or 1
    local styleScale=style and style.hudScale or 1
    local factor=math.min(requested*math.max(1,styleScale),math.max(1,width-2*margin)/desiredWidth,math.max(1,height-2*margin)/desiredHeight)*math.min(1,styleScale)
    self.factor=factor;H.scale=.9*factor;H.originX=110*factor;H.originY=100*factor
    self.healthBarWidth=healthLength*factor
    self.cooldownX=H.originX-64*H.scale;self.cooldownY=H.originY+98*H.scale+12*factor
    self.cooldownWidth=cooldownWidth*factor;self.cooldownRowHeight=rowHeight*factor;self.cooldownFontHeight=font*factor
    self.layoutWidth=desiredWidth*factor;self.layoutHeight=desiredHeight*factor
    local screenX=getPlayerScreenLeft and getPlayerScreenLeft(index)or 0
    local screenY=getPlayerScreenTop and getPlayerScreenTop(index)or 0
    local obstacles={};local xs={margin,width-margin-self.layoutWidth};local ys={margin,height-margin-desiredHeight*factor}
    for _,getter in ipairs({getPlayerInventory or false,getPlayerLoot or false})do
        local window=getter and getter(index)
        if window and window.isVisible and window:isVisible()then
            local wx=(window.getAbsoluteX and window:getAbsoluteX()or window:getX())-screenX
            local wy=(window.getAbsoluteY and window:getAbsoluteY()or window:getY())-screenY
            local ww=window:getWidth();local wh=window.isCollapsed and(window.titleBarHeight and window:titleBarHeight()or 24)or window:getHeight()
            obstacles[#obstacles+1]={x=wx,y=wy,w=ww,h=wh}
            xs[#xs+1]=wx-self.layoutWidth-8;xs[#xs+1]=wx+ww+8
            ys[#ys+1]=wy-desiredHeight*factor-8;ys[#ys+1]=wy+wh+8
        end
    end
    local px,py,score
    for _,cx in ipairs(xs)do for _,cy in ipairs(ys)do
        if cx>=margin and cy>=margin and cx+self.layoutWidth<=width-margin and cy+desiredHeight*factor<=height-margin then
            local clear=true
            for _,o in ipairs(obstacles)do if cx<o.x+o.w+4 and cx+self.layoutWidth>o.x-4 and cy<o.y+o.h+4 and cy+desiredHeight*factor>o.y-4 then clear=false;break end end
            local distance=(cx-margin)^2+(cy-margin)^2
            if clear and(not score or distance<score)then px,py,score=cx,cy,distance end
        end
    end end
    self.inventoryHidden=px==nil
    if self.setX then self:setX(screenX+(px or margin))end
    if self.setY then self:setY(screenY+(py or margin))end
end
function H:cooldownText(text,x,y,r,g,b,align)
    local manager=getTextManager and getTextManager()
    if manager and manager.DrawString and self.getAbsoluteX then
        local width=manager:MeasureStringX(UIFont.Small,text)*self.factor
        manager:DrawString(UIFont.Small,self:getAbsoluteX()+x-(align=="right"and width or 0),self:getAbsoluteY()+y,self.factor,text,r,g,b,1)
    elseif align=="right"then self:drawTextRight(text,x,y,r,g,b,1,UIFont.Small)
    else self:drawText(text,x,y,r,g,b,1,UIFont.Small)end
end
function H:drawCooldownRow(title,value,y,fractions,ready,count)
    local x=self.cooldownX;local width=self.cooldownWidth;local height=self.cooldownRowHeight;local f=self.factor
    local color=ready and {.45,.82,1}or {.52,.60,.72}
    self:drawRect(x,y,width,height,.78,.025,.035,.055)
    self:drawRect(x,y,2*f,height,.95,color[1],color[2],color[3])
    self:cooldownText(title,x+9*f,y+2*f,color[1],color[2],color[3])
    if count then
        local text=getTextManager and getTextManager();local titleWidth=text and text.MeasureStringX and text:MeasureStringX(UIFont.Small,title)*f or #title*self.cooldownFontHeight*.55
        self:cooldownText(count,x+19*f+titleWidth,y+2*f,.9,.95,1)
    end
    self:cooldownText(value,x+width-8*f,y+2*f+(self.stackedCooldownText and self.cooldownFontHeight or 0),.9,.95,1,"right")
    local gap=4*f;local count=#fractions;local segment=(width-18*f-gap*(count-1))/count
    for i,fraction in ipairs(fractions)do
        local left=x+9*f+(i-1)*(segment+gap)
        self:drawRect(left,y+height-6*f,segment,3*f,.8,.13,.19,.26)
        if fraction>0 then self:drawRect(left,y+height-6*f,segment*math.min(1,fraction),3*f,.95,color[1],color[2],color[3])end
    end
    return y+height+5*f
end
function H:drawHealthFrame(texture,x,y,width,alpha,r,g,b)
    local cap=10*H.scale;local height=18*H.scale
    self:drawSubTexture(texture,0,0,10,18,x,y,cap,height,alpha,r,g,b)
    self:drawSubTexture(texture,10,0,236,18,x+cap,y,width-2*cap,height,alpha,r,g,b)
    self:drawSubTexture(texture,246,0,10,18,x+width-cap,y,cap,height,alpha,r,g,b)
end
function H:drawCooldowns(p)
    local style=ProjectYakuza.getPlayerStyle(p);local y=self.cooldownY
    local q=ProjectYakuza.Quicksteps;local action=style.actions and style.actions.quickstep
    if q and action and action.enabled then
        local available,remaining,gap=q.recovery(p);local fractions={}
        for i=1,q.limit do fractions[i]=i<=available and 1 or (i==available+1 and 1-remaining/q.windowMs or 0)end
        local value
        if remaining>0 then value=string.format("%.1fs",remaining/1000)
        elseif gap>0 then value=string.format("%.1fs",gap/1000)
        else value="READY"end
        y=self:drawCooldownRow("QUICKSTEP",value,y,fractions,available>0 and gap==0,available.." / "..q.limit)
    end
    if ProjectYakuza.TigerDrop and style.tigerDrop and ProjectYakuza.Sandbox.tigerDrop(style)then
        local remaining=ProjectYakuza.TigerDrop.remaining(p);local total=ProjectYakuza.Sandbox.tigerCooldownMs(style)
        local fraction=total>0 and math.max(0,math.min(1,1-remaining/total))or 1
        y=self:drawCooldownRow("TIGER DROP",remaining>0 and string.format("%.1fs",remaining/1000)or "READY",y,{fraction},remaining==0)
    end
    if self.setHeight then self:setHeight(y+4*self.factor)end
end
function H:prerender()
    local p=getSpecificPlayer(0)
    if not p or p:isDead() or not ProjectYakuza.isEquipped(p) then ProjectYakuza.StyleUI.releaseAll(self);return end
    if ProjectYakuza.StyleUI.render("heat",p,self) then return end
    if ProjectYakuza.getPlayerStyle(p).heatHud~="yakuza6" or not ProjectYakuza.Heat.enabled(p) then return end
    local assets=H.loadAssets()
    for _,key in ipairs({"atlas","combat","healthFrame","healthEmpty"})do local texture=assets[key];if ProjectYakuza.VisualStability and not ProjectYakuza.VisualStability.texture(texture)or texture and texture.isReady and not texture:isReady()then return end end

    local renderer=SpriteRenderer.instance;local previous=renderer:getDoAdditive()
    renderer:setDoAdditive(false)
    local ok,err=pcall(self.drawGauge,self,p)
    renderer:setDoAdditive(previous)
    if not ok then error(err) end
end
function H:drawGauge(p)
    self:layout(p)
    if self.inventoryHidden then return end
    local time=getTimestampMs()
    if time>=(self.nextRead or 0) then
        local body=p:getBodyDamage();self.health=math.max(0,math.min(100,body:getOverallBodyHealth()))
        self.heat=math.max(0,math.min(100,ProjectYakuza.Heat.display(p)))
        self.extreme=ProjectYakuza.Heat.isExtreme(p)
        self.nextRead=time+100
    end
    local paused=isGamePaused()
    local dt=math.max(0,math.min(250,time-(self.lastFrameTime or time)))
    self.lastFrameTime=time
    if not paused then self.frame=(self.frame or time/50)+dt/50 end
    if self.visualHeat==nil then self.visualHeat=self.heat;self.fillFrom=self.heat;self.fillTarget=self.heat;self.fillMs=160 end
    if self.fillTarget~=self.heat then
        self.fillFrom=self.visualHeat;self.fillTarget=self.heat;self.fillMs=0
    end
    if not paused and self.fillMs<160 then
        self.fillMs=math.min(160,self.fillMs+dt)
        local t=self.fillMs/160
        self.visualHeat=self.fillFrom+(self.fillTarget-self.fillFrom)*t*t*(3-2*t)
    end
    local phase=self.frame or 0;local a=H.loadAssets()
    local healthWidth=self.healthBarWidth
    local healthX,healthY=H.originX+40*H.scale,H.originY-32*H.scale
    if a.healthEmpty then self:drawHealthFrame(a.healthEmpty,healthX,healthY,healthWidth,1,1,1,1)end
    local warning=math.sqrt(ProjectYakuza.LowHealthFeedback and ProjectYakuza.LowHealthFeedback.sample(p)or 0)
    local healthAlpha=1-warning*.72
    local fill=(healthWidth-4*H.scale)*self.health/100
    if fill>0 then
        for row=0,7 do local shine=1-math.abs(row-3.5)/4;self:drawRect(healthX+2*H.scale,healthY+2*H.scale+row*(14*H.scale/8),fill,14*H.scale/8+1,healthAlpha,.48+.4*shine,.025+.045*shine,.035+.045*shine)end
    end
    if a.healthFrame then
        self:drawSubTexture(a.healthFrame,0,0,12,18,healthX-12*H.scale,healthY-2*H.scale,16*H.scale,22*H.scale,1,.85,.86,.88)
        self:drawHealthFrame(a.healthFrame,healthX,healthY,healthWidth,1,1,1,1)
    end
    if warning>0 and a.healthFrame then
        self:drawHealthFrame(a.healthFrame,healthX,healthY,healthWidth,warning*.8,1,.12,.1)
    end
    local capacity=(ProjectYakuza.Heat.rules and ProjectYakuza.Heat.rules(p)or ProjectYakuza.Heat.config).maxStocks
    local pairs=math.ceil(capacity/2)
    if self.setWidth then self:setWidth(self.layoutWidth)end

    self.glowState=self.extreme and "extreme" or (self.heat>=99.999 and "ready" or "none")
    local glowAlpha
    if self.extreme then glowAlpha=.20+.025*math.sin(phase*.2)
    elseif self.heat>=99.999 then glowAlpha=.10+.015*math.sin(phase*.15) end
    if glowAlpha then
        local renderer=SpriteRenderer.instance
        local previous=renderer:getDoAdditive()
        renderer:setDoAdditive(false)
        local color=self.extreme and H.extremeGlowColor or H.glowColor
        self:drawOriginal(a.core,-48,-48,96,96,glowAlpha,nil,color,true)
        local centers={56,93,130,169,207,246}
        for i=1,capacity do
            local center=capacity==6 and centers[i]or 56+(i-1)*38.5
            local fraction=math.max(0,math.min(1,self.visualHeat*capacity/100-(i-1)))
            if fraction>0 then self:drawOriginal(a.core,center-25,0,50,50,glowAlpha*fraction,nil,color,true)end
        end
        renderer:setDoAdditive(previous)
    end
    self:drawOriginal(a.glass,-34,-34,68,68)
    self:drawFill(a.core,-34,-34,68,self.visualHeat/100,.8)

    self:drawOriginal(a.glass,-34,-34,68,68,.35)
    if self.activationMs then
        local elapsed=math.max(0,time-self.activationLast);self.activationLast=time
        if not isGamePaused() then self.activationMs=self.activationMs+math.min(250,elapsed) end
        if self.activationMs<800 then
            local t=self.activationMs/800
            self:drawOriginal(a.core,-34,-34,68,68,(1-t*t*(3-2*t))*.7)
        else self.activationMs=nil end
    end

    for link=1,pairs-1 do self:drawOriginal(self.extreme and a.extremeConnector or a.connector,54.5+77*(link-1),-6,77,62)end
    self:drawOriginal(self.extreme and a.extremeTail or a.tail,208+77*(pairs-3),-6,92,62)

    local centers={56,93,130,169,207,246}
    if capacity~=6 then centers={}for i=1,capacity do centers[i]=56+(i-1)*38.5 end end
    for i=1,capacity do
        local x=centers[i]-18.5;local y=6.5
        self:drawOriginal(self.extreme and a.extremeRing or a.stockRing,x,y,37,37)
        self:drawOriginal(self.extreme and a.extremeGlass or a.stockGlass,x,y,37,37)
        local fraction=math.max(0,math.min(1,self.visualHeat*(ProjectYakuza.Heat.rules and ProjectYakuza.Heat.rules(p)or ProjectYakuza.Heat.config).maxStocks/100-(i-1)))
        if not self.extreme then
            self:drawFill(a.core,centers[i]-14.5,10.5,29,fraction,.9)
            if fraction>0 then self:drawOriginal(a.stockGlass,x,y,37,37,.4) end
        end
    end
    self:drawOriginal(self.extreme and a.extremeBody or a.body,-64,-69,118,138)
    self:drawOriginal(a.kanji,-34,-34,68,68,1,a.combat)

    self:drawOriginal(self.extreme and a.extremeHead or a.head,-27.6,-79.4,103.2,96.8)
    self:drawCooldowns(p)
end
function H:onRightMouseDown()return false end
function H:onRightMouseUp()return false end
function H:onMouseDown()return false end
function H:onMouseUp()return false end
function H:onMouseMove()return false end
function H.create()
    if H.instance then return end
    H.loadAssets()
    local panel=H:new(16,12,348,176)
    ProjectYakuza.StyleUI.renderOnly(panel);panel:initialise();panel:setWantMouseEvents(false);panel:addToUIManager()
    H.instance=panel
end
function H.activate(player)
    if player==getSpecificPlayer(0) and H.instance then H.instance.activationMs=0;H.instance.activationLast=getTimestampMs() end
end
function H.endExtreme(player)
    if player==getSpecificPlayer(0) and H.instance then H.instance.activationMs=nil end
end
ProjectYakuza.on("extremeHeatStarted",H.activate)
ProjectYakuza.on("extremeHeatEnded",H.endExtreme)
Events.OnGameStart.Add(H.create)
