require "ProjectYakuza/HeatActionPresentation"
require "ProjectYakuza/HeatRush"
require "ProjectYakuza/MajimaGears"
local PY=ProjectYakuza
if PY.MajimaHeatCues then return PY.MajimaHeatCues end
local data=require "ProjectYakuza/MajimaHeatCueData"
local H,C=PY.HeatRush,PY.HeatActionPresentation
local M={}
PY.MajimaHeatCues=M

-- SoundSettings enumerates effects on base styles. Voice levels are applied
-- separately at playback so muting hits never mutes Majima's lines.
local function register(style)
    if style.id~="majima.mad_dog" or not style.sounds then return end
    for k,s in pairs(data.sounds) do
        if s.effect then style.sounds["majimaCue"..k]=s.name end
    end
end
for _,style in pairs(PY.styles) do register(style) end
PY.on("styleRegistered",register)

local function timeline(context)
    local move=context and context.action
    if move and move.majimaScene and PY.MajimaGears.owns(context.style) then
        return data.scenes[move.majimaScene]
    end
end
-- Run before MajimaVoices handles actionStarted, including Heat Library tests.
PY.on("actionStarted",function(context)
    if timeline(context) then context.action.cmnAudio=true end
end)

local function play(a,source,name,gain)
    if gain<=0 or not GameSounds then return false end
    local sound=GameSounds.getSound(name)
    local clip=sound and sound:getRandomClip()
    if not clip then return false end
    local p=a.character
    local state=C.states[p]
    if not state or state.source~=a then
        -- A render timeout can happen while the paired action is still live.
        a.majimaFallback=a.majimaFallback or {handles={}}
        state=a.majimaFallback
    end
    local before=#state.handles
    C.play(p,state,{clip=clip,gain=gain},{x=source:getX(),y=source:getY(),z=source:getZ()})
    -- Older frameworks append the handle without returning it.
    if #state.handles>before then return true end
    local id=p:playSound(name)
    if type(id)~="number" or id==0 then return false end
    local emitter=p:getEmitter()
    emitter:setVolume(id,gain)
    state.handles[#state.handles+1]={emitter=emitter,id=id}
    return true
end

-- Catalog actions already resolve the prop, damage success and crowd member.
-- Leave material-specific effects intact, including the metal Slugger bat.
function M.contact(a,z,name)
    if not timeline(a.context) then return false end
    if name=="BareHandsHit" then name=data.sounds.Fist.name end
    return play(a,z,name,.58)
end

function M.update(a,t)
    if not a.seen or a.cleaned or isGamePaused() then return end
    local rows=timeline(a.context)
    if not rows then return end
    local frame=t*30
    local index=a.majimaNextCue or 1
    local target=a.context.target
    while rows[index] and rows[index][1]<=frame+.0001 do
        local event=rows[index]
        -- Advance once even on a missed frame. Never replay a backlog after a stall.
        if frame-event[1]<=5 then
            local spec=data.sounds[event[2]]
            local member=event[3] and target.cast and target.cast[event[3]]
            local source=member and member.z or event[3] and target.z or a.character
            local gain=spec.gain
            if spec.voice and PY.SoundSettings then gain=gain*PY.SoundSettings.voiceLevel() end
            play(a,source,spec.name,gain)
        end
        index=index+1
    end
    a.majimaNextCue=index
end

-- HeatRush supplies the accepted animation time after any speed conversion.
-- Run after alignment so positional sounds follow each victim this frame.
local align=H.align
function H.align(job,t)
    if not align(job,t) then return false end
    local a=H.active[job.p]
    if a and a.pose==job then M.update(a,t) end
    return true
end

-- Native scenes already contain the impact in this timeline. Preserve the
-- framework's visual contacts and leave remote actions and other styles alone.
local prepare=C.prepare
function C.prepare(p,state,contact,meta)
    local a=state.source
    if a and not a.remote and a.context and a.context.action==state.move and timeline(a.context) then
        return {done=true,layers={}}
    end
    return prepare(p,state,contact,meta)
end

local cleanup=H.Action.cleanup
function H.Action:cleanup(done)
    if self.majimaFallback then
        if not done then
            for _,h in ipairs(self.majimaFallback.handles) do
                if h.emitter:isPlaying(h.id) then h.emitter:stopSound(h.id) end
            end
        end
        self.majimaFallback=nil
    end
    return cleanup(self,done)
end
return M
