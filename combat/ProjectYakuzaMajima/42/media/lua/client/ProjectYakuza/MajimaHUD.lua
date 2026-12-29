require "ProjectYakuza/Y0Gauge"
require "ProjectYakuza/MajimaGears"
require "ProjectYakuza/MajimaDaggerEquipment"
require "ProjectYakuza/MajimaWheel"
require "ISUI/ISEquippedItem"
local PY = ProjectYakuza
local H = PY.registerY0Gauge({
    id = "Majima.MadDogHUD",
    base = "media/textures/Majima/HUD/",
    styles = {
        ["majima.thug"] = "Thug.png",
        ["majima.slugger"] = "Slugger.png",
        ["majima.breaker"] = "Breaker.png",
        ["majima.mad_dog"] = "MadDogLegend.png",
    },
    level = PY.MajimaGears.level,
    cooldowns = function(c)
        if c.style.id == "majima.mad_dog" and PY.MajimaStyleControls then
            PY.MajimaStyleControls.drawCooldowns(c.panel, c.player)
        else
            c.panel:drawCooldowns(c.player)
        end
    end,
})
PY.MajimaHUD = H
if not ISEquippedItem.majimaDrawPrimaryEmblem then
    local drawAspect = ISEquippedItem.drawTextureScaledAspect
    function ISEquippedItem:drawTextureScaledAspect(...)
        if self:majimaDrawPrimaryEmblem(...) then return end
        return drawAspect(self, ...)
    end
end
function ISEquippedItem:majimaDrawPrimaryEmblem(texture, x, y, w, h, alpha, r, g, b)
    local hand = self.mainHand
    local item = self.chr and self.chr:getPrimaryHandItem()
    if not hand or not item or texture ~= item:getTex() then return end
    local cx, cy = hand.x + hand.width / 2, hand.y + hand.height / 2
    if math.abs(x + w / 2 - cx) >= .5 or math.abs(y + h / 2 - cy) >= .5 then return end
    local path, inset
    if PY.MajimaDaggerEquipment.isDagger(item) then
        path, inset = "media/textures/Item_Majima_MadDog.png", 4
    else
        local data = self.chr.getModData and self.chr:getModData()
        local style = data and PY.getStyle(data.ProjectYakuzaStyle)
        if not style or not H.styles[style.id] or not style.selectorIcon then return end
        if item:getFullType() ~= PY.TOKEN and not
            (style.id == "majima.slugger" and PY.Weapons.profile(style.id, item)) then return end
        path, inset = style.selectorIcon, 5
    end
    local icon = PY.StyleUI.texture(path)
    if not icon then return end
    local size = math.min(hand.width, hand.height)
    local diameter = size - 2 * (size / 16 + 1)
    self:drawSubTexture(icon, inset, inset, 80, 80, cx - diameter / 2, cy - diameter / 2,
        diameter, diameter, alpha or 1, r or 1, g or 1, b or 1)
    return true
end
return H
