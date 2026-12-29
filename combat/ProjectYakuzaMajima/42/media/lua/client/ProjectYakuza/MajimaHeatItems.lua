-- The style owns the primary hand. Only the player's offhand, worn boxing
-- gloves or an explicit Ready for Heat selection can nominate another item.
if isClient() or isServer() then return end
require "ProjectYakuza/Registry"
local PY=ProjectYakuza
if PY.MajimaHeatItems then return PY.MajimaHeatItems end
local I={}
local slugger,thug="majima.slugger","majima.thug"
local styles={[thug]=true,[slugger]=true,["majima.breaker"]=true,["majima.mad_dog"]=true}
local kinds={}
local function register(kind,names)
    for _,name in ipairs(names) do kinds["Base."..name]=kind end
end
-- B42 item IDs, including the same stand-ins used by HeatLibrary/TestItems.
-- The framework's broad knife profile also matches pens and screwdrivers.
register("dagger",{"FightingKnife","HuntingKnife","HuntingKnifeForged","HandguardDagger",
    "KitchenKnife","KitchenKnifeForged","SteakKnife","KnifeButterfly","SwitchKnife",
    "KnifeShiv","GlassShiv","Toothbrush_Shiv","KnifePocket","KnifeFillet","KnifeParing",
    "KnifeSushi","SmallKnife","LargeKnife","LargeKnife_Scrap","Handiknife","CrudeKnife",
    "LongCrudeKnife","FlintKnife","StoneKnifeLong","RailroadSpikeKnife"})
register("bat",{"BaseballBat","BaseballBat_Metal","BaseballBat_Crafted"})
register("pole",{"LongStick"})
register("baton",{"Nightstick"})
register("oneHand",{"Hammer","HammerForged","BallPeenHammer","BallPeenHammerForged",
    "ClubHammer","ClubHammerForged","WoodenMallet","RollingPin","Wrench","PipeWrench"})
register("pipe",{"LeadPipe","MetalPipe"})
register("light",{"Plank","Crowbar","CrowbarForged"})
register("heavy",{"BarBell","BarBell_Forged","Sledgehammer","Sledgehammer2","SledgehammerForged"})
register("knuckles",{"Gloves_BoxingRed","Gloves_BoxingBlue"})
register("kali",{"WoodenStick2"})
register("nunchaku",{"ShortBat"})
register("umbrella",{"ClosedUmbrellaBlue","UmbrellaBlue","ClosedUmbrellaWhite","UmbrellaWhite"})
register("gentleman",{"ClosedUmbrellaBlack","UmbrellaBlack"})
register("parasol",{"ClosedUmbrellaRed","UmbrellaRed","ClosedUmbrellaTINTED","UmbrellaTINTED"})
register("pot",{"Pot"})
register("nails",{"Nails"})
register("firecrackers",{"Firecracker"})
register("orange",{"Orange"})
register("crate",{"BeerPack"})
register("bottle",{"BeerBottle","BeerImported","Whiskey","Wine","Wine2","WineOpen","Wine2Open","PopBottle"})
register("sign",{"SheetMetal"})
register("pliers",{"Pliers"})
register("ball",{"Basketball"})
register("salt",{"Salt","SeasoningSalt"})
register("injection",{"Scalpel"})
register("golf",{"Golfclub"})
register("stove",{"BlowTorch"})
register("stun",{"SheepElectricShears"})

local function usable(item)
    return item and not (item.isBroken and item:isBroken())
        and (not item.getCondition or item:getCondition()>0)
end
local function classify(item,id)
    if not styles[id] or not item then return end
    local kind=kinds[item:getFullType()]
    if not kind or not usable(item) then return end
    if (kind=="kali" or kind=="nunchaku") and id~=slugger then return end
    if (kind=="sign" or kind=="injection") and id~=thug then return end
    if kind=="pot" or kind=="bottle" then
        local fluid=item:getFluidContainer()
        if not fluid or fluid:isEmpty() then return end
        if kind=="pot" and not fluid:isPureFluid(Fluid.Water) then return end
    elseif kind=="stove" or kind=="stun" then
        if item:getCurrentUses()<=0 then return end
    elseif kind=="orange" and item:isRotten() then return end
    return kind
end
function I.supports(item,style)
    return style~=nil and classify(item,style.id)~=nil
end

