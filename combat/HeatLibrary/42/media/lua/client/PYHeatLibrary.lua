if isClient() or isServer() then return end
require "ISUI/ISContextMenu"
require "ISUI/ISToolTip"
local L=require "HeatLibrary/Runtime"
local itemsForTest=require "HeatLibrary/TestItems"
local PY=ProjectYakuza
local sections={
    {"Style defaults","native"},{"Weapons","weapon"},{"Objects","prop"},{"Counters","counter"},
    {"Grabs","grab"},{"Combo finishers","finisher"},{"Ground","floor"},{"Walls","wall"},{"Crowds","crowd"},{"Team moves","team"}
}
-- The source catalog groups these two under Grabs. Keep its original
-- metadata while filing them by their trigger in the test menu.
local groups={h23221_shimeotoshi_omote="counter",h23320_finishblow="finisher"}
-- Source styles identify the player character, even in a team scene.
-- Automatic selection is a separate property of the installed style rules.
local majima={name="Majima",count=0}
local kiryu={name="Kiryu",count=0}
local shared={name="Shared",count=0}
local characters={majima,kiryu,shared}
local owners={thug=majima,slugger=majima,breaker=majima,mad_dog=majima,
    brawler=kiryu,rush=kiryu,beast=kiryu,dragon=kiryu}
local function character(m)
    local owner
    for _,id in ipairs(m.styles) do
        local who=owners[id]
        if who and owner and owner~=who then return shared end
        owner=who or owner
    end
    return owner or shared
end
local automatic={}
local roster={{"majima.thug","Thug"},{"majima.slugger","Slugger"},
    {"majima.breaker","Breaker"},{"majima.mad_dog","Mad Dog"}}
for _,m in ipairs(L.native) do
    local styles=automatic[m.scene] or {}
    styles[m.style]=true
    automatic[m.scene]=styles
