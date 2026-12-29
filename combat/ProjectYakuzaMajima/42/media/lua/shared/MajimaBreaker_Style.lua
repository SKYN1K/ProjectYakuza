require "ProjectYakuza/Registry"
require "ProjectYakuza/SharedGrab"
require "ProjectYakuza/StyleViews"
require "ProjectYakuza/Styles/DragonOfDojima"
require "ProjectYakuza/MajimaCombatSounds"
require "ProjectYakuza/MajimaBreakerMoves"
require "ProjectYakuza/MajimaBreakerHeat"

local PY = ProjectYakuza
assert(PY.API_VERSION >= 3, "Breaker requires Project Yakuza API 3.")
local m = PY.MajimaBreakerMoves
local basic, fast, steps, fastSteps, attacks = {}, {}, {}, {}, {}
for i, direction in ipairs({"forward", "backward", "left", "right"}) do
    basic[i] = m["Light0" .. i]
    fast[i] = m["Fast0" .. i]
    steps[direction] = m["Quickstep0" .. i]
    fastSteps[direction] = m["FastStep0" .. i]
    -- The base definition is used by the server's animation index.
    steps["fast_" .. direction] = fastSteps[direction]
    attacks[direction] = m["StepAttack0" .. i]
end

local grab = PY.sharedGrab()
grab.animation = "MajimaBreaker_Grab"
local sounds = {}
for k, v in pairs(PY.getStyle("dragon_of_dojima").sounds) do sounds[k] = v end
local style = PY.registerStyle({
    id = "majima.breaker",
    itemType = "Majima.MajimaBreaker_Style",
    name = "Breaker",
    description = "Spin out of a four-hit rush. Press Heavy again during a freeze to finish, or grab an enemy for Guard Break.",
    selectorIcon = "media/textures/Majima/BreakerWheel.png",
    heat = true, heatConfig = {maxStocks = 3}, heatHud = "yakuza0",
    ui = {heat = "Majima.MadDogHUD"},
    heatAura = "kiryu", heatAuraColor = {1, .19, .65},
    hitEffects = "yakuza6", hitEffectColor = {1, .47, .83},
    sounds = PY.majimaCombatSounds(sounds), soundVariety = true, impactFeedback = "unarmed",
    combatVoices = true, quickstepVoices = true, exertion = {},
    lowHealthFeedback = {hud = false},
    attackSpeed = 1, runningKneeSpeed = 1, comboResetMs = 550, lightBufferLimit = 1,
    quickstepCancelLights = true, finisherBranches = 4, finisherChains = m.chains,
    lightAttacks = basic, groundAttacks = {m.Ground},
    -- The core network catalog looks up the second set of light attacks here.
    -- Gear 3 is selected by the view provider below.
    extremeLightAttacks = fast,
    hitResponses = {
        light = {kind = "flinch", force = .20},
        spin = {kind = "flinch", force = .09},
        finisher = {kind = "stagger", force = .50},
        doubleFinisher = {kind = "knockdown", force = .8},
        charged = {kind = "stagger", force = .6, fullChargeAt = .999,
            fullChargeKind = "knockdown", fullChargeForce = .9},
    },
    actions = {
        styleEntry = m.Entry, taunt = m.Taunt,
        finisher = {enabled = true, variants = m.variants},
        -- Register the loop separately for observer lookup. ChargedHeavy
        -- switches to it from the default windup via holdAnimation.
        heavyCharge = {enabled = true, holdMs = m.Charge.holdMs, variants = {
            default = m.Charge,
            hold = {enabled = true, animation = m.Charge.holdAnimation, duration = m.Charge.duration},
        }},
        chargedHeavy = m.Charged,
        quickstep = {enabled = true, cooldownMs = 125, variants = steps},
        quickstepAttack = {enabled = true, variants = attacks},
        runningAttack = {enabled = true, runupMs = 650, inputBufferMs = 180,
            variants = {left = m.RunLeft, right = m.RunRight, knee = m.RunKnee, dropkick = m.RunDropkick}},
        block = {enabled = true, animation = "MajimaBreaker_Guard", staminaPerHit = .08},
        grab = grab, grabHeat = PY.MajimaBreakerHeat,
    },
})

local fastActions = {}
for k, v in pairs(style.actions) do fastActions[k] = v end
fastActions.quickstep = {enabled = true, cooldownMs = style.actions.quickstep.cooldownMs, variants = fastSteps}
PY.StyleViews.register(style.id, "fast", {lightAttacks = fast, actions = fastActions})
local selecting = false
PY.StyleViews.provider(style.id, function(player)
    if selecting or not PY.MajimaGears or not PY.MajimaGears.gear then return end
    -- Lock the rush variant until its end. A hit earning gear 3 must not
    -- reset the active combo or invalidate its buffered Heavy branch.
    local state = PY.states and player.getPlayerNum and PY.states[player:getPlayerNum()]
    if state and state.lightMode ~= nil and (state.step or 0) > 0 and
            (state.active or state.starting or state.finishedAt and getTimestampMs() - state.finishedAt <= style.comboResetMs) then
        if state.lightMode == "majima.breaker:fast" then return "fast" end
        return
    end
    selecting = true
    local ok, gear = pcall(PY.MajimaGears.gear, player)
    selecting = false
    if ok and gear == 3 then return "fast" end
end)
