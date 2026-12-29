-- Automatic single-player Heat selection. Only the optional test menu
-- overrides these rules. No test items, manual choices or free Heat here.
if isClient() or isServer() then return end
require "ProjectYakuza/MajimaGears"
require "ProjectYakuza/MajimaDaggerScenes"
local S=require "ProjectYakuza/MajimaScenePlayer"
local T=require "ProjectYakuza/MajimaHeatTargets"
local I=require "ProjectYakuza/MajimaHeatItems"
local W=require "ProjectYakuza/MajimaReadyItem"
local grab=require "ProjectYakuza/MajimaGrabHeat"
local doors=require "HeatLibrary/KI5Doors"
local scenery=require "HeatLibrary/Scenery"
local props=require "HeatLibrary/PropPlayback"
local moves=require "ProjectYakuza/MajimaHeatCatalog"
local setups=require "ProjectYakuza/MajimaHeatSetups"
local PY=ProjectYakuza
if PY.MajimaAutomaticHeat then return PY.MajimaAutomaticHeat end
local H,R,G=PY.HeatRush,PY.HeatRushRules,PY.MajimaGears
local A={props=props,defaults={}}
PY.MajimaAutomaticHeat=A
local allowed={}
local grabbing={thug=true,breaker=true}
local isTableGrab={[51]=true,[52]=true,[135]=true,[136]=true}
local dagger={[14]=true,[97]=true,[98]=true,[99]=true}
moves[14]=require "ProjectYakuza/MadDog/PYHeat014"
moves[97]=require "ProjectYakuza/MadDog/PYHeat097"
moves[98]=require "ProjectYakuza/MadDog/PYHeat098"
moves[99]=require "ProjectYakuza/MadDog/PYHeat099"
for id,m in pairs(moves) do
    S.register(m)
    scenery.setup(m)
    allowed[id]={}
    for _,key in ipairs(m.styles) do
        -- Mad Dog already has its own dagger draw and counter selector.
        if (grabbing[key] or key=="slugger" or key=="mad_dog")
                and (not isTableGrab[id] or grabbing[key]) and not (key=="mad_dog" and dagger[id]) then
            local style="majima."..key
            allowed[id][style]=true
            A.defaults[#A.defaults+1]={style=style,scene=m.scene,name=m.name,category=m.category,
                gear=m.gear,cost=m.cost,control=assert(setups[id],m.scene)}
        end
    end
end
function A.get(id)return moves[id]end
function A.manual(p)
    local lib=PY.HeatLibrary
    return lib and lib.selected and lib.selected(p)~=nil
end

-- Held targets stay locked by the grab until the handoff. Check the
-- actual door or tile without mistaking that lock for another attacker.
function A.fixture(p,z,m,held)
    if m.prop=="car" then
        local d=doors.find(p,z,m,doors.nearby(p))
        if not d then return end
        return d.pose,d,function()return doors.valid(d,p,z,not held)end
    end
    local pose=scenery.find(p,z,m)
    if not pose then return end
    local level=math.floor(p:getZ())
    return pose,nil,function()
        if math.floor(p:getZ())~=level then return false end
        local new=scenery.find(p,z,m)
        return new and new.x==pose.x and new.y==pose.y and new.fx==pose.fx and new.fy==pose.fy
            and new.highDrop==pose.highDrop
    end
end
function A.highDrop(p,z,pose)return pose.highDrop==true end
grab.install(A)

local function weak()return setmetatable({},{__mode="k"})end
local cache,labels,delegating=weak(),weak(),weak()
local launched,pending=weak(),weak()
local function reset(p)cache[p]=nil;labels[p]=nil;launched[p]=nil;pending[p]=nil end
PY.on("styleChanged",reset)
PY.on("actionStarted",function(c)reset(c.player)end)
PY.on("comboCancelled",reset)
Events.OnMainMenuEnter.Add(function()
    cache,labels,delegating=weak(),weak(),weak()
    launched,pending=weak(),weak()
end)

