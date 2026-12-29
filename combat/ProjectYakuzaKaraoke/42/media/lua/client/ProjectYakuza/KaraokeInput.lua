require "ProjectYakuza/Registry"

local PY = ProjectYakuza
local I = {}
PY.KaraokeInput = I

local names = {"X", "A", "Y", "B", "DPadUp", "DPadDown", "DPadLeft", "DPadRight",
               "LeftBump", "RightBump", "Back", "Start"}
local function connected(id)
    local check = isControllerConnected or isJoypadConnected
    return id ~= nil and id >= 0 and check and check(id) or false
end
local function detect(s)
    local assigned = s.player and s.player.getJoypadBind and s.player:getJoypadBind()
    if connected(assigned) then return assigned end
    if connected(s.gamepadId) then return s.gamepadId end
    if getControllerCount then
        for id=0,getControllerCount()-1 do if connected(id) then return id end end
    end
end
local function down(id, name)
    local button = JoypadButton and JoypadButton[name]
    return button and button:isDown(id) or false
end
local function snapshot(id)
    local held = {}
    for _,name in ipairs(names) do held[name] = down(id,name) end
    return held
end

function I.gamepad(s) return s and detect(s) or nil end
function I.family(s)
    local id = I.gamepad(s)
    if id ~= nil then
        if isPlaystationController and isPlaystationController(id) then return "ps" end
        local name = getControllerName and string.lower(getControllerName(id) or "") or ""
        if string.find(name,"playstation",1,true) or string.find(name,"dualsense",1,true)
            or string.find(name,"dualshock",1,true) or string.find(name,"ps4",1,true)
            or string.find(name,"ps5",1,true) then return "ps" end
    end
    return "xbox"
end

-- Own focus only while this panel is open. An unassigned pad gets a temporary
-- UI-only JoypadData, without joining a player or changing their input binding.
local function restore(s)
    local claim = s.gamepadFocus
    if not claim then return end
    local data = claim.data
    if data.focus == s.panel then
        data.focus = claim.focus
        data.activeWhilePaused = claim.activeWhilePaused
        if updateJoypadFocus then updateJoypadFocus(data) end
        if claim.temporary and claim.controller.joypad == data then
            claim.controller:clearJoypad()
        end
    end
    s.gamepadFocus = nil
end
local function focus(s,id)
    local controller = JoypadState and JoypadState.controllers and JoypadState.controllers[id]
    if not controller then return end
    local data, temporary = controller.joypad, false
    if not data and JoypadData then
        data, temporary = JoypadData:new(), true
        controller:setJoypad(data)
        data:setActive(true)
    end
    if not data then return end
    s.gamepadFocus = {data=data, controller=controller, temporary=temporary,
        focus=data.focus, activeWhilePaused=data.activeWhilePaused}
    data.focus, data.activeWhilePaused = s.panel, true
    if updateJoypadFocus then updateJoypadFocus(data) end
end
local function release(s,k)
    for lane=1,4 do
        if s.gamepadLanes and s.gamepadLanes[lane] then k.input(lane,false,"gamepad") end
    end
    s.gamepadLanes = {}
end

function I.attach(s,k)
    local panel = s.panel
    panel.activeWhilePaused, panel.disableJoypadNavigation = true, true
    panel.ignoreAim = true
    -- Input is sampled once per update so native focus callbacks cannot double-hit.
    local function consume() end
    panel.onJoypadDown, panel.onJoypadButtonReleased = consume, consume
    panel.onJoypadDirUp, panel.onJoypadDirDown = consume, consume
    panel.onJoypadDirLeft, panel.onJoypadDirRight = consume, consume
    s.gamepadLanes, s.gamepadButtons = {}, {}
    I.update(s,k)
end

function I.detach(s,k)
    release(s,k)
    restore(s)
    s.gamepadId, s.gamepadButtons = nil, nil
end

function I.update(s,k)
    local id = detect(s)
    if id ~= s.gamepadId then
        release(s,k)
        restore(s)
        s.gamepadId = id
        s.gamepadButtons = id ~= nil and snapshot(id) or {}
        if id ~= nil then focus(s,id) end
        return -- A button already held at connection must be released first.
    end
    if id == nil then return end
    if not s.gamepadFocus then focus(s,id) end
    local held, previous = snapshot(id), s.gamepadButtons or {}
    s.gamepadButtons = held
    if s.gamepadFocus and s.gamepadFocus.data.focus ~= s.panel then
        release(s,k)
        return
    end
    local function pressed(name) return held[name] and not previous[name] end
    -- Releasing a held lane is meaningful during pause, preview and navigation.
    for lane=1,4 do
        if s.gamepadLanes[lane] and not held[names[lane]] then
            s.gamepadLanes[lane] = nil
            k.input(lane,false,"gamepad")
        end
    end
    if isGamePaused() then
        if pressed("B") or pressed("Back") then k.close()
        elseif pressed("A") or pressed("Start") then k.resume() end
        return
    end
    if pressed("Back") then k.back(); return end
    if pressed("Start") then setGameSpeed(0); return end
    if s.phase == "choose" then
        if pressed("B") then k.back()
        elseif pressed("A") then k.play()
        elseif pressed("X") then k.play(true)
        elseif pressed("DPadUp") then k.select(s.prefs.selection-1)
        elseif pressed("DPadDown") then k.select(s.prefs.selection+1)
        elseif pressed("DPadLeft") or pressed("DPadRight") then k.select(nil,3-s.prefs.difficulty)
        elseif pressed("LeftBump") then k.select(nil,nil,s.prefs.delay-10)
        elseif pressed("RightBump") then k.select(nil,nil,s.prefs.delay+10) end
    elseif s.phase == "result" then
        if pressed("A") or pressed("B") then k.back() end
    elseif s.phase == "perform" and s.previewEnd then
        if pressed("B") then k.back() end
    elseif s.phase == "perform" and not s.previewEnd then
        for lane=1,4 do
            if pressed(names[lane]) then
                s.gamepadLanes[lane] = true
                k.input(lane,true,"gamepad")
            end
        end
    end
end
