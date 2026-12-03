require "ProjectYakuza/Registry"
local C={modId="ProjectYakuza",accepted={}}
ProjectYakuza.CombatVoiceLines=C

C.definitions={
    {id="CombatLightAttack",label="Combat - Light attack",cooldown=.25},
    {id="CombatHeavyAttack",label="Combat - Heavy attack",cooldown=.5},
    {id="CombatSpecialMove",label="Combat - Special move",cooldown=.75},
    {id="CombatTaunt",label="Combat - Taunt",cooldown=3},
    {id="CombatCrouchedTaunt",label="Combat - Crouched taunt",cooldown=3},
    {id="CombatExtremeHeatActivation",label="Combat - Extreme Heat activation",cooldown=5},
    {id="CombatStanceEntry",label="Combat - Stance entry",cooldown=2},
    {id="CombatGettingHit",label="Combat - Getting hit",cooldown=.6},
    {id="CombatGettingStunned",label="Combat - Getting stunned",cooldown=1.25},
    {id="CombatFinisher",label="Combat - Finisher",cooldown=.5},
    {id="CombatDoubleFinisher",label="Combat - Double finisher",cooldown=.5},
    {id="CombatTripleFinisher",label="Combat - Triple finisher",cooldown=.6},
    {id="CombatFinisherFollowup",label="Combat - Further finisher",cooldown=.5},
    {id="CombatLaunchAttack",label="Combat - Launcher",cooldown=.5},
    {id="CombatAerialAttack",label="Combat - Aerial attack",cooldown=.25},
    {id="CombatAerialFinisher",label="Combat - Aerial finisher",cooldown=.5},
    {id="CombatStunAttack",label="Combat - Stun attack",cooldown=.5},
    {id="CombatGroundAttack",label="Combat - Ground attack",cooldown=.5},
    {id="CombatRunningAttack",label="Combat - Running attack",cooldown=.6},
    {id="CombatRunningHeavyAttack",label="Combat - Running heavy attack",cooldown=.6},
    {id="CombatQuickstep",label="Combat - Quickstep",cooldown=.4},
    {id="CombatQuickstepAttack",label="Combat - Quickstep attack",cooldown=.5},
    {id="CombatGuardHit",label="Combat - Guard impact",cooldown=.6},
    {id="CombatGuardBreak",label="Combat - Guard break",cooldown=1.25},
    {id="CombatGrab",label="Combat - Grab",cooldown=.6},
    {id="CombatGrabAttack",label="Combat - Grab attack",cooldown=.25},
    {id="CombatThrow",label="Combat - Throw",cooldown=.75},
    {id="CombatCounterAttack",label="Combat - Counter attack",cooldown=.75},
    {id="CombatChargedAttack",label="Combat - Charged attack",cooldown=.5},
}
C.fallbacks={
    CombatFinisher="CombatHeavyAttack",CombatDoubleFinisher="CombatFinisher",CombatTripleFinisher="CombatDoubleFinisher",CombatFinisherFollowup="CombatTripleFinisher",
    CombatLaunchAttack="CombatLightAttack",CombatAerialAttack="CombatLightAttack",CombatAerialFinisher="CombatHeavyAttack",CombatStunAttack="CombatHeavyAttack",
    CombatGroundAttack="CombatHeavyAttack",CombatRunningAttack="CombatSpecialMove",CombatRunningHeavyAttack="CombatRunningAttack",CombatQuickstep="CombatSpecialMove",CombatQuickstepAttack="CombatSpecialMove",
    CombatGuardBreak="CombatGettingStunned",CombatGrab="CombatSpecialMove",CombatGrabAttack="CombatLightAttack",CombatThrow="CombatSpecialMove",CombatCounterAttack="CombatSpecialMove",CombatChargedAttack="CombatHeavyAttack",
}
C.byId={}
for _,definition in ipairs(C.definitions) do
    definition.modId=C.modId;definition.wheel=false;C.byId[definition.id]=definition
end
function C.register()
    local api=CustomVoice
    if type(api)~="table" or type(api.registerLine)~="function" or type(api.getLine)~="function" then return false end
    if C.api==api then return true end
    C.api=api;C.accepted={}
    for _,definition in ipairs(C.definitions) do
        local ok,registered,reason=pcall(api.registerLine,definition)
        C.accepted[definition.id]=ok and registered==true
        if not C.accepted[definition.id] then
            print("[ProjectYakuza] CVF line unavailable: "..definition.id.." ("..tostring(reason or registered)..")")
        end
    end
    return true
end
C.register()
Events.OnGameBoot.Add(C.register)
