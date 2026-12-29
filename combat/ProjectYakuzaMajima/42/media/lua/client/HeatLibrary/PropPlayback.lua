-- The Heat handler advances its action itself. It has no engine timed action
-- on which to setOverrideHandModelsString, and the real weapon owns damage.
if isClient() or isServer() then return end
require "ProjectYakuza/Runtime"
local PY=ProjectYakuza
if PY.HeatLibraryPropPlayback then return PY.HeatLibraryPropPlayback end
local P={primary=require "HeatLibrary/Props"}
local doors=require "HeatLibrary/KI5Doors"
P.offhand={
    h22020_gs_zetsugi_sude="WoodenStick_Hand",
    h3020_2katana_10combo="WoodenStick_Hand",
    h3320_kari_soul="WoodenStick_Hand",
    h23180_dosubat="FightingKnife",
    h3070_combo_weapontonfa="Nightstick",
    h3350_tonfa_soul="Nightstick",
    h3310_nuntyaku="ShortBat",
    h3311_nuntyaku_mjm="ShortBat",
}
P.enemy={
    h1050_buki_jibaku="BaseballBat",
    h1051_buki_jibaku_t="Plank",
    h1055_buki_jibaku_h="SledgeHammer",
    h1480_snatch_weapon="FightingKnife",
    h23050_dosuori="FightingKnife",
    h23090_katana_kudaki="Katana",
    h23091_katana_kudaki_b="Katana",
    h23170_bukinusumi_gun="Handgun",
    h23190_shiraha="Katana",
    h23191_shiraha_b="Katana",
    h23350_dosu_hajiki="FightingKnife",
}
local empty="ProjectYakuza_EmptyHand"
local active,drawn={},{}
local prepare=PY.prepareToken
function PY.prepareToken(item)
    if item and drawn[item] then return false end
    return prepare(item)
end
local function refresh(p)
    if p.resetEquippedHandsModels then p:resetEquippedHandsModels()
    else p:resetModelNextFrame() end
end
local function draw(a,model)
    a.sprite=model
    if a.held:getWeaponSprite()~=model then
        a.held:setWeaponSprite(model)
        refresh(a.character)
    end
end

-- Extra models use a fresh detached unarmed weapon, never a character's own
-- bare hands. It has no inventory, world placement, item grant or loot entry.
local function attach(s,p,model,secondary)
    if not model or not p or p:isDead() then return end
    if secondary then
        if p:getSecondaryHandItem() then return end
    elseif not instanceof(p,"IsoZombie") or p:getPrimaryHandItem() then return end
    local item=instanceItem("Base.BareHands")
    if not item or item:getContainer() or item:getWorldItem()
        or item==s.action.held or (p.getBareHands and item==p:getBareHands()) then return end
    item:setWeaponSprite(model)
    if item.getStaticModel and item:getStaticModel()~=model then return end
    s.extra={owner=p,item=item,secondary=secondary}
    if secondary then p:setSecondaryHandItem(item)
    else
        -- B42 updates useHandWeapon as a side effect of assigning primary.
        s.extra.previousWeapon=p:getUseHandWeapon()
        p:setPrimaryHandItem(item)
    end
    refresh(p)
    return model
end
local function remove(extra)
    local p,item=extra.owner,extra.item
    -- Never clear the replacement if another system took over a slot.
    if p:getSecondaryHandItem()==item then p:setSecondaryHandItem(nil) end
    if p:getPrimaryHandItem()==item then
        p:setPrimaryHandItem(nil)
        if not extra.secondary and not p:getPrimaryHandItem() and extra.previousWeapon then
            p:setUseHandWeapon(extra.previousWeapon)
        end
    end
    -- A forced disarm or a mod may have moved our exact proxy elsewhere.
    local bag=item:getContainer()
    if bag then bag:Remove(item) end
    local object=item:getWorldItem()
    if object and object:getSquare() then object:getSquare():transmitRemoveItemFromSquare(object) end
    refresh(p)
