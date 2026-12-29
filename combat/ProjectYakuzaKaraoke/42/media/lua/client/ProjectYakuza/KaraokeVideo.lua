require "ProjectYakuza/Registry"

-- Only numeric song slots and timing cross the bridge. The add-on owns its
-- cache and has no access to the user's source media or external programs.
local Video = {}
ProjectYakuza.KaraokeVideo = Video
local slots = {PYK_04=4, PYK_05=5, PYK_06=6}
local current, length

local function bridge()
    local addons = Viewpoint and Viewpoint.Addons
    local addon = addons and addons["py.karaokevideo"]
    return addon and addon.KaraokeVideo
end

function Video.stop()
    local active = current
    current, length = nil, nil
    if active then pcall(active.stop) end
end

function Video.start(song, durationMs)
    Video.stop()
    local slot = song and slots[song.sound]
    local api = bridge()
    if not slot or not api or not durationMs or durationMs <= 0 then return false end
    local ok, started = pcall(api.prepare, slot, durationMs)
    if not ok or not started then return false end
    current, length = api, durationMs
    return true
end

function Video.update(msIntoCut)
    if not current then return false end
    if current ~= bridge() or msIntoCut >= length then Video.stop(); return false end
    if msIntoCut < 0 then return false end
    local ok, available = pcall(current.seek, msIntoCut)
    if not ok then Video.stop(); return false end
    return available == true
end
