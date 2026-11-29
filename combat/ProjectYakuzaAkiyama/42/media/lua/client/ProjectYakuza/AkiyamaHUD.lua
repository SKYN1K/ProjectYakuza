require "ProjectYakuza/StyleUI"
require "ProjectYakuza/HeatUI"
local PY=ProjectYakuza
local base="media/textures/ProjectYakuza/AkiyamaHUD/"
local function heatSection(panel,texture,atlas,x,y,w,h,fraction,time,index)
    local rows=math.max(1,math.floor(h+.5));y=math.floor(y+h)-rows
    for row=0,rows-1 do
        local top=row;local bottom=row+1
        local cut=(1-(row+.5)/rows)*h*.7
        local left=math.floor(x+cut+.5);local right=math.floor(left+w*fraction+.5)
        panel:drawRect(left,y+top,w,bottom-top,.9,.035,.065,.065)
        if right>left then
            local pulse=.88+.12*math.sin(time*3.2+index*1.7+row*.4)
            panel:drawSubTexture(texture,0,row*16/rows,64,16/rows,left,y+top,right-left,bottom-top,1,.25*pulse,pulse,1)
            panel:drawSubTexture(atlas,73,65+row*20/rows,38,20/rows,left,y+top,right-left,bottom-top,.3*pulse,.1,1,1)
        end
    end
end
local function heatFire(c,x,y,w,fraction,f,index)
    local filled=w*fraction
    if filled<=0 then return end
    local count=math.ceil(filled/(12*f))
    for i=1,count do
        local left=(i-1)*12*f;local span=math.min(20*f,filled-left)
        local frame=(math.floor(c.time*30)+index*17+i*9)%64
        local texture=c.texture("media/textures/ProjectYakuza/ExtremeHeat_flame_"..frame..".png")
        if texture and(not texture.isReady or texture:isReady())then
            local height=(15+math.sin(c.time*7.4+i*2.1+index)*1.2)*f
            c.panel:drawTextureScaled(texture,x+left+2.4*f,y+7*f-height,span,height,.84,.18,.90,1)
        end
    end
end
local function backing(panel,x,y,w,h,f,alpha)
    local fade=28*f
    for i=0,27 do
        local a=(i+.5)/28*alpha
        local left=math.floor(x+i*fade/28+.5);local right=math.floor(x+(i+1)*fade/28+.5)
        if right>left then panel:drawRect(left,y,right-left,h,a,.025,.03,.03)end
        left=math.floor(x+w-(i+1)*fade/28+.5);right=math.floor(x+w-i*fade/28+.5)
        if right>left then panel:drawRect(left,y,right-left,h,a,.025,.03,.03)end
    end
    panel:drawRect(x+fade,y,w-2*fade,h,alpha,.025,.03,.03)
