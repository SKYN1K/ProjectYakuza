-- Generated with work/styles/slugger/equipment.py from the Majima temporary weapon lifecycle.
require "MajimaSlugger_Style"
require "ProjectYakuza/MajimaDaggerEquipmentClient"
require "ProjectYakuza/Menu"
require "ProjectYakuza/StyleItem"
require "ProjectYakuza/MajimaSluggerBatEquipment"
local PY=ProjectYakuza;local E=PY.MajimaSluggerBatEquipment
if E.client then return end
local C={states=setmetatable({}, {__mode="k"}),pending=setmetatable({}, {__mode="k"}),sequences=setmetatable({}, {__mode="k"})};E.client=C
local function now()return getTimestampMs()end
function C.sequence(p)local n=math.max(now(),(C.sequences[p]or 0)+1);C.sequences[p]=n;return n end
function C.send(p,q)
    q.next=now()+1000
    sendClientCommand(p,E.module,"equip",{sequence=q.sequence,primary=q.previous.primary,secondary=q.previous.secondary})
end
function C.begin(p,entry,had)
    local q=C.pending[p]
    if not q then
        q={sequence=C.sequence(p),previous=E.previous(p)};C.pending[p]=q
        C.states[p]={previous=q.previous}
    end
    if entry~=nil then q.entry=entry;q.had=had end
    if not q.next or now()>=q.next then C.send(p,q)end
    -- Let the framework's ordinary inventory watcher know that equipment is
    -- pending; otherwise it would treat the preserved ordinary weapon as an
    -- unsupported replacement before the server bat reaches inventory.
    local net=PY.Network.localState(p)
    net.equipWanted=E.style;net.equipReady=nil;net.equipReply=nil;net.nextEquip=q.next
    return q
end
function C.localEquip(p)
    local saved=E.previous(p);local item=E.current(p)or p:getInventory():AddItem(E.itemType)
    if not item then return false end
    C.states[p]={item=item,previous=saved};E.attach(p,item);E.purge(p,item,false)
    return true
end
function C.release(p)
    local s=C.states[p];local q=C.pending[p]
    if not s and not q and not p:getModData().MajimaSluggerBatPrevious then return end
    C.pending[p]=nil;C.states[p]=nil
    if q then
        local net=PY.Network.localState(p)
        if net.equipWanted==E.style then net.equipWanted=nil;net.equipReply=nil;net.equipTarget=nil;net.nextEquip=0 end
    end
    if isClient()then sendClientCommand(p,E.module,"release",{sequence=C.sequence(p)})end
    if s and s.item then E.remove(p,s.item,false)end
    E.purge(p,nil,false);E.restore(p,s and s.previous or q and q.previous)
end
local networkEquip=PY.Network.equip
PY.Network.equip=function(p,id,entry,had)
    if id==E.style and p:isLocalPlayer()and not E.owned(p,p:getPrimaryHandItem())then C.begin(p,entry,had);return end
    return networkEquip(p,id,entry,had)
end
local equipmentReady=PY.Network.equipmentReady
PY.Network.equipmentReady=function(p)
    if C.pending[p]then return false end
    return equipmentReady(p)
end
local equipStyle=PY.equipStyle
PY.equipStyle=function(p,id,entry)
    local s=C.states[p]
    if id~=E.style and (s or C.pending[p]) and not PY.isBusy(p)
            and (id=="none" or PY.getStyle(id)) then C.release(p) end
    if id==E.style and entry==false and s and s.item and p:getPrimaryHandItem()~=s.item and not PY.isBusy(p)then return PY.unequipStyle(p)end
    return equipStyle(p,id,entry)
end
PY.on("styleChanged",function(p,id)
    if not p or not p:isLocalPlayer()then return end
    if id==E.style then
        if isClient()then
            if not E.owned(p,p:getPrimaryHandItem())then C.begin(p)end
        else C.localEquip(p)end
    else C.release(p)end
end)
function C.update(p)
    if not p or not p:isLocalPlayer()then return end
    local s=C.states[p];local q=C.pending[p];if not s and not q then return end
    if p:isDead()or p:getModData().ProjectYakuzaStyle~=E.style then C.release(p);return end
    if q then
        local item=q.item and E.find(p,q.item)
        if item and E.isBat(item)then
            C.pending[p]=nil;C.states[p]={item=item,previous=q.previous};E.attach(p,item)
            networkEquip(p,E.style,q.entry,q.had)
        elseif now()>=(q.next or 0)then C.send(p,q)end
        return
    end
    if s.item and p:getPrimaryHandItem()~=s.item and not PY.isBusy(p)then PY.unequipStyle(p)
    elseif s.item then E.prepare(p,s.item)end
end
function C.command(module,command,a)
    if module~=E.module or command~="ready"or type(a)~="table"then return end
    local p=getPlayerByOnlineID(a.player);if not p or not p:isLocalPlayer()then return end
    local q=C.pending[p]
    if not q or q.sequence~=a.sequence or p:getModData().ProjectYakuzaStyle~=E.style then return end
    if type(a.item)~="number"then return end
    q.item=a.item;C.update(p)
end
function C.load(index,p)
    if not p or not p:isLocalPlayer()then return end
    if p:getModData().ProjectYakuzaStyle==E.style then
        if isClient()then C.begin(p,false,false)else C.localEquip(p)end
    else
        local items=p:getInventory():getItems();local stale=p:getModData().MajimaSluggerBatPrevious~=nil
        for i=0,items:size()-1 do if E.isBat(items:get(i))then stale=true;break end end
        if stale and isClient()then sendClientCommand(p,E.module,"release",{sequence=C.sequence(p)})end
        E.purge(p,nil,false);E.restore(p)
    end
end
local drop=ISInventoryPaneContextMenu.dropItem
ISInventoryPaneContextMenu.dropItem=function(item,p)
    if E.isBat(item)then return false end
    return drop(item,p)
end
local valid=ISInventoryTransferAction.isValid
ISInventoryTransferAction.isValid=function(self)
    if E.isBat(self.item)and(not E.owned(self.character,self.item)or self.destContainer~=self.character:getInventory())then return false end
    return valid(self)
end
Events.OnServerCommand.Add(C.command)
Events.OnPlayerUpdate.Add(C.update)
Events.OnCreatePlayer.Add(C.load)
Events.OnPlayerDeath.Add(function(p)if C.states[p]or C.pending[p]then C.release(p)end end)
Events.OnMainMenuEnter.Add(function()for p in pairs(C.states)do C.release(p)end end)
