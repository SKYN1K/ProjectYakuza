-- The fighting style occupies the primary hand. Ready a carried object
-- for Heat without swapping the style, including two-handed objects.
if isClient() or isServer() then return end
local I=require "ProjectYakuza/MajimaHeatItems"
local PY=ProjectYakuza
if PY.MajimaReadyItem then return PY.MajimaReadyItem end
local W={}
PY.MajimaReadyItem=W
local selected=setmetatable({},{__mode="k"})
local function reset(p)
    selected[p]=nil
    I.ready(p,nil)
end
PY.on("styleChanged",reset)
Events.OnPlayerDeath.Add(reset)
Events.OnMainMenuEnter.Add(function()selected=setmetatable({},{__mode="k"})end)
function W.current(p,style)
    local slot=selected[p]
    if not slot then return end
    if not style or style.id~=slot.style or not p:getInventory():containsRecursive(slot.item)
            or not I.supports(slot.item,style) then reset(p);return end
    return slot.item
end
local function choose(p,id,item)
    local style=PY.getPlayerStyle(p)
    if not style or style.id~=id or not PY.isEquipped(p) or p:isDead() or PY.isBusy(p) then return end
    if not item then
        reset(p)
        p:setHaloNote("Heat uses equipped items")
    elseif p:getInventory():containsRecursive(item) and I.supports(item,style) then
        selected[p]={item=item,style=id}
        I.ready(p,item)
        p:setHaloNote("Ready for Heat  "..item:getDisplayName())
    end
end
function W.menu(number,context,items)
    local p=getSpecificPlayer(number)
    if not p or not p:isLocalPlayer() or p:isDead() or not PY.isEquipped(p) then return end
    local style=PY.getPlayerStyle(p)
    if not PY.MajimaGears.owns(style) then return end
    local current=W.current(p,style)
    local item=ISInventoryPane.getActualItems(items)[1]
    if item and item~=p:getPrimaryHandItem() and I.supports(item,style) and p:getInventory():containsRecursive(item) then
        local opt=context:addOption("Ready for Heat",p,choose,style.id,item)
        if current==item then context:setOptionChecked(opt,true) end
    end
    if current then
        context:addOption("Clear Heat item  ("..current:getDisplayName()..")",p,choose,style.id)
    end
end
Events.OnFillInventoryObjectContextMenu.Add(W.menu)
return W
