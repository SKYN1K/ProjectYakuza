require "ProjectYakuza/StyleUI"
require "ProjectYakuza/HeatUI"

local PY = ProjectYakuza
function PY.registerY0Gauge(H)
    H.source = {left = 43.5, top = 15.5, right = 527, bottom = 168.5,
        healthX = 220, healthY = 59, healthWidth = 250, healthHeight = 8,
        rows = {{y = 90, width = 222}, {y = 83, width = 228}, {y = 76, width = 234}}}
    H.assets = {atlas = "pjcm_life.png",
        health = "2d_cf_life_gauge_life.png", damage = "2d_cf_life_gauge_damage.png",
        fade = "HealthFrameEndFade.png", ring = "OrdinalRing.png"}
    local R = {healthLeft = {95, 1, 42, 17}, healthSpan = {509, 107, 1, 17},
        fade = {0, 0, 32, 17}, ring = {0, 0, 43, 43}, health = {0, 0, 8, 8},
        plateLeft = {183, 83, 33, 29}, plateBody = {216, 83, 1, 29}, plateRight = {217, 83, 86, 29},
        bar = {494, 41, 1, 6}, disc = {43, 0, 45, 45}, legend = {0, 0, 170, 170},
        ordinal = {{5, 49, 30, 22}, {37, 49, 30, 22}, {69, 49, 30, 22}}}
    local dark = {20 / 255, 20 / 255, 20 / 255}
    local empty = {90 / 255, 90 / 255, 90 / 255}
    local blue = {{42 / 255, 175 / 255, 235 / 255},
        {33 / 255, 145 / 255, 196 / 255}, {33 / 255, 145 / 255, 196 / 255}}
    local damageHold, damageFade = .45, .15
    local function number(value, fallback)
        value = tonumber(value)
        if not value or value ~= value or value == math.huge or value == -math.huge then return fallback end
        return value
    end
    local function unit(value) return math.max(0, math.min(1, number(value, 0))) end
    function H.enabled(c)
        return c.player and c.style and H.styles[c.style.id] ~= nil
            and not c.player:isDead() and PY.isEquipped(c.player)
            and PY.Heat and PY.Heat.enabled(c.player)
    end
    function H.layout(c)
        local panel = c.panel
        panel:layout(c.player)
        local f = math.max(.01, number(panel.factor, 1))
        local x = PY.HeatUI.originX - 64 * PY.HeatUI.scale
        local y = PY.HeatUI.originY - 79.4 * PY.HeatUI.scale - 18 * f
        panel.cooldownY = panel.cooldownY - 18 * f
        local heat = unit(number(c.heat, 0) / 100)
        local hp = unit(number(c.player:getBodyDamage():getOverallBodyHealth(), 0) / 100)
        local fractions = PY.HeatUI.heatSegments(heat * 100, 3)
        local ordinal = H.level(heat * 100)
        return {x = x, y = y, scale = f, width = (H.source.right - H.source.left) * f,
            height = (H.source.bottom - H.source.top) * f, hpFraction = hp,
            heatFraction = heat, heatFractions = fractions,
            ordinal = ordinal,
            totalWidth = panel.layoutWidth, totalHeight = panel.layoutHeight}
    end
    local function textures(c, state)
        local a = state.assets or {}
        state.assets = a
        for key, file in pairs(H.assets) do
            local texture = c.texture(H.base .. file)
            if not texture or texture.isReady and not texture:isReady() then return nil end
            a[key] = texture
        end
        local icon = H.styles[c.style.id]
        a.legend = icon and c.texture(H.base .. icon) or nil
        if a.legend and a.legend.isReady and not a.legend:isReady() then a.legend = nil end
        return a
    end
    local function draw(c, layout, texture, region, x, y, width, height, alpha, color)
        if width <= 0 or height <= 0 or alpha <= 0 then return end
        local f = layout.scale
        c.panel:drawSubTexture(texture, region[1], region[2], region[3], region[4],
            layout.x + (x - H.source.left) * f, layout.y + (y - H.source.top) * f,
            width * f, height * f, alpha, color and color[1] or 1,
            color and color[2] or 1, color and color[3] or 1)
    end
    local function atlas(c, l, a, region, x, y, w, h, alpha, color)
        draw(c, l, a.atlas, region, x, y, w, h, alpha or 1, color)
    end
    local function health(c, state, l, a)
        atlas(c, l, a, R.healthLeft, 182, 54, 42, 17)
        atlas(c, l, a, R.healthSpan, 224, 54, 246, 17)
        draw(c, l, a.fade, R.fade, 470, 54, 32, 17, 1)
        local src = H.source
        local width = src.healthWidth * l.hpFraction
        if state.damageFromHP and state.damageFromHP > l.hpFraction then
            local alpha = unit((state.damageExpiresAt - c.time) / damageFade)
            draw(c, l, a.damage, R.health, src.healthX + width, src.healthY,
                src.healthWidth * state.damageFromHP - width, src.healthHeight, alpha)
        end
        draw(c, l, a.health, R.health, src.healthX, src.healthY, width, src.healthHeight, 1)
    end
    local function heatRow(c, l, a, y, width, fraction, alpha, color)
        local filled = (width + 16) * unit(fraction)
        local body = math.min(width, filled)
        if body > 0 then atlas(c, l, a, R.bar, 220, y, body, 5, alpha, color) end
        local cap = math.max(0, filled - width)
        if cap > 0 then atlas(c, l, a, {495, 41, cap, 6}, 220 + width, y, cap, 5, alpha, color) end
    end
    local function gauge(c, state, l, a)
        if a.legend then draw(c, l, a.legend, R.legend, 10, 15.5, 153, 153, 205 / 255) end
        atlas(c, l, a, R.plateLeft, 185, 71, 33, 29, 200 / 255, dark)
        atlas(c, l, a, R.plateBody, 218, 71, 223, 29, 200 / 255, dark)
        atlas(c, l, a, R.plateRight, 441, 71, 86, 29, 200 / 255, dark)
        for i, row in ipairs(H.source.rows) do
            heatRow(c, l, a, row.y, row.width, 1, 150 / 255, empty)
            heatRow(c, l, a, row.y, row.width, l.heatFractions[i], 1, blue[i])
        end
        atlas(c, l, a, R.disc, 168, 70, 45, 45, 200 / 255, dark)
        draw(c, l, a.ring, R.ring, 169, 71, 43, 43, 1)
        atlas(c, l, a, R.ordinal[l.ordinal], 175, 81, 30, 22)
        health(c, state, l, a)
    end
    H.provider = {
        create = function(c, state) state.visible = false end,
        update = function(c, state)
            if not H.enabled(c) then
                state.visible, state.hp, state.damageFromHP, state.damageExpiresAt = false, nil, nil, nil
                return
            end
            local hp = unit(number(c.player:getBodyDamage():getOverallBodyHealth(), 0) / 100)
            if state.damageFromHP and (c.time >= state.damageExpiresAt or hp >= state.damageFromHP) then
                state.damageFromHP, state.damageExpiresAt = nil, nil
            end
            if state.hp and hp < state.hp then
                state.damageFromHP = math.max(state.damageFromHP or state.hp, state.hp)
                state.damageExpiresAt = c.time + damageHold + damageFade
            end
            state.visible, state.hp = true, hp
        end,
        render = function(c, state)
            if not H.enabled(c) then return true end
            local l = H.layout(c)
            state.layout = l
            local a = textures(c, state)
            if not a then return true end
            local renderer = SpriteRenderer and SpriteRenderer.instance
            local additive = renderer and renderer:getDoAdditive()
            if renderer then renderer:setDoAdditive(false) end
            local ok, err = pcall(function()
                gauge(c, state, l, a)
                if c.panel.setWidth then c.panel:setWidth(c.panel.layoutWidth) end
                c.panel.cooldownY = math.max(c.panel.cooldownY, l.y + l.height + 8 * l.scale)
                if H.cooldowns then H.cooldowns(c) else c.panel:drawCooldowns(c.player) end
            end)
            if renderer then renderer:setDoAdditive(additive) end
            if not ok then error(err) end
            return true
        end,
        destroy = function(c, state) for key in pairs(state) do state[key] = nil end end,
    }
    PY.registerStyleUI(H.id, H.provider)
    return H
end
