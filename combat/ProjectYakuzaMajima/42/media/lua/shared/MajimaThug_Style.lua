require "ProjectYakuza/Registry"
require "ProjectYakuza/SharedGrab"
require "ProjectYakuza/StyleViews"
require "ProjectYakuza/Styles/DragonOfDojima"
require "ProjectYakuza/MajimaCombatSounds"
require "ProjectYakuza/MajimaThugMoves"
require "ProjectYakuza/MajimaThugPaths"
require "ProjectYakuza/MajimaThugHeat"
require "ProjectYakuza/MajimaThugScenes"

local PY = ProjectYakuza
assert(PY.API_VERSION >= 3, "Thug requires Project Yakuza API 3.")
local m, heat = PY.MajimaThugMoves, PY.MajimaThugHeat
local lights, finishers = {}, {default = m.Heavy}
-- Y0 fighter_command.cfc sends every rush from 5 through 8 to AttackFinish5.
-- Each branch still needs its own native combo-step proof in Project Yakuza.
for i = 1, 8 do
    lights[i] = m["Rush" .. i]
    finishers["after_" .. i] = m["Finish" .. i]
    if i < 5 then finishers["reverse_after_" .. i] = m["Reverse" .. i] end
end
local steps, attacks = {}, {}
for i, direction in ipairs({"forward", "backward", "left", "right"}) do
    steps[direction] = m["Step" .. i]
    attacks[direction] = m["EvadeStrike" .. i]
end

local grab = PY.sharedGrab()
if PY.DragonRearGrab and PY.GrabRules.side then
    local rear = {animation = grab.animation}
    for key, value in pairs(PY.DragonRearGrab) do rear[key] = value end
    grab.sides = {rear = rear}
end
grab.animation = "MajimaThug_Grab"
grab.attemptDistance = nil
for key, value in pairs(m.GrabReach) do grab[key] = value end
-- NetworkProtocol indexes action animations, including variant animations.
-- Register the hold separately so clients can observe a sustained charge.
local charge = {
    enabled = true, holdMs = m.Charge.holdMs,
    variants = {
        default = m.Charge,
        hold = {enabled = true, animation = m.Charge.holdAnimation, duration = m.Charge.duration},
    },
}
local sounds = {majimaBladeImpact = "ProjectYakuza_Majima_KnifeImpact"}
for key, value in pairs(PY.getStyle("dragon_of_dojima").sounds) do
    sounds[key] = value
end

-- The base network catalog also indexes the alternate lights list. Thug has
-- no Extreme Heat activation. Its longer loops are selected by gear below.
local repeatMoves = {m.RushRepeat, m.Rush6, m.Rush7, m.Rush8}
local style = PY.registerStyle({
    id = "majima.thug",
    itemType = "Majima.MajimaThug_Style",
    name = "Thug",
    description = "Chain eight rapid strikes, turn into a reverse finisher, or grab an enemy for a backbreaker.",
    selectorIcon = "media/textures/Majima/ThugWheel.png",
    heat = true, heatConfig = {maxStocks = 3}, heatHud = "yakuza0",
    ui = {heat = "Majima.MadDogHUD"},
    heatAura = "kiryu", heatAuraColor = {.14, .52, 1},
    hitEffects = "yakuza6", hitEffectColor = {.44, .75, 1},
    impactFeedback = "unarmed", sounds = PY.majimaCombatSounds(sounds), soundVariety = true,
    combatVoices = true, quickstepVoices = true,
    lowHealthFeedback = {hud = false},
    attackSpeed = 1, comboResetMs = 550, lightBufferLimit = 1,
    lightAttacks = lights, groundAttacks = {m.Ground},
    extremeLightAttacks = repeatMoves, combatMode = "majima.thug",
    directionalFinishers = {minimumDegrees = 145, prefix = "reverse_"},
    directionalAttacks = {minimumDegrees = 65, rearDegrees = 145, moves = {rear = m.Rear}},
    quickstepCancelLights = true, tigerDrop = true, exertion = {},
    tauntReactions = {radius = 5, maxTargets = 6, requireThreat = true},
    hitResponses = {
        light = {kind = "flinch", force = .20},
        finisher = {kind = "stagger", force = .6},
        knockdown = {kind = "knockdown", force = .8},
        chargedHeavy = {kind = "stagger", force = .7, fullChargeAt = .999,
            fullChargeKind = "knockdown", fullChargeForce = 1},
    },
    actions = {
        styleEntry = {enabled = true, variants = {default = m.Entry, switch = m.Switch}},
        taunt = m.Taunt,
        finisher = {enabled = true, variants = finishers},
        heavyCharge = charge, chargedHeavy = m.Charged,
        quickstep = {enabled = true, cooldownMs = 115, variants = steps},
        quickstepAttack = {enabled = true, variants = attacks},
        runningAttack = {enabled = true, runupMs = 650, inputBufferMs = 180,
            variants = {left = m.Run1, right = m.Run2, knee = m.Run3, dropkick = m.Run4}},
        block = {enabled = true, animation = "MajimaThug_Guard", staminaPerHit = .08},
        parry = m.Counter, grab = grab, grabHeat = PY.MajimaThugScenes.slot, groundHeat = heat.NeckKick,
    },
})

-- The original loop upgrades start a new four-hit sequence on 9, 13 and 17.
-- This add-on treats the skills as unlocked, respecting their gear columns.
-- Keep the same combat mode so crossing a loop boundary preserves buffered
-- input. A drop in Heat can stop the next loop without invalidating this one.
local function copy(t)
    local result = {}
    for key, value in pairs(t) do result[key] = value end
    return result
end
for rank = 1, 3 do
    local chain, branches, actions = copy(lights), copy(finishers), copy(style.actions)
    for i = 9, 8 + 4 * rank do
        chain[i] = repeatMoves[(i - 9) % 4 + 1]
        local finish = copy(m.Finish5)
        finish.afterLight = i
        branches["after_" .. i] = finish
    end
    actions.finisher = {enabled = true, variants = branches}
    local view = PY.StyleViews.register(style.id, "loop" .. rank, {lightAttacks = chain, actions = actions})
    view.combatMode = style.combatMode
end
PY.StyleViews.provider(style.id, function(p)
    local state = PY.states and p.getPlayerNum and PY.states[p:getPlayerNum()]
    if not state or state.directionalLight or (state.step or 0) < 8 or not PY.MajimaGears then return end
    local current = math.ceil((state.step - 8) / 4)
    local rank = math.min(3, math.max(current, PY.MajimaGears.gear(p)))
    return "loop" .. rank
end)
