require "ProjectYakuza/CombatMusic"
require "ProjectYakuza/MajimaMusic"
local PY=ProjectYakuza
if PY.MajimaMusicClient then return end
local M={}
PY.MajimaMusicClient=M
local playlists=PY.MajimaStyleMusic

-- CombatMusic indexes base style IDs, including while a weapon or gear
-- view is active. Keep explicit overrides and refresh cached library menus.
local function register(style)
    if playlists[style.id] and style.music==nil then
        style.music=playlists[style.id]
        PY.CombatMusic.registerStyle(style)
    end
end
for _,style in pairs(PY.styles)do register(style)end
PY.on("styleRegistered",register)

function M.heatContact(p,z,index,contact)
    local style=p and PY.getPlayerStyle(p)
    if not style or not playlists[style.id] or type(contact)~="table"then return end
    -- Heat damage uses its own confirmed-contact path rather than a native
    -- weapon swing. Refresh the existing player; never create another emitter.
    local amount=contact.damageMultiplier
    if type(amount)=="number"and amount>0 then PY.CombatMusic.onHit(p,z,nil,amount)end
end
PY.on("heatRushHit",M.heatContact)