end
PY.registerStyleUI("ProjectYakuza.akiyamaY5Heat",{render=function(c,state)
    local panel,p=c.panel,c.player
    if SpriteRenderer and SpriteRenderer.instance then SpriteRenderer.instance:setDoAdditive(false)end
    panel:layout(p)
    if panel.inventoryHidden then return true end
    if panel.setWidth then panel:setWidth(panel.layoutWidth)end
    local f=panel.factor*1.6
    local hp=math.max(0,math.min(100,p:getBodyDamage():getOverallBodyHealth()))/100
    local gold=c.texture(base.."2d_cf_life_gauge_life2.png")
    local orange=c.texture(base.."2d_cf_life_gauge_life.png")
    local energy=c.texture(base.."2d_cf_heat.png")
    local emblem=c.texture(base.."2d_jm_life02_emblem.png")
    local atlas=c.texture(base.."OriginalY5Atlas.png")
    if not(gold and orange and energy and emblem and atlas)then return true end
    for _,texture in ipairs({gold,orange,energy,emblem,atlas})do if texture.isReady and not texture:isReady()then return true end end
    local x=PY.HeatUI.originX-64*PY.HeatUI.scale
    local y=PY.HeatUI.originY-79.4*PY.HeatUI.scale
    local start=x+50*f;local width=panel.healthBarWidth
    backing(panel,x-32*f,y+6*f,width+88*f,36*f,f,.84)
    panel:drawRect(start,y+11*f,width,2*f,.42,.7,.72,.7)
    panel:drawRect(start,y+16*f,width,8*f,1,.055,.06,.055)
    if state.hp and hp<state.hp then state.echo=math.max(state.echo or 0,state.hp);state.damageAt=c.time end
    state.hp=hp;state.echo=math.max(hp,state.echo or hp)
    if c.time-(state.damageAt or 0)>.7 then state.echo=math.max(hp,state.echo-(c.dt or 0)*.55)end
    if state.echo>0 then panel:drawTextureScaled(orange,start,y+16*f,width*state.echo,8*f,1,1,1,1)end
    if hp>0 then panel:drawTextureScaled(gold,start,y+16*f,width*hp,8*f,1,1,1,1)end
    if hp<.25 then panel:drawRect(start,y+16*f,width,8*f,.12+.12*math.sin(c.time*9),1,.12,.04)end
    local hy=y+34*f;local hw=width*.86
    local stocks=math.max(1,c.maxStocks);local stocksFill=PY.HeatUI.heatSegments(c.heat,stocks)
    local segments={stocksFill[1]}
    for stock=2,stocks do
        for part=1,3 do segments[#segments+1]=math.max(0,math.min(1,stocksFill[stock]*3-part+1))end
    end
    local available=hw-4.9*f-(#segments-1)*4*f;local left=start
    for i,fraction in ipairs(segments)do
        local part=available*(#segments==1 and 1 or i==1 and .62 or .38/(#segments-1))
        heatSection(panel,energy,atlas,left,hy,part,7*f,fraction,c.time,i)
        if i==1 then for tick=1,2 do
            if fraction*3>tick then panel:drawRect(left+part*tick/3,hy+6*f,math.min(2*f,part/12),f,.5,.55,1,1)end
        end end
        heatFire(c,left,hy,part,fraction,f,i)
        left=left+part+4*f
    end
    local iconX=math.floor(x+.5);local iconY=math.floor(y+.5);local iconSize=math.floor(44*f+.5)
    panel:drawTextureScaled(emblem,iconX,iconY,iconSize,iconSize,1,1,1,1)
    local manager=getTextManager and getTextManager();local font=UIFont.SdfBoldItalic or UIFont.Medium or UIFont.Small
    local labels={{"Str",.98,.84,.27},{"Fcs",.40,.86,.95},{"Spr",.92,.29,.26}}
    local tx=start;local textY=y+42*f;local fontScale=UIFont.SdfBoldItalic and .8 or 1.16;local scale=fontScale*f
    local widths={};local strip=0
    for i,label in ipairs(labels)do widths[i]=(manager and manager.MeasureStringX and manager:MeasureStringX(font,label[1])or 28)*fontScale*f;strip=strip+widths[i]+31*f end
    backing(panel,start-12*f,textY-f,strip+24*f,34*f,f,.82)
    for i,label in ipairs(labels)do
        if manager and manager.DrawString and panel.getAbsoluteX then
            manager:DrawString(font,panel:getAbsoluteX()+tx+.6*f,panel:getAbsoluteY()+textY+.6*f,scale,label[1],.08,.08,.07,1)
            manager:DrawString(font,panel:getAbsoluteX()+tx,panel:getAbsoluteY()+textY,scale,label[1],.98,.98,.91,1)
        else panel:cooldownText(label[1],tx,textY,.98,.98,.91)end
        local equal=tx+widths[i]+4*f
        panel:drawRect(equal,textY+18*f,22*f,4*f,1,label[2],label[3],label[4])
        panel:drawRect(equal,textY+24*f,22*f,4*f,1,label[2],label[3],label[4])
        tx=tx+widths[i]+31*f
    end
    panel.cooldownX=x;panel.cooldownY=y+80*f;panel.cooldownWidth=width+50*f
    panel:drawCooldowns(p)
    return true
end})
