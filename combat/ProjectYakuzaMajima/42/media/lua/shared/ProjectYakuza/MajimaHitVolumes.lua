require "ProjectYakuza/Registry"
local H = {bodyRadius = .12}
ProjectYakuza.MajimaHitVolumes = H

-- Native B42 melee tests points on the zombie skeleton. Project Yakuza's
-- secondary-target query supplies the root, so allow a small body radius
-- around it on both the client and the authoritative server.
function H.touches(move, dx, dy, fx, fy)
    local radius = H.bodyRadius
    local range = move.majimaReach + radius
    local dist2 = dx*dx + dy*dy
    if dist2 <= .0001 or dist2 > range*range then return false end
    local forward = dx*fx + dy*fy
    local cone = move.majimaCone
    if forward >= math.sqrt(dist2)*cone then return true end
    if cone >= 0 and forward < 0 then return false end
    local side = math.abs(dx*fy - dy*fx)
    local sin = math.sqrt(1-cone*cone)
    local along = forward*cone + side*sin
    if along <= 0 then return false end
    local outside = side*cone - forward*sin
    local beyond = math.max(0, along-move.majimaReach)
    return outside*outside + beyond*beyond <= radius*radius
end
return H