end
for scene,styles in pairs(automatic) do
    local names={}
    for _,pair in ipairs(roster) do
        if styles[pair[1]] then names[#names+1]=pair[2] end
    end
    automatic[scene]=#names==#roster and "all four Majima styles" or table.concat(names,", ")
end
for _,section in ipairs(sections) do
    local items={}
    for _,m in ipairs(section[2]=="native" and L.native or L.moves) do
        if section[2]=="native" or (groups[m.scene] or m.category)==section[2] then items[#items+1]=m end
    end
    table.sort(items,function(a,b)return a.name<b.name end)
    section[3]=items
    if section[2]~="native" then
        for _,m in ipairs(items) do
            local owner=character(m)
            local key=section[2]
            owner[key]=owner[key] or {}
            table.insert(owner[key],m)
            owner.count=owner.count+1
        end
    end
end
local function defaultsFor(styleId,all)
    local items={}
    for _,m in ipairs(all) do
        if m.style==styleId then items[#items+1]=m end
    end
    return items
end
local function sub(parent,title)
    local option=parent:addOption(title,nil,nil)
    local menu=ISContextMenu:getNew(parent)
    parent:addSubMenu(option,menu)
    return menu
end
local function use(p,styleId,m)
    if L.select(p,m and m.scene,styleId) then
        local added=itemsForTest.give(p,m,styleId)
        local label=m and m.name or "Style defaults"
        p:setHaloNote(added and label.."  +  "..added or label)
    end
end
local function itemLabel(p)
    return "Give test items  "..(itemsForTest.enabled(p) and "ON" or "OFF")
end
local function toggleItems(p,styleId)
    local current=PY.getPlayerStyle(p)
    if not current or current.id~=styleId or not PY.isEquipped(p) then return end
    p:getModData().PYHeatLibraryGiveItems=not itemsForTest.enabled(p)
    local added=itemsForTest.give(p,L.selected(p),styleId)
    p:setHaloNote(itemLabel(p)..(added and "  +  "..added or ""))
end
local function debugLabel(enabled)
    return "Ignore Heat (debug)  "..(enabled and "ON" or "OFF")
end
local function toggleDebug(p)
    local enabled=L.toggleIgnoreHeat(p)
    if enabled~=nil then p:setHaloNote(debugLabel(enabled)) end
end
local function entry(menu,p,styleId,m,original,selected)
    local auto=automatic[m.scene]
    local prefix=auto and "" or "[U] "
    local name=prefix.."G"..m.gear.."   "..m.name..(m.adapted and " *" or "")
    local items,placeholder
    if not original then
        items,placeholder=itemsForTest.description(m,styleId)
        if placeholder then name=name.."  [Placeholder]" end
    end
    local opt
    if original then
        opt=menu:addOption(name,p,use,styleId)
    else
        opt=menu:addOption(name,p,use,styleId,m)
        if selected==m then menu:setOptionChecked(opt,true) end
    end
    local tip=ISToolTip:new();tip:initialise();tip:setVisible(false)
    tip:setName(prefix..m.name)
    local desc="Gear "..m.gear.."  /  "..m.cost.." Heat"
    if not original and L.ignoresHeat(p) then desc=desc.."  (ignored for debugging)" end
    if original then
        desc=desc.." <LINE> Restore style controls, then use the following setup. <LINE> "..m.control
        if m.control:find("Ready ",1,true) then
            desc=desc.." <LINE> Right-click a carried item and choose Ready for Heat, or equip it in your secondary hand."
        end
    else
        if auto then
            desc=desc.." <LINE> Available through style defaults for "..auto.."."
        else
            desc=desc.." <LINE> [U] Manual selection only. No automatic style trigger."
        end
        local count=#m.roles
        desc=desc.." <LINE> "..L.setup(m)
        if m.prop=="car" then
            desc=desc.." beside a parked KI5 vehicle. Use an intact, unlocked, closed passenger door."
            desc=desc.." <LINE> On the R32, either entry picks the move that fits your side. Aim near the door handle."
        end
        if count>1 then desc=desc.." <LINE> Needs "..count.." nearby zombies, including any partner." end
        if items~="" and itemsForTest.enabled(p) then
            desc=desc.." <LINE> Adds missing items to inventory   "..items
        elseif placeholder then
            desc=desc.." <LINE> Test items (off)   "..items
        end
        desc=desc.." <LINE> Aim and press "..PY.Bindings.label("heatAction").." to perform."
        desc=desc.." <LINE> <LINE> Original setup   "..m.control
        if m.adapted then desc=desc.." <LINE> * Adapted from a related variant." end
    end
    tip.description=desc;opt.toolTip=tip
end
local function category(parent,title,items,p,styleId,native,selected)
    if not items or #items==0 then return end
    local menu=sub(parent,title.."  ("..#items..")")
    local page=menu
    for i,m in ipairs(items) do
        if #items>13 and (i-1)%11==0 then
            local last=math.min(i+10,#items)
            page=sub(menu,i.." - "..last.."    "..string.sub(m.name,1,25))
        end
        entry(page,p,styleId,m,native,selected)
    end
end
function L.menu(number,context,worldobjects,test)
    if test then return end
    local p=getSpecificPlayer(number)
    if not p or not PY.isEquipped(p) then return end
    local style=PY.getPlayerStyle(p)
    if not style then return end
    local selected=L.selected(p)
    local root=sub(context,"Heat Actions")
    local def=root:addOption("Use style defaults",p,use,style.id)
    if not selected then root:setOptionChecked(def,true) end
    local enabled=L.ignoresHeat(p)
    local toggle=root:addOption(debugLabel(enabled),p,toggleDebug)
    root:setOptionChecked(toggle,enabled)
    local tip=ISToolTip:new();tip:initialise();tip:setVisible(false)
    tip:setName("Ignore Heat for library moves")
    tip.description="Skip gear requirements and all Heat costs for selected library moves. <LINE> Style defaults keep their normal costs. Resets on return to the main menu."
    toggle.toolTip=tip
    local gear=root:addOption(itemLabel(p),p,toggleItems,style.id)
    root:setOptionChecked(gear,itemsForTest.enabled(p))
    local gearTip=ISToolTip:new();gearTip:initialise();gearTip:setVisible(false)
    gearTip:setName("Give test items")
    gearTip.description="Adds missing equipment when you select a move or turn this on. Your style stays equipped. Items remain after testing. <LINE> [Placeholder] marks a substitute. Only new substitutes get [Heat placeholder] in their inventory name."
    gear.toolTip=gearTip
    local defaults=sections[1]
    category(root,defaults[1],defaultsFor(style.id,defaults[3]),p,style.id,true,selected)
    for _,owner in ipairs(characters) do
        if owner.count>0 then
            local menu=sub(root,owner.name.."  ("..owner.count..")")
            for _,section in ipairs(sections) do
                category(menu,section[1],owner[section[2]],p,style.id,false,selected)
            end
        end
    end
end
Events.OnFillWorldObjectContextMenu.Add(L.menu)
local U=PY.HeatRushUI
local render=U.renderEligibility
function U:renderEligibility(p,active)
    render(self,p,active)
    if active or not p or not p:isAiming() or PY.activeActions[p] then return end
    local m=L.selected(p);if not m then return end
    local ticket,reason=L.find(p,PY.stateFor(p),PY.getPlayerStyle(p),m)
    if ticket and ticket.door then m=ticket.door.move end
    local text=(L.ignoresHeat(p) and "[Ignore Heat]  " or "")..m.name..(reason and "  /  "..reason or "")
    local x,y=math.floor(self.width*.5),math.floor(self.height*.67+84)
    self:drawTextCentre(text,x+1,y+1,0,0,0,.95,UIFont.Small)
    self:drawTextCentre(text,x,y,1,.92,.72,1,UIFont.Small)
end
L.sections=sections
L.ready=true
