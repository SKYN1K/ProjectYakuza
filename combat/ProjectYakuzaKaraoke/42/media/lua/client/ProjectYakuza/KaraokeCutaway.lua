require "ProjectYakuza/Registry"
require "ProjectYakuza/KaraokeSets"
require "ProjectYakuza/KaraokeVideo"

local PY = ProjectYakuza
local sets, video = PY.KaraokeSets, PY.KaraokeVideo
local Cut, state = {}
if PY.KaraokeCutaway then PY.KaraokeCutaway.stop() end
PY.KaraokeCutaway = Cut

-- Song time starts at the emitter's first tick. See SEQUENCING.md for
-- metadata and the difference between the transition and the edit point.
local cues = {
    PYK_01 = {at=65000,   frames=1610, style="ballad"},
    PYK_02 = {at=59600,   frames=1330, style="rock"},
    PYK_03 = {at=71900,   frames=1100, style="disco"},
    PYK_04 = {at=64400,   frames=1224, style="disco", movie=true},
    PYK_05 = {at=170500/3,frames=1136, style="rock",  movie=true},
    PYK_06 = {at=262600/3,frames=1431, style="disco", movie=true},
}
local lead, reveal = 500, 300

-- Hand models are purely visual. The guitar uses Bard's left-hand grip.
local mic = {"PYK_Vocal", "PYK_Microphone"}
local sway, shout, clap = {"PYK_Sway"}, {"PYK_Shout"}, {"PYK_Clap"}
local wave, beckon, accent = {"PYK_Wave"}, {"PYK_Beckon"}, {"PYK_Accent"}
local shift, nod = {"PYK_Shift"}, {"PYK_Yes"}
local disco = {
    PYK_03 = {wave,sway,accent,mic,beckon,clap,sway,shout},
    PYK_04 = {sway,wave,mic,shift,clap,sway,beckon,mic},
    PYK_06 = {mic,beckon,accent,shout,sway,clap,wave,accent},
}
local ballad = {shift,mic,nod,sway,mic,shift}
local rock = {shout,beckon,mic,nod,accent,shout,sway,mic}

function Cut.current()
    return state and state.active
end

function Cut.previewWindow(song)
    local cue = cues[song.sound]
    if cue then return cue.at - lead - 400, cue.at + cue.frames*1000/30 + reveal end
end

function Cut.pose()
    local c = Cut.current()
    if not c or c.video then return end
    local ratio = c.beat / c.durationBeats
    local phrase = math.floor(c.beat / 4)
    local sequence = disco[c.key]
    if c.style == "ballad" then
        if ratio >= .15 and ratio < .32 then
            if ratio >= .19 and ratio < .25 then return "PYK_Toast", "WhiskeyBottle" end
            return "PYK_Shift", "WhiskeyBottle"
        end
        if ratio >= .32 and ratio < .39 then return "PYK_Reflect" end
        if ratio >= .91 then return mic[1], mic[2] end
        sequence = ballad
    elseif c.style == "rock" then
        if (ratio >= .12 and ratio < .32) or (ratio >= .49 and ratio < .69) then
            local guitar = c.key == "PYK_02" and "PYK_GuitarRed" or "PYK_GuitarBlack"
            return "PYK_Guitar", nil, guitar
        end
        if c.key == "PYK_05" then phrase = phrase + 3 end
        sequence = rock
    end
    local pose = sequence[1 + phrase % #sequence]
    return pose[1], pose[2]
end

local function release(s)
    s.active = nil
    if s.movie then video.stop(); s.movie = false end
    if s.dressed then sets.stop(); s.dressed = false end
end

function Cut.stop()
    local s = state
    state = nil
    if s then release(s) end
end

function Cut.start(session)
    Cut.stop()
    local cue = cues[session.song.sound]
    if not cue then return end
    state = {session=session, cue=cue, length=cue.frames*1000/30, fade=0}
end

function Cut.fade()
    return state and state.fade or 0
end

local function dress(s, c)
    local k = s.session
    s.dressed = true
    local center = sets.start(k.player, k.stage, k.song, c.style)
    if center then
        c.x, c.y, c.z, c.compact = center.x, center.y, center.z, center.compact
    end
end

-- Compute the shot from absolute playback time, including on slow frames.
-- A missing cache or a lost video bridge falls back once, at the same beat.
local function advance(s, t)
    local left = s.length - t
    if left <= 0 then
        if s.active or s.movie then release(s) end
        if left <= -reveal then state = nil else s.fade = 1 + left / reveal end
        return
    end
    if not s.prepared then
        s.prepared = true
        s.movie = s.cue.movie and video.start(s.session.song, s.length)
    end
    if t < 0 then s.fade = 1 + t / lead; return end
    s.fade = math.max(0, 1 - t / reveal, 1 - left / lead)
    local k = s.session
    local c = s.active
    if not c then
        c = {key=k.song.sound, style=s.cue.style, durationBeats=s.length/k.chart.beat,
             x=k.player:getX(), y=k.player:getY(), z=k.stage.z, compact=true}
        s.active = c
    end
    c.beat = t / k.chart.beat
    if s.movie then
        if video.update(t) then c.video = true; return end
        video.stop()
        s.movie = false
    end
    c.video = false
    if not s.dressed then dress(s, c) end
    sets.update(c.beat, c.durationBeats)
end

function Cut.update(elapsed)
    if not state then return end
    local t = elapsed - state.cue.at
    if t < -lead then return end
    local ok, err = pcall(advance, state, t)
    if not ok then
        print("[ProjectYakuzaKaraoke] Returning to stage: "..tostring(err))
        Cut.stop()
    end
end

-- Refresh the watchdog on a paused frame without advancing either clock.
function Cut.paused(elapsed)
    local c = Cut.current()
    if c and c.video then Cut.update(elapsed) end
end

return Cut
