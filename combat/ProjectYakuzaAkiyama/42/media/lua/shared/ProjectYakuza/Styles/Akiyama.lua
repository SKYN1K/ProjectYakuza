require "ProjectYakuza/AkiyamaGrab"
require "ProjectYakuza/Registry"
require "ProjectYakuza/StyleViews"
require "ProjectYakuza/FinisherChains"
require "ProjectYakuza/AkiyamaMoves"
require "ProjectYakuza/SoundVariety"
require "ProjectYakuza/AkiyamaHeatActions"
local PY=ProjectYakuza
assert(PY.StyleViews and PY.AkiyamaGrab,"Akiyama requires Project Yakuza 1.2.22 or newer")
local M=PY.AkiyamaMoves
M.Launcher.heatAuraColor={1,.16,.08}
M.Launcher.aerialChainAt=8/48
M.Launcher.heatStocks=1
M.Launcher.heatFallback="regularHeavy"
for _,move in pairs(M)do if move.damageMultiplier then move.damageMultiplier=move.damageMultiplier*.9 end end
for _,strike in ipairs(PY.AkiyamaGrab.strikes)do strike.damageMultiplier=strike.damageMultiplier*.9 end
PY.AkiyamaVersion="1.2.22"
for name,count in pairs({Impact=6,Special=3,Swing=3,Guard=2,Throw=4})do PY.SoundVariety.registerPool("ProjectYakuza_Akiyama_"..name,count)end
local regularHeavy={}
for key,value in pairs(M.Finisher01)do regularHeavy[key]=value end
regularHeavy.afterLight=nil;regularHeavy.neutralHeavy=true;regularHeavy.nodeValue="akiyama_y5_heavy"
local finishers={default=M.Launcher,regularHeavy=regularHeavy}
local lights={}
for i=1,8 do lights[i]=M[string.format("Light%02d",i)]end
for i=1,4 do
    finishers["after_"..i]=M[string.format("Finisher%02d",i)]
    finishers["double_after_"..i]=M[string.format("Double%02d",i)]
    finishers["reverse_after_"..i]=M[string.format("Reverse%02d",i)]
    finishers["air_"..i]=M[string.format("Air%02d",i)]
end
finishers.air_end=M.AirEnd
finishers.triple_after_4=M.Triple04
local quicksteps,quickAttacks={},{}
for i,direction in ipairs({"forward","backward","left","right"})do
    quicksteps[direction]=M[string.format("Quickstep%02d",i)]
    local reference=PY.getStyle("dragon_of_dojima").actions.quickstep.variants[direction]
    local step=quicksteps[direction]
    step.speed=step.duration/reference.duration;step.duration=reference.duration;step.distance=reference.distance
    quickAttacks[direction]=M[string.format("QuickstepAttack%02d",i)]
