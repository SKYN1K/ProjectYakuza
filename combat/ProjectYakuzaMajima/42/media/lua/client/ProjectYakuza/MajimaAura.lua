require "Majima_Style"
require "ProjectYakuza/MajimaPalette"
require "ProjectYakuza/HeatAura"
require "ProjectYakuza/WorldEffects"
local PY=ProjectYakuza
if PY.MajimaAura then return end
local A=PY.HeatAura
local P=PY.MajimaPalette
local M={states=setmetatable({}, {__mode="k"})}
PY.MajimaAura=M
local draw=A.draw
local drawFlash=A.drawFlash
local clear=A.clear
local update=A.update
local releaseBurst=A.releaseBurst
-- Keep the narrow original masks outside the opaque torso, at chest height.
M.normalLayout={
    {x=-10,height=32,kind="a",speed=1,scale=.22},
    {x=10,height=35,kind="b",speed=.96,scale=.20}
}
local function flank(point,x,height)
    local copy={};for key,value in pairs(point)do copy[key]=value end
    copy.x=x;copy.height=height;return copy
end
M.extremeLayout={flank(A.extremeLayout[1],-10,32),flank(A.extremeLayout[4],10,35),A.extremeLayout[5],A.extremeLayout[6]}
function M.owns(p)
    local style=p and PY.getPlayerStyle(p)
    return style and (style.id=="majima.mad_dog" or style.id=="majima.slugger"),style
end
-- HeatWisp has a cyan base, which turns Slugger's gold tint green.
-- Use the neutral flame mask for both the persistent aura and its bursts.
local function sluggerTint(style)
    if style.id~="majima.slugger" then return nil end
    local rgb=style.heatAuraColor
    if M.sluggerRGB~=rgb then
        M.sluggerRGB=rgb
        M.sluggerColor=ColorInfo.new(rgb[1],rgb[2],rgb[3],1)
    end
    return M.sluggerColor
end
function M.color(name)
    M.colors=M.colors or {}
    if not M.colors[name]then local c=P[name];M.colors[name]=ColorInfo.new(c[1],c[2],c[3],1)end
    return M.colors[name]
end
function M.sprite(smoke)
    M.sprites=M.sprites or {}
    local key=smoke and "smoke"or "flame"
    if not M.sprites[key]then
        local sprite=IsoSprite.CreateSprite(nil)
        if smoke then sprite:LoadFramesNoDirPageSimple("media/textures/Majima/Aura/Source_smoke_0.png")
        else sprite:LoadFramesNoDirPageDirect("media/textures/Majima/Aura/Source","flame",64)end
        sprite:setAnimate(not smoke);M.sprites[key]=sprite
    end
    return M.sprites[key]