-- A draw is an equip/ready event. Reading previews, loading a save and
-- finding another item of the same type never refresh the 1.5 second window.
local draws=setmetatable({},{__mode="k"})
function I.ready(p,item)
    if not p then return end
    draws[p]=item and {item=item,untilMs=getTimestampMs()+1500} or nil
end
local function clear(p) draws[p]=nil end
Events.OnEquipSecondary.Add(function(p,item)
    if p and p.isLocalPlayer and p:isLocalPlayer() then I.ready(p,item) end
end)
PY.on("styleChanged",clear)
PY.on("lightAttackStarted",clear)
PY.on("actionStarted",function(c) if c.kind~="styleEntry" then clear(c.player) end end)
Events.OnMainMenuEnter.Add(function() draws=setmetatable({},{__mode="k"}) end)

-- Only look for a partner after a specific matching weapon was readied.
-- The same object can appear in both hand and inventory APIs.
local function second(inv,item)
    local name=item:getFullType()
    local list=inv:getAllTypeRecurse(name)
    for i=0,list:size()-1 do
        local other=list:get(i)
        if other~=item and other:getFullType()==name and usable(other) then return other end
    end
end
function I.read(p,style,override)
    local id=style and style.id
    if not styles[id] or not p or not p:isLocalPlayer() or p:isDead() then return end
    local primary=p:getPrimaryHandItem()
    local inv=p:getInventory()
    local bat=id==slugger and usable(primary) and primary:getFullType()=="Majima.MajimaSluggerBat"
    local explicit=override and override~=primary and inv:containsRecursive(override)
    local item=explicit and override or p:getSecondaryHandItem()
    local kind=item~=primary and classify(item,id) or nil
    if not kind and not explicit and ItemBodyLocation and p.getWornItem then
        local gloves=p:getWornItem(ItemBodyLocation.HANDS)
        if classify(gloves,id)=="knuckles" then item=gloves;kind="knuckles" end
    end
    local loadout={style=id,bat=bat}
    if not kind then return loadout end
    loadout.kind=kind
    loadout.item=item
    loadout.dagger=kind=="dagger"
    local draw=draws[p]
    loadout.fresh=draw and draw.item==item and getTimestampMs()<=draw.untilMs or false
    if id==slugger and (kind=="kali" or kind=="baton" or kind=="nunchaku") then
        loadout.pair=second(inv,item)
    end
    return loadout
end
local function weapon(item)
    return usable(item) and item:getFullType()~="Base.BareHands" and instanceof(item,"HandWeapon")
end
local ordinary={oneHand=true,pipe=true,baton=true}
local standing={umbrella=17,gentleman=18,parasol=19,pot=53,nails=54,firecrackers=55,
    orange=56,bottle=104,sign=106,ball=112,salt=113,injection=114,golf=116,stove=117,
    bat=118,stun=119,heavy=121}
function I.pick(loadout,z,gear,rear,attacking,lowHealth,floor)
    if not loadout or not z or not gear or gear<2 then return end
    local kind,id=loadout.kind,loadout.style
    if floor then
        if kind=="knuckles" then return 40 end
        if kind=="heavy" and id==thug then return 115 end
        if ordinary[kind] then
            if id==thug and rear then return 109 end
            return kind=="pipe" and 39 or 38
        end
        return
    end
    if loadout.bat and kind=="dagger" and gear>=3 and lowHealth then return 86 end
    if loadout.pair then
        if kind=="nunchaku" then return gear>=3 and 127 or 126 end
        if kind=="baton" then return gear>=3 and 132 or 105 end
        if kind=="kali" then
            if gear>=3 then return 103 end
            if weapon(z:getPrimaryHandItem()) or weapon(z:getSecondaryHandItem()) then return 128 end
            return 63
        end
    end
    if kind=="dagger" then
        -- Surface placement for 098/099 is handled by the scene selector.
        if loadout.fresh then return 14 end
        return
    end
    if kind=="pole" then return loadout.fresh and 16 or 24 end
    if ordinary[kind] then return loadout.fresh and 15 or 120 end
    if kind=="pliers" then return attacking and 108 or 107 end
    if kind=="crate" then return id==thug and not rear and 102 or 125 end
    if kind=="light" then return rear and 124 or 123 end
    if loadout.bat and (not kind or kind=="bat") then
        if gear==2 then return 118 end
        return -- Slugger's own third-bar bat move remains in control.
    end
    return standing[kind]
end
PY.MajimaHeatItems=I
return I
