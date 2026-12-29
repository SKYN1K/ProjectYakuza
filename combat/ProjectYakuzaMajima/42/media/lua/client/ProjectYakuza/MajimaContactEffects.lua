require "ProjectYakuza/MajimaLimbEffects"

local PY = ProjectYakuza
local effects = PY.AttackEffects
local hit = effects.hit
-- Weapon profiles normally supply a target-centred spark anchor. For Mad Dog
-- the same animated limb that emits the trail supplies the spark position.
-- The framework still owns hit confirmation, victim reactions and sound.
effects.hit = function(player, victim, strong, charged, anchor)
    local state = effects.states[player]
    if anchor and state and state.style == "majima.mad_dog" then
        local time, weight = effects.findTrack(player, state.track.animation, state.location)
        if time and weight >= .05 and time >= state.config.from and time <= state.config.to
                and effects.window(state, time) then
            return hit(player, victim, strong, charged, nil)
        end
    end
    return hit(player, victim, strong, charged, anchor)
end
