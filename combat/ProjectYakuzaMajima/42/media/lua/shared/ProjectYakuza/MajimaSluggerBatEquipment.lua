-- Generated with work/styles/slugger/equipment.py from the Majima temporary weapon lifecycle.
require "ProjectYakuza/Registry"
local PY=ProjectYakuza
local E={style="majima.slugger",itemType="Majima.MajimaSluggerBat",module="MajimaSluggerBatEquipment",version=1}
PY.MajimaSluggerBatEquipment=E
function E.isBat(item)return item~=nil and item:getFullType()==E.itemType end
function E.owner(p)
    if p.getUsername then return tostring(p:getUsername())end
    return tostring(p:getPlayerNum())
end
function E.owned(p,item)
    if not E.isBat(item)then return false end
    local stamp=item:getModData().MajimaSluggerBatOwner
    return stamp==E.owner(p)
end
function E.find(p,id)
    if type(id)~="number"or id~=math.floor(id)or id==-1 or id< -2147483648 or id>2147483647 then return end
    return p:getInventory():getItemWithID(id)
end
function E.previous(p,primary,secondary)
    local d=p:getModData();local saved=d.MajimaSluggerBatPrevious
    if saved then return saved end
    local a=primary or p:getPrimaryHandItem();local b=secondary or p:getSecondaryHandItem()
    -- Token IDs disappear when the framework removes obsolete style items.
    if PY.isStyleToken(a) then a=nil end
    if PY.isStyleToken(b) then b=nil end
    saved={primary=a and not E.isBat(a)and a:getID()or -1,secondary=b and not E.isBat(b)and b:getID()or -1}
    d.MajimaSluggerBatPrevious=saved
    return saved
end
function E.refresh(p)
    if p.resetModelNextFrame then p:resetModelNextFrame()end
    if p.updateHandEquips then p:updateHandEquips()end
end
function E.prepare(p,item)
    if not E.isBat(item)then return false end
    local d=item:getModData();d.MajimaSluggerBatOwner=E.owner(p);d.MajimaSluggerBatVersion=E.version
    if item.setFavorite then item:setFavorite(true)end
    if item.getCondition and item:getCondition()~=item:getConditionMax()then item:setCondition(item:getConditionMax())end
    return true
end
function E.attach(p,item)
    if not E.prepare(p,item)then return false end
    -- Older saves can carry the wooden sprite on an already equipped style bat.
    if item:getWeaponSprite()=="BaseballBat" then
        item:setWeaponSprite("BaseballBat_Metal")
        item:setOriginalWeaponSprite("BaseballBat_Metal")
    end
    p:setSecondaryHandItem(nil);p:setPrimaryHandItem(item);E.refresh(p)
    if p:isLocalPlayer() and PY.Weapons and PY.Weapons.sync then PY.Weapons.sync(p)end
    return true
end
function E.remove(p,item,network)
    if not E.isBat(item)then return false end
    if p:getPrimaryHandItem()==item then p:setPrimaryHandItem(nil)end
    if p:getSecondaryHandItem()==item then p:setSecondaryHandItem(nil)end
    local container=item.getContainer and item:getContainer()
    if container then
        if network and sendRemoveItemFromContainer then sendRemoveItemFromContainer(container,item)end
        container:Remove(item)
    end
    local object=item.getWorldItem and item:getWorldItem()
    if object and object:getSquare()then object:getSquare():transmitRemoveItemFromSquare(object)end
    return true
end
function E.purge(p,keep,network)
    local inventory=p:getInventory();local items=inventory.getAllTypeRecurse and inventory:getAllTypeRecurse(E.itemType)or inventory:getItems()
    for i=items:size()-1,0,-1 do
        local item=items:get(i)
        if E.isBat(item)and item~=keep then E.remove(p,item,network)end
    end
end
function E.restore(p,saved)
    local d=p:getModData();saved=saved or d.MajimaSluggerBatPrevious
    if saved and not p:isDead()then
        local a=E.find(p,saved.primary);local b=E.find(p,saved.secondary)
        local primary=p:getPrimaryHandItem();local secondary=p:getSecondaryHandItem()
        if not primary or E.isBat(primary)then p:setPrimaryHandItem(a);primary=a end
        if not secondary or E.isBat(secondary)then
            if not primary or not primary:isTwoHandWeapon()or primary==b then p:setSecondaryHandItem(b)end
        end
    end
    d.MajimaSluggerBatPrevious=nil;E.refresh(p)
end
function E.current(p)
    local item=p:getPrimaryHandItem()
    if E.owned(p,item)then return item end
    local items=p:getInventory():getItems()
    for i=0,items:size()-1 do if E.owned(p,items:get(i))then return items:get(i)end end
end
