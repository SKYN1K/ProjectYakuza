ProjectYakuza=ProjectYakuza or{}
local F={}
ProjectYakuza.FinisherChains=F
function F.valid(style)
    if type(style)~="table"then return false end
    local chains=style.finisherChains
    if chains==nil or chains==false then return true end
    local slot=type(style.actions)=="table"and style.actions.finisher
    local variants=type(slot)=="table"and slot.variants
    if type(chains)~="table"or type(variants)~="table"then return false end
    local total,seen=0,{}
    local limit=type(style.finisherBranches)=="number"and style.finisherBranches or(type(style.lightAttacks)=="table"and #style.lightAttacks or 0)
    for name,sequence in pairs(chains)do
        total=total+1
        if total>32 or type(name)~="string"or not name:match("^[%w_.-]+$")or type(sequence)~="table"or #sequence<2 or #sequence>8 then return false end
        local entries=0;local branch
        for key in pairs(sequence)do if type(key)~="number"or key~=math.floor(key)or key<1 or key>#sequence then return false end;entries=entries+1 end
        if entries~=#sequence then return false end
        for i,key in ipairs(sequence)do
            local move=type(key)=="string"and variants[key]
            if type(move)~="table"or move.enabled==false or type(move.nodeValue)~="string"or seen[move.nodeValue]
                or type(move.afterLight)~="number"or move.afterLight<1 or move.afterLight~=math.floor(move.afterLight)
                or move.afterLight>limit
                or move.neutralHeavy or move.groundAttack or move.runningAttack or move.quickstepAttack then return false end
            if i==1 then branch=move.afterLight elseif move.afterLight~=branch then return false end
            seen[move.nodeValue]=true
        end
    end
    return total>0
end
function F.stage(style,move)
    if type(style)~="table"or type(move)~="table"or type(style.finisherChains)~="table"then return nil end
    for name,sequence in pairs(style.finisherChains)do
        for i,key in ipairs(sequence)do
            local candidate=style.actions.finisher.variants[key]
            if candidate and candidate.nodeValue==move.nodeValue then return name,i,sequence end
        end
    end
end
function F.current(style,state)
    local sequence=type(style.finisherChains)=="table"and style.finisherChains[state.finisherSequence]
    local key=sequence and sequence[state.finisherStage or 0]
    return key and style.actions.finisher.variants[key]
end
function F.next(style,move)
    local name,index,sequence=F.stage(style,move)
    return sequence and sequence[index+1],name,index
end
function F.allowSwing(state,style,move,swing,time)
    local name,index,sequence=F.stage(style,move)
    local previous=state.finisherProof
    if previous and(not style or previous.style~=style.id)then previous=nil;state.finisherProof=nil end
    local valid=type(swing)=="number"and swing==swing and swing>0 and swing<=1000000000 and swing==math.floor(swing)
    if not name then
        if move and valid and(not previous or swing>previous.swing)then state.finisherProof=nil end
        return true
    end
    if not valid then return false end
    if previous and previous.style==style.id and previous.name==name and previous.stage==index and previous.swing==swing then return true end
    if index>1 then
        local prior=sequence[index-1];local definition=style.actions.finisher.variants[prior]
        if not previous or previous.style~=style.id or previous.name~=name or previous.stage~=index-1 or swing<=previous.swing
            or time-previous.time>(definition.duration or 1)*1000+(style.comboResetMs or 750)+250 then return false end
    elseif previous and swing<=previous.swing then return false end
    state.finisherProof={style=style.id,name=name,stage=index,swing=swing,time=time}
    return true
end
