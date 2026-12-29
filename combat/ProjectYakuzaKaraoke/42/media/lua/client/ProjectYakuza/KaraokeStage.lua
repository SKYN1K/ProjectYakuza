require "ProjectYakuza/Registry"
require "TimedActions/ISTimedActionQueue"
require "TimedActions/WalkToTimedActionF"

local Stage = {}
ProjectYakuza.KaraokeStage = Stage

-- B42 Standing Microphone faces north, Guitar Speaker Cabinets face south.
-- Use the full wine-coloured rug fill. A directional multipart rug can
-- show its borders inside the stage in the perspective renderer.
local MIC = "appliances_com_01_68"
local SPEAKER = "recreational_01_80"
local RUG = "floors_rugs_01_62"
local oldRugs = {}
for _,i in ipairs({24,25,32,33,40,41}) do oldRugs["floors_rugs_01_" .. i] = true end
local function square(x, y, z)
    return getCell():getGridSquare(x, y, z)
end

local function available(player)
    return not isClient() and not isServer() and player and player:getCurrentSquare()
        and not player:isDead() and not player:getVehicle()
end

local function marker(obj)
    if obj:hasModData() then return obj:getModData().ProjectYakuzaKaraoke end
end

-- Refresh only surviving pieces tagged by the old stage. Keep the same
-- objects, floor, list positions and mod data. Never fill a removed piece.
local function refreshRug(stage)
    if stage.rugChecked then return end
    stage.rugChecked = true
    local sprite = getSprite(RUG)
    if not sprite then return end
    local x, y = math.floor(stage.x), math.floor(stage.y)
    for dx=-1,1 do
        for dy=0,1 do
            local sq = square(x+dx, y+dy, stage.z)
            local objects = sq and sq:getObjects()
            if objects then
                for i=0,objects:size()-1 do
                    local obj = objects:get(i)
                    local tag = marker(obj)
                    if tag and tag.x == x and tag.y == y and tag.z == stage.z
                        and obj:getSprite() and oldRugs[obj:getSprite():getName()] then
                        obj:setSprite(sprite)
                        if FBORenderChunk then obj:invalidateRenderChunkLevel(FBORenderChunk.DIRTY_REDRAW) end
                    end
                end
            end
        end
    end
end

-- A stage lives entirely on its world objects, including across chunk reloads.
-- Store integer anchors on disk and expose the singer's position in world units.
local function stageOn(sq, micOnly)
    if not sq then return end
    local objects = sq:getObjects()
    for i = objects:size() - 1, 0, -1 do
        local obj = objects:get(i)
        local m = marker(obj)
        if m and m.z == sq:getZ() and (not micOnly or
                (m.x == sq:getX() and m.y + 1 == sq:getY()
                    and obj:getSprite() and obj:getSprite():getName() == MIC)) then
            return {x = m.x + 0.5, y = m.y + 0.8, z = m.z}
        end
    end
end

local function hasMic(stage)
    return stage and stageOn(square(math.floor(stage.x), math.floor(stage.y) + 1, stage.z), true)
end

local function nearest(player, includeBroken)
    if not available(player) then return end
    local origin = player:getCurrentSquare()
    local best, distance = nil, 3 * 3
    for x = origin:getX() - 4, origin:getX() + 4 do
        for y = origin:getY() - 4, origin:getY() + 4 do
            local stage = stageOn(square(x, y, origin:getZ()), not includeBroken)
            if stage then
                local d = player:DistToSquared(stage.x, stage.y)
                if d <= distance then best, distance = stage, d end
            end
        end
    end
    return best
end

function Stage.nearby(player)
    return nearest(player, false)
end

function Stage.atMic(player, stage)
    local ready = available(player) and stage and player:getCurrentSquare():getZ() == stage.z
        and player:DistToSquared(stage.x, stage.y) <= 0.35 * 0.35 and hasMic(stage) ~= nil
    if ready then refreshRug(stage) end
    return ready
end

local function clear(sq, player)
    if not sq or not sq:getFloor() or sq:HasStairs() or sq:hasSlopedSurface()
        or sq:isSolid() or sq:isSolidTrans() or sq:getVehicleContainer()
        or sq:has("BlocksPlacement") or sq:has("tree") or sq:has(IsoFlagType.water) then
        return false
    end
    local moving = sq:getMovingObjects()
    for i = 0, moving:size() - 1 do
        if moving:get(i) ~= player then return false end
    end
    local objects = sq:getObjects()
    for i = 0, objects:size() - 1 do
        local obj = objects:get(i)
        local props = obj:getProperties()
        if marker(obj) or (props and props:has("MoveType") and props:get("MoveType") == "FloorRug") then
            return false
        end
    end
    return true
