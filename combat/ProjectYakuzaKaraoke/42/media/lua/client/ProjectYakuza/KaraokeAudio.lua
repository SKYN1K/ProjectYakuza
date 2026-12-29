require "ProjectYakuza/Registry"
require "ProjectYakuza/UIAudio"

local PY = ProjectYakuza
local A = {}
PY.KaraokeAudio = A
local prefix = "PYK_SFX_"
-- Original minig_karaoke cues. S/D/J/L instrument assignment is this addon's
-- mapping; the bank does not specify the original game's button assignment.
A.voices = {
    {tap={"hand01","hand02"},hold={"hand_long"}},
    {tap={"mar_single01","mar_single02"},hold={"mar_long01"}},
    {tap={"tamb_single01","tamb_single02"},hold={"tamb_long01","tamb_long02"}},
    {tap={"snea_single01"},hold={"snea_long"}},
}
local menus = {open="karaoke_ui_jacket_in",cursor="menu_select",confirm="menu_decide",
    cancel="menu_cancel",disc="karaoke_ui_ld_out",result="karaoke_ui_result_stamp"}

local function valid(s)
    local p=s and s.player
    return p and p:isLocalPlayer() and not p:isDead() and getSoundManager and PY.UIAudio
end
local function cue(s,name)
    if not valid(s) then return nil end
    local sound=prefix..name
    PY.UIAudio.register(sound)
    return getSoundManager():playUISound(sound)
end
function A.menu(s,kind)
    local name=menus[kind]
    if not name or not valid(s) then return end
    if kind=="cursor" then
        local now=getTimestampMs()
        if s.hitMenuAt and now-s.hitMenuAt<65 then return end
        s.hitMenuAt=now
    end
    cue(s,name)
end
function A.stop(s)
    local id=s and s.hitHoldHandle
    if not s then return end
    s.hitHoldHandle,s.hitHoldNote=nil,nil
    if id and id~=0 and getSoundManager then getSoundManager():stopUISound(id) end
end
function A.bind(s)
    A.stop(s)
    s.hitSoundCursor=s.chart and s.chart.cursor or 1
    s.hitSoundCount=0
end
function A.sync(s)
    local c=s.chart
    if not c then A.stop(s); return end
    if s.phase~="perform" or s.previewEnd or not s.handle or isGamePaused() or not valid(s) then
        A.stop(s)
        -- Releasing a held key while paused may consume the chart note.
        -- Keep the sound cursor current so resume never replays old feedback.
        s.hitSoundCursor=c.cursor
        return
    end
    local last=s.hitSoundCursor or c.cursor
    local hit
    for i=last,c.cursor-1 do
        local n=c.notes[i]
        if n and n.result and n.result~="miss" and n.hold==0 then hit=n end
    end
    s.hitSoundCursor=c.cursor
    if hit then
        local v=A.voices[hit.lane]
        if v then
            s.hitSoundCount=(s.hitSoundCount or 0)+1
            cue(s,v.tap[(s.hitSoundCount-1)%#v.tap+1])
        end
    end
    local held=c.holding and c.notes[c.cursor] or nil
    if held~=s.hitHoldNote then
        A.stop(s)
        local v=held and A.voices[held.lane]
        if v then
            local id=cue(s,v.hold[(c.cursor-1)%#v.hold+1])
            if id and id~=0 then s.hitHoldHandle,s.hitHoldNote=id,held end
        end
    end
end

return A
