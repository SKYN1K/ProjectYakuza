require "NishikiFight_Style"
require "ProjectYakuza/HeatActionPresentation"
require "ProjectYakuza/Y0Gauge"
local PY=ProjectYakuza
for _,move in pairs(PY.NishikiCombat.moves) do
    PY.HeatPresentationData.moves[move.animation]={contacts=move.contacts}
end

PY.registerStyleUI("Nishikiyama.GrabPrompt",{render=function(c)
    local move,alpha=c.extra.move,c.extra.alpha or 0
    if alpha>0 and move and move.nishikiLabel then
        local x,y=c.panel.width*.5,c.panel.height*.67+84
        local text=move.nishikiLabel.."  /  "..move.heatStocks.." HEAT"
        c.panel:drawTextCentre(text,x+1,y+1,0,0,0,alpha,UIFont.Small)
        c.panel:drawTextCentre(text,x,y,1,.91,.72,alpha,UIFont.Small)
    end
    return false
end})

PY.registerY0Gauge({
    id = "Nishikiyama.Gauge",
    base = "media/textures/Nishikiyama/HUD/",
    styles = {
        ["nishikiyama.fighting"] = false,
    },
    level = PY.NishikiCombat.gear,
})