end
local heavy={}
for key,value in pairs(M.RunKnee)do heavy[key]=value end
heavy.runningAttack=true;heavy.damageMultiplier=1.485;heavy.hitResponse="runningHeavy";heavy.variant="dropkick";heavy.nodeValue="akiyama_y5_runheavy"
for _,key in ipairs({"RunLeft","RunRight","RunKnee"})do M[key].hitResponse="running"end
for _,key in ipairs({"QuickstepAttack01","QuickstepAttack02","QuickstepAttack03","QuickstepAttack04"})do M[key].hitResponse="running"end
for i=1,4 do M[string.format("Double%02d",i)].hitResponse="doubleFinisher"end
M.Triple04.hitResponse="doubleFinisher"
local base=PY.registerStyle({
    id="akiyama_y5",name="Akiyama (Yakuza 5)",
    itemType="ProjectYakuza.Akiyama_Y5_Style",
    selectorIcon="media/textures/ProjectYakuza/AkiyamaIcon.png",
    previewImage="media/textures/ProjectYakuza/AkiyamaPreview.png",
    description="Akiyama's kick chains, finishing kicks and Air Strike animation adaptation.",
    attackSpeed=1,runningKneeSpeed=1,locomotion=true,comboResetMs=500,lightBufferLimit=1,finisherBranches=4,
    directionalFinishers={minimumDegrees=145,prefix="reverse_"},quickstepCancelLights=true,
    finisherChains={fourth={"after_4","double_after_4","triple_after_4"}},
    heatHud="yakuza5",hudScale=.81,hudHealthLength=527.34375,heatAura="kiryu",heatAuraColor={.38,.74,1},hitEffects="yakuza6",hitEffectColor={.24,.62,1},ui={heat="ProjectYakuza.akiyamaY5Heat"},
    heat=true,heatConfig={maxStocks=3,secondaryTargetGain=.25},combatVoices=true,quickstepVoices=true,
    exertion={},impactFeedback="unarmed",music={{sound="ProjectYakuza_Akiyama_SpeedStar",title="Speed Star",artist="Hidenori Shoji",album="Yakuza 4 Original Soundtrack Vol.1",duration=165.105442},{sound="ProjectYakuza_Akiyama_AffectedFight",title="Affected Fight",artist="Mitsuharu Fukuyama",album="Ryu ga Gotoku 5 Yume, Kanaeshi Mono Original Soundtrack",duration=170.6439}},sounds={kickImpact="ProjectYakuza_Akiyama_Impact",kickSwing="ProjectYakuza_Akiyama_Swing",punchImpact="ProjectYakuza_Akiyama_Impact",punchSwing="ProjectYakuza_Akiyama_Swing",finisher="ProjectYakuza_Akiyama_Special",doubleFinisher="ProjectYakuza_Akiyama_Special",heavyImpact="ProjectYakuza_Akiyama_Special",grab="ProjectYakuza_Akiyama_Grab",grabSwing="ProjectYakuza_Akiyama_Swing",throwImpact="ProjectYakuza_Akiyama_Throw",guardHit="ProjectYakuza_Akiyama_Guard",heatGain="ProjectYakuza_Y6_HeatGain",heatFull="ProjectYakuza_Y6_HeatFull"},
    crouchedTaunts={enabled=true,radius=3},tauntReactions={radius=5,maxTargets=8,requireThreat=true},
    enemyReactions=true,soundVariety=true,bloodEffects="yakuza6",
    reactionPools={kick={"akiyama_y5_reaction_headleft","akiyama_y5_reaction_headright","akiyama_y5_reaction_body","akiyama_y5_reaction_leg"},punch={"akiyama_y5_reaction_headleft","akiyama_y5_reaction_headright","akiyama_y5_reaction_body"},stagger={"akiyama_y5_reaction_staggerleft","akiyama_y5_reaction_staggerright"}},
    hitResponses={light={kind="flinch",force=.2},finisher={kind="stagger",force=.55},doubleFinisher={kind="stagger",force=.7},running={kind="stagger",force=.5},runningHeavy={kind="knockdown",force=.75}},
    juggling={enabled=true,windowMs=1400,maxDurationMs=6000,maxHits=5,maxRelaunches=0,landingCooldownMs=800,presentation="ProjectYakuza.AkiyamaAirStrike"},
    lightAttacks=lights,groundAttacks={M.Ground},
    actions={
        groundHeat=PY.AkiyamaHeatActions.stomp,
        grabHeat=PY.AkiyamaHeatActions.wall,
        grab=PY.AkiyamaGrab,
        finisher={enabled=true,variants=finishers},
        block={enabled=true,animation="ProjectYakuza_Akiyama_Guard",staminaPerHit=.08},
        quickstep={enabled=true,cooldownMs=140,variants=quicksteps},
        quickstepAttack={enabled=true,variants=quickAttacks},
        runningAttack={enabled=true,runupMs=650,inputBufferMs=180,variants={left=M.RunLeft,right=M.RunRight,knee=M.RunKnee,dropkick=heavy}},
        taunt={enabled=true,variants={default=M.Taunt,crouched=M.CrouchedTaunt}},styleEntry=M.Entry,
    },
})
for key,value in pairs(PY.AkiyamaHeatSounds)do base.sounds[key]=value end
local airLights={M.Air01,M.Air02,M.Air03,M.Air04,M.AirEnd}
local airActions={};for key,value in pairs(base.actions)do airActions[key]=value end
local airFinishers={default=M.AirEnd}
for i=1,4 do airFinishers["after_"..i]=M.AirEnd end
airActions.finisher={enabled=true,variants=airFinishers}
PY.StyleViews.register(base.id,"air",{lightAttacks=airLights,actions=airActions,quickstepCancelLights=false,finisherChains=false,heatAuraColor={1,.16,.08}})

require "ProjectYakuza/AkiyamaWeapons"
