require "ProjectYakuza/Registry"

-- Only existing local zombies participate. They walk on the normal navigation
-- mesh. No teleports, permanent AI changes or world sounds to pull a horde.
local A = {}
ProjectYakuza.KaraokeAudience = A
local show
local radius, capacity = 12, 15
local function pacify(z)
    if not show or z:getTarget() ~= show.player then return false end
    local attacking = z:isAttacking() or z:isZombieAttacking(show.player)
    z:setTarget(nil)
    z:setAttackOutcome("fail")
    local path = z:getPathFindBehavior2()
    if path:isGoalCharacter() and path:getTargetChar() == show.player then
        path:cancel()
        z:setPath2(nil)
        z:setPathing(false)
        z:setMoving(false)
        local seat = show.members[z]
        if seat and not seat.standing then
            seat.nextPath = math.min(seat.nextPath, getTimestampMs()+320)
        end
    end
    if attacking then z:setDefaultState() end
    return true
end

local function usable(sq)
    return sq and sq:getRoom() == show.room and sq:getFloor() and sq:isFree(false)
        and not sq:HasStairs() and not sq:hasSlopedSurface() and not sq:getVehicleContainer()
        and not sq:has("tree") and not sq:has(IsoFlagType.water) and not sq:haveFire()
        and sq:isCouldSee(show.player:getPlayerNum())
end

local function seats()
    local result, pos = {}, show.stage
    -- Keep the first two rows free for the travelling camera where possible.
    -- In a small room, use spots nearer to the mic instead.
    for _, row in ipairs({4,5,6,3,2}) do
        for _, offset in ipairs({0,-1,1,-2,2}) do
            local x, y = math.floor(pos.x)+offset, math.floor(pos.y)+row
            local sq = getCell():getGridSquare(x, y, pos.z)
            if usable(sq) then
                result[#result+1] = {x=x+.5, y=y+.5, z=pos.z, sq=sq}
                if #result == capacity then return result end
            end
        end
    end
    return result
end

local function stopRoute(z, seat)
    local path = z:getPathFindBehavior2()
    if path:isGoalLocation() and path:isTargetLocation(seat.x, seat.y, seat.z) then
        path:cancel()
        z:setPath2(nil)
        z:setPathing(false)
        z:setMoving(false)
    end
end

local function release(z, seat)
    seat.occupant = nil
    if seat.standing then
        z:setIgnoreMovement(seat.ignore)
        z:setDeferredMovementEnabled(seat.deferred)
        z:setUseless(seat.useless)
        seat.standing = false
    elseif not z:isDead() then stopRoute(z, seat) end
end

local function eligible(z)
    if z:isDead() or z:getTarget() or z:isCrawling() or z:isOnFloor() or z:isKnockedDown()
        or z:isFakeDead() or z:isClimbing() or z:isSitAgainstWall() or z:isOnFire() then return false end
    local sq = z:getCurrentSquare()
    return sq and sq:getZ() == show.stage.z and sq:getRoom() == show.room
        and z:DistToSquared(show.stage.x, show.stage.y) <= radius*radius
end

local function stand(z, seat)
    if not seat.standing then
        if not seat.extra then stopRoute(z, seat) end
        seat.useless, seat.ignore = z:isUseless(), z:getIgnoreMovement()
        seat.deferred, seat.standing = z:isDeferredMovementEnabled(), true
        z:setDefaultState()
        z:setMoving(false)
        z:setUseless(true)
        z:setIgnoreMovement(true)
        z:setDeferredMovementEnabled(false)
    end
    z:faceLocationF(show.stage.x,show.stage.y)
end

local function guide(z, seat, now)
    if seat.extra or z:DistToSquared(seat.x,seat.y) <= .55*.55 then
        stand(z, seat)
    elseif seat.standing or now > seat.deadline then
        -- A shove, blocked route or occupied square mustn't leave a spectator stuck.
        release(z, seat)
        show.members[z] = nil
        show.retry[z] = now + 10000
    elseif now >= seat.nextPath then
        z:pathToLocationF(seat.x, seat.y, seat.z)
        seat.nextPath = now + 2400
    end
end

-- Stop close stragglers from crowding the mic when all the rows are full.
-- Do not depend on the player's no-attack flag being available outside debug.
local function guard(z)
    if not show.members[z] and z:DistToSquared(show.stage.x,show.stage.y) < 3*3
        and eligible(z) and not z:isUseless() and not z:getIgnoreMovement() then
        local fallback = {extra=true}
        show.members[z] = fallback
        stand(z, fallback)
    end
end

local function onZombie(z)
    if pacify(z) then guard(z) end
end

local function invite(list, now)
    local available = {}
    for i=0,list:size()-1 do
        local z = list:get(i)
        pacify(z)
        if not show.members[z] and now >= (show.retry[z] or 0) and eligible(z)
            and not z:isUseless() and not z:getIgnoreMovement() and z:isDeferredMovementEnabled()
            and z:getCurrentSquare():isCouldSee(show.player:getPlayerNum()) then
            available[#available+1] = z
        end
    end
    for _, seat in ipairs(show.seats) do
        if #available == 0 then break end
        if not seat.occupant and usable(seat.sq) then
            local nearest, best = nil, math.huge
            for i,z in ipairs(available) do
                local d = z:DistToSquared(seat.x,seat.y)
                if d < best then nearest, best = i, d end
            end
            local z = available[nearest]
            if seat.sq:getMovingObjects():isEmpty() or z:getCurrentSquare() == seat.sq then
                table.remove(available, nearest)
                show.members[z], seat.occupant = seat, z
                seat.deadline, seat.nextPath = now+22000, now
                guide(z,seat,now)
            end
        end
    end
    for _,z in ipairs(available) do guard(z) end
end

function A.front()
    if not show or not show.seats then return end
    for _,seat in ipairs(show.seats) do
        if seat.standing and seat.occupant and seat.y > show.stage.y+3 then
            return {x=seat.occupant:getX(),y=seat.occupant:getY(),z=seat.z}
        end
    end
end

function A.update()
    if not show then return end
    local now = getTimestampMs()
    if now < show.nextUpdate then return end
    show.nextUpdate = now + 220
    for z,seat in pairs(show.members) do
        pacify(z)
        if not eligible(z) or (not seat.extra and not usable(seat.sq)) then
            release(z, seat)
            show.members[z] = nil
        else guide(z,seat,now) end
    end
    if now < show.nextScan then return end
    show.nextScan = now + 1500
    local list = getCell():getZombieList()
    if list:size() == 0 then return end
    if not show.seats or #show.seats == 0 then
        show.room = show.player:getCurrentSquare():getRoom()
        show.seats = seats()
    end
    invite(list, now)
end

function A.stop()
    if not show then return end
    local old = show
    show = nil
    old.player:setZombiesDontAttack(old.protected)
    Events.OnZombieUpdate.Remove(onZombie)
    for z,seat in pairs(old.members) do
        local ok, err = pcall(release,z,seat)
        if not ok then print("[ProjectYakuzaKaraoke] Audience cleanup: "..tostring(err)) end
    end
end

function A.start(p, target)
    A.stop()
    show = {player=p, stage=target, members={}, retry=setmetatable({}, {__mode="k"}),
        nextScan=0, nextUpdate=0, protected=p:isZombiesDontAttack()}
    p:setZombiesDontAttack(true)
    Events.OnZombieUpdate.Add(onZombie)
    A.update()
end