-- Only the last hit of each Breaker double can release its recovery for
-- Aerial Whirl. Keep the actual victims of this swing, never a bystander.
PY.on("combatHit",function(p,z)
    local s=PY.stateFor(p)
    local move=s and s.active and s.finisherMove
    if not move or not move.breakerFollow or move.noKnockback or not z then return end
    local hit=launched[p]
    if not hit or hit.stamp~=s.multiHitToken or hit.move~=move then
        hit={move=move,stamp=s.multiHitToken,victims=weak()}
        launched[p]=hit
    end
    hit.victims[z]=true
    cache[p]=nil
end)
local function followup(p,s,style)
    local hit=launched[p]
    if not hit or style.id~="majima.breaker" or not s.active or s.starting or s.recoveryReleased
            or not s.confirmedHit or s.multiHitToken~=hit.stamp or s.finisherMove~=hit.move
            or p:GetVariable("ProjectYakuzaHitMarker")~=hit.move.nodeValue then return end
    local c=PY.activeActions[p]
    if c and (c.kind~="finisher" or c.action~=hit.move) then return end
    if PY.NativeContacts and not PY.NativeContacts.ready(p,s,hit.move) then return end
    return hit
end

-- Give an intentional prop priority over generic unarmed or bat finishes.
-- Direction and the opponent's current attack can change the prop variant.
local function itemChoice(p,z,load,gear)
    return I.pick(load,z,gear,T.rear(p,z),T.attacking(p,z),
        load.bat and load.dagger and T.lowHealth(p),z:isOnFloor())
end
local function near(p,z,id)
    if id==29 then return T.bounced(p,z) end
    local m=moves[id]
    if m.groundHeat then return R.validFor(p,z,m) end
    if not S.standing(z) then return false end
    if id==35 then
        -- Weapon Grab starts with a run-up of almost three tiles.
        local d=(p:getX()-z:getX())^2+(p:getY()-z:getY())^2
        return d>=1.8^2 and R.validTarget(p,z,3.55)
    end
    if id==89 or id==87 or id==88 then return R.validTarget(p,z,2.5) end
    if id==90 then return R.validTarget(p,z,3) end
    if id==97 or id==92 or id==108 then return R.validTarget(p,z,1.5) end
    return R.validFor(p,z,m)
end
local function conditionStillTrue(p,z,style,id,gear,load,fromItem)
    if fromItem then
        local now=I.read(p,style,W.current(p,style))
        if not now or now.item~=load.item or now.pair~=load.pair or now.kind~=load.kind or now.bat~=load.bat then return false end
        -- actionStarted consumed the draw. Its keypress has already been accepted.
        now.fresh=load.fresh
        if id==98 or id==99 then return now.dagger end
        return itemChoice(p,z,now,gear)==id
    end
    for _,which in ipairs(T.options(p,style,z,S.nearby(p),gear)) do
        if which==id then return true end
    end
    return false
end

-- Move the exact weapon before damage settlement can create a corpse.
-- A dropped, replaced or moved item never becomes a second copy.
local function disarm(ticket,p)
    local z,item=ticket.z,ticket.disarm
    if not item or z:isDead() or T.weapon(z)~=item or item:getWorldItem() then return end
    local source=item:getContainer()
    if source and source~=z:getInventory() then return end
    local bag=p:getInventory()
    if not bag or bag:containsRecursive(item) then return end
    if z:getPrimaryHandItem()==item then z:setPrimaryHandItem(nil) end
    if z:getSecondaryHandItem()==item then z:setSecondaryHandItem(nil) end
    z:removeAttachedItem(item)
    if source then source:Remove(item) end
    bag:AddItem(item)
