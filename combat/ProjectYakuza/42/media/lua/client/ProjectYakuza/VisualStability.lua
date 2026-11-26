require "ProjectYakuza/Registry"
local V={settleMs=500}
ProjectYakuza.VisualStability=V
function V.ready()
    local core=getCore and getCore()
    if not core or not core.getScreenWidth or not core.getScreenHeight then return true end
    local w,h=core:getScreenWidth(),core:getScreenHeight()
    local now=getTimestampMs()
    if V.width and(w~=V.width or h~=V.height)then
        V.untilAt=now+V.settleMs
        if ProjectYakuza.StyleUI then
            if ProjectYakuza.StyleUI.clear then ProjectYakuza.StyleUI.clear()else ProjectYakuza.StyleUI.textures={}end
        end
        if ProjectYakuza.HeatUI then ProjectYakuza.HeatUI.assets=nil end
    end
    V.width,V.height=w,h
    return w>0 and h>0 and(not V.untilAt or now>=V.untilAt)
end
function V.texture(texture)
    if not texture or texture.isDestroyed and texture:isDestroyed()or texture.isFailure and texture:isFailure()or texture.isReady and not texture:isReady()then return false end
    if Texture and Texture.getErrorTexture and texture==Texture.getErrorTexture()then return false end
    return true
end
