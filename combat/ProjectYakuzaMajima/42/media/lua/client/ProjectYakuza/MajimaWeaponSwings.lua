require "ProjectYakuza/Feedback"
local PY = ProjectYakuza
if PY.MajimaWeaponSwings then return end
local feedback = PY.Feedback

-- These weapon nodes have AttackCollisionCheck but no PlaySwingSound event.
-- Use the base style to schedule a whoosh on the real animation clock.
-- The equipped item still handles its own collision and impact sound.
local function swing(player, style, step, move)
    if not style or not move or not player or not player:isLocalPlayer() then return end
    local bat = style.id == "majima.slugger" and style.weaponProfile == "bat"
    local dagger = style.id == "majima.mad_dog" and style.weaponProfile == "knife"
    if not (bat or dagger) then return end

    local base = PY.getStyle(style.id)
    feedback.swing(player, base, step, move)
    local job = feedback.pending[player]
    if not job then return end
    if bat then
        job.sound = style.sounds.swing
    elseif move.kick then
        job.sound = base.sounds.kickSwing
    end
end
local function special(player, style, move)
    swing(player, style, 0, move)
end
PY.MajimaWeaponSwings = {swing = swing}
PY.on("lightAttackStarted", swing)
PY.on("finisherStarted", swing)
PY.on("quickstepAttackStarted", special)
PY.on("runningAttackStarted", special)
PY.on("chargedHeavyStarted", special)
PY.on("groundAttackStarted", special)

PY.on("actionStarted", function(context)
    if context.kind ~= "quickstep" or isGamePaused() then return end
    local player = context.player
    local name = feedback.sound(player, "majimaQuickstep")
    if name then feedback.play(player, name, .32) end
end)