end
function P.finish(a)
    doors.finish(a.context.target.door)
    local s=active[a]
    if not s then return end
    active[a]=nil
    local item=a.held
    if item and drawn[item]==a then
        drawn[item]=nil
        if a.sprite~=s.original and item:getWeaponSprite()==a.sprite then
            item:setWeaponSprite(s.original)
            refresh(a.character)
        end
    end
    if s.extra then remove(s.extra) end
    if s.hidLeft then a.character:setHideEquippedHandL(false) end
    a.offhandSprite=nil
    a.enemySprite=nil
    a.sprite=nil
end
function P.start(a)
    local p,item=a.character,a.held
    local target=a.context.target
    if target.door then
        local valid=a.isValid
        function a:isValid()
            -- The native lock marks the victim useless before the first
            -- animation frame. Check target eligibility only before locking.
            return valid(self) and doors.valid(target.door,p,target.z,not self.started)
        end
    end
    if active[a] or a.cleaned or not p:isLocalPlayer() or not item or drawn[item]
        or p:getPrimaryHandItem()~=item or not item.getWeaponSprite
        or (p.getBareHands and item==p:getBareHands()) then return end
    local scene=a.context.action.scene
    local style=a.context.style.id
    local original=item:getWeaponSprite()
    if not original or (item.getModelIndex and item:getModelIndex()~=-1
        and item.getWeaponSpritesByIndex and item:getWeaponSpritesByIndex()) then return end
    local model=P.primary[scene] or empty
    if model=="BaseballBat" and style=="majima.slugger" then model="BaseballBat_Metal" end
    if original=="Majima_Demonfire" and (model=="FightingKnife" or model=="HuntingKnife"
        or scene=="h23350_dosu_hajiki") then model=original end
    local s={action=a,original=original}
    active[a]=s
    drawn[item]=a
    -- The primary style token displays the prop. Avoid showing a second
    -- copy in the other hand. For pairs, keep the real offhand in place.
    if target.readyItem and target.readyItem==p:getSecondaryHandItem()
            and target.readyItem~=item and not P.offhand[scene] and not p:isHideEquippedHandL() then
        s.hidLeft=true
        p:setHideEquippedHandL(true)
    end
    if scene=="h23161_bukinusumi_dosu_01" or scene=="h23160_bukinusumi_dosu" then
        s.delayed=model
        model=empty
    end
    draw(a,model)
    if P.offhand[scene] then
        a.offhandSprite=attach(s,p,P.offhand[scene],true)
    elseif P.enemy[scene] then
        a.enemySprite=attach(s,a.context.target.z,P.enemy[scene],false)
    end
end
function P.update(a,t)
    local door=a.context.target.door
    if door then doors.update(door,a.character,t) end
    local s=active[a]
    if not s then return end
    if s.delayed and t*30>=80 and a.character:getPrimaryHandItem()==a.held
        and a.held:getWeaponSprite()==a.sprite then
        draw(a,s.delayed)
        s.delayed=nil
    end
end

-- Scene cleanup normally precedes damage settlement and corpse creation.
-- These hooks cover forced stops, style changes and exits outside that path.
local function restore(owner)
    for a,s in pairs(active) do
        if not owner or a.character==owner or (s.extra and s.extra.owner==owner) then P.finish(a) end
    end
end
PY.on("styleChanged",restore)
Events.OnSave.Add(function()restore()end)
Events.OnMainMenuEnter.Add(function()restore()end)
Events.OnPlayerDeath.Add(restore)
Events.OnZombieDead.Add(restore)
Events.OnTick.Add(function()
    for a,s in pairs(active) do
        local p=a.character
        if a.cleaned or PY.activeActions[p]~=a.context or p:isDead() or p:getPrimaryHandItem()~=a.held then
            P.finish(a)
        elseif s.extra then
            local x=s.extra
            if x.owner:isDead() or x.item:getContainer() or x.item:getWorldItem()
                or (x.secondary and x.owner:getSecondaryHandItem()~=x.item)
                or (not x.secondary and x.owner:getPrimaryHandItem()~=x.item) then
                remove(x)
                s.extra=nil
                a.enemySprite=nil
                a.offhandSprite=nil
            end
        end
    end
end)
PY.HeatLibraryPropPlayback=P
return P
