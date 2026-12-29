require "ProjectYakuza/Registry"

-- A cutaway dresses the six stage squares and the space behind them. The
-- survivor, spectators, permanent floor and stage stay at their world positions.
local Sets, current = {}
if ProjectYakuza.KaraokeSets then ProjectYakuza.KaraokeSets.stop() end
ProjectYakuza.KaraokeSets = Sets

local tiles = {}
local function tile(name)
    tiles[#tiles + 1] = name
    return name
end
local function series(prefix, indices)
    local names = {}
    for i, index in ipairs(indices) do names[i] = tile(prefix .. index) end
    return names
end

-- Single-tile fills share a full diamond and don't depend on rotation.
local floors = series("floors_rugs_01_", {60,61,62,87})
local teal, plum, wine, charcoal = floors[1], floors[2], floors[3], floors[4]
local function wall(prefix, north)
    return {north=tile(prefix .. north), west=tile(prefix .. (north-1))}
end
-- Matched full-height WallN and WallW faces. Their corners meet at the
-- north-west boundary of the square. No cutaway windows or curtain rods.
local oak = wall("walls_exterior_wooden_01_", 25)
local brick = wall("walls_exterior_house_01_", 53)
local indigo = wall("walls_interior_house_02_", 65)
local blue = wall("walls_interior_house_02_", 33)
local smoke = wall("walls_interior_house_03_", 37)
local crimson = wall("walls_interior_house_02_", 113)
local barLamp, whiteLamp = tile("lighting_indoor_02_81"), tile("lighting_indoor_02_61")
local bar, stool = tile("location_restaurant_bar_01_61"), tile("location_restaurant_bar_01_26")
local lighthouse = tile("walls_decoration_01_42")
local kit = series("recreational_01_", {65,64,69})
local art = series("location_entertainment_gallery_01_", {56,57,58})
local beach = series("walls_decoration_01_", {44,45})
local gameA, gameB = tile("recreational_01_16"), tile("recreational_01_20")
local speaker, amp = tile("recreational_01_80"), tile("recreational_01_72")
local chair = tile("furniture_seating_indoor_01_12")
local rattan = tile("furniture_seating_indoor_02_41")

-- One unbroken material behind the singer, with contrasting side returns.
-- Two washes graze the wall. The steady third light keeps faces readable.
local themes = {
    PYK_01 = {style="ballad", carpet=wine, wall=oak, side=brick,
        colors={{.92,.47,.16},{.48,.18,.07},{.50,.38,.26}}},
    PYK_02 = {style="rock", carpet=charcoal, wall=brick, side=smoke,
        colors={{.91,.07,.03},{.12,.19,.68},{.39,.31,.24}}},
    PYK_03 = {style="disco", carpet=plum, wall=indigo, side=crimson,
        colors={{.87,.07,.65},{.04,.67,.91},{.44,.37,.31}}},
    PYK_04 = {style="disco", carpet=teal, wall=blue, side=indigo,
        colors={{.02,.58,.69},{.12,.13,.86},{.39,.35,.30}}},
    PYK_05 = {style="rock", carpet=charcoal, wall=smoke, side=oak,
        colors={{.77,.35,.03},{.10,.66,.29},{.43,.34,.22}}},
    PYK_06 = {style="disco", carpet=wine, wall=crimson, side=oak,
        colors={{.94,.04,.12},{.46,.04,.61},{.47,.31,.23}}},
}

-- Old versions could be saved with scenery in a chunk. Retain the old
-- names only for the marker-gated cleanup hook at the end of this file.
series("floors_rugs_01_", {28,29,36,37,44,45,116,117,124,125,132,133})
series("floors_rugs_02_", {0,1,4,5,7})
series("fixtures_windows_curtains_01_", {6,14,30,38,78,94})
series("location_entertainment_theatre_01_", {138,162,186,210,234,258})
series("location_restaurant_bar_01_", {25,64,65,66})
series("recreational_01_", {1,8,9})
tile("vegetation_indoor_01_10")

local function square(s, dx, dy)
    local sq = s.cell:getGridSquare(s.x+dx, s.y+dy, s.z)
    if not sq or sq:getRoom() ~= s.room or not sq:getFloor() or sq:getVehicleContainer()
        or sq:HasStairs() or sq:hasSlopedSurface() or sq:haveFire() or sq:has(IsoFlagType.water) then return end
    return sq
end

local function openSquare(s, dx, dy)
    local sq = square(s, dx, dy)
    if sq and sq:isFree(true) and not sq:has("BlocksPlacement") and not sq:has("tree")
        and sq:isCouldSee(s.player:getPlayerNum()) then return sq end
end

local function cameraRoom(s)
    for dx = -2, 2 do
        local prev = square(s, dx, 1)
        for dy = 2, 4 do
            local sq = square(s, dx, dy)
            if not prev or not sq or not sq:isFree(false) or sq:isBlockedTo(prev)
                or sq:isWindowTo(prev) or sq:isDoorTo(prev) then return false end
            prev = sq
        end
    end
    return true
end

-- The installed Viewpoint mesher reads the square's object list and discards
-- getDoRender()==false. A visibility change invalidates its cached chunk.
local function display(obj, visible)
    obj:setDoRender(visible)
    if FBORenderChunk then obj:invalidateRenderChunkLevel(FBORenderChunk.DIRTY_REDRAW) end
end

-- Append only visual objects: AddTileObject also registers live furniture,
-- rebuilds navigation, clears burntOut and adjusts existing item offsets.
local function put(s, sq, name)
    if not sq or not name then return end
    local sprite = getSprite(name)
    if not sprite then return end
    local obj = IsoObject.new(s.cell, sq, sprite)
    obj:getModData().PYKaraokeScenery = true
    obj:setNoPicking(true)
    obj:setDoRender(false)
    s.props[#s.props + 1] = {sq=sq, obj=obj}
    sq:getObjects():add(obj)
    display(obj, true)
end

-- The singer keeps the stage anchor while using the handheld mic. Restore
-- only the exact stand we hid, even if another mic occupies the same tile.
local hiddenStand
function Sets.showStand(stage, visible)
    if not stage then return end
    local x, y = math.floor(stage.x), math.floor(stage.y)
    local sq = getCell():getGridSquare(x, y+1, stage.z)
    local previous = hiddenStand
    if visible then hiddenStand = nil end
    if not sq then return end
    local objects = sq:getObjects()
    for i=0,objects:size()-1 do
        local obj = objects:get(i)
        local tag = obj:hasModData() and obj:getModData().ProjectYakuzaKaraoke
        if tag and tag.x == x and tag.y == y and tag.z == stage.z
            and obj:getSprite() and obj:getSprite():getName()=="appliances_com_01_68" then
            if visible and previous == obj then
                display(obj,true)
            elseif not visible and obj:getDoRender() then
                hiddenStand = obj
                display(obj,false)
            end
            return
        end
    end
end

local function hideStage(s, sq)
    local objects = sq:getObjects()
    for i=0,objects:size()-1 do
        local obj = objects:get(i)
        local tag = obj:hasModData() and obj:getModData().ProjectYakuzaKaraoke
        if tag and tag.x == s.x and tag.y == s.y and tag.z == s.z and obj:getDoRender() then
            s.hidden[#s.hidden+1] = obj
            display(obj, false)
        end
    end
end

-- Prefer a single, continuous wall to decorations squeezed onto isolated
-- open squares. The six stage squares are ours. All additional squares
-- must be visible, level, unoccupied and in the singer's room.
local function plan(s)
    local grid = {}
    for y=-2,1 do
        grid[y] = {}
        for x=-4,5 do
            local sq
            if math.abs(x) <= 1 and y >= 0 then
                sq = square(s,x,y)
                if not sq then error("Stage square is unavailable") end
                hideStage(s,sq)
            else
                sq = openSquare(s,x,y)
            end
            grid[y][x] = sq
        end
    end
    local bestWidth, back, score = 1, 0, 0
    for y=0,-2,-1 do
        local width = 4
        for row=y,0 do
            for x=0,width do
                local left, right = grid[row][-x], grid[row][x]
                if not left or not right or (row < 0 and
                    (not grid[row+1][-x] or not grid[row+1][x] or
                     left:isBlockedTo(grid[row+1][-x]) or right:isBlockedTo(grid[row+1][x]))) then
                    width = x-1
                    break
                end
            end
        end
        local rank = width - y*1.5
        if width >= 1 and rank > score then
            bestWidth,back,score = width,y,rank
        end
    end
    return grid, bestWidth, back
end

local function backdrop(s, grid, w, back)
    local theme = s.theme
    for y=back,1 do
        for x=-w,w do put(s,grid[y][x],theme.carpet) end
    end
    -- Match the wall's native north and west edges. The right return
    -- belongs to the square immediately east of the carpet.
    for x=-w,w do
        local sq = grid[back][x]
        if not sq:has("WallN") and not sq:has("WallNW") and not sq:has("WindowN") then
            put(s,sq,theme.wall.north)
        end
    end
    for _,x in ipairs({-w,w+1}) do
        for y=back,1 do
            local sq = grid[y][x]
            if not sq or sq:has("WallW") or sq:has("WallNW") or sq:has("WindowW") then break end
            put(s,sq,theme.side.west)
        end
    end
end

local function furnish(s, grid, w, back)
    -- Clear sight lines on the three center tiles and through the first
    -- row behind the singer. Smaller rooms keep the wrap and light only.
    if back > -2 or w < 2 then return end
    local row = grid[back]
    local wing = math.min(3,w)
    local song = s.song
    if song == "PYK_01" then
        if w >= 3 then
            put(s,row[-3],bar)
            put(s,row[-2],bar)
            put(s,grid[-1][-3],stool)
        end
        put(s,row[-wing],barLamp)
        put(s,row[wing],lighthouse)
    elseif song == "PYK_02" then
        if w == 4 then
            for i=1,3 do put(s,row[i-5],kit[i]) end
        else
            put(s,row[-wing],kit[2])
        end
        put(s,row[wing],speaker)
        if w >= 3 then put(s,row[2],amp) end
    elseif song == "PYK_03" then
        put(s,row[-wing],gameB)
        put(s,row[wing],gameA)
        if w >= 3 then
            for _,x in ipairs({-2,2}) do put(s,row[x],whiteLamp) end
        end
    elseif song == "PYK_04" then
        if w >= 3 then
            put(s,row[-3],beach[1])
            put(s,row[-2],beach[2])
        end
        put(s,row[wing],rattan)
    elseif song == "PYK_05" then
        if w == 4 then
            for i=1,3 do put(s,row[i-5],art[i]) end
        end
        put(s,row[wing],speaker)
        put(s,row[-2],amp)
    else
        for _,x in ipairs({-wing,wing}) do
            put(s,row[x],barLamp)
            put(s,row[x],chair)
        end
    end
end

local function build(s)
    local grid, w, back = plan(s)
    local compact = w < 3 or back > -2 or not cameraRoom(s)
    backdrop(s,grid,w,back)
    furnish(s,grid,w,back)
    if s.cell.addLamppost and s.cell.removeLamppost then
        for i,offset in ipairs({{-1,-1},{1,-1},{0,1}}) do
            local x,y = offset[1],offset[2]
            if not square(s,x,y) then y = 0 end
            local color = s.theme.colors[i]
            s.lights[i] = s.cell:addLamppost(s.x+x,s.y+y,s.z,color[1],color[2],color[3],i==3 and 3 or 4)
        end
    end
    return {x=s.player:getX(),y=s.player:getY(),z=s.z,compact=compact}
end

local function safely(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then print("[ProjectYakuzaKaraoke] Set cleanup: "..tostring(err)) end
end

local function removeProp(entry)
    local obj, list = entry.obj, entry.sq:getObjects()
    if list:contains(obj) and obj:hasModData() and obj:getModData().PYKaraokeScenery then
        safely(display, obj, false)
        list:remove(obj)
    end
end

function Sets.stop()
    local s = current
    current = nil
    if not s then return end
    for i=#s.props,1,-1 do safely(removeProp,s.props[i]) end
    for _,obj in ipairs(s.hidden) do safely(display,obj,true) end
    for _,light in pairs(s.lights) do safely(s.cell.removeLamppost,s.cell,light) end
end

function Sets.start(player, stage, song, style)
    Sets.stop()
    if isClient() or isServer() or getNumActivePlayers() ~= 1 or not player or player:isDead()
        or not stage or not player:getCurrentSquare() or player:getCurrentSquare():getZ() ~= stage.z then return end
    local key = song and song.sound
    local theme = themes[key] or themes[style == "rock" and "PYK_02" or style == "disco" and "PYK_03" or "PYK_01"]
    current = {
        player=player, cell=getCell(), room=player:getCurrentSquare():getRoom(),
        x=math.floor(stage.x), y=math.floor(stage.y), z=stage.z, theme=theme, song=key,
        props={}, hidden={}, lights={},
    }
    local ok, result = pcall(build,current)
    if ok then return result end
    Sets.stop()
    print("[ProjectYakuzaKaraoke] Cutaway unavailable: "..tostring(result))
end

function Sets.update(beat, durationBeats)
    local s = current
    if not s or not s.lights[1] or not s.lights[2] then return end
    local frame = math.floor(beat * 8)
    if frame == s.frame then return end
    s.frame = frame
    local cycle = s.theme.style == "ballad" and 16 or 8
    local t = .5 - .5 * math.cos(2 * math.pi * beat / cycle)
    if durationBeats and durationBeats - beat < 2 then t = t * math.max(0, durationBeats - beat) / 2 end
    for i=1,2 do
        local a,b = s.theme.colors[i],s.theme.colors[3-i]
        local light = s.lights[i]
        light:setR(a[1] + t*(b[1]-a[1]))
        light:setG(a[2] + t*(b[2]-a[2]))
        light:setB(a[3] + t*(b[3]-a[3]))
    end
end

Events.OnSave.Add(Sets.stop)
Events.OnMainMenuEnter.Add(Sets.stop)
Events.OnGameStart.Add(Sets.stop)
if Events.OnResetLua then Events.OnResetLua.Add(Sets.stop) end
Events.OnPlayerDeath.Add(function(player)
    if current and current.player == player then Sets.stop() end
end)

-- Hot chunk saves can precede OnSave. Only objects carrying our temporary
-- marker are discarded when a chunk is read back, never ordinary furniture.
if MapObjects and MapObjects.OnLoadWithSprite then
    -- Equal priorities replace the previous handler in B42. Avoid the
    -- standard priority used by the base game's furniture callbacks.
    MapObjects.OnLoadWithSprite(tiles, function(obj)
        if not isClient() and not isServer() and obj:hasModData()
            and obj:getModData().PYKaraokeScenery == true and obj:getSquare() then
            obj:getSquare():RemoveTileObject(obj)
        end
    end, 17341)
end

return Sets
