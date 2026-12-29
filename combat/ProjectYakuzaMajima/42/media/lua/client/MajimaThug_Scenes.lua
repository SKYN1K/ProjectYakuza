require "MajimaThug_Style"
require "ProjectYakuza/HeatActionPresentation"
require "ProjectYakuza/HeatRushUI"
require "ProjectYakuza/Runtime"
local PY=ProjectYakuza
local H=PY.HeatRush
PY.on("grabConnected",function(p,z,action)
    local c=action and action.context
    if c and c.style.id=="majima.thug" and c.grabSide=="rear" then
        action:setActionAnim(c.action.animation)
    end
end)
local variants=PY.MajimaThugScenes.slot.variants
for name,move in pairs(variants) do
    if name~="default" then
        PY.HeatPresentationData.moves[move.animation]={contacts=move.contacts}
    end
end

-- Keep Thug's existing empty-hand token equipped. Only its rendered model
-- changes during the draw. Restore it on cancellation, completion and save.
local drawn=setmetatable({},{__mode="k"})
local function hide(job)
    local item=job and job.majimaDrawn
    if not item then return end
    job.majimaDrawn=nil
    if drawn[item]~=job then return end
    drawn[item]=nil
    if item:getWeaponSprite()=="Majima_Demonfire" then
        item:setWeaponSprite(job.majimaOldSprite)
        job.p:resetModelNextFrame()
    end
end
local prepare=PY.prepareToken
function PY.prepareToken(item)
    if item and drawn[item] then return false end
    return prepare(item)
end
local sync,clear=H.syncPhase,H.clearPhase
function H.syncPhase(job,time)
    sync(job,time)
    local frame=job and job.move and job.move.majimaBlade
    if not frame or time*30<frame or job.majimaDrawn then return end
    local item=job.p:getPrimaryHandItem()
    if not item or item:getFullType()~="Majima.MajimaThug_Style" then return end
    job.majimaOldSprite=item:getWeaponSprite()
    job.majimaDrawn=item;drawn[item]=job
    item:setWeaponSprite("Majima_Demonfire")
    job.p:resetModelNextFrame()
end
function H.clearPhase(job)
    hide(job)
    return clear(job)
end
local function restore()
    for _,job in pairs(drawn) do hide(job) end
end
Events.OnSave.Add(restore)
Events.OnMainMenuEnter.Add(restore)

-- Draw the selected contextual move beside the existing binding prompt.
local ui=PY.HeatRushUI
local render=ui.renderEligibility
function ui:renderEligibility(p,active)
    render(self,p,active)
    if active or not p or (self.promptAlpha or 0)<=0 then return end
    local preview=PY.GrabCombat.previews[p]
    local move=preview and preview.pose and preview.move
    if move and move.majimaName then
        local x,y=math.floor(self.width*.5),math.floor(self.height*.67+84)
        self:drawTextCentre(move.majimaName,x+1,y+1,0,0,0,self.promptAlpha,UIFont.Medium)
        self:drawTextCentre(move.majimaName,x,y,1,.94,.77,self.promptAlpha,UIFont.Medium)
    end
end
