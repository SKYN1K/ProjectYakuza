-- Only an explicit library selection can grant inventory items. The style
-- weapon stays equipped because the combat controller checks it every tick.
if isClient() or isServer() then return end
local props=require "HeatLibrary/PropPlayback"
local T={}
-- Model IDs and script item IDs differ in B42. The steel knuckle is a
-- standalone mesh, so use the stock boxing gloves as its wearable equivalent.
local items={
    SteelKnuckle="Gloves_BoxingRed", FightingKnife="FightingKnife", HuntingKnife="HuntingKnife",
    Umbrella_Closed_Blue="ClosedUmbrellaBlue", Umbrella_Closed_Black="ClosedUmbrellaBlack",
    Umbrella_Closed_Red="ClosedUmbrellaRed", Umbrella_Closed_White="ClosedUmbrellaWhite",
    CookingPot="Pot", Nails="Nails", Firecracker="Firecracker", RoundFood_Orange="Orange",
    BeerBottle="BeerBottle", Pliers="Pliers", Salt="Salt", CarBattery="CarBattery1",
    BeerBottleSixpack="BeerPack", MetalSheet="SheetMetal", BasketBall="Basketball",
    Scalpel="Scalpel", BlowTorch="BlowTorch", SheepShears_Electric="SheepElectricShears",
    ShortBat="ShortBat", LongShaft="LongStick", SledgeHammer="Sledgehammer",
    BaseballBat_Metal="BaseballBat_Metal", BaseballBat="BaseballBat", GolfClub="Golfclub",
    WoodenStick_Hand="WoodenStick2", Nightstick="Nightstick", LeadPipe="LeadPipe",
    Plank="Plank", BarBell="BarBell"
}
-- Match both the prop and the requested equipment. A nightstick is a valid
-- one-handed weapon, but stands in for a tonfa in the two paired moves.
local substitutes={
    SteelKnuckle="brass knuckles", CarBattery="oversized object",
    BeerBottleSixpack="beer crate", MetalSheet="shop sign", BasketBall="bowling ball",
    Scalpel="syringe", BlowTorch="tabletop stove", SheepShears_Electric="stun gun",
    ShortBat="nunchaku", WoodenStick_Hand="kali sticks", Nightstick="tonfa",
    LongShaft="street pole", CookingPot="pot of boiling water"
}
function T.enabled(p)
    return p:getModData().PYHeatLibraryGiveItems~=false
end
function T.required(m,styleId)
    local result={}
    -- An opponent's weapon, a stolen item or a nearby fixture isn't loadout.
    if not m or not m.equipment or m.equipment=="" then return result end
    local function add(model)
        if model=="BaseballBat" and styleId=="majima.slugger" then model="BaseballBat_Metal" end
        local id=items[model]
        if not id then return end
        local full="Base."..id
        if result[1] and result[1].id==full then result[1].count=2
        else
            local placeholder=substitutes[model]==m.equipment and m.equipment or nil
            result[#result+1]={id=full,count=1,placeholder=placeholder}
        end
    end
    add(props.primary[m.scene])
    add(props.offhand[m.scene])
    return result
end
local function itemName(id)
    local script=getScriptManager():FindItem(id)
    return script and script:getDisplayName() or id
end
local function display(req,count)
    local name=itemName(req.id)
    if req.id=="Base.Pot" then name=name.." with water" end
    if req.placeholder then name=name.." [placeholder for "..req.placeholder.."]" end
    return count==1 and name or tostring(count).." x "..name
end
function T.description(m,styleId)
    local names,placeholder={},false
    for _,req in ipairs(T.required(m,styleId)) do
        names[#names+1]=display(req,req.count)
        if req.placeholder then placeholder=true end
    end
    return table.concat(names,", "),placeholder
end
-- Scalding uses ordinary clean water. Never heat, refill or rename an
-- existing pot, including one holding a different liquid or a mixture.
local function hasWater(item)
    local fluid=item:getFluidContainer()
    return fluid and not fluid:isEmpty() and fluid:isPureFluid(Fluid.Water)
end
function T.give(p,m,styleId)
    if not m or not T.enabled(p) or not p:isLocalPlayer() or p:isDead() then return end
    local inv=p:getInventory()
    local granted,failed={},false
    for _,req in ipairs(T.required(m,styleId)) do
        local owned=inv:getAllTypeRecurse(req.id)
        local count=0
        for i=0,owned:size()-1 do
            local item=owned:get(i)
            if (not item.isBroken or not item:isBroken()) and (req.id~="Base.Pot" or hasWater(item)) then
                count=count+1
            end
        end
        local added=0
        for i=count+1,req.count do
            local item=getScriptManager():FindItem(req.id) and inv:AddItem(req.id)
            if not item then failed=true;break end
            if req.id=="Base.Pot" then
                local fluid=item:getFluidContainer()
                if fluid and fluid:isEmpty() then fluid:addFluid(Fluid.Water,fluid:getCapacity()) end
                if not hasWater(item) then
                    inv:Remove(item)
                    failed=true
                    break
                end
            end
            if req.placeholder then
                item:setName(itemName(req.id).." [Heat placeholder]")
                item:setCustomName(true)
                item:getModData().PYHeatLibraryPlaceholder=req.placeholder
            end
            added=added+1
        end
        if added>0 then granted[#granted+1]=display(req,added) end
    end
    if failed then granted[#granted+1]="Some test items unavailable" end
    if #granted>0 then return table.concat(granted,", ") end
end
return T
