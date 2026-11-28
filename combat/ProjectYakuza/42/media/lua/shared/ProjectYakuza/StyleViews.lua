require "ProjectYakuza/Registry"
local PY=ProjectYakuza
local V={styles={}}
PY.StyleViews=V
function V.register(styleId,name,overrides)
    local base=PY.getStyle(styleId)
    assert(base and type(name)=="string"and name~=""and type(overrides)=="table","registered style, view name and overrides required")
    local view={};for key,value in pairs(base)do view[key]=value end
    for key,value in pairs(overrides)do
        assert(key=="lightAttacks"or key=="actions"or key=="comboResetMs"or key=="finisherBranches"or key=="finisherChains"or key=="quickstepCancelLights"or key=="heatAuraColor","unsupported style view field")
        view[key]=value
    end
    view.combatMode=styleId..":"..name
    local valid,errors=PY.validateStyle(view);assert(valid,table.concat(errors,"; "))
    local config=V.styles[styleId]or{views={}};V.styles[styleId]=config;config.views[name]=view
    return view
end
function V.provider(styleId,select)
    assert(PY.getStyle(styleId)and type(select)=="function","registered style and selector required")
    local config=V.styles[styleId]or{views={}};V.styles[styleId]=config;config.select=select
end
function V.forPlayer(player,style)
    local config=style and not style.weaponProfile and V.styles[style.id]
    if not config or not config.select then return style end
    local ok,name=pcall(config.select,player,style)
    if not ok or type(name)~="string"then return style end
    return config.views[name]or style
end
PY.on("styleRegistered",function(style)V.styles[style.id]=nil end)
