require "ProjectYakuza/Registry"

-- A chart describes controller inputs only. The recording supplies all sound.
-- Viewpoint reads K directly for ground mode, even when a panel eats it.
local R = {window = 155, releaseGrace = 85, keys = {"S","D","J","L"},
           alternate = {"LEFT","DOWN","UP","RIGHT"}}
ProjectYakuza.KaraokeRhythm = R

-- Four beats per row, eight half-beat slots. The length of a hold is
-- independent of the hit window, leaving at least one full beat to reset.
local outlines = {
    {{0, 4}, {0, 2, 4}, {0, 4, 6}, {0, 2, 4, 6}, {0, 4}, {0, 2, 4}, {0, 4, 6}, {0}},
    {{0, 2, 4}, {0, 2, 4, 6}, {0, 3, 4, 6}, {0, 2, 4}, {0, 2, 4, 6}, {0, 1, 2, 4, 6}, {0, 3, 4, 6}, {0, 2}},
}
local orders = {
    {1, 2, 3, 4, 3, 2, 1, 3}, {1, 4, 2, 3, 1, 3, 2, 4},
    {2, 3, 4, 2, 1, 4, 3, 1}, {3, 1, 2, 4, 2, 3, 4, 1},
    {4, 2, 1, 3, 2, 4, 1, 3}, {1, 2, 4, 3, 2, 3, 1, 4},
}

function R.new(song, difficulty)
    local beat = 60000 / song.bpm
    local chart = {notes={}, cursor=1, beat=beat, score=0, combo=0, best=0,
                   perfect=0, good=0, ok=0, miss=0, earned=0}
    local index = tonumber(string.sub(song.sound, -2)) or 1
    local bar, n = 0, 0
    local first = song.offsetMs
    while first < 1800 do first = first + beat * 4 end
    -- A page turns halfway between the last beat and the next downbeat.
    -- Keep both hit windows inside that page, including at the fastest BPM.
    local bars = song.bpm >= 120 and 2 or 1
    chart.start, chart.span, chart.pages = first - beat/2, bars*4*beat, {}
    local at = first
    while at < song.endMs - 1800 do
        local phrase = bar % 8 + 1
        local section = math.floor(bar / 8)
        local pattern = outlines[difficulty][phrase]
        local order = orders[(index + section - 1) % #orders + 1]
        for i, step in ipairs(pattern) do
            local t = at + step * beat / 2
            local hold = 0
            if i == #pattern and (phrase == 8 or phrase == 4 or
                (difficulty == 2 and phrase == 1)) then
                hold = math.min(2.5, (8 - step) / 2 - 0.75) * beat
            end
            -- Leave some room for the last camera shot.
            if t + hold <= song.endMs - 1700 then
                local key = order[n % #order + 1]
                if key == chart.lastKey then key = key % 4 + 1 end
                local page = math.floor(bar/bars)+1
                local item = {at=t, lane=key, hold=hold}
                chart.notes[#chart.notes+1] = item
                chart.pages[page] = chart.pages[page] or {}
                local group = chart.pages[page]
                group[#group+1] = item
                n = n + 1
                chart.lastKey = key
            end
        end
        bar = bar + 1
        at = first + bar * 4 * beat
    end
    return chart
end

local function judge(c, t, result)
    c.notes[c.cursor].result = result
    c[result] = c[result] + 1
    c.last, c.lastAt = result, t
    c.earned = c.earned + (result=="perfect" and 100 or result=="good" and 80 or result=="ok" and 45 or 0)
    c.combo = result=="miss" and 0 or c.combo+1
    c.best = math.max(c.best, c.combo)
    c.score = math.floor(10 * c.earned / #c.notes + .5) / 10
    c.cursor = c.cursor + 1
    c.holding = nil
end

function R.update(c, t)
    local note = c.notes[c.cursor]
    if c.holding and t >= note.at + note.hold then
        judge(c, t, c.holding)
        note = c.notes[c.cursor]
    end
    while note and not c.holding and t > note.at + R.window do
        judge(c, t, "miss")
        note = c.notes[c.cursor]
    end
end

function R.press(c, t, lane)
    R.update(c, t)
    local note = c.notes[c.cursor]
    if not note or c.holding or t < note.at - R.window then return end
    if lane ~= note.lane then judge(c, t, "miss"); return end
    local gap = math.abs(t - note.at)
    local result = gap <= 55 and "perfect" or gap <= 105 and "good" or "ok"
    if note.hold > 0 then c.holding = result else judge(c, t, result) end
end

function R.release(c, t, lane)
    local note = c.notes[c.cursor]
    if not c.holding or note.lane ~= lane then return end
    judge(c, t, t >= note.at + note.hold - R.releaseGrace and c.holding or "miss")
end
