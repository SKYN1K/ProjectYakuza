require "ProjectYakuza/CombatMusic"
require "ProjectYakuza/NishikiMusic"
local PY = ProjectYakuza
local music, config = PY.CombatMusic, PY.NishikiMusic
if config.listening then return end
config.listening = true

-- Heat Actions confirm their contacts independently of normal combat hits.
PY.on("heatRushHit", function(player, victim, index, contact)
    local amount = type(contact) == "table" and contact.damageMultiplier
    if not player or type(amount) ~= "number" or amount <= 0 then return end
    local style = PY.getPlayerStyle(player)
    if style and config.styles[style.id] then music.onHit(player, victim, nil, amount) end
end)

local track = config.track
local startMs, endMs = track.loopStart * 1000, track.duration * 1000
-- FMOD loops without a Lua restart. Keep the core display in phase and let
-- the core's ordinary end-of-track handling advance a manual playlist.
local function syncPosition()
    if music.theme ~= track or not music.sound or music.elapsedMs < endMs or isGamePaused() then return end
    local mode = music.preferences(music.owner).repeatMode
    if mode == "off" or (music.manual and mode ~= "one" and #music.playlist(music.owner) > 1) then
        music.emitter:stopSoundLocal(music.sound)
    else
        music.elapsedMs = startMs + (music.elapsedMs - startMs) % (endMs - startMs)
    end
end
Events.OnTick.Add(syncPosition)
