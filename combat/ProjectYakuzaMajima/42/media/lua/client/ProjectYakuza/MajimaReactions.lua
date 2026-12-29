require "Majima_Style"

local PY = ProjectYakuza
if PY.MajimaReactions then return PY.MajimaReactions end
local F = {players = setmetatable({}, {__mode = "k"})}
PY.MajimaReactions = F
function F.eligible(p)
    if not p or not instanceof(p, "IsoPlayer") or p:isDead() or p:isOnFloor() or p:isKnockedDown() or p:getVehicle() then return false end
    if p:isLocalPlayer() then
        local style = PY.getPlayerStyle and PY.getPlayerStyle(p)
        return PY.isEquipped and PY.isEquipped(p) and style and style.id == "majima.mad_dog"
            and style.weaponProfile == "knife" or false
    end
    local peer = PY.Network and PY.Network.remote and PY.Network.remote[p:getOnlineID()]
    local packet = peer and peer.packet
    return packet and packet.equipped == true and packet.style == "majima.mad_dog"
        and packet.weaponProfile == "knife" or false
end
function F.update(p)
    -- OnPlayerGetDamage also receives zombie victims from native weapon hits.
    -- Only players have the local/remote reaction scope and private flags.
    if not p or not instanceof(p, "IsoPlayer") then return end
    local enabled = F.eligible(p)
    local reaction = string.lower(p:getHitReaction() or "")
    local ordinary = enabled and not string.find(reaction, "bite", 1, true)
    local old = F.players[p]
    if not old or old.enabled ~= enabled then p:setVariable("MajimaMadDogReaction", enabled) end
    if not old or old.ordinary ~= ordinary then p:setVariable("MajimaMadDogHitOnly", ordinary) end
    F.players[p] = {enabled = enabled, ordinary = ordinary}
end
function F.clear()
    for p in pairs(F.players) do p:clearVariable("MajimaMadDogReaction"); p:clearVariable("MajimaMadDogHitOnly") end
    F.players = setmetatable({}, {__mode = "k"})
end
Events.OnPlayerUpdate.Add(F.update)
if Events.OnPlayerGetDamage then Events.OnPlayerGetDamage.Add(F.update) end
if PY.on then PY.on("styleChanged", F.update) end
Events.OnSave.Add(F.clear)
Events.OnMainMenuEnter.Add(F.clear)
return F
