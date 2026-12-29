require "Majima_Style"
require "ProjectYakuza/HeatAura"
require "ProjectYakuza/AttackEffects"
require "ProjectYakuza/MajimaPalette"

local PY = ProjectYakuza
-- HeatAura has created this player's emitters when this listener runs.
local function tintEntry(player, style)
    if not style or style.id ~= "majima.mad_dog" then return end
    local aura = PY.HeatAura
    local state = aura.states[player]
    if not state or not state.entryBurst then return end
    local rgb = PY.MajimaPalette.entry
    local color = ColorInfo.new(rgb[1], rgb[2], rgb[3], 1)
    state.entryBurst.color = color
    state.entryBurst.majimaEntry = true
    if aura.flashes[player] then aura.flashes[player].color = color;aura.flashes[player].majimaEntry = true end
end
PY.on("styleEntryStarted", tintEntry)

-- The observer dispatch fires once per change of clip or action serial. The
-- framework supplies an entry burst automatically for its own Dragon clip.
local remote = PY.AttackEffects.remote
PY.AttackEffects.remote = function(player, style, packet)
    if style and style.id == "majima.mad_dog" and packet.equipped
            and (packet.clip == "Majima_MadDog_Entry" or packet.clip == "Majima_MadDog_SwitchEntry") then
        PY.HeatAura.entry(player)
        tintEntry(player, style)
    end
    return remote(player, style, packet)
end
