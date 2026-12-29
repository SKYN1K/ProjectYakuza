if not isServer() then return end
require "ProjectYakuza/MajimaPairedPlacement"
require "ProjectYakuza/HeatRushServer"

local PY, M = ProjectYakuza, ProjectYakuza.MajimaPairedPlacement
if PY.MajimaPairedMotionServer then return PY.MajimaPairedMotionServer end
local C, H, S = {}, PY.HeatRushServer, PY.NetworkServer
PY.MajimaPairedMotionServer = C
local command = H.command
function H.command(p, name, packet, state)
    local job = H.leases[p]
    if name == "heatRushReady" and job and job.action == packet.action and not job.started and M.job(job) then
        -- Recheck actual authoritative positions after grant latency, before the
        -- core locks the target. No client-supplied position is accepted.
        local trial = {x = job.x, y = job.y, fx = job.fx, fy = job.fy,
            move = job.move, motion = job.motion, duration = job.duration}
        if not M.prepare(trial, p, job.z) or not PY.HeatRushRules.space(p, trial)
                or not PY.HeatRushRules.clearance(p, trial) then H.finish(p, false); return end
        job.majimaEntry = trial.majimaEntry
    end
    return command(p, name, packet, state)
end
local reply = H.reply
function H.reply(p, command, packet)
    if command == "heatRushGranted" then M.packet(H.leases[p], packet) end
    return reply(p, command, packet)
end
local fanout = S.fanout
function S.fanout(p, command, packet, ...)
    if command == "heatRushPose" then M.packet(H.leases[p], packet) end
    return fanout(p, command, packet, ...)
end
local tick = H.tick
function H.tick(time, online)
    local result = tick(time, online)
    for _, job in pairs(H.leases) do
        if job.started and M.job(job) then
            if not job.failed then M.applyFacing(job, math.min(job.duration, PY.HeatRushRules.sourceTime(job.move, (time - job.started) / 1000))) end
            M.resync(job.z)
        end
    end
    return result
end
local finish = H.finish
function H.finish(p, completed)
    local job = H.leases[p]
    local own = M.job(job) or job and job.move and job.move.majimaProne
    if not own then return finish(p, completed) end
    local settled = completed and (not job.failed or PY.HeatRushRules.pairedFailure(job.move)) and job.hits[#job.contacts]
    local old
    if settled then old = M.armCompletion(job.z) end
    M.resync(job.z)
    local ok, result = pcall(finish, p, completed)
    if settled then M.restoreCompletion(job.z, old) end
    M.resync(job.z)
    if not ok then error(result) end
    return result
end
return C
