require "MajimaThug_Style"
require "ProjectYakuza/NetworkExtensions"
local entries={}
for name,move in pairs(ProjectYakuza.MajimaThugScenes.slot.variants) do
    if name~="default" then
        entries[#entries+1]={id=move.animation,animation=move.animation,group="actions",loop=false,priority=180,
            conditions={{name="ProjectYakuzaActive",value="true"},{name="ProjectYakuzaStyle",value="majima.thug"},
                {name="PerformingAction",value=move.animation}}}
    end
end
ProjectYakuza.registerNetworkAnimations("majima.thug",entries)
