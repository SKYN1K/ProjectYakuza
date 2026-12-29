require "NishikiFight_Style"
require "ProjectYakuza/Runtime"
local PY=ProjectYakuza

-- B42 can roll a knockdown AFTER OnWeaponHitCharacter has already accepted
-- a standing stun. Reconcile only the very next tick of that same swing.
-- Never move an actor, issue extra damage, or override an established fall.
if isClient() then return end
local pending=setmetatable({},{__mode="k"})
PY.on("combatHit",function(p,z,item,damage)
    if not z or not instanceof(z,"IsoZombie") or not damage or damage<=0 or z:isDead()
        or z:isOnFloor() or z:isKnockedDown() or z:isCrawling() then return end
    local style=PY.getPlayerStyle(p)
    if not style or style.id~="nishikiyama.fighting" then return end
    local s=PY.stateFor(p)
    local move=s.finisherMove or s.activeLightMove
    if not s.active or not move or not move.noKnockback or move.hitResponse~="light" then return end
    pending[z]={owner=p,stamp=s.multiHitToken,style=style.id,time=getTimestampMs()}
end)
Events.OnTick.Add(function()
    for z,hit in pairs(pending) do
        pending[z]=nil
        local stun=PY.HitResponses.stuns[z]
        if stun and stun.owner==hit.owner and stun.style==hit.style and getTimestampMs()-hit.time<160
            and not z:isDead() and not z:isOnFloor() and not z:isCrawling() and z:isKnockedDown()
            and PY.stateFor(hit.owner).multiHitToken==hit.stamp then
            z:setKnockedDown(false)
            PY.HitResponses.holdStun(z)
        end
    end
end)

-- Rush 3 can hand off three frames after contact. The two-kick branch
-- reaches its first contact another 25 frames later. The ordinary 620 ms
-- reaction can finish before that contact. Only extend a live stun from
-- this owner's immediately preceding hit when the player commits the kick.
local setup=setmetatable({},{__mode="k"})
PY.on("combatHit",function(p,z,item,damage)
    if not z or not instanceof(z,"IsoZombie") or not damage or damage<=0 or z:isDead()
        or z:isOnFloor() or z:isKnockedDown() or z:isCrawling() then return end
    local s=PY.stateFor(p)
    if not s.active or s.finisherMove or s.activeLightMove~=PY.NishikiFight_Moves.Rush3 then return end
    local facing=p:getForwardDirection()
    setup[p]={target=z,at=getTimestampMs(),fx=facing:getX(),fy=facing:getY()}
end)
PY.on("attackCommitted",function(p,style,move)
    local prior=setup[p]
    setup[p]=nil
    if not prior or move~=PY.NishikiFight_Moves.Finish3 or not style or style.id~="nishikiyama.fighting" then return end
    local z,t=prior.target,getTimestampMs()
    local stun=PY.HitResponses.stuns[z]
    if t-prior.at>300 or not stun or stun.owner~=p or stun.style~=style.id or stun.untilAt<=t
        or z:isDead() or z:isOnFloor() or z:isKnockedDown() or z:isCrawling() or math.abs(p:getZ()-z:getZ())>.25 then return end
    local f=p:getForwardDirection()
    local dx,dy=z:getX()-p:getX(),z:getY()-p:getY()
    local distance=math.sqrt(dx*dx+dy*dy)
    if distance>.90 or distance<.01 or f:getX()*prior.fx+f:getY()*prior.fy<.94
        or f:getX()*dx+f:getY()*dy<distance*.90 then return end
    local speed=PY.Heat.attackHeatMultiplier(p)
    local window=1000*move.impact*move.duration/math.max(1,speed)+40
    if t+window>stun.untilAt then
        -- The framework keeps the original hard deadline, handles death,
        -- knockdown and equipment changes, and restores movement itself.
        PY.HitResponses.stun(z,{style=style.id,durationMs=window,maxDurationMs=1950},p)
    end
end)