end
local function try(p,style,z,list,gear,load,id,fromItem)
    if not id or not allowed[id] or not allowed[id][style.id] then return end
    local m=moves[id]
    if gear<m.gear or #list<#m.roles or not near(p,z,id) or not PY.Sandbox.actionAllowed(style,"heatAction",m) then return end
    local function offhandFree()
        if not props.offhand[m.scene] then return true end
        local off=p:getSecondaryHandItem()
        return not off or off==load.item or off==load.pair
    end
    if not offhandFree() then return end
    local pose,door,check
    if m.scenery then
        pose,door,check=A.fixture(p,z,m,false)
        if not pose then return end
    end
    local ticket=S.ticket(p,m,z,list,pose,id==89 and T.flanker or nil)
    if not ticket then return end
    if fromItem then ticket.readyItem=load.item end
    if id==35 or id==85 then
        ticket.disarm=T.weapon(z)
        ticket.onFinish=disarm
    end
    local primary=p:getPrimaryHandItem()
    ticket.validate=function()
        local active=PY.getPlayerStyle(p)
        if not near(p,z,id) or not PY.NetworkProtocol.path(p,z:getX(),z:getY()) or A.manual(p)
                or not active or active.id~=style.id or p:getPrimaryHandItem()~=primary
                or G.level(PY.actionHeat(p,m))~=gear or (check and not check()) then return false end
        if not offhandFree() then return false end
        if m.wall then
            local now=PY.GrabRules.wall(p,z,m)
            local prev=ticket.pose
            if not now or now.wallX~=prev.wallX or now.wallY~=prev.wallY or
                now.wallNX~=prev.wallNX or now.wallNY~=prev.wallNY then return false end
        end
        if id==89 and not T.flanker(p,z,ticket.cast[2].z) then return false end
        if ticket.disarm and T.weapon(z)~=ticket.disarm then return false end
        return conditionStillTrue(p,z,style,id,gear,load,fromItem)
    end
    return ticket,m
end

local function choose(p,style,gear,aim,neutral,follow)
    local list=S.nearby(p)
    if #list==0 then return end
    local load=I.read(p,style,W.current(p,style))
    if not load then return end
    for _,entry in ipairs(list) do
        local z=entry.z
        local ticket,m,bat
        if aim and neutral then
            local id=itemChoice(p,z,load,gear)
            -- The default Slugger bat should not mask Dagger Deflection.
            if id==118 and load.bat and not load.item then bat=id
            else
                ticket,m=try(p,style,z,list,gear,load,id,true)
                if ticket then return ticket,m end
            end
            if load.dagger and not z:isOnFloor() then
                ticket,m=try(p,style,z,list,gear,load,98,true)
                if not ticket then ticket,m=try(p,style,z,list,gear,load,99,true) end
                if ticket then return ticket,m end
            end
        end
        for _,id in ipairs(T.options(p,style,z,list,gear)) do
            if (neutral and (aim or id==90)) or (aim and id==29 and (not follow or follow.victims[z])) then
                ticket,m=try(p,style,z,list,gear,load,id,false)
                if ticket then return ticket,m end
            end
        end
        if bat then
            ticket,m=try(p,style,z,list,gear,load,bat,true)
            if ticket then return ticket,m end
        end
    end
end
local function find(p,s,style,force)
    if not p or not p:isLocalPlayer() or not G.owns(style) or not PY.isEquipped(p)
            or H.tickets[p] or A.manual(p) or p:hasTimedActions()
            or (PY.HeatActions.remaining and PY.HeatActions.remaining(p)>0) then return end
    local follow=followup(p,s,style)
    if not follow and (PY.isBusy(p) or p:isAttackStarted() or p:isPerformingAttackAnimation()) then return end
    local aim=p:isAiming() and isMouseButtonDown(1)
    local run=style.id=="majima.breaker" and (p:isRunning() or p:isSprinting())
    if not (aim or run) or not PY.Defense.safe(p,run) then return end
    local gear=G.level(PY.getHeat(p))
    if gear<2 then return end
    local now=getTimestampMs()
    local neutral=not follow and R.noCombo(s,style,now)
    if not neutral and style.id~="majima.breaker" then return end
    local old=cache[p]
    if not force and old and old.follow==follow and old.style==style.id and old.gear==gear and old.aim==aim and old.run==run
            and old.neutral==neutral and now<old.untilMs then return old.ticket,old.move end
    local ticket,m=choose(p,style,gear,aim,neutral,follow)
    cache[p]={style=style.id,gear=gear,aim=aim,run=run,neutral=neutral,ticket=ticket,move=m,follow=follow,untilMs=now+100}
    return ticket,m,follow
