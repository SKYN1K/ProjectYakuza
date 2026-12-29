require "ProjectYakuza/Registry"
require "ProjectYakuza/Styles/DragonOfDojima"
require "ProjectYakuza/MajimaSluggerMoves"
require "ProjectYakuza/MajimaSluggerBatEquipment"
require "ProjectYakuza/MajimaCombatSounds"

local PY = ProjectYakuza
assert(PY.API_VERSION >= 3, "Slugger requires Project Yakuza API 3.")
local m = PY.MajimaSluggerMoves
local bat = PY.MajimaSluggerBatEquipment
local lights, steps, stepAttacks = {}, {}, {}
local finishers = {
    default = m.Heavy, thrust = m.Thrust, counter = m.Counter,
    after_1_end = m.Finisher01_End, after_3_loop = m.Finisher03_Loop,
    after_3_end = m.Finisher03_End, after_4_end = m.Finisher04_End,
}
for i = 1, 5 do
    local suffix = string.format("%02d", i)
    lights[i] = m["Light" .. suffix]
    finishers["after_" .. i] = m["Finisher" .. suffix]
end
for i, direction in ipairs({"forward", "backward", "left", "right"}) do
    local suffix = string.format("%02d", i)
    steps[direction] = m["Quickstep" .. suffix]
    stepAttacks[direction] = m["QuickstepAttack" .. suffix]
end
local chains = {
    first = {"after_1", "after_1_end"},
    third = {"after_3", "after_3_loop", "after_3_end"},
    fourth = {"after_4", "after_4_end"},
}
local actions = {
    styleEntry = {enabled = true, variants = {default = m.Entry, switch = m.Switch}},
    finisher = {enabled = true, variants = finishers},
    -- The protocol checks the hold clip independently of the windup.
    heavyCharge = {enabled = true, holdMs = m.Charge.holdMs, variants = {
        default = m.Charge, hold = {animation = m.Charge.holdAnimation, duration = 31/30},
    }},
    chargedHeavy = m.Charged,
    block = {enabled = true, animation = "MajimaSlugger_Guard", staminaPerHit = .08},
    quickstep = {enabled = true, cooldownMs = 85, variants = steps},
    quickstepAttack = {enabled = true, variants = stepAttacks},
    runningAttack = {
        enabled = true, runupMs = 650, inputBufferMs = 180,
        variants = {left = m.Run_left, right = m.Run_right, knee = m.Run_knee, dropkick = m.Run_dropkick},
    },
    taunt = {enabled = true, variants = {default = m.Taunt}},
    heatAction = m.HeatBat,
}
local sounds = PY.majimaCombatSounds({
    heavyImpact = "MetalBaseballBatHit", impact = "MetalBaseballBatHit", swing = "MetalBaseballBatSwing",
})
local style = PY.registerStyle({
    id = bat.style, name = "Slugger",
    description = "Swing Majima's metal bat through a five-hit rush. Finish after the third swing to spin, or use Grab for a thrust or third-gear post-guard counter.",
    selectorIcon = "media/textures/Majima/SluggerWheel.png",
    attackSpeed = 1, comboResetMs = 600, lightBufferLimit = 1,
    heat = true, heatConfig = {maxStocks = 3}, heatHud = "yakuza0",
    ui = {heat = "Majima.MadDogHUD"},
    heatAura = "kiryu", heatAuraColor = {1, .77, .12},
    hitEffects = "yakuza6", hitEffectColor = {1, .76, .12},
    impactFeedback = "blunt", nativeWeaponSounds = true,
    combatVoices = true, quickstepVoices = true, sounds = sounds,
    lowHealthFeedback = {hud = false}, soundVariety = true,
    lightAttacks = lights, groundAttacks = {m.Ground}, quickstepCancelLights = true,
    actions = actions, finisherChains = chains,
})
-- The bat is real equipment so B42 keeps its visible hand model. The action
-- objects are shared with the style, including any later gear adjustments.
PY.Weapons.register(style.id, {
    id = "bat", items = {bat.itemType}, attackSpeed = 1, impactFeedback = "blunt",
    nativeWeaponSounds = true, sounds = sounds, quickstepCancelLights = true,
    lightAttacks = lights, groundAttacks = style.groundAttacks,
    actions = actions, finisherChains = chains,
})
return style
