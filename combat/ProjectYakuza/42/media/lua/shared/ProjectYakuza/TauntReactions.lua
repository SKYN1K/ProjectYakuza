require "ProjectYakuza/NetworkProtocol"
local PY=ProjectYakuza;local R={offsets={}}
PY.TauntReactions=R
function R.crouchedConfig(style)
    local cfg=style and style.crouchedTaunts;local slot=style and style.actions and style.actions.taunt
    local move=slot and slot.variants and slot.variants.crouched
    if type(cfg)~="table"or cfg.enabled~=true or not slot or slot.enabled~=true or not move or move.enabled==false then return end
    if not PY.NetworkProtocol.number(cfg.radius,.5,6)then return end
    return cfg,move
end
function R.grounded(p,z,cfg)
    return z and instanceof(z,"IsoZombie")and not z:isDead()and(z:isOnFloor()or z:isKnockedDown())and PY.NetworkProtocol.near(p,z,cfg.radius)
end
function R.crouchedTarget(p,style)
    local cfg=R.crouchedConfig(style);if not cfg then return end
    return R.targets(p,{radius=cfg.radius,maxTargets=1},nil,R.grounded)[1]
end
function R.select(p,style)
    local target=R.crouchedTarget(p,style)
    if target then return "crouched",target end
    return "default"
end
function R.config(style)
    local cfg=style and style.tauntReactions;local slot=style and style.actions and style.actions.taunt
    if type(cfg)~="table"or not slot or slot.enabled~=true then return end
    local move=slot.variants and slot.variants.default or slot
    if not move or not PY.NetworkProtocol.number(move.duration,.05,10)then return end
    if not PY.NetworkProtocol.number(cfg.radius,1,6)or not PY.NetworkProtocol.integer(cfg.maxTargets,1,8)then return end
    if cfg.requireThreat~=nil and type(cfg.requireThreat)~="boolean"then return end
    return cfg
end
function R.valid(p,z,cfg)
    return z and instanceof(z,"IsoZombie")and not z:isDead()and not z:isOnFloor()and not z:isKnockedDown()and not z:isAttacking()and not z:isUseless()
        and PY.NetworkProtocol.near(p,z,cfg.radius)
end
function R.threatValid(p,z,cfg)
    return z and instanceof(z,"IsoZombie")and not z:isDead()and not z:isUseless()and z:getTarget()==p
        and PY.NetworkProtocol.near(p,z,cfg.radius)
end
function R.canTaunt(p,style)
    local requested=style and style.tauntReactions
    if type(requested)~="table"or requested.requireThreat==nil or requested.requireThreat==false then return true end
    local cfg=R.config(style)
    return cfg~=nil and #R.targets(p,{radius=cfg.radius,maxTargets=1},nil,R.threatValid)>0 or false
end
function R.targets(p,cfg,filter,valid)
    local cell=getCell();if not cell then return {}end
    local radius=math.ceil(cfg.radius);local offsets=R.offsets[radius]
    if not offsets then
        offsets={};for x=-radius,radius do for y=-radius,radius do offsets[#offsets+1]={x=x,y=y,d=x*x+y*y}end end
        table.sort(offsets,function(a,b)if a.d==b.d then if a.x==b.x then return a.y<b.y end;return a.x<b.x end;return a.d<b.d end);R.offsets[radius]=offsets
    end
    local x,y,z=math.floor(p:getX()),math.floor(p:getY()),math.floor(p:getZ());local seen={};local result={};local inspected=0
    for _,o in ipairs(offsets)do
        local sq=cell:getGridSquare(x+o.x,y+o.y,z);local list=sq and sq:getMovingObjects()
        if list then for i=0,list:size()-1 do
            local actor=list:get(i)
            if not seen[actor]then
                seen[actor]=true;inspected=inspected+1
                if (valid or R.valid)(p,actor,cfg)and (not filter or filter[actor:getOnlineID()])then result[#result+1]=actor end
                if inspected>=256 then break end
            end
        end end
        if inspected>=256 then break end
    end
    table.sort(result,function(a,b)return (a:getX()-p:getX())^2+(a:getY()-p:getY())^2<(b:getX()-p:getX())^2+(b:getY()-p:getY())^2 end)
    local visible={}
    for i=1,math.min(#result,32)do
        local actor=result[i]
        if PY.NetworkProtocol.path(p,actor:getX(),actor:getY())then visible[#visible+1]=actor end
        if #visible>=cfg.maxTargets then break end
    end
    return visible
end
function R.apply(p,z,cfg)
    if not R.valid(p,z,cfg)or isClient()and z:isRemoteZombie()then return false end
    z:addAggro(p,3);z:setTarget(p);return true
end
function R.react(p,style)
    local cfg=R.config(style);if not cfg then return {}end
    local targets=R.targets(p,cfg)
    for _,z in ipairs(targets)do R.apply(p,z,cfg)end
    return targets
end
