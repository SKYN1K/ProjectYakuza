-- Held zombies belong to Defense until the Heat key commits the handoff.
-- Do not release one to make it eligible for a free-standing scene search.
if isClient() or isServer() then return end
require "ProjectYakuza/GrabCombat"
require "ProjectYakuza/MajimaThugScenes"
local S=require "ProjectYakuza/MajimaScenePlayer"
local PY=ProjectYakuza
if PY.MajimaGrabHeat then return PY.MajimaGrabHeat end
local M={}
PY.MajimaGrabHeat=M
local B,G,R=PY.GrabCombat,PY.GrabRules,PY.HeatRushRules
local thug,breaker="majima.thug","majima.breaker"
local grabCheck={grabHeat=true}

-- Breaker uses the generic grab, which only has a front hold animation.
-- Record the actual approach before Defense turns the target around.
local function captureSide()
    local capture=G.capture
    function G.capture(z)
        local old=capture(z)
        for p,c in pairs(PY.activeActions) do
            if c.kind=="grab" and c.target==z and c.style.id==breaker then
                local f=z:getForwardDirection()
                old.majimaRear=(p:getX()-z:getX())*f:getX()+(p:getY()-z:getY())*f:getY()<-.05
                break
            end
        end
        return old
    end
end
local function concealed(z)
    local knife=PY.MajimaThugScenes.knife(z)
    if knife and knife~=z:getPrimaryHandItem() and knife~=z:getSecondaryHandItem() then return knife end
end
local function eligible(A,p)
    local c=p and PY.activeActions[p]
    local a=c and c.kind=="grab" and c.timedAction
    if not a or not a.started or a.cleaned or not a.paired or not a.victimState or a.recoveryUntil
            or a.throwQueuedUntil or (c.style.id~=thug and c.style.id~=breaker) then return end
    if a.phaseName=="escape" then
        local breakout=c.action.breakout
        if c.style.id~=thug or not breakout or not a.phaseAt or getTimestampMs()-a.phaseAt>=breakout.duration*1000
                or p:GetVariable("ProjectYakuzaDefenseMarker")=="escape_done" then return end
    elseif a.phaseName~="hold" then return end
    local z=c.target
    if not z or not PY.Defense.held or PY.Defense.held[z]~=a or not p:isLocalPlayer() or isGamePaused() or A.manual(p)
            or not isMouseButtonDown(1) or not PY.Defense.safe(p) or PY.HeatRush.tickets[p]
            or not PY.Sandbox.enabled("Grabs") or not PY.Sandbox.enabled("HeatActions")
            or not R.validFor(p,z,grabCheck) or z:GetVariable("ProjectYakuzaHeatRushVictim")=="true"
            or (PY.HeatActions.remaining and PY.HeatActions.remaining(p)>0) then return end
    local style=PY.getPlayerStyle(p)
    local state=PY.stateFor(p)
    if not style or style.id~=c.style.id or not style.actions.grabHeat or not style.actions.grabHeat.enabled
            or state.active or state.starting
            or not PY.getActionHandler(style.id,"heatAction") then return end
    return c,style
end

local function choose(A,p,c,style,native)
    local z,a=c.target,c.timedAction
    local rear=c.grabSide=="rear" or a.victimState.majimaRear
    local function allowed(m)
        return m and PY.actionHeat(p,m)+.000001>=(m.gear-1)*100/3
            and PY.Sandbox.actionAllowed(style,"heatAction",m)
    end
    local function try(id,blade)
        local m=A.get(id)
        if not allowed(m) then return end
        local pose,door,validate
        if m.prop and m.prop~="" then
            pose,door,validate=A.fixture(p,z,m,true)
            if not pose then return end
            if door and door.move and door.move~=m then
                m=door.move
                if not allowed(m) then return end
            end
        end
        local ticket=S.ticket(p,m,z,{{z=z}},pose)
        if not ticket then return end
        ticket.door=door
        ticket.validate=function()
            -- This runs both immediately before release and just before
            -- the scene locks the pair. Do not steal a newly acquired grab.
            local owner=PY.Defense.held[z]
            return (owner==a or not owner and not z:isUseless() and z:GetVariable("ProjectYakuzaGrabbed")~="true")
                and z:GetVariable("ProjectYakuzaHeatRushVictim")~="true" and R.validFor(p,z,grabCheck)
                and (not blade or concealed(z)==blade) and (not validate or validate())
        end
        return {move=m,ticket=ticket,blade=blade,style=style,phase=a.phaseName}
    end
    if a.phaseName=="escape" then return try(46) end
    if style.id==thug then
        if rear then
            local blade=concealed(z)
            if blade then
                local steal=try(84,blade)
                if steal then return steal end
            end
        end
        -- Equipped-knife theft and the three wall moves keep precedence.
        if native then return end
        local door=try(rear and 13 or 12) or try(rear and 12 or 13)
        if door then return door end
    end
    local tableMove=try(rear and 52 or 51) or try(rear and 136 or 135)
    if tableMove or style.id==breaker then return tableMove end
    local edge=try(rear and 60 or 101) or try(74)
    if edge then return edge end
    local drop=try(70)
    if drop and A.highDrop(p,z,drop.ticket.pose) then drop=try(71) end
    return drop or rear and try(91) or nil
