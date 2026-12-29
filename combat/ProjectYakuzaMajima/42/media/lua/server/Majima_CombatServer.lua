if not isServer() then return end
require "ProjectYakuza/NetworkServer"
require "Majima_Style"
require "ProjectYakuza/MajimaPairedMotionServer"
require "ProjectYakuza/MajimaHitVolumes"
local PY = ProjectYakuza
local S, P = PY.NetworkServer, PY.NetworkProtocol
if not S or S.majimaReachInstalled then return end
S.majimaReachInstalled = true
local original = S.command
local validVictim = S.validVictim
local activeContact
function S.validVictim(player, id, range, cone)
    if activeContact and activeContact.player == player and activeContact.id == id and cone == nil then
        if activeContact.extra then range = activeContact.move.majimaReach + PY.MajimaHitVolumes.bodyRadius end
        cone = activeContact.move.majimaCone
        if player.getLookAngleRadians then
            local z = validVictim(player, id, range, -1)
            if not z then return nil end
            local dx, dy = z:getX()-player:getX(), z:getY()-player:getY()
            local angle = player:getLookAngleRadians()
            if activeContact.extra then
                if PY.MajimaHitVolumes.touches(activeContact.move,dx,dy,math.cos(angle),math.sin(angle)) then return z end
                return nil
            end
            if dx*math.cos(angle)+dy*math.sin(angle) < cone*math.sqrt(dx*dx+dy*dy) then return nil end
            return z
        end
    end
    return validVictim(player, id, range, cone)
end
local function command(module, name, player, args)
    if module == P.module and (name == "impact" or name == "extra") and player and type(args) == "table" then
        local state = S.players[player:getOnlineID()]
        local packet = state and state.packet
        if packet and packet.style == "majima.mad_dog" and packet.weaponProfile == "knife" then
            local job = state.swings and state.swings[args.swing]
            local move = job and job.move or P.move(packet.style, packet.move)
            if move and move.majimaReach then
                if (name == "extra" and not job) or (job and job.count >= (move.majimaTargets or 1)) then return end
                -- Core calls validVictim again when applying the hit. Use the
                -- actual swing's arc in that validation as well as native hits.
                local previous = activeContact
                activeContact = {player=player, id=args.zombie, move=move, extra=name=="extra"}
                local ok, result = pcall(original, module, name, player, args)
                activeContact = previous
                if not ok then error(result) end
                return result
            end
        end
    end
    return original(module, name, player, args)
end
Events.OnClientCommand.Remove(original)
Events.OnClientCommand.Add(command)
