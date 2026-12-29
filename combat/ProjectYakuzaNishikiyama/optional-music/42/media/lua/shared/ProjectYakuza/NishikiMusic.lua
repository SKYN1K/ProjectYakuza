require "ProjectYakuza/Registry"
local PY = ProjectYakuza
if PY.NishikiMusic then return end

local track = {
    sound = "ProjectYakuza_Nishikiyama_Battle", title = "Nishikiyama Battle Theme",
    artist = "SEGA", album = "Yakuza 0", duration = 6505524 / 48000,
    loopStart = 1626427 / 48000
}
local playlist = {track}
local ids = {["nishikiyama.fighting"] = true}
PY.NishikiMusic = {track = track, styles = ids}

local function assign(style)
    if not style or not ids[style.id] then return end
    style.music = playlist
    local music = PY.CombatMusic
    if music and music.themes[style.id] ~= playlist then music.registerStyle(style) end
end
PY.on("styleRegistered", assign)
for id in pairs(ids) do assign(PY.styles[id]) end
