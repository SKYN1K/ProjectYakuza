require "ProjectYakuza/Styles/DragonOfDojima"
require "ProjectYakuza/SoundVariety"

-- A weapon profile replaces its base style's sound map. Keep the framework's
-- normal combat cues on both, without borrowing another character's scenes.
local PY = ProjectYakuza
local regular = {
    punchSwing = "ProjectYakuza_Majima_Cue_Swing",
    kickSwing = "ProjectYakuza_Majima_Cue_Kick",
    grabSwing = "ProjectYakuza_Majima_Cue_Swing",
    grab = "ProjectYakuza_Majima_Grab",
    throwImpact = "ProjectYakuza_Majima_Throw",
    guardBreak = "ProjectYakuza_Majima_GuardBreak",
    majimaQuickstep = "ProjectYakuza_Majima_Cue_Sway",
}
PY.SoundVariety.registerPool(regular.punchSwing, 4)
PY.SoundVariety.registerPool(regular.kickSwing, 3)
PY.SoundVariety.registerPool(regular.majimaQuickstep, 4)
local keys = {
    "punchImpact", "kickImpact", "heatImpact",
    "finisher", "doubleFinisher", "heavyImpact", "chargedImpact", "fullChargeImpact",
    "parryImpact", "counterImpact", "guardHit", "lowHealth", "chargeStart", "chargeReady", "chargeRelease",
    "heatGain", "heatFull", "heatStart", "heatStartLayer", "heatOnA", "heatOnB",
    "heatIgnition", "heatSurge", "heatOff",
}
function PY.majimaCombatSounds(sounds)
    local common = PY.getStyle("dragon_of_dojima").sounds
    for key, name in pairs(regular) do
        if sounds[key] == nil or sounds[key] == common[key] then sounds[key] = name end
    end
    for _, key in ipairs(keys) do
        if sounds[key] == nil then sounds[key] = common[key] end
    end
    return sounds
end
