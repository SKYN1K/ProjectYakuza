require "ProjectYakuza/Registry"

local Scenes = {}
ProjectYakuza.KaraokeScenes = Scenes

-- Each shot lasts two bars at slower tempos and four at faster tempos.
-- Columns are start/end azimuth, start/end radius, start/end height,
-- target height and vertical field of view. Angles are in degrees.
local opening = {-21, -12, 2.90, 2.52, 1.84, 1.45, 0.96, 48}
local shots = {
    {-12, -22, 2.52, 2.18, 1.45, 1.28, 0.96, 48},
    { 34,  18, 1.83, 1.60, 1.25, 1.40, 1.22, 34},
    {-28, -18, 2.04, 2.26, 0.88, 1.16, 1.05, 44},
    { 24,  10, 2.65, 2.90, 1.40, 1.75, 0.93, 46},
    {-31, -42, 1.57, 1.46, 1.40, 1.28, 1.26, 36},
    { 17,  31, 2.02, 1.95, 1.25, 1.45, 1.13, 39},
}
local finale = {24, 10, 1.94, 2.95, 1.15, 1.85, 0.97, 49}
local scene
local lights

-- Each entry ends at the indicated beat on a nominal timeline. The two
-- endpoints give camera X, Y, height, focus X, focus height and vertical FOV.
-- All positions are relative to the performer in the temporary set.
local cutaways = {
    -- Reveal the lounge, linger on the bottle, settle on the singer.
    ballad = {
        { 4, { 0.74,2.60,1.98,-0.07,1.06,50}, {-0.77,2.18,1.48, 0.10,1.14,41}},
        {7.5, {-1.06,1.46,1.12, 0.00,0.96,34}, {-0.64,1.22,1.33, 0.00,1.19,37}},
        {14, { 1.39,1.08,1.25,-0.06,1.18,37}, { 0.74,1.41,1.42,-0.13,1.25,34}},
        {19, {-1.21,2.52,1.18, 0.16,1.02,48}, {-0.72,2.29,1.28, 0.00,1.09,43}},
        {24, {-0.98,1.55,1.47, 0.08,1.25,36}, {-0.58,1.12,1.31, 0.00,1.30,32}},
    },
    -- Front row, an insert on the guitar, a rising sweep and a pullback.
    rock = {
        { 8, {-1.18,2.47,0.46, 0.18,0.96,54}, {-0.68,1.76,0.71, 0.03,1.16,45}},
        {12, { 0.89,1.37,0.94, 0.09,0.90,39}, { 0.57,1.18,1.00,-0.05,0.92,36}},
        {16, {-1.26,1.07,1.06, 0.04,1.24,39}, {-0.88,1.02,1.21, 0.00,1.27,34}},
        {24, { 1.39,2.04,0.55,-0.10,0.98,51}, { 0.65,1.70,1.51,-0.02,1.13,43}},
        {32, {-0.76,2.60,2.02, 0.08,1.02,51}, { 0.62,2.02,1.86, 0.03,1.01,47}},
        {40, { 1.18,1.33,1.42, 0.06,1.14,36}, { 0.61,1.17,0.96, 0.00,1.21,38}},
        {48, {-0.59,1.54,0.74, 0.00,1.07,43}, {-1.18,2.62,0.46, 0.06,0.99,51}},
    },
    -- A wide lateral dance pass alternates with high and low reverse angles.
    disco = {
        { 8, {-1.38,2.22,1.87, 0.10,0.97,53}, { 1.38,2.23,1.42,-0.10,0.99,49}},
        {16, { 1.16,1.52,0.82,-0.13,1.06,44}, { 0.60,1.25,1.30, 0.00,1.18,40}},
        {24, {-0.62,1.63,2.05, 0.10,1.06,48}, {-1.35,1.96,1.45, 0.15,1.10,45}},
        {32, { 1.28,2.14,1.07,-0.15,1.01,51}, {-1.34,2.39,0.69, 0.10,0.96,49}},
        {40, {-1.20,1.27,1.20, 0.02,1.19,40}, {-0.64,1.19,1.55, 0.08,1.24,39}},
        {48, { 0.63,1.55,1.10, 0.00,1.11,41}, { 1.30,2.61,2.06,-0.15,0.95,54}},
    },
}

local function blend(a, b, t)
    return a + (b - a) * t
end

