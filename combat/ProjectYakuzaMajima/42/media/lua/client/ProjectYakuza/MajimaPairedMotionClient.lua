require "ProjectYakuza/MajimaPairedPlacement"
require "ProjectYakuza/MajimaHeatInput"

local PY, M = ProjectYakuza, ProjectYakuza.MajimaPairedPlacement
if PY.MajimaPairedMotionClient then return PY.MajimaPairedMotionClient end
local C, H, R = {}, PY.HeatRush, PY.HeatRushRules
PY.MajimaPairedMotionClient = C
local clearPhase = H.clearPhase
function H.clearPhase(job)
    local hold = job and (M.job(job) or job.move and job.move.majimaProne) and M.groundTargets[job.z]
    local result = clearPhase(job)
    -- The core clears the phase variable before the outgoing paired track has
    -- faded. Keep its final floor pose instead of replaying standing frame0.
    if hold then M.holdFinalPhase(job.z) end
    return result
end
local align = H.align
function H.align(job, time)
    if M.job(job) and not job.majimaEntry then
        -- The owner starts at its actual current position, including movement
        -- during a network grant. Observers use the server's bounded correction.
        if not M.prepare(job, job.p, job.z, job.remote and time or 0)
                or not R.space(job.p, job) or not R.clearance(job.p, job) then return false end
    end
    local result = align(job, time)
    if result then M.applyFacing(job, time) end
    return result
end
local cleanup = H.Action.cleanup
function H.Action:cleanup(done)
    local own = not self.cleaned and self.context and (M.action(self.context.action) or self.context.action.majimaProne) and self.started
    if not own then return cleanup(self, done) end
    local p, z = own and self.character, own and self.context.target.z
    local settled = done and (not self.failed or R.pairedFailure(self.context.action)) and self.success[#R.contacts(self.context.action)]
    local old
    if settled then old = M.armCompletion(z) end
    M.resync(p); M.resync(z)
    local ok, result = pcall(cleanup, self, done)
    if settled then M.restoreCompletion(z, old) end
    z:clearVariable("MajimaHeatProneHandoff")
    -- No exit relocation or extra recovery lock: only synchronize the engine's
    -- last/current square caches at the position reached by the final sample.
    M.resync(p); M.resync(z)
    if not ok then error(result) end
    return result
end
local remoteEnd = H.remoteEnd
function H.remoteEnd(id, action, packet)
    local job = H.remote[id]
    local own = job and job.action == action and (M.job(job) or job.move and job.move.majimaProne)
    if not own then return remoteEnd(id, action, packet) end
    local settled = packet and packet.completed == true
    local old
    if settled then old = M.armCompletion(job.z) end
    M.resync(job.p); M.resync(job.z)
    local ok, result = pcall(remoteEnd, id, action, packet)
    if settled then M.restoreCompletion(job.z, old) end
    job.z:clearVariable("MajimaHeatProneHandoff")
    M.resync(job.p); M.resync(job.z)
    if not ok then error(result) end
    return result
end
Events.OnServerCommand.Add(function(module, command, packet)
    if module ~= PY.NetworkProtocol.module or command ~= "heatRushPose" or type(packet) ~= "table" then return end
    local job = H.remote[packet.player]
    if job and job.action == packet.action and M.job(job) then M.attachPacket(job, packet) end
end)
return C
