require "ProjectYakuza/Registry"
require "ProjectYakuza/Styles/DragonOfDojima"
require "ProjectYakuza/MajimaGears"
require "ProjectYakuza/MajimaRepeat"
require "ProjectYakuza/MajimaMoves"
require "ProjectYakuza/MajimaStyleMoves"
require "ProjectYakuza/MajimaSounds"
require "ProjectYakuza/MajimaCombatSounds"
require "ProjectYakuza/MajimaMadDogHeatActions"
require "ProjectYakuza/MajimaPalette"

local PY = ProjectYakuza
assert(PY.API_VERSION >= 3, "Mad Dog of Shimano requires Project Yakuza API 3.")
local moves = PY.MajimaMoves
local purple = PY.MajimaPalette.aura
-- The framework's Hits slider enumerates sounds on base styles. Expose the
-- knife effects there without assigning a blade sound to an empty-hand punch.
local effectsForOptions = PY.majimaCombatSounds({})
for key, sound in pairs(PY.MajimaSounds) do
    if not PY.MajimaHeatVoiceKeys[key] then effectsForOptions[sound] = sound end
end
local style = PY.registerStyle({
    id = "majima.mad_dog",
    name = "Mad Dog of Shimano",
    description = "Draw the Demonfire Dagger and chain kicks and slashes. In single player, use Heat near three enemies in Gear 3 for Maul.",
    selectorIcon = "media/textures/Majima/MadDogWheel.png",
    attackSpeed = 1,
    comboResetMs = 600,
    lightBufferLimit = 1,
    heat = true,
    heatConfig = {maxStocks = 3},
    heatHud = "yakuza0",
    ui = {heat = "Majima.MadDogHUD"},
    heatAura = "kiryu",
    heatAuraColor = purple,
    hitEffects = "yakuza6",
    hitEffectColor = PY.MajimaPalette.hit,
    combatVoices = true,
    quickstepVoices = true,
    lowHealthFeedback = {hud = false},
    soundVariety = true,
    sounds = effectsForOptions,
    actions = {},
    -- The framework equips a bare-hand token when no compatible weapon is held.
    lightAttacks = {{
        animation = "Bob_AttackPunch01_Hit",
        nodeValue = "majima_unarmed",
        duration = 1, impact = .25, chainAt = .65, damageMultiplier = 1,
    }},
})

local lights, steps, stepAttacks = {}, {}, {}
local finishers = {default = moves.Heavy, rear = moves.HeavyBack}
local special = PY.MajimaStyleMoves
finishers.grab_kick = special.SweepKick
finishers.frenzy = special.Frenzy
finishers.frenzy_end = special.FrenzyFinish
for i, direction in ipairs({"forward", "backward", "left", "right"}) do
    local suffix = string.format("%02d", i)
    lights[i] = moves["Light" .. suffix]
    finishers["after_" .. i] = moves["Finisher" .. suffix]
    steps[direction] = moves["Quickstep" .. suffix]
    local step = steps[direction]
    step.distance = special.steps[direction].distance
    step.majimaTravel = special.steps[direction].fractions
    step.speed = 1.15
    step.duration = .5 / step.speed
    stepAttacks[direction] = moves["QuickstepAttack" .. suffix]
end

-- Each original finisher contains real kicks followed by its dagger strike.
-- Native stages share the original boundary pose and retain server-side chain proof.
for i = 1, 4 do
    finishers["after_" .. i .. "_blade"] = moves[string.format("Finisher%02d_Blade", i)]
end
finishers.after_3_sweep = moves.Finisher03_Sweep
local finisherChains = {
    first = {"after_1", "after_1_blade"},
    second = {"after_2", "after_2_blade"},
    third = {"after_3", "after_3_sweep", "after_3_blade"},
    fourth = {"after_4", "after_4_blade"},
}

PY.MajimaRepeat.extend(finishers, finisherChains)

-- Each split stage retains its own contact in the unsliced Y0 timeline.
local function source(move, key, frame)
    move.majimaSource, move.majimaFrame = "P_MJK_" .. key, frame
end
for i, dir in ipairs({"f", "b", "l", "r"}) do
    local key = string.format("CMB_%02d", i)
    source(lights[i], key, ({14,24,12,16})[i])
    source(finishers["after_" .. i], key .. "_fin", ({16,14,10,10})[i])
    source(finishers["after_" .. i .. "_blade"], key .. "_fin", ({39,35,49,34})[i])
    source(moves[string.format("QuickstepAttack%02d",i)], "ATK_sway_" .. dir, ({9,10,17,17})[i])
end
source(moves.Finisher03_Sweep, "CMB_03_fin", 21)
source(moves.Heavy, "ATK_heavy_f", 12)
source(moves.HeavyBack, "ATK_heavy_b", 7)
source(moves.Ground, "ATK_down_slash", 18)
source(moves.ChargedSlash, "ATK_tame_slash_en", 11)
source(special.SweepKick, "ATK_kick_f", 8)
source(special.Frenzy, "ATK_sp", 21)
source(special.FrenzyFinish, "ATK_sp", 42)
for _, move in ipairs({moves.RunLeft,moves.RunRight,moves.RunKnee,moves.RunHeavy}) do
    source(move, "ATK_run_slash", 22)
end

local knives = {"Majima.DemonfireTanto"}
local heat = PY.MajimaMadDogHeatActions.dosuGorou
heat.weaponItems = knives

PY.Weapons.register(style.id, {
    id = "knife",
    items = knives,
    attackSpeed = 1.30,
    nativeWeaponSounds = true,
    finisherChains = finisherChains,
    quickstepCancelLights = true,
    impactFeedback = "blade",
    sounds = PY.majimaCombatSounds(PY.MajimaSounds),
    lightAttacks = lights,
    groundAttacks = {moves.Ground},
    actions = {
        styleEntry = {
            enabled = true,
            variants = {
                default = moves.Entry,
                switch = {animation = "Majima_MadDog_SwitchEntry", duration = 1},
            },
        },
        finisher = {enabled = true, variants = finishers},
        heavyCharge = {enabled = true, holdMs = moves.Charge.holdMs, variants = {
            default = moves.Charge,
            -- NetworkProtocol indexes animation fields on variants.
            hold = {enabled = true, animation = moves.Charge.holdAnimation, duration = moves.Charge.duration},
        }},
        chargedHeavy = moves.ChargedSlash,
        block = {enabled = true, animation = "Majima_MadDog_Guard", staminaPerHit = .08},
        quickstep = {enabled = true, cooldownMs = 85, variants = steps},
        quickstepAttack = {enabled = true, variants = stepAttacks},
        runningAttack = {
            enabled = true, runupMs = 650, inputBufferMs = 180,
            variants = {left = moves.RunLeft, right = moves.RunRight, knee = moves.RunKnee, dropkick = moves.RunHeavy},
        },
        taunt = {enabled = true, variants = {default = moves.Taunt}},
        heatAction = heat,
    },
})
