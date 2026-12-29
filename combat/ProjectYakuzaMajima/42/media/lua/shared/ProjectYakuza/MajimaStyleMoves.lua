-- Native Yakuza 0 sweep, Frenzy and directional sway samples.
local M = {steps = {}}
M.SweepKick = {
    enabled = true, neutralHeavy = true, fullBody = true, hitResponse = false,
    animation = "Majima_MadDog_SweepKick", nodeValue = "majima_md_sweepkick",
    speed = 1.30, duration = 30 / 39, impact = 8 / 30, damageMultiplier = 0.95,
    majimaReach = 1.12, majimaCone = 0.3, majimaTargets = 2,
    combatVoiceLine = "CombatHeavyAttack",
    kick = true,
}
M.Frenzy = {
    enabled = true, neutralHeavy = true, fullBody = true, hitResponse = false,
    animation = "Majima_MadDog_Frenzy", nodeValue = "majima_md_frenzy",
    speed = 1.30, duration = 28 / 39, impact = 21 / 28, damageMultiplier = 1,
    majimaReach = 1.15, majimaCone = -0.55, majimaTargets = 2,
    combatVoiceLine = "CombatHeavyAttack",
    majimaNextFinisher = "frenzy_end", majimaAutoHandoff = true,
}
M.FrenzyFinish = {
    enabled = true, neutralHeavy = true, fullBody = true, hitResponse = false,
    majimaStartFrame = 28, animation = "Majima_MadDog_FrenzyFinish", nodeValue = "majima_md_frenzyfinish",
    speed = 1.30, duration = 58 / 39, impact = 14 / 58, damageMultiplier = 1.1,
    majimaReach = 1.15, majimaCone = -0.35, majimaTargets = 2,
    combatVoiceLine = "CombatHeavyAttack",
}
M.steps.forward = {distance = 1.05588,
    fractions = {0.0, 0.03736, 0.12966, 0.24999, 0.43449, 0.63124, 0.7649, 0.84765, 0.89057, 0.92495, 0.95142, 0.97113, 0.98498, 0.99387, 0.9986, 1.0}}
M.steps.backward = {distance = 1.06901,
    fractions = {0.0, 0.04498, 0.1135, 0.20368, 0.32504, 0.46457, 0.59434, 0.68969, 0.76315, 0.82722, 0.88143, 0.93251, 0.96734, 0.98808, 0.99803, 1.0}}
M.steps.left = {distance = 0.97529,
    fractions = {0.0, 0.03828, 0.13758, 0.27746, 0.43896, 0.5993, 0.75068, 0.8797, 0.95507, 0.98376, 0.99722, 1.0, 1.0, 1.0, 1.0, 1.0}}
M.steps.right = {distance = 1.09769,
    fractions = {0.0, 0.03517, 0.12418, 0.24238, 0.36536, 0.48991, 0.62032, 0.74354, 0.82559, 0.88312, 0.92669, 0.95936, 0.97972, 0.99166, 0.99801, 1.0}}
ProjectYakuza.MajimaStyleMoves = M
