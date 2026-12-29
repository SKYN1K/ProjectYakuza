require "ProjectYakuza/NetworkExtensions"
require "Majima_Style"

local PY = ProjectYakuza
local style = PY.Weapons.views["majima.mad_dog"].knife
local entries = {}
for _, move in pairs(style.actions.finisher.variants) do
    if move.majimaRepeat then
        entries[#entries + 1] = {
            id = move.majimaRepeatClip, animation = move.animation,
            group = "melee", loop = false, priority = 210,
            conditions = {
                {name = "ProjectYakuzaStyle", value = style.id},
                {name = "ProjectYakuzaWeaponProfile", value = "knife"},
                {name = "ProjectYakuzaActive", value = "true"},
                {name = "ProjectYakuzaMove", value = move.nodeValue},
                {name = "AimFloorAnim", value = "false"},
            },
        }
    end
end
PY.registerNetworkAnimations(style.id, entries)