end
A.find=find

-- The framework checks running attacks before Heat. Reserve the shared
-- button only on the press where a valid Coiling Strike can actually start.
local hooked
local function runningPriority()
    local run=PY.RunningAttacks
    if not run or hooked==run or not run.update or not run.pause or not run.players then return end
    hooked=run
    local update=run.update
    function run.update(p)
        if p and p:isLocalPlayer() and (p:isRunning() or p:isSprinting())
                and PY.Bindings.down("finisher") and PY.Bindings.down("heatAction")
                and not (run.players[p] and run.players[p].heavy) then
            local style=PY.getPlayerStyle(p)
            if style and style.id=="majima.breaker" then
                local ticket,m=find(p,PY.stateFor(p),style,true)
                if ticket and m==moves[90] then
                    run.players[p]=run.players[p] or {}
                    run.pause(p)
                    return
                end
            end
        end
        return update(p)
    end
end
if PY.RunningAttacks then runningPriority() else Events.OnGameStart.Add(runningPriority) end

-- Both preview and input use the same search. Never submit the preview
-- itself and never let a fallback request a second automatic action.
local candidate,input=H.weaponCandidate,H.weaponInput
function H.weaponCandidate(p,s,style,force)
    if p and not delegating[p] then
        local ticket,m=find(p,s,style,force)
        if ticket then
            H.previews[p]=nil
            labels[p]=m.name
            return ticket.z,m
        end
    end
    return candidate(p,s,style,force)
end
function H.weaponInput(p,s,style,pressed)
    local waiting=p and pending[p]
    if waiting then
        -- Let Runtime finish the outgoing swing, then start the paid
        -- action only if its original victim is still in the air.
        if getTimestampMs()>waiting.untilMs or not style or style.id~="majima.breaker"
                or not p:isAiming() or not isMouseButtonDown(1) or not waiting.ticket.validate() then
            pending[p]=nil
        elseif not PY.isBusy(p) and not p:isAttackStarted() and not p:isPerformingAttackAnimation() then
            pending[p]=nil
            if not p:hasTimedActions() and PY.isEquipped(p) and PY.Defense.safe(p) then
                return S.begin(p,style,moves[29],waiting.ticket,false,props)
            end
        else return false end
    end
    if not pressed or not p or not G.owns(style) then return input(p,s,style,pressed) end
    local ticket,m,follow=find(p,s,style,true)
    if ticket and follow then
        pending[p]={ticket=ticket,untilMs=getTimestampMs()+450}
        s.recoveryReleased=true
        p:setMeleeDelay(0)
        if PY.releaseNativeAttack then PY.releaseNativeAttack(p)
        else
            p:setPerformingAttackAnimation(false)
            p:reportEvent("ActiveAnimFinishing")
        end
        return true
    end
    if ticket then return S.begin(p,style,m,ticket,false,props) end
    delegating[p]=true
    local result=input(p,s,style,pressed)
    delegating[p]=nil
    return result
end
local ui=PY.HeatRushUI
local render=ui.renderEligibility
function ui:renderEligibility(p,active)
    if p then labels[p]=nil end
    render(self,p,active)
    local name=p and labels[p]
    if not name or active or (self.promptAlpha or 0)<=0 then return end
    local x,y=math.floor(self.width*.5),math.floor(self.height*.67+84)
    self:drawTextCentre(name,x+1,y+1,0,0,0,self.promptAlpha,UIFont.Medium)
    self:drawTextCentre(name,x,y,1,.94,.77,self.promptAlpha,UIFont.Medium)
end
return A
