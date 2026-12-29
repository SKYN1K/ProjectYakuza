require "ProjectYakuza/HeatAura"
require "ProjectYakuza/NishikiCombat"
local PY=ProjectYakuza
if PY.NishikiAura then return end
local A=PY.HeatAura
local N={states=setmetatable({}, {__mode="k"})}
PY.NishikiAura=N

-- The normal Dragon wisps are already cyan. Use the framework's neutral
-- shoulder flames so the equipped fighter's tint survives multiplication.
local shoulders={A.extremeLayout[2],A.extremeLayout[3]}
local function activeStyle(p)
    local style=PY.getPlayerStyle(p)
    if not style or style.heatAura~="nishikiyama" then return end
    if not p:isDead() and not p:getVehicle() and PY.isEquipped(p) and PY.Heat.stocks(p)>0
        and not p:getModData().ProjectYakuzaHeatAuraDisabled then return style end
end
local function release(p)
    A.releaseBurst(N.states[p])
    N.states[p]=nil
end
local function sync()
    local active=false
    for _ in pairs(N.states) do active=true;break end
    if active and not N.rendering then Events.OnPostRender.Add(N.render)
    elseif not active and N.rendering then Events.OnPostRender.Remove(N.render) end
    N.rendering=active
end
function N.render()
    local hidden=A.mapOpen() or not PY.VisualStability.ready()
    local now=getTimestampMs()
    for p,f in pairs(N.states) do
        local style=activeStyle(p)
        if not style or style.id~=f.style then release(p)
        elseif not hidden and p:getSquare() then
            -- Hold the peak of the opacity curve while sprite frames loop.
            A.advanceBurst(f,now)
            f.remaining=math.max(f.remaining,f.duration/2)
            A.drawFlash(p,f)
        end
    end
    sync()
end
function N.update(p)
    if not p or not instanceof(p,"IsoPlayer") then return end
    local style=activeStyle(p)
    local f=N.states[p]
    if f and (not style or f.style~=style.id) then release(p);f=nil end
    if style and not f then
        local tint=style.heatAuraColor
        f=A.makeBurst(shoulders,2*A.fadeInMs)
        f.style=style.id
        f.color=ColorInfo.new(tint[1],tint[2],tint[3],1)
        N.states[p]=f
    end
    sync()
end
local function clearAll()
    for p in pairs(N.states) do release(p) end
    sync()
end
-- Local equipment checks, aura toggles and remote Heat packets all use update.
local update=A.update
function A.update(p)
    update(p)
    N.update(p)
end
PY.on("heatChanged",N.update)
PY.on("styleChanged",N.update)
Events.OnSave.Add(clearAll)
Events.OnMainMenuEnter.Add(clearAll)
