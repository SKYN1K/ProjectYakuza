require "ProjectYakuza/Registry"
require "ProjectYakuza/GrabMoves"
require "ProjectYakuza/GrabMotion"
function ProjectYakuza.sharedGrab()
    return {enabled=true,throwAnimation="ProjectYakuza_DD_Throw",releaseOnAimLoss=false,breakout={chance=.05,intervalMs=1000,firstCheckMs=1000,animation="ProjectYakuza_DD_GrabEscape",targetAnimation="ProjectYakuza_DD_GrabEscapeVictim",duration=70/30},throwContactMs=70/30*1000,throwDuration=77/30,throwCrowd={radius=1.1,forward=.45,maxTargets=4,force=.65},distance=.42,lateral=.019354,recoveryMs=240,throwOffset={forward=.253831,right=.019526},strikes=ProjectYakuza.GrabMoves,requiresTarget=false,attemptAnimation="ProjectYakuza_DD_GrabAttempt",attemptContactMs=10/30*1000,attemptContactEndMs=12/30*1000,attemptDurationMs=1600,attemptMoveDurationMs=25/30*1000,attemptDistance=.7,attemptMotion=ProjectYakuza.GrabMotion.reach,animation="ProjectYakuza_DD_Grab",targetAnimation="ProjectYakuza_DD_GrabVictimEnter"}
end
