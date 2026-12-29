-- Maul has three moving targets. The ordinary authored-event player can
-- address only the first victim, so use the paired action's own 30 Hz clock.
require "ProjectYakuza/MajimaSounds"
local PY=ProjectYakuza
local M={}
local sounds=PY.MajimaSounds
-- Frames and roles from h23240_dosunagashi. The shared weapon cues are
-- available directly. Use the supplied Mad Dog clips for missing scene-bank
-- sounds and physical impacts in place of human victim speech.
-- Each row gives the source frame, cue, gain, optional victim and hit index.
local timeline={
    {  9,"majimaHeatMadDog4",.78},
    { 11,"punchSwing",.65},
    { 41,"majimaHeatWeapon11",.55},
    { 44,"majimaHeatWeapon5",.65},
    { 50,"punchImpact",.85,1,1},
    { 59,"punchSwing",.56},
    { 79,"majimaHeatMadDog2",.55},
    { 86,"majimaHeatWeapon9",.52},
    { 87,"majimaHeatWeapon5",.48},
    { 89,"majimaHeatMadDog5",.76},
    { 94,"majimaHeatWeapon10",.43},
    { 95,"majimaHeatWeapon4",.60},
    { 99,"punchImpact",.85,2,2},
    {117,"throwImpact",.56,1},
    {117,"throwImpact",.56,2},
    {136,"kickSwing",.68},
    {156,"majimaHeatMadDog1",.46},
    {162,"kickImpact",.70},
    {164,"majimaHeatMadDog3",.80},
    {174,"majimaHeatWeapon9",.68},
    {214,"majimaHeatWeapon6",.72},
    {224,"punchImpact",.86,3,3},
    {253,"grab",.69,3},
    {272,"kickSwing",.50},
    {281,"majimaHeatMadDog4",.79},
    {323,"grab",.48,3},
    {358,"majimaHeatMadDog7",.60},
    {364,"punchImpact",.95,3,4},
    {367,"majimaHeatMadDog0",.64,3},
    {406,"majimaHeatWeapon4",.55},
    {476,"majimaHeatMadDog2",.54}
}

local function play(a,state,event)
    local key=event[2]
    if PY.MajimaHeatVoiceKeys[key] and not PY.MajimaGears.owns(a.context.style) then return end
    local sound=GameSounds.getSound(sounds[key])
    local clip=sound and sound:getRandomClip()
    if not clip then return end
    local member=event[4] and a.context.target.cast[event[4]]
    local source=member and member.z or a.character
    local anchor={x=source:getX(),y=source:getY(),z=source:getZ()}
    local before=#state.handles
    PY.HeatActionPresentation.play(a.character,state,{clip=clip,gain=event[3]},anchor)
    -- Older frameworks append the handle but return nil even on success.
    if #state.handles>before then return true end
    -- If the world emitter pool is full, use the survivor's own emitter.
    local id=a.character:playSound(sounds[key])
    if type(id)=="number" and id~=0 then
        local emitter=a.character:getEmitter()
        emitter:setVolume(id,event[3])
        state.handles[#state.handles+1]={emitter=emitter,id=id}
        return true
    end
end

function M.update(a,t)
    if not a.seen or a.cleaned or isGamePaused() then return end
    local C=PY.HeatActionPresentation
    if not C or not C.play or not GameSounds then return end
    local state=C.states and C.states[a.character]
    if not state or state.source~=a then
        -- The framework can drop its render state while the action is live.
        a.maulFallback=a.maulFallback or {handles={}}
        state=a.maulFallback
    end
    local frame=t*30
    local i=a.maulNext or 1
    while timeline[i] and timeline[i][1]<=frame+.0001 do
        local event=timeline[i]
        -- A hitch must not replay several seconds of skipped cues in a burst.
        if frame-event[1]<=5 and play(a,state,event) and event[5] then
            a.maulHits=a.maulHits or {}
            a.maulHits[event[5]]=true
        end
        i=i+1
    end
    a.maulNext=i
end
function M.stop(a,done)
    if not done then
        for _,h in ipairs(a.maulFallback.handles) do
            if h.emitter:isPlaying(h.id) then h.emitter:stopSound(h.id) end
        end
    end
    a.maulFallback=nil
end
return M
