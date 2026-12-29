-- Selection only. The caller supplies ScenePlayer.nearby's path-checked
-- candidates and handles placement, costs, input and any weapon transfer.
if isClient() or isServer() then return end
require "ProjectYakuza/HeatRushRules"
local PY=ProjectYakuza
local R=PY.HeatRushRules
local T={}

local function side(p,z)
    local f=z:getForwardDirection()
    return (p:getX()-z:getX())*f:getX()+(p:getY()-z:getY())*f:getY()
end
function T.rear(p,z)
    return side(p,z)<-.05
end
function T.attacking(p,z)
    if not z:isAttacking() or z:getTarget()~=p or z:getAttackDidDamage()
            or z:GetVariable("ZombieBiteDone")=="true" then return false end
    local outcome=z:getAttackOutcome()
    return outcome=="start" or outcome=="success"
end
function T.lowHealth(p)
    local rules=PY.LowHealthRules
    local cfg=rules.forStyle(PY.getPlayerStyle(p)) or rules.defaults
    local health=p:getBodyDamage():getOverallBodyHealth()
    local active=PY.LowHealthFeedback and PY.LowHealthFeedback.states[p]
    return health>0 and (health<=cfg.threshold or active~=nil and health<cfg.recover)
end

-- Only a weapon actually in a hand qualifies. Embedded blades, inventory
-- loot and broken weapons cannot start a counter or be disarmed this way.
local function empty(item)
    return not item or item:getType()=="BareHands"
end
local function held(item)
    if not empty(item) and instanceof(item,"HandWeapon") and item:getCondition()>0
            and not (item.isBroken and item:isBroken()) then return item end
end
function T.weapon(z)
    return held(z:getPrimaryHandItem()) or held(z:getSecondaryHandItem())
end
local function weaponKind(item)
    if not item then return end
    if item:isRanged() then
        if item:isAimedFirearm() then return "gun" end
        return
    end
    local name=string.lower(item:getType())
    if string.find(name,"_broken",1,true) then return end
    if string.find(name,"katana",1,true) then return "katana" end
    if string.find(name,"sword",1,true) then return "sword" end
    if string.find(name,"baseballbat",1,true) or string.find(name,"shortbat",1,true) then return "bat" end
    -- Several two-handed spears include the attached knife in the item ID.
    if not item:isTwoHandWeapon() and (string.find(name,"knife",1,true) or string.find(name,"dagger",1,true)
            or string.find(name,"tanto",1,true) or string.find(name,"shiv",1,true)) then return "knife" end
end

local function eligible(p,z)
    return R.targetKind(z)=="zombie" and not z:isDead() and not z:isUseless()
        and math.abs(p:getZ()-z:getZ())<.25 and not PY.GrabRules.locks[z]
        and not (z.isCrawling and z:isCrawling() or z.isFakeDead and z:isFakeDead()
            or z.isReanimate and z:isReanimate())
        and z:GetVariable("ProjectYakuzaGrabbed")~="true"
        and z:GetVariable("ProjectYakuzaHeatRushVictim")~="true"
        and (p:getX()-z:getX())^2+(p:getY()-z:getY())^2<=16
end

local function airborne(p,z)
    local juggle=PY.Juggling and PY.Juggling.get(z)
    if juggle then return juggle.owner==p and juggle.remaining>0 and juggle.hardRemaining>0 end
    -- Breaker's ordinary launch is a native knockdown. Its usable window
    -- ends on floor contact, before a ground Heat action becomes available.
    return z:isKnockedDown() and z:getAttackedBy()==p
end
function T.bounced(p,z)
    return eligible(p,z) and not z:isOnFloor() and airborne(p,z)
end

-- Friendly Fire opens with one opponent on either side, both 1.5 tiles
-- away. Allow approach angles down to 120 degrees, never a pair in front.
function T.flanker(p,z,other)
    local x,y=z:getX()-p:getX(),z:getY()-p:getY()
    local u,v=other:getX()-p:getX(),other:getY()-p:getY()
    local a,b=x*x+y*y,u*u+v*v
    return a>.01 and b>.01 and a<=2.5^2 and b<=2.5^2 and x*u+y*v<=-.5*math.sqrt(a*b)
end
local function crowd(p,z,list,needTrio,needFlank)
    local first,trio,flanked
    for _,entry in ipairs(list) do
        local other=entry.z
        local flank=needFlank and not flanked and T.flanker(p,z,other)
        if other~=z and other~=first and (flank or needTrio and not trio)
                and eligible(p,other) and PY.MajimaScenePlayer.standing(other) then
            if first then trio=true else first=other end
            if flank then flanked=true end
            if (not needTrio or trio) and (not needFlank or flanked) then break end
        end
    end
    return trio,flanked
end

local floor={groundHeat=true,requiresFloor=true}
function T.options(p,style,z,list,gear)
    local id=type(style)=="table" and style.id or style
    local thug,breaker=id=="majima.thug",id=="majima.breaker"
    local result={}
    if not gear or gear<2 or not (thug or breaker or id=="majima.slugger" or id=="majima.mad_dog")
            or not eligible(p,z) then return result end
    if z:isOnFloor() then
        if R.validFor(p,z,floor) then
            if thug and T.lowHealth(p) then result[#result+1]=44 end
            -- Thug already has a face-up Neck Kick.
            if not thug or z:isFallOnFront() then result[#result+1]=37 end
        end
        return result
    end
    if id=="majima.mad_dog" then return result end -- Its dagger selector owns 097.
    if breaker and airborne(p,z) then
        local dx,dy=z:getX()-p:getX(),z:getY()-p:getY()
        local f=p:getForwardDirection()
        local distance=math.sqrt(dx*dx+dy*dy)
        if distance>.01 and dx*f:getX()+dy*f:getY()>=.5*distance and crowd(p,z,list,true,false) then
            result[1]=29
        end
        return result
    end
    if not PY.MajimaScenePlayer.standing(z) or not R.validTarget(p,z,4) then return result end
    local item=T.weapon(z)
    local kind=weaponKind(item)
    local front=side(p,z)>.05
    if kind=="knife" and item==z:getPrimaryHandItem() and T.attacking(p,z) then result[1]=97 end
    if thug then
        if kind=="knife" or kind=="bat" then result[#result+1]=35
        elseif front and kind=="gun" then result[1]=85
        elseif front and gear>=3 and empty(z:getPrimaryHandItem()) and empty(z:getSecondaryHandItem())
                and T.attacking(p,z) then result[1]=92 end
    elseif breaker then
        if front and kind=="sword" then result[1]=87
        elseif front and kind=="katana" then result[1]=88 end
        if #list>=2 then
            local d=(p:getX()-z:getX())^2+(p:getY()-z:getY())^2
            local run=#list>=3 and gear>=3 and d<=9 and (p:isRunning() or p:isSprinting())
            if d>2.5^2 and not run then return result end
            local trio,flanked=crowd(p,z,list,run,d<=2.5^2)
            if run and trio then result[#result+1]=90 end
            if flanked then result[#result+1]=89 end
        end
    end
    return result
end
return T
