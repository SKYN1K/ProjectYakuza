require "ProjectYakuza/Registry"

-- Measured from the local 0 Karaoke Mix A-side album recordings.
-- Beat n (starting at 0) falls offsetMs + n * 60000 / bpm ms into playback.
-- The anchor is an early strong beat, independent of input and audio latency.
-- Small tempo corrections keep the grid aligned near the end of these mixes.
-- endMs excludes the quiet tail below -40 dB. durationMs includes that tail.
ProjectYakuza.KaraokeSongs = {
    {title="Baka Mitai",        sound="PYK_01", bpm=74.0037, offsetMs=2247, endMs=287500, durationMs=291344},
    {title="Judgement",         sound="PYK_02", bpm=157,     offsetMs=594,  endMs=226250, durationMs=232073},
    {title="24-Hour Cinderella",sound="PYK_03", bpm=150,     offsetMs=1553, endMs=248900, durationMs=254011},
    {title="Heartbreak Mermaid",sound="PYK_04", bpm=129.988, offsetMs=9,    endMs=268360, durationMs=275252},
    {title="x3 Shine",          sound="PYK_05", bpm=155,     offsetMs=774,  endMs=219820, durationMs=225077},
    {title="Rouge of Love",     sound="PYK_06", bpm=137.993, offsetMs=471,  endMs=279650, durationMs=284390},
}

-- Optional UTF-8 LRC supplied locally in the mod's own B42 storage folder.
-- Plain text only. Read once before the count-in, never during a song.
local function parse(reader)
    local lines = {}
    for i=1,2048 do
        local line = reader:readLine()
        if not line then break end
        local stamps = {}
        while #stamps < 12 do
            local m,s,frac,rest = string.match(line, "^%s*%[(%d+):(%d%d)%.?(%d*)%](.*)$")
            if not m then break end
            stamps[#stamps+1] = (tonumber(m)*60+tonumber(s))*1000 + tonumber(string.sub(frac.."000",1,3))
            line = rest
        end
        if #line <= 512 then
            for _,ms in ipairs(stamps) do lines[#lines+1] = {ms=ms, text=line} end
        end
    end
    table.sort(lines, function(a,b) return a.ms < b.ms end)
    if #lines > 0 then return lines end
end

function ProjectYakuza.karaokeLyrics(song)
    if not getModStorage then return end
    local reader
    local ok, result = pcall(function()
        local storage = getModStorage()
        local name = song.sound..".lrc"
        if not storage or not storage:exists(name) then return end
        reader = storage:reader(name)
        if reader then return parse(reader) end
    end)
    if reader then reader:close() end
    if ok then return result end
    print("[ProjectYakuzaKaraoke] LRC unavailable: "..tostring(result))
end
