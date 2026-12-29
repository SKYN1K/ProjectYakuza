-- Only the four Majima style IDs participate. No player or weapon state is
-- stored in the shared style definitions.
require "ProjectYakuza/Registry"
require "ProjectYakuza/HeatActions"
require "ProjectYakuza/MajimaHeatData"
require "ProjectYakuza/MajimaProperties"

local PY = ProjectYakuza
if PY.MajimaGears then return PY.MajimaGears end
local data = PY.MajimaHeatData
local G = {data=data, capacity=data.bands[3]}
PY.MajimaGears = G

function G.points(raw) return raw * 100 / G.capacity end
function G.level(heat)
    local n = (heat or 0) + .000001
    if n >= G.points(data.bands[2]) then return 3 end
    if n >= G.points(data.bands[1]) then return 2 end
    return 1
end
-- Do not call getPlayerStyle here. Breaker's style view consults this function.
function G.gear(p)
    local h = PY.Heat
    return G.level(h and h.display and h.display(p) or PY.getHeat(p))
end
function G.owns(style) return style and data.ratios[style.id] ~= nil end

-- One native contact can span several CAPR windows. Match the authored frame,
-- never award every hit in an unsplit source animation for one PZ collision.
function G.hit(move)
    local row = move and PY.MajimaProperties[move.majimaSource]
    if not row then return end
    local closest, distance
    local frame = move.majimaFrame or 0
    for _, hit in ipairs(row.hits) do
        local d = math.max(0, hit[1] - frame, frame - hit[2])
        if not distance or d < distance then closest, distance = hit, d end
    end
    return closest
end
function G.scene(move, name)
    if not move then return end
    local source = assert(data.scenes[name], "Unknown Majima Heat scene " .. tostring(name))
    move.majimaScene = name
    -- The framework checks this gate on both the owner's prompt and the server.
    -- The signed scene debit is independent of the minimum entry gear.
    move.heatStocks = source.gear - 1
end
-- The native controller measures source seconds as duration * speed. Keep that
-- product fixed when changing cadence. Weapon profiles and loop views reuse
-- the same move objects, so bind each motion only once.
G.comboSpeed = 1.20
local function bindCombo(style, move)
    if not move.majimaSource or move.majimaCombo then return end
    local length = move.duration * (move.speed or 1)
    move.majimaCombo = true
    move.speed = style.attackSpeed * G.comboSpeed
    move.duration = length / move.speed
    local row = PY.MajimaProperties[move.majimaSource]
    if move.chainAt and row and row.chain then
        -- GearRuntime checks the actual gear. The second, fixed weapon
        -- playback gate must also permit the earliest authored opening.
        move.chainAt = row.chain[3] / (30 * length)
    elseif move.majimaHandoffFrame then
        move.doubleAt = move.majimaHandoffFrame / (30 * length)
    elseif move.doubleLinkFrame then
        local frame = move.breakerFreeze and move.doubleLinkEndFrame or move.doubleLinkFrame
        move.doubleAt = frame / (30 * length)
    elseif move.afterLight and move.majimaRecoveryAt then
        -- Blade and repeat links still need the successful-hit ticket.
        move.doubleAt = move.majimaRecoveryAt
    end
end
local function configure(style)
    if not G.owns(style) then return end
    local cfg = style.heatConfig or {}
    cfg.maxStocks, cfg.retainStocks = 3, true
    cfg.idleGraceMs, cfg.idleLossPerSecond = 6000, G.points(60 * 30)
    -- B42 has no Y0 hit-level byte. Damage categories are chosen on the client.
    cfg.knockdownLoss, cfg.secondaryTargetGain = 0, 1
    style.heatConfig = cfg
    PY.HeatRules.invalidate(style)
    local actions = style.actions or {}
    if style.id == "majima.breaker" then
        -- API 3 transmits a factor >=1. Represent 0.8..1.2 as 0.8 * (1..1.5).
        style.attackSpeed = data.breaker[1] / 100
        style.heatAttackSpeed = {max=data.breakerFinisher[3]/data.breaker[1], useExtremeFuel=true}
        G.scene(actions.grabHeat, "h1400_aki_guardbreak")
    elseif style.id == "majima.thug" then
        G.scene(actions.grabHeat.variants.default, "h23340_backcrush_mjm")
        G.scene(actions.groundHeat, "h23230_kubiuchi")
    elseif style.id == "majima.slugger" then
        G.scene(actions.heatAction, "h23030_majima_bat")
    elseif style.id == "majima.mad_dog" then
        G.scene(actions.heatAction, "h23150_dosu_gorou")
    end
    for _, move in ipairs(style.lightAttacks or {}) do bindCombo(style, move) end
    for _, move in ipairs(style.extremeLightAttacks or {}) do bindCombo(style, move) end
    for _, move in pairs(actions.finisher and actions.finisher.variants or {}) do
        if move.afterLight then bindCombo(style, move) end
    end
end
G.configure = configure
PY.on("styleRegistered", configure)
local function weapon(id, profile)
    if data.ratios[id] then configure(PY.Weapons.views[id][profile]) end
end
PY.on("weaponProfileRegistered", weapon)
for id in pairs(data.ratios) do
    configure(PY.getStyle(id))
    for _, view in pairs(PY.Weapons and PY.Weapons.views[id] or {}) do configure(view) end
    local family = PY.StyleViews and PY.StyleViews.styles[id]
    for _, view in pairs(family and family.views or {}) do configure(view) end
end

-- Preserve the core's ownership, single-payment and fuel checks. A scene can
-- start at its minimum gear even if its debit would empty the gauge.
local actionCost = PY.actionHeatCost
if actionCost then
    function PY.actionHeatCost(p, action)
        local context = PY.activeActions[p]
        if context and context.action == action and context.majimaDebit ~= nil then
            return context.majimaDebit
        end
        return actionCost(p, action)
    end
end
local pay = PY.payActionHeat
function PY.payActionHeat(context)
    local action = context.action
    if not action or context.heatPaid then return pay(context) end
    if not action.library then
        local scene = data.scenes[action.majimaScene]
        if not scene then return pay(context) end
        local value = PY.actionHeat(context.player, action)
        if G.level(value) < scene.gear then return false end
        context.majimaStartGear = G.level(value)
        context.heatCost = math.min(value, scene.cost * PY.HeatRules.stockSize(context.style) / 100)
    end
    context.majimaDebit = context.heatCost
    local paid = pay(context)
    context.majimaDebit = nil
    return paid
end

-- Snapshot before the owner pays. The dedicated server has the replicated
-- pre-action gauge in the player's packet, not in the local player's mod data.
local H = PY.HeatActions
local begin, strike = H.begin, H.strike
function H.begin(p, job, definition)
    local action = job and (job.move or job.context and job.context.action)
    if p and action and action.majimaScene and not job.majimaStartGear then
        local state = PY.NetworkServer and PY.NetworkServer.players and PY.NetworkServer.players[p:getOnlineID()]
        local packet = state and state.packet
        job.majimaStartGear = packet and G.level(packet.extreme and packet.fuel or packet.heat) or G.gear(p)
    end
    return begin(p, job, definition)
end
function H.strike(job, p, victim, item, amount, index)
    local id = job and (job.context and job.context.style and job.context.style.id or job.style)
    local ratios = data.ratios[id]
    if ratios and job.majimaStartGear and type(amount)=="number" then
        amount = amount * ratios[job.majimaStartGear] / 100
    end
    return strike(job, p, victim, item, amount, index)
end
return G
