require "ProjectYakuza/Registry"
require "ProjectYakuza/NetworkProtocol"
require "ProjectYakuza/SharedGrab"
require "ProjectYakuza/HeatRushRules"
require "ProjectYakuza/HeatActions"
require "ProjectYakuza/NishikiSpecialData"
require "ProjectYakuza/NishikiHeatData"
local PY=ProjectYakuza
if PY.NishikiCombat then return PY.NishikiCombat end
assert(PY.API_VERSION>=3, "Nishikiyama requires Project Yakuza API 3.")
local G,R,C=PY.GrabRules,PY.HeatRushRules,PY.HeatRules
local N={moves={}}
PY.NishikiCombat=N

-- Partner is an original player Heat entry. Counter and Tackle adapt NPC
-- motions as grab options using the same server-side validation.
local function add(key,label,stocks)
    local source=assert(PY.NishikiHeatData[key] or PY.NishikiSpecialData[key],key)
    local clip="Nishiki_"..(key=="Partner" and "Heat" or "Special")..key
    local motionId=clip.."_pair"
    PY.PairedMotions[motionId]={fps=30,duration=source.duration,actorAnimation=clip,
        targetAnimation=clip.."Victim",actor=source.actor,victim=source.victim,victimFacing=source.victimFacing}
    local move={enabled=true,requiresTarget=true,requiresWall=false,grabHeat=true,syncPaired=true,
        noKnockback=true,hitResponse=false,animation=clip,targetAnimation=clip.."Victim",
        nodeValue=clip.."_action",motionId=motionId,entryBlendMs=240,duration=source.duration,
        nishikiSource=source.scene,nishikiLabel=label,heatStocks=stocks,contacts={}}
    for i,c in ipairs(source.contacts) do
        move.contacts[i]={index=i,atMs=c.frame*1000/30,damageMultiplier=c.damage/100,
            strong=c.damage>=50,cue=c.cue or "heavyImpact",point=c.point,
            bone=c.bone or c.targetBone,feedback="unarmed"}
    end
    N.moves[key]=move
end
add("Partner","Rising Uppercut",1)
add("Counter","Counter Throw",2)
add("Tackle","Running Tackle",2)

function N.gear(heat)
    return math.min(3,1+math.floor((heat+.000001)*3/100))
end
local original=G.heatSelection
function G.heatSelection(p,z,slot,side)
    if not slot or not slot.nishikiStyle then return original(p,z,slot,side) end
    if side=="rear" or not slot.enabled then return end
    if not p or not z or p:isDead() or p:isOnFloor() or p:isKnockedDown() or p:isClimbing()
        or not R.validFor(p,z,slot.variants.default) then return end
    local peer=PY.NetworkServer and PY.NetworkServer.players and PY.NetworkServer.players[p:getOnlineID()]
    local heat=peer and peer.packet and peer.packet.heat or PY.actionHeat(p,slot.variants.default)
    local style=PY.getStyle(slot.nishikiStyle)
    local function try(key)
        local move=G.heatDefinition(slot,key)
        if not move or not C.canAfford(heat,C.actionCost(style,move)) then return end
        local pose=R.placement(p,z,move)
        if pose then return move,pose,key end
    end
    -- Use a short-space move if the victim's launch path would hit a wall.
    if C.canAfford(heat,100) then
        local move,pose,key=try("tackle")
        if move then return move,pose,key end
    end
    if N.gear(heat)==3 then
        local move,pose,key=try("special")
        if move then return move,pose,key end
    end
    return try("default")
end

function N.register(m)
    local id="nishikiyama.fighting"
    local lights,finishers,chains,steps,attacks={},{default=m.Heavy},{},{},{}
    for i=1,4 do
        lights[i]=m["Rush"..i]
        finishers["after_"..i]=m["Finish"..i]
        if m["Double"..i] then
            finishers["double_after_"..i]=m["Double"..i]
            chains["branch"..i]={"after_"..i,"double_after_"..i}
        end
    end
    for i,direction in ipairs({"forward","backward","left","right"}) do
        steps[direction]=m["Step"..i]
        attacks[direction]=m["EvadeStrike"..i]
    end
    local grab=PY.sharedGrab()
    grab.animation="NishikiFight_Grab"
    grab.attemptDistance=nil
    for key,value in pairs(m.GrabReach) do grab[key]=value end
    -- Use the shared unarmed effects without Dragon's scene or voice cues.
    local sounds={
        punchImpact="ProjectYakuza_Y6_PunchImpact",kickImpact="ProjectYakuza_Y6_KickImpact",
        punchSwing="ProjectYakuza_Y6_PunchSwing",kickSwing="ProjectYakuza_Y6_KickSwing",
        heavyImpact="ProjectYakuza_Y6_HeavyFinisher",groundImpact="ProjectYakuza_Y6_HeavyFinisher",
        finisher="ProjectYakuza_Y6_Finisher",doubleFinisher="ProjectYakuza_Y6_HeavyFinisher",
        grabSwing="ProjectYakuza_Y6_PunchSwing",grab="ProjectYakuza_Y6_Grab",
        throwImpact="ProjectYakuza_Y6_ThrowImpact",guardHit="ProjectYakuza_Y6_GuardImpact",
        guardBreak="ProjectYakuza_Y6_GuardBreak",heatImpact="ProjectYakuza_Y6_HeatImpact",
        heatGain="ProjectYakuza_Y6_HeatGain",heatFull="ProjectYakuza_Y6_HeatFull",
    }
    return PY.registerStyle({
        id=id,name="Nishikiyama Fighting",itemType="Nishikiyama.Nishiki_Fighting",
        description="Combine four rush strikes, a jumping knee and consecutive kicks. Throw a grabbed enemy at high Heat.",
        heatAura="nishikiyama",
        heatAuraColor={.97,.26,.36},
        heat=true,heatConfig={maxStocks=3,gainPerDamage=15,lossPerDamage=.5,
            idleGraceMs=6000,idleLossPerSecond=100*1800/21000,retainStocks=true},
        heatAttackSpeed={max=1.15},heatHud="yakuza0",ui={heat="Nishikiyama.Gauge",heatAction="Nishikiyama.GrabPrompt"},
        impactFeedback="unarmed",sounds=sounds,soundVariety=true,combatVoices=false,quickstepVoices=false,
        attackSpeed=1,comboResetMs=550,lightBufferLimit=1,combatMode=id,
        lightAttacks=lights,groundAttacks={m.Ground},finisherChains=chains,
        directionalAttacks={minimumDegrees=65,rearDegrees=145,moves={left=m.TurnLeft,right=m.TurnRight,rear=m.Rear}},
        quickstepCancelLights=true,exertion={},tauntReactions={radius=5,maxTargets=6,requireThreat=true},
        hitResponses={light={kind="stun",force=0,durationMs=620,maxDurationMs=1950},finisher={kind="stagger",force=.52},
            knockdown={kind="knockdown",force=.80}},
        actions={
            taunt=m.Taunt,finisher={enabled=true,variants=finishers},
            quickstep={enabled=true,cooldownMs=115,variants=steps},
            quickstepAttack={enabled=true,variants=attacks},
            runningAttack={enabled=true,runupMs=650,inputBufferMs=180,
                variants={left=m.Run1,right=m.Run2,knee=m.Run3,dropkick=m.Run4}},
            block={enabled=true,animation="NishikiFight_Guard",staminaPerHit=.08},
            grab=grab,grabHeat={enabled=true,nishikiStyle=id,variants={default=N.moves.Partner,
                special=N.moves.Counter,tackle=N.moves.Tackle}},
        },
    })
end
return N