end
function M.emitters(layout)
    local items={}
    for i,point in ipairs(layout)do
        local smoke=point.smoke or point.kind=="smoke"
        local sprite=M.sprite(smoke)
        local instance=PY.WorldEffects.detached(sprite,1,smoke and 0 or(point.speed or 1)*64/(1.2*60))
        if not smoke then PY.WorldEffects.phase(instance,(i*13)%64,(point.speed or 1)*64/(1.2*60))end
        items[#items+1]={sprite=sprite,instance=instance,point=point,smoke=smoke}
    end
    return items
end
function M.release(items)
    for _,e in ipairs(items or {})do if e.instance then e.instance:Dispose();IsoSpriteInstance.add(e.instance);e.instance=nil end end
end
function M.clear(p)
    local own=M.states[p]
    if own then M.release(own.emitters);M.states[p]=nil end
end
function M.renderPoint(p,e,x,y,sx,sy,alpha,color,additive)
    if not PY.WorldEffects.ready(e.instance)then return end
    e.instance:setScale(sx,sy);e.instance:SetAlpha(alpha);e.instance:SetTargetAlpha(alpha)
    if not isGamePaused()and not e.smoke then e.sprite:update(e.instance)end
    local renderer=SpriteRenderer.instance;local previous=renderer:getDoAdditive();renderer:setDoAdditive(additive)
    local height=e.smoke and 256 or 32
    local ok,err=pcall(e.instance.render,e.instance,p,p:getX(),p:getY(),p:getZ(),IsoDirections.N,-x,-y-height*sy/2,color)
    renderer:setDoAdditive(previous)
    if not ok then error(err)end
end
function A.draw(p,s)
    local owned,style=M.owns(p)
    if not owned then M.clear(p);return draw(p,s)end
    if p:isDead()or p.getSquare and not p:getSquare()then A.clear(p);return end
    local gold=sluggerTint(style)
    local own=M.states[p]
    local profile=s.extreme and "extreme"or "normal"
    if not own or own.profile~=profile then
        M.clear(p)
        own={profile=profile,emitters=M.emitters(s.extreme and M.extremeLayout or M.normalLayout)};M.states[p]=own
    end
    local tile=Core.getTileScale()
    for i,e in ipairs(own.emitters)do
        local point=e.point;local phase=s.clock*.0016+i*1.3;local pulse=.93+.07*math.sin(phase)
        local x=point.x*tile;local y=-point.height*tile
        local sx,sy,alpha,color
        if e.smoke then
            local cycle=(s.clock/(point.cycleMs or 1700)+i*.37)%1
            sx=tile*point.scale*.25;sy=sx;alpha=s.opacity*.045*math.sin(math.pi*cycle);color=gold or M.color("smoke")
            x=x+(point.drift or 0)*cycle*tile;y=y-(point.lift or 0)*cycle*tile
        elseif s.extreme then
            sx=tile*point.scale;sy=sx;alpha=s.opacity*(point.alpha or .7)*(gold and .6 or .28)*pulse;color=gold or M.color("aura")
        else
            sx=tile*point.scale*3.2;sy=tile*point.scale*6.4
            alpha=s.opacity*(i==2 and .32 or .42)*pulse*(gold and 1.8 or 1);color=gold or M.color("aura")
        end
        M.renderPoint(p,e,x,y,sx,sy,alpha,color,false)
    end
end
function A.drawFlash(p,f)
    local owned,style=M.owns(p)
    if not owned then return drawFlash(p,f)end
    if p:isDead()or p.getSquare and not p:getSquare()then A.clear(p);return end
    local gold=sluggerTint(style)
    if not f.majimaEmitters then
        local layout={};for _,e in ipairs(f.emitters or {})do layout[#layout+1]=e.point end
        f.majimaEmitters=M.emitters(layout)
    end
    local tile=Core.getTileScale();local t=math.max(0,math.min(1,1-f.remaining/f.duration));local fade=math.sin(math.pi*t)
    for i,e in ipairs(f.majimaEmitters)do
        local point=e.point;local scale=tile*point.scale*(.75+.55*t)*(e.smoke and .25 or 1)
        local alpha=(point.alpha or .3)*fade*(e.smoke and .18 or .45)
        local color=gold or M.color(f.majimaEntry and "entry"or e.smoke and "smoke"or "aura")
        M.renderPoint(p,e,(point.x+(point.drift or 0)*t)*tile,(-point.height-(point.lift or 0)*t)*tile,scale,scale,alpha,color,false)
    end
end
function A.releaseBurst(f)
    if f and f.majimaEmitters then M.release(f.majimaEmitters);f.majimaEmitters=nil end
    return releaseBurst(f)
end
function A.clear(p)M.clear(p);return clear(p)end
function A.update(p)
    if p and not M.owns(p)then M.clear(p)end
    return update(p)
end
local function clearAll()
    for p in pairs(M.states)do M.clear(p)end
end
Events.OnSave.Add(clearAll)
Events.OnMainMenuEnter.Add(clearAll)
Events.OnGameStart.Add(clearAll)
PY.on("styleChanged",M.clear)
-- The native hard outline reads as a solid highlight instead of soft flame.
local outline=PY.HeatOutline
if outline then
    local updateOutline=outline.update
    function outline.update(p,wanted)if M.owns(p)then wanted=false end;return updateOutline(p,wanted)end
end