end

local function blocked(a, b)
    return a:isBlockedTo(b) or a:isWindowTo(b) or a:isDoorTo(b)
end

local function footprint(x, y, z, player)
    local tiles = {}
    for dx = -1, 1 do
        for dy = 0, 1 do
            local sq = square(x + dx, y + dy, z)
            if not sq then return end
            if player and (not clear(sq, player)
                or (dy == 1 and blocked(sq, tiles[#tiles]))
                or (dx > -1 and blocked(sq, tiles[#tiles - 1]))) then return end
            tiles[#tiles + 1] = sq
        end
    end
    return tiles
end

local function takeDown(tiles, x, y, z)
    for _, sq in ipairs(tiles) do
        local objects = sq:getObjects()
        for i = objects:size() - 1, 0, -1 do
            local obj = objects:get(i)
            local m = marker(obj)
            if m and m.x == x and m.y == y and m.z == z then
                sq:RemoveTileObject(obj)
            end
        end
        sq:RecalcAllWithNeighbours(true)
    end
end

function Stage.spawn(player)
    if not available(player) then return false, "Stand on foot in single-player." end
    local origin = player:getCurrentSquare()
    local x, y, z = origin:getX(), origin:getY(), origin:getZ()
    local tiles = footprint(x, y, z, player)
    if not tiles then return false, "Clear three tiles across here and three directly south." end

    local function add(sq, name, rug)
        local sprite = getSprite(name)
        if not sprite then error("Missing stage sprite " .. name) end
        local obj = IsoObject.new(getCell(), sq, sprite)
        obj:getModData().ProjectYakuzaKaraoke = {x = x, y = y, z = z}
        if rug then
            sq:AddTileObject(obj, sq:getObjects():indexOf(sq:getFloor()) + 1)
        else
            sq:AddTileObject(obj)
        end
    end

    local ok, err = pcall(function()
        for _, sq in ipairs(tiles) do add(sq, RUG, true) end
        add(tiles[1], SPEAKER)
        add(tiles[5], SPEAKER)
        add(tiles[4], MIC)
        for _, sq in ipairs(tiles) do sq:RecalcAllWithNeighbours(true) end
    end)
    if not ok then
        takeDown(tiles, x, y, z)
        print("[ProjectYakuzaKaraoke] Stage placement failed: " .. tostring(err))
        return false, "Could not set up the karaoke stage."
    end
    return true, "Right-click the stage and choose Sing karaoke."
end

function Stage.remove(player)
    if not available(player) then return false, "Stand on foot in single-player." end
    local stage = nearest(player, true)
    if not stage then return false, "Stand within three tiles of a karaoke stage." end
    local x, y, z = math.floor(stage.x), math.floor(stage.y), stage.z
    local tiles = footprint(x, y, z)
    if not tiles then return false, "Move closer to the karaoke stage." end
    takeDown(tiles, x, y, z)
    return true, "Karaoke stage removed."
end

local function arrived(player, stage, callback)
    if not Stage.atMic(player, stage) then return false, "The microphone is out of reach." end
    player:faceLocationF(stage.x, stage.y + 0.7)
    return callback(player, stage)
end

function Stage.approach(player, stage, callback)
    if not available(player) or not hasMic(stage) then return false, "No karaoke microphone found." end
    if Stage.atMic(player, stage) then return arrived(player, stage, callback) end
    local target = Position3D.new(stage.x, stage.y, stage.z)
    local walk = ISWalkToTimedActionF:new(player, target)
    walk:setOnComplete(arrived, player, stage, callback)
    if not ISTimedActionQueue.add(walk) then return false, "Cannot walk to the microphone." end
    return true, "Walking to the microphone."
end

local function sing(player, stage)
    local ok, message = ProjectYakuza.Karaoke.open(player, stage)
    if not ok and message then HaloTextHelper.addText(player, message) end
end

Events.OnFillWorldObjectContextMenu.Add(function(index, context, objects, test)
    if test and ISWorldObjectContextMenu.Test then return true end
    local player = getSpecificPlayer(index)
    if not available(player) then return end
    for _, obj in ipairs(objects) do
        local stage = stageOn(obj:getSquare())
        if hasMic(stage) then
            if test then return ISWorldObjectContextMenu.setTest() end
            context:addOption("Sing karaoke", player, sing, stage)
            return
        end
    end
end)

return Stage
