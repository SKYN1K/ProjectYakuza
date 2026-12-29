require "ProjectYakuza/MajimaGears"

local PY = ProjectYakuza
local R = {}
PY.MajimaRepeat = R

-- p_majima_l routes AttackFinish1Hit and 3Hit to SpecialEnL, 2Hit and
-- 4Hit to SpecialEnR. Each successful slash then offers the opposite side.
-- API 3 caps a chain at eight stages. The third branch already occupies three.
function R.extend(variants, chains)
    for branch, name in ipairs({"first", "second", "third", "fourth"}) do
        local chain = chains[name]
        for stage = 1, 5 do
            local suffix = branch .. "_" .. stage
            local key = "repeat_" .. suffix
            local left = (branch + stage) % 2 == 0
            local last = left and 38 or 41
            local source = left and "P_MJK_CMB_finW_l_en" or "P_MJK_CMB_finW_r_en"
            local row = PY.MajimaProperties[source]
            local rate = row.rates[1]
            -- Reserve the whole 11..13 debit at commitment. One miss costs
            -- 2,000 raw Heat and never qualifies the following slash.
            local cost = (rate[2] - rate[1]) * -rate[3]
            variants[key] = {
                enabled = true, afterLight = branch, double = true,
                nodeValue = "majima_md_" .. key,
                animation = left and "MajimaRepeat_Left" or "MajimaRepeat_Right",
                speed = 1.3, duration = last / 30 / 1.3, impact = 7 / last,
                fullBody = true, hitResponse = false, combatVoiceLine = "CombatFinisher",
                -- Scale the 35-point hit against branch one's 20-point blade.
                damageMultiplier = variants.after_1_blade.damageMultiplier * row.hits[1][3] / 20,
                majimaReach = 1.08, majimaCone = .2, majimaAdvance = .22, majimaTargets = 2,
                majimaRecoveryAt = rate[2] / last, majimaSource = source, majimaFrame = 7,
                majimaRepeat = true, majimaRepeatClip = "MajimaRepeat_" .. suffix,
                heatCost = PY.MajimaGears.points(cost),
            }
            chain[#chain + 1] = key
        end
    end
end
return R
