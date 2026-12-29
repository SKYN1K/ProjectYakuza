require "ProjectYakuza/Registry"
require "ProjectYakuza/DirectionalAttacks"
require "Majima_Style"
require "ProjectYakuza/MajimaDaggerEquipmentClient"
require "ProjectYakuza/MajimaGearRuntime"
require "ProjectYakuza/MajimaCombat"
require "ProjectYakuza/MajimaHeatInput"
require "ProjectYakuza/MajimaPairedMotionClient"
require "ProjectYakuza/MajimaDaggerScenes"
require "ProjectYakuza/MajimaAutomaticHeat"
require "ProjectYakuza/MajimaReactions"
require "ProjectYakuza/MajimaStyleControls"
require "ProjectYakuza/MajimaHeatCues"
require "ProjectYakuza/MajimaWeaponSwings"
require "ProjectYakuza/MajimaVoices"
require "ProjectYakuza/MajimaMadDogHeatEffects"
require "ProjectYakuza/MajimaHeatVoices"
require "ProjectYakuza/MajimaHeatAudioSync"
require "ProjectYakuza/MajimaLimbEffects"
require "ProjectYakuza/MajimaContactEffects"
require "ProjectYakuza/MajimaEntryColor"
require "ProjectYakuza/MajimaAura"
require "ProjectYakuza/MajimaEffects"
require "ProjectYakuza/MajimaHUD"

-- Resolve direction after the framework has distinguished a tap, hold,
-- combo finisher and Heat prompt. This also follows a remapped heavy button.
local PY = ProjectYakuza
local finisher = PY.DirectionalAttacks.finisher
PY.DirectionalAttacks.finisher = function(player, state, style, key)
    if key == "default" and style.id == "majima.mad_dog" and style.weaponProfile == "knife"
            and player:isLocalPlayer() and player:isAiming() and not player:isAimAtFloor() then
        local fx, fy = PY.Quicksteps.facing(player)
        local dx, dy = PY.Quicksteps.movement()
        if PY.Quicksteps.direction(fx, fy, dx, dy) == "backward" then return "rear" end
    end
    return finisher(player, state, style, key)
end
