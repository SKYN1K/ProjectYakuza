require "ProjectYakuza/StyleSelector"

local PY = ProjectYakuza
local S = PY.StyleSelector
-- Keep the selector's key binding, mouse dead zone, cancellation rules and
-- two saved slots. This transient second page lives only on the open panel.
if S.majimaPageInstalled then return end
S.majimaPageInstalled = true

-- The three basic directions match Y0. Down selects Legend in this add-on.
local slots = {
    {side = "top",    id = "majima.thug",    label = "Thug",    x = 170, y = 66},
    {side = "left",   id = "majima.breaker", label = "Breaker", x = 66,  y = 170},
    {side = "right",  id = "majima.slugger", label = "Slugger", x = 274, y = 170},
    {side = "bottom", id = "majima.mad_dog", label = "Mad Dog", x = 170, y = 274},
}
local bySide = {}
for _, slot in ipairs(slots) do bySide[slot.side] = slot end

local function shiftKey()
    -- A selector rebound to one Shift key still has the opposite key available.
    if not Keyboard or not isKeyDown then return false, "Tap Shift" end
    local left, right = Keyboard.KEY_LSHIFT, Keyboard.KEY_RSHIFT
    if PY.Bindings.matches("styles", left) then return isKeyDown(right), "R Shift" end
    if PY.Bindings.matches("styles", right) then return isKeyDown(left), "L Shift" end
    return isKeyDown(left) or isKeyDown(right), "Tap Shift"
end

local function hint(w, page, alpha)
    w:drawRect(120, 146, 100, 48, .94 * alpha, .035, .041, .054)
    w:drawRect(120, 146, 100, 2, .8 * alpha, .85, .71, .35)
    w:drawTextCentre(page.key, 170, 151, 1, .84, .48, alpha, UIFont.Small)
    w:drawTextCentre(page.active and "Back" or "Majima", 170, 171, .94, .96, 1, alpha, UIFont.Small)
end

local function render(w)
    local page = w.majimaPage
    if not page.active then page.originalRender(w) end
    if PY.VisualStability and not PY.VisualStability.ready() then return end
    local alpha = math.min(1, math.max(0, (getTimestampMs() - w.opened) / 160))
    if not page.active then hint(w, page, alpha);return end

    w:drawRect(61, -31, 218, 34, .84 * alpha, .035, .041, .054)
    w:drawTextCentre("MAJIMA STYLES", 170, -27, .9, .93, 1, alpha, UIFont.Medium)
    w:drawRect(80, 3, 180, 1, .4 * alpha, .6, .7, .85)
    for _, slot in ipairs(slots) do
        local chosen = slot.side == w.side
        local opacity = (chosen and 1 or .73) * alpha
        local radius = chosen and 49 or 43
        local x, y = slot.x, slot.y
        local icon = S.styleIcon(PY.getStyle(slot.id))
        if chosen and S.assets.life then
            w:drawSubTexture(S.assets.life, 0, 0, 43, 44, x-53, y-53, 106, 106, alpha, 1, .84, .48)
        end
        if icon and (not icon.isReady or icon:isReady()) then
            w:drawTextureScaled(icon, x-radius, y-radius, radius*2, radius*2, opacity, 1, 1, 1)
        end
        local width = getTextManager():MeasureStringX(UIFont.Small, slot.label) + 18
        w:drawRect(x-width/2, y+45, width, 21, .87 * alpha, .035, .041, .054)
        w:drawTextCentre(slot.label, x, y+47, 1, chosen and .85 or .94, chosen and .52 or 1, opacity, UIFont.Small)
    end
    hint(w, page, alpha)
    local slot = bySide[w.side]
    local style = slot and PY.getStyle(slot.id)
    w:drawRect(-75, 342, 490, 75, .94 * alpha, .035, .041, .054)
    w:drawRect(-75, 342, 490, 2, .8 * alpha, .85, .71, .35)
    w:drawTextCentre(style and style.name or "Choose a style", 170, 352, 1, 1, 1, alpha, UIFont.Medium)
    w:drawTextCentre("Mouse or arrows  /  release " .. PY.Bindings.label("styles") .. " to select  /  Esc to cancel",
        170, 385, .77, .81, .89, alpha, UIFont.Small)
end

local open, tick, finish = S.open, S.tick, S.finish
function S.open(player)
    local opened = open(player)
    if not opened or not S.wheel then return opened end
    local style = PY.getPlayerStyle(player)
    if style and style.ui and style.ui.selector ~= nil then return opened end
    for _, slot in ipairs(slots) do
        if not PY.getStyle(slot.id) then return opened end
    end
    local w = S.wheel
    local held, key = shiftKey()
    w.majimaPage = {held = held, key = key, originalRender = w.prerender}
    w.prerender = render
    return opened
end

function S.tick()
    local w = S.wheel
    local page = w and w.majimaPage
    if page then
        local down = shiftKey()
        -- Sprinting when the stock selector opens must not switch pages.
        if down and not page.held and PY.Bindings.down("styles") and S.allowed(w.player) then
            page.active = not page.active
            if page.active then
                page.previous = w.side
                w.side = nil
            else
                w.side = page.previous
            end
            PY.UIAudio.play(w.player, "toggle")
        end
        page.held = down
    end
    return tick()
end

function S.finish()
    local w = S.wheel
    if not w or not w.majimaPage or not w.majimaPage.active then return finish() end
    local player, slot = w.player, bySide[w.side]
    S.cancel(true)
    if not S.allowed(player) then return end
    if not slot or not PY.getStyle(slot.id) then PY.UIAudio.play(player, "cancel");return end
    local current = PY.getPlayerStyle(player)
    if not PY.isEquipped(player) or not current or current.id ~= slot.id then
        -- Resolve this at selection time so weapon and multiplayer hooks run.
        PY.equipStyle(player, slot.id)
    elseif PY.StyleEntry and PY.StyleEntry.request(player, slot.id, true) then
        PY.UIAudio.style(player, slot.id)
    end
end