end

function M.install(A)
    if M.installed then return end
    M.installed=true
    captureSide()
    local candidate,input,update=B.candidate,B.input,B.updatePending
    function B.candidate(p,force)
        local c,style=eligible(A,p)
        if not c then return candidate(p,force) end
        local a=c.timedAction
        local previous=B.previews[p]
        if not force and previous and previous.a==a and previous.checkedPhase==a.phaseName
                and getTimestampMs()<previous.next then
            if previous.move and previous.move.majimaGrab then
                return c.target,previous.move,previous.pose,previous.variant
            end
            return candidate(p,false)
        end
        local z,move,pose,variant=candidate(p,force)
        local selected=choose(A,p,c,style,move)
        if not selected then
            if B.previews[p] then B.previews[p].checkedPhase=a.phaseName end
            return z,move,pose,variant
        end
        -- A private preview lets the regular HUD and hold input share this
        -- choice without adding properties to catalog or style definitions.
        local preview={}
        for k,v in pairs(selected.move) do preview[k]=v end
        preview.majimaName=preview.name
        preview.majimaGrab=selected
        pose=selected.ticket.pose
        B.previews[p]={a=a,checkedPhase=a.phaseName,move=preview,pose=pose,variant=preview.scene,
            next=getTimestampMs()+150}
        return c.target,preview,pose,preview.scene
    end
    function B.input(p,a,light,heat,finisher)
        -- Both core versions call input during breakout, but their default
        -- function only queues Heat in the hold phase.
        if a.phaseName=="escape" and a.context.style.id==thug and heat and not B.pending[p] then
            local z,move,pose,variant=B.candidate(p,true)
            if move and move.majimaGrab then
                B.pending[p]={z=z,move=move,pose=pose,variant=variant,grab=a,
                    fromGrab=true,expires=getTimestampMs()+1500}
                return true
            end
        end
        return input(p,a,light,heat,finisher)
    end
    function B.updatePending(p)
        local job=B.pending[p]
        local old=job and job.move and job.move.majimaGrab
        if not old then return update(p) end
        if isGamePaused() then return true end
        B.pending[p]=nil
        B.previews[p]=nil
        local c=PY.activeActions[p]
        if not c or c.kind~="grab" or c.timedAction~=job.grab or c.target~=job.z
                or job.grab.phaseName~=old.phase or getTimestampMs()>job.expires then return false end
        -- Recheck eligibility, scenery, blade identity and native precedence
        -- while the original grab can still continue if any check fails.
        local z,move=B.candidate(p,true)
        local fresh=move and move.majimaGrab
        if not fresh or z~=job.z or fresh.move~=old.move or fresh.blade~=old.blade
                or not old.ticket.validate() or not fresh.ticket.validate() then return false end
        local door=old.ticket.door
        if door and (not fresh.ticket.door or fresh.ticket.door.part~=door.part) then return false end
        B.previews[p]=nil
        if not PY.cancelAction(p,"grab_heat_handoff",c) then return false end
        if not S.begin(p,fresh.style,fresh.move,fresh.ticket,false,A.props) then return false end
        -- Use the standard Thug settlement. Only a completed two-hit scene
        -- can transfer this specific knife from its original owner.
        if fresh.blade then PY.activeActions[p].timedAction.majimaLoot=fresh.blade end
        return true
    end
end
return M
