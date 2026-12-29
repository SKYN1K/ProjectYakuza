-- Generated with work/styles/slugger/equipment.py from the Majima temporary weapon lifecycle.
if not isServer()then return end
require "MajimaSlugger_Style"
require "ProjectYakuza/NetworkServer"
require "ProjectYakuza/MajimaSluggerBatEquipment"
local PY=ProjectYakuza;local E=PY.MajimaSluggerBatEquipment
if E.server then return end
local S={states={},last={},nextTick=0};E.server=S
local function valid(n)return type(n)=="number"and n==n and n>=1 and n<=9000000000000000 and n==math.floor(n)end
function S.release(p,restore)
    local id=p:getOnlineID();local s=S.states[id];S.states[id]=nil
    if s and s.item then E.remove(p,s.item,true)end
    E.purge(p,nil,true)
    if restore then E.restore(p,s and s.previous)end
    if sendEquip then sendEquip(p)end
end
function S.command(module,command,p,a)
    if module~=E.module or not p or type(a)~="table"or not valid(a.sequence)then return end
    if command~="equip"and command~="release"then return end
    local id=p:getOnlineID();local last=S.last[id]
    if last and last.player==p and a.sequence<last.sequence then return end
    if command=="release"then S.last[id]={player=p,sequence=a.sequence};S.release(p,true);return end
    if p:isDead()or p:getVehicle()or not PY.getStyle(E.style)then return end
    local s=S.states[id]
    if last and last.player==p and a.sequence==last.sequence and not s then return end
    if s and s.player~=p then
        S.release(s.player,false); s=nil
    end
    if not s then
        local previous=p:getModData().MajimaSluggerBatPrevious
        if not previous then
            previous={primary=E.find(p,a.primary)and a.primary or -1,secondary=E.find(p,a.secondary)and a.secondary or -1}
            p:getModData().MajimaSluggerBatPrevious=previous
        end
        local item=E.current(p)or p:getInventory():AddItem(E.itemType)
        if not item then return end
        E.prepare(p,item);s={player=p,item=item,previous=previous};S.states[id]=s
        if sendAddItemToContainer then sendAddItemToContainer(p:getInventory(),item)end
    end
    S.last[id]={player=p,sequence=a.sequence};p:getModData().ProjectYakuzaStyle=E.style
    E.purge(p,s.item,true);E.attach(p,s.item)
    if sendEquip then sendEquip(p)end
    sendServerCommand(p,E.module,"ready",{player=id,sequence=a.sequence,item=s.item:getID()})
end
function S.tick()
    local t=getTimestampMs();if t<S.nextTick then return end;S.nextTick=t+1000
    local active=false;for _ in pairs(S.states)do active=true;break end
    if not active then return end
    local online={};local all=getOnlinePlayers()
    for i=0,all:size()-1 do online[all:get(i)]=true end
    for id,s in pairs(S.states)do
        local p=s.player
        if not online[p]or p:isDead()or p:getModData().ProjectYakuzaStyle~=E.style then S.release(p,true)
        elseif s.item:getContainer()~=p:getInventory()then S.release(p,true)
        else E.prepare(p,s.item);E.purge(p,s.item,true)end
    end
end
Events.OnClientCommand.Add(S.command)
Events.OnTick.Add(S.tick)
Events.OnPlayerDeath.Add(function(p)if p and S.states[p:getOnlineID()]then S.release(p,false)end end)
