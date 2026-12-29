require "ProjectYakuza/HeatActionPresentation"
require "ProjectYakuza/MajimaSounds"
local PY=ProjectYakuza
if PY.MajimaHeatVoices then return end
local C=PY.HeatActionPresentation
local M={suppressed=0}
PY.MajimaHeatVoices=M
-- The source GV enemy slots are human recordings. The physical scene-bank
-- "down" cue is deliberately absent; its victim attachment does not make it speech.
PY.MajimaHeatVictimVoiceKeys=PY.MajimaHeatVictimVoiceKeys or {
    majimaHeatVictim7=true,majimaHeatVictim8=true,majimaHeatVictim9=true
}
local authoredEvents=C.authoredEvents
function M.zombieScene(p,s)
    local style=p and PY.getPlayerStyle(p)
    return style and style.id=="majima.mad_dog"and s and s.move and s.move.cmnAudio==true
        and s.victim and instanceof(s.victim,"IsoZombie")or false
end
function C.authoredEvents(p,s,time,definition)
    if M.zombieScene(p,s)then
        local move=definition or s.move
        for i,event in ipairs(move.audioEvents or {})do
            if event.target=="victim"and PY.MajimaHeatVictimVoiceKeys[event.cue]then
                local entry=s.authored[i]
                if not entry or not entry.done then
                    -- Preserve the event index and consume it once. Removing
                    -- entries would shift the framework's prepared-audio ledger.
                    s.authored[i]={done=true,majimaZombieVoiceSuppressed=true}
                    M.suppressed=M.suppressed+1
                end
            end
        end
    end
    return authoredEvents(p,s,time,definition)
end
