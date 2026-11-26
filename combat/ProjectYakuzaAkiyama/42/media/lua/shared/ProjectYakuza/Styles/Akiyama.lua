require "ProjectYakuza/SharedGrab"
require "ProjectYakuza/Registry"
require "ProjectYakuza/StyleViews"
require "ProjectYakuza/FinisherChains"
require "ProjectYakuza/AkiyamaMoves"
local PY=ProjectYakuza
assert(PY.StyleViews and PY.sharedGrab,"Akiyama requires Project Yakuza 1.2.2 or newer")
local M=PY.AkiyamaMoves
PY.AkiyamaVersion="1.2.3"
local finishers={default=M.Launcher}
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
    quickAttacks[direction]=M[string.format("QuickstepAttack%02d",i)]
end
local heavy={}
for key,value in pairs(M.RunKnee)do heavy[key]=value end
heavy.runningAttack=true;heavy.damageMultiplier=1.65;heavy.hitResponse="finisher";heavy.variant="dropkick";heavy.nodeValue="akiyama_y5_runheavy"
local base=PY.registerStyle({
    id="akiyama_y5",name="Akiyama (Yakuza 5)",
    selectorIcon="media/textures/ProjectYakuza/AkiyamaIcon.png",
    previewImage="media/textures/ProjectYakuza/AkiyamaPreview.png",
    description="Akiyama's kick chains, finishing kicks and Air Strike animation adaptation.",
    attackSpeed=1,runningKneeSpeed=1,comboResetMs=500,lightBufferLimit=1,finisherBranches=4,
    directionalFinishers={minimumDegrees=145,prefix="reverse_"},quickstepCancelLights=true,
    finisherChains={fourth={"after_4","double_after_4","triple_after_4"}},
    heatHud="yakuza5",heatAura="kiryu",heatAuraColor={.38,.74,1},hitEffects="yakuza6",ui={heat="ProjectYakuza.akiyamaY5Heat"},
    heat=true,heatConfig={maxStocks=3,secondaryTargetGain=.25},combatVoices=true,quickstepVoices=true,
    exertion={},impactFeedback="unarmed",music={{sound="ProjectYakuza_Akiyama_SpeedStar",title="Speed Star",artist="Hidenori Shoji",album="Yakuza 4 Original Soundtrack Vol.1",duration=165.105442},{sound="ProjectYakuza_Akiyama_AffectedFight",title="Affected Fight",artist="Mitsuharu Fukuyama",album="Ryu ga Gotoku 5 Yume, Kanaeshi Mono Original Soundtrack",duration=170.6439}},sounds={kickImpact="ProjectYakuza_Y6_KickImpact",kickSwing="ProjectYakuza_Y6_KickSwing",punchImpact="ProjectYakuza_Y6_PunchImpact",punchSwing="ProjectYakuza_Y6_PunchSwing",finisher="ProjectYakuza_Y6_Finisher",doubleFinisher="ProjectYakuza_Y6_HeavyFinisher",heavyImpact="ProjectYakuza_Y6_HeavyFinisher",grab="ProjectYakuza_Y6_Grab",grabSwing="ProjectYakuza_Y6_KickSwing",throwImpact="ProjectYakuza_Y6_ThrowImpact",guardHit="ProjectYakuza_Y6_GuardImpact",heatGain="ProjectYakuza_Y6_HeatGain",heatFull="ProjectYakuza_Y6_HeatFull"},
    crouchedTaunts={enabled=true,radius=3},
    hitResponses={light={kind="flinch",force=.15},finisher={kind="stagger",force=.5}},
    juggling={enabled=true,windowMs=1400,maxDurationMs=6000,maxHits=5,maxRelaunches=0,landingCooldownMs=800,presentation="ProjectYakuza.AkiyamaAirStrike"},
    lightAttacks=lights,groundAttacks={M.Ground},
    actions={
        grab=PY.sharedGrab(),
        finisher={enabled=true,variants=finishers},
        block={enabled=true,animation="ProjectYakuza_Akiyama_Guard",staminaPerHit=.08},
        quickstep={enabled=true,cooldownMs=140,variants=quicksteps},
        quickstepAttack={enabled=true,variants=quickAttacks},
        runningAttack={enabled=true,runupMs=160,inputBufferMs=180,variants={left=M.RunLeft,right=M.RunRight,knee=M.RunKnee,dropkick=heavy}},
        taunt={enabled=true,variants={default=M.Taunt,crouched=M.CrouchedTaunt}},styleEntry=M.Entry,
    },
})
local airLights={M.Air01,M.Air02,M.Air03,M.Air04,M.AirEnd}
local airActions={};for key,value in pairs(base.actions)do airActions[key]=value end
local airFinishers={default=M.AirEnd}
for i=1,4 do airFinishers["after_"..i]=M.AirEnd end
airActions.finisher={enabled=true,variants=airFinishers}
PY.StyleViews.register(base.id,"air",{lightAttacks=airLights,actions=airActions,quickstepCancelLights=false,finisherChains=false})