local function filmSet(camera, cut)
    local plan = cutaways[cut.style] or cutaways.ballad
    local duration = cut.durationBeats
    local first = 0
    for i, segment in ipairs(plan) do
        -- Snap each edit to a beat even when the song uses a shorter cutaway.
        local last = math.floor(duration * segment[1] / plan[#plan][1] + 0.5)
        if i == #plan or cut.beat < last then
            local t = math.max(0, math.min(1, (cut.beat - first) / math.max(1, last - first)))
            if cut.style == "rock" then
                t = 1 - (1 - t)^3
            else
                t = t * t * (3 - 2 * t)
            end
            local a, b = segment[2], segment[3]
            local x, y = blend(a[1],b[1],t), blend(a[2],b[2],t)
            local height, focusX = blend(a[3],b[3],t), blend(a[4],b[4],t)
            local focus, fov = blend(a[5],b[5],t), blend(a[6],b[6],t)
            -- The temporary interior ends at one storey. Keep even the
            -- close-ups looking into its walls, including on wide screens.
            if cut.compact then
                x = (a[1] < 0 and -0.66 or 0.66) + 0.10 * x
                y, height = .85 + .078*y, 1.77 + (height-1.25)*.21
                focusX, fov = focusX * .4, math.min(49,fov + 9)
            else
                x = math.max(-y*.82, math.min(y*.82,x))
                height = 1.79 + (height-1.25)*.25 + .15*(y-1.15)
                height = math.min(height,2.08)
                fov = math.min(44,fov)
            end
            local dx = focusX - x
            local yaw = -90 + math.deg(math.atan(dx / y))
            local pitch = math.atan((focus - height) / math.sqrt(dx*dx + y*y))
            local far = math.sqrt((4.55+math.abs(x))^2 + (3.0+y)^2)
            local top = math.atan(.88 * math.tan(math.rad(fov)*.5))
            pitch = math.deg(math.min(pitch, math.atan((2.38-height)/far)-top))
            return camera.pose(cut.x + x, cut.y + y, cut.z + height / math.sqrt(6), yaw, pitch, fov)
        end
        first = last
    end
end

-- Short-lived light sources only. Keep the actual objects for removal so a
-- player-built lamp or another mod's light at the same location is untouched.
local function lightStage(stage)
    local cell = getCell()
    if not cell.addLamppost or not cell.removeLamppost then return end
    local x,y = math.floor(stage.x), math.floor(stage.y)+1
    lights.cell = cell
    lights[1] = cell:addLamppost(x-1,y,stage.z,.67,.16,.17,5)
    lights[2] = cell:addLamppost(x+1,y,stage.z,.12,.27,.68,5)
end

local function stageLights(on)
    if not lights or lights.on == on then return end
    lights.on = on
    if on then
        local ok, err = pcall(lightStage, lights.stage)
        if not ok then print("[ProjectYakuzaKaraoke] Stage lighting unavailable: "..tostring(err)) end
    else
        for i=1,2 do
            if lights[i] then
                pcall(function() lights.cell:removeLamppost(lights[i]) end)
                lights[i] = nil
            end
        end
    end
end

-- Resolve on each call. Viewpoint replaces the export table on an addon reload.
local function bridge()
    local addons = Viewpoint and Viewpoint.Addons
    local package = addons and addons["py.karaoke"]
    return package and package.KaraokeCamera
end

-- The stage clears the first row in front of the singer. Keep the camera
-- inside that row if a wall or obstruction blocks the wider audience shots.
local function hasRoom(stage)
    local x, y = math.floor(stage.x), math.floor(stage.y)
    local cell = getCell()
    for dx = -1, 1 do
        local prev = cell:getGridSquare(x + dx, y + 1, stage.z)
        for dy = 2, 3 do
            local sq = cell:getGridSquare(x + dx, y + dy, stage.z)
            if not prev or not sq or sq:isSolid() or sq:isSolidTrans() or sq:getVehicleContainer()
                or sq:has("tree") or prev:isBlockedTo(sq) or prev:isWindowTo(sq) or prev:isDoorTo(sq) then
                return false
            end
            prev = sq
        end
    end
    return true
end

-- Pick one spectator for the whole cut so a newly arrived zombie cannot
-- whip the framing across the room. Keep to a clear side of the microphone.
local function audienceShot(s)
    local audience = ProjectYakuza.KaraokeAudience
    local front = audience and audience.front and audience.front()
    if not front or front.z ~= s.z or front.y < s.y + 3 then return end
    local side = front.x < s.x and -1 or 1
    for i = 1, 2 do
        local x, y = s.x + side * 0.9, s.y + 0.6
        local sq = getCell():getGridSquare(math.floor(x), math.floor(y), s.z)
        if sq and sq:getMovingObjects():isEmpty() then
            -- Bias the frame towards the middle of the crowd for a wide shot.
            local dx, dy = s.x + (front.x - s.x) * 0.55 - x, front.y - y
            local yaw = 90 - math.deg(math.atan(dx / dy))
            local pitch = math.deg(math.atan(-0.57 / math.sqrt(dx * dx + dy * dy)))
            return {x=x, y=y, z=s.z + 1.62 / math.sqrt(6), yaw=yaw, pitch=pitch}
        end
        side = -side
    end
end

local function choose(s, beat, left)
    if beat < 0 then return opening, math.max(0, 1 + beat / 8) end
    if left <= 8 then return finale, math.min(1, 1 - left / 8) end
    local index = beat / s.beatsPerShot
    return shots[math.floor(index) % #shots + 1], index % 1
end

local function draw(s, ms, cut)
    local camera = bridge()
    if not camera then return false end
    if cut then
        -- Keep a stationary claim behind a video to avoid a view switch at
        -- either end. Neither the audience nor the normal shot list cuts in.
        if cut.video then
            return camera.pose(s.x + 0.9, s.y + 0.9, s.z + 1.35 / math.sqrt(6), -135, -9, 55)
        end
        return filmSet(camera, cut)
    end
    local beat = (ms - s.offset) / s.beatMs
    local left = (s.finish - ms) / s.beatMs
    local phase = beat % s.cutEvery
    if s.wide and beat >= s.cutEvery and phase < 2 and left + phase >= 10 then
        local index = math.floor(beat / s.cutEvery)
        if index ~= s.cutIndex then
            s.cutIndex, s.cut = index, audienceShot(s)
        end
        local c = s.cut
        if c then return camera.pose(c.x, c.y, c.z, c.yaw, c.pitch, 48) end
    end
    local shot, t = choose(s, beat, left)
    t = t * t * (3 - 2 * t)
    local angle = shot[1] + t * (shot[2] - shot[1])
    local radius = shot[3] + t * (shot[4] - shot[3])
    local height = shot[5] + t * (shot[6] - shot[5])
    local target, fov = shot[7], shot[8]
    if not s.wide then
        angle = (angle < 0 and -1 or 1) * (31 + math.abs(angle) * 0.39)
        radius, height = 1.22, 1.32 + (height - 1.32) * 0.4
        target, fov = 1.16, fov + 14
    end

    -- Singer faces south (+Y). Viewpoint uses world floor units for Z and
    -- scales each storey by sqrt(6) when projecting it into camera space.
    local a = math.rad(angle)
    local x = s.x + radius * math.sin(a)
    local y = s.y + radius * math.cos(a)
    local pitch = math.deg(math.atan((target - height) / radius))
    return camera.pose(x, y, s.z + height / math.sqrt(6), -90 - angle, pitch, fov)
end

function Scenes.active()
    return scene ~= nil
end

function Scenes.status()
    if not Viewpoint then return "Viewpoint is unavailable", false end
    if not bridge() then return "Del  >  Addons  >  Activate Project Yakuza Karaoke Camera", false end
    if lights and not scene then return "Viewpoint camera busy", false end
    return "Viewpoint camera ready", true
end

local function releaseCamera()
    if not scene then return end
    local claimed = scene.claimed
    scene.claimed = nil
    scene = nil
    local camera = bridge()
    if claimed and camera and camera.stop then pcall(camera.stop) end
end

function Scenes.stop()
    stageLights(false)
    lights = nil
    releaseCamera()
end

function Scenes.update(elapsedMs)
    if not lights and not scene then return end
    -- Set lighting replaces the stage lamps even in the standard game view.
    local director = ProjectYakuza.KaraokeCutaway
    local cut = director and director.current()
    stageLights(not cut)
    -- Addons can be activated while this song is already playing. Retry a
    -- refused camera claim at most once per second, never cycle saved views.
    if not scene then
        if not lights or not bridge() or (lights.retryAt and elapsedMs < lights.retryAt) then return end
        scene = lights.plan
    end
    local ok, held = pcall(draw, scene, elapsedMs, cut)
    if not ok then print("[ProjectYakuzaKaraoke] Camera unavailable: " .. tostring(held)) end
    if not ok or not held then
        lights.retryAt = elapsedMs + 1000
        releaseCamera()
    else
        scene.claimed = true
    end
end

function Scenes.start(player, stage, song)
    Scenes.stop()
    if getNumActivePlayers() > 1 then return false end
    lights = {player=player, stage=stage}
    stageLights(true)
    -- Without the optional addon keep the current view. Cycling Viewpoint's
    -- ordinary player controls would also change saved camera preferences.
    local ok, wide = pcall(hasRoom, stage)
    local plan = {
        player = player, x = stage.x, y = stage.y, z = stage.z, wide = ok and wide,
        beatMs = 60000 / song.bpm, offset = song.offsetMs or 0,
        beatsPerShot = song.bpm >= 120 and 16 or 8, finish = song.endMs or song.durationMs,
    }
    -- Cut to the audience for two beats about every 36 seconds, on a downbeat.
    plan.cutEvery = 4 * math.max(1, math.floor(36000 / plan.beatMs / 4 + 0.5))
    lights.plan = plan
    Scenes.update(-4 * plan.beatMs)
    return Scenes.active()
end

Events.OnPlayerDeath.Add(function(player)
    if (scene and player == scene.player) or (lights and player == lights.player) then Scenes.stop() end
end)
Events.OnMainMenuEnter.Add(Scenes.stop)
Events.OnGameStart.Add(Scenes.stop)

return Scenes
