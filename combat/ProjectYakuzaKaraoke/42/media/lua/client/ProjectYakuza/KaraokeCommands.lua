require "ProjectYakuza/Karaoke"

-- Lua console helpers for the single local player. No in-game command
-- parser, keyboard listener or text box is needed.
local stage, karaoke = ProjectYakuza.KaraokeStage, ProjectYakuza.Karaoke
local function run(action)
    local p = getSpecificPlayer(0)
    if not p or isClient() or isServer() or getNumActivePlayers() ~= 1 then
        return false, "Karaoke requires single-player."
    end
    if karaoke.session then return false, "Leave the microphone first." end
    local ok, message = action(p)
    if message then
        if not p:isDead() then HaloTextHelper.addText(p, message) end
        print("[ProjectYakuzaKaraoke] " .. message)
    end
    return ok, message
end

PYKaraoke = {}
function PYKaraoke.spawn() return run(stage.spawn) end
function PYKaraoke.sing() return run(karaoke.open) end
function PYKaraoke.remove() return run(stage.remove) end
function PYKaraoke.stop()
    karaoke.close()
    return true
end
