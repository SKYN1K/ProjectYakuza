# Shared style mechanics

Project Yakuza 1.2.0 supplies the reusable controllers. Add-ons configure those controllers and supply their own original motions, native nodes, timing and presentation. No Akiyama identifiers or assets are embedded in the generic controllers.

## Finisher sequences

An optional style.finisherChains table maps a sequence name to ordered keys from actions.finisher.variants. Each sequence has 2..8 stages. All stages must be enabled, have distinct node values and use the same afterLight branch. The branch must fit finisherBranches or the light-chain length. Repeated stages, cycles and shared nodes across sequences are rejected.

```lua
finisherChains={
    fourth={"after_4","double_after_4","triple_after_4"},
}
```

Define all three variants with their own supplied clips and native collision events before registering the style. A fresh Heavy press queues the next stage. A held input does not advance automatically. Native completion opens the next stage within comboResetMs; attempting a later stage directly, skipping a completion, exceeding the configured sequence, cancellation or expiry rejects continuation. Normal lights and style changes reset the chain. Akiyama's fourth branch demonstrates the three-stage path with his original P_AKI_CMB_04_finWW motion.

FinisherChains.stage(style, move) returns sequence name, stage index and sequence. FinisherChains.next returns the next variant and current sequence/index. The server records ordered accepted swing states with increasing serials and a bounded continuation window. Invalid snapshots cannot prime that proof. This retains the framework's existing native client-owned primary damage model; ordered state acceptance does not prove source playback time.

Styles without finisherChains retain the existing normal/double finisher conventions. Views may set finisherChains=false when their moves use a different continuation rule.

## Aerial juggling and presentation

The shared Juggling controller owns confirmed-hit windows, attacker/style ownership, hit and relaunch caps, deadlines, pause handling and replication. AerialCombat owns reusable victim presentation, captured AI/movement overrides, landing cleanup and selection of a registered airborne move view. Neither controller changes floor Z or adds ragdoll physics.

Register the base style, its juggling configuration, all aerial moves and their observer catalog. Declare juggle.kind as launch, followup or ender. Followup/ender moves can set requiresWindow=true so server supplemental damage and primary confirmations require a matching active owned window. Keep aerial moves in the base action catalog even when a scoped view selects them as lights.

Register a validated move view, then configure the shared controller:

```lua
require "ProjectYakuza/AerialCombat"
ProjectYakuza.StyleViews.register("my_mod.style","air",{
    lightAttacks=airMoves,actions=airActions,finisherChains=false,
})
ProjectYakuza.AerialCombat.register("my_mod.style",{
    view="air",range=1.5,landingMs=700,
    launchPhase="launch",hitPhases={"1","2","3","4"},landingPhase="land",
})
```

The example assumes the style, airMoves and airActions already exist. Range is .25..3 tiles, landingMs is 50..5000 and hitPhases contains 1..12 supplied phase names. The controller copies configuration and automatically selects the view while a nearby live owned juggle is active. StyleViews preserves the style ID, validates its overridden moves and resets the light index when combatMode changes. Failed selectors return the base style. Weapon profiles remain independent.

Victim native nodes must check both ProjectYakuzaAerialStyle and ProjectYakuzaAerialVictim. The first contains the style ID; the second contains the configured phase. Set ProjectYakuzaAerialVictimDone to the landing phase at native completion. These flags select supplied clips; they do not supply an animation. Include the necessary zombie states, native imports and source-frame checks in the add-on's validation.

The controller releases captured resources on landing, expiry, death, native knockdown, style change, interrupted combo/action, save and world exit. AerialCombat.cancel(player, reason), release(victim) and clear() offer idempotent cleanup. An aerial launch releases an existing core stun before capturing the victim's flags.

## Configurable stun states

Named hit-response profiles support a shared stun state with optional timing and presentation:

```lua
hitResponses={
    daze={kind="stun",force=0,durationMs=900,maxDurationMs=1500,presentation="my_mod.daze"},
}
```

A move selects it with hitResponse="daze". Stuns require force=0. Duration is 50..5000 ms; omitted duration keeps the existing 250 ms behavior. An optional maxDurationMs bounds repeated refreshes to an absolute 50..10000 ms lifetime and must be at least durationMs. Pausing preserves both timers. Presentation is an optional namespaced identifier for supplied native nodes or style hooks.

Native variables are ProjectYakuzaStunned, ProjectYakuzaStunStyle and ProjectYakuzaStunPresentation. The core suppresses movement/stagger while stunned and restores captured flags on expiry, death, landing, ownership/style loss and world exit. It grants no invulnerability. A supplied victim clip is optional; without one the existing native idle/stun behavior remains.

HitResponses.getStun(victim) returns a detached owner/style/presentation/timing snapshot. Events stunStarted, stunRefreshed and stunEnded receive attacker, victim and a result table. End results include reason. HitResponses.releaseStun(victim, reason) and clearStuns() clean up owned resources. A stun replaces an active aerial presentation before capturing flags, preventing nested ownership from leaving the victim frozen.

Server results carry bounded duration, maximum duration and presentation metadata. A shared victim revision orders stun and aerial transitions, so delayed packets cannot resurrect an older state. Clients preserve server deadlines without inferring equipment from a possibly delayed actor snapshot. Current victim snapshots go to joining/nearby observers and every 500 ms during active states; repeated revisions do not restart timers. Deferred delivery subtracts time spent waiting for a streamed actor. A missed launch can recover aerial presentation from a followup. Session replacement clears old replica ownership. Matching core/add-on versions remain required on every peer. Run the production Kahlua, native selector/import and real host/client checks before claiming live multiplayer parity for a new style.

## Crouched taunts

A style opts in with crouchedTaunts={enabled=true,radius=3}. Radius must be .5..6 tiles. Its enabled actions.taunt slot must contain variants.default and variants.crouched, each with a supplied native animation and positive duration; the crouched duration is limited to 10 seconds. Omit the opt-in or set enabled=false to keep the regular taunt.

```lua
crouchedTaunts={enabled=true,radius=3},
actions={
    taunt={enabled=true,variants={
        default={animation="MyStyle_Taunt",duration=2},
        crouched={animation="MyStyle_CrouchedTaunt",duration=2.5},
    }},
}
```

Press the existing Taunt binding while aiming. The core selects the nearest living zombie currently on the floor or knocked down, within radius, on the same floor and with a clear path. It selects the crouched variant and faces the target when playback begins. No eligible target selects the regular taunt. A target that dies, stands, leaves range or becomes obstructed before queued playback begins cancels that attempt safely. The player does not need to crouch manually. This does not force a victim animation or deal damage. Existing completion, threat, Heat reward and interruption rules still apply.

Both clips use ProjectYakuzaTaunt=started/done native markers and the normal taunt action. Register both clips in the style observer catalog; the selected clip and action serial use the existing multiplayer action replication. tauntStarted now passes player, context, with context.variant equal to crouched or default. Existing one-argument listeners remain valid. TauntReactions.crouchedConfig(style), crouchedTarget(player,style), grounded(player,victim,config) and select(player,style) provide the shared selection helpers.

CombatCrouchedTaunt is a separate optional CVF entry, played once by the owning client when the crouched clip starts. Missing recordings remain silent; regular CombatTaunt recordings are not substituted. Supply recordings through the selected character's voice pack. Project Yakuza registers the entry and supplies no new audio. Akiyama demonstrates this framework using the original P_AKI_provoke_down motion.

Normal Heat aura tint can be configured with `heatAuraColor`, a three-component RGB table with values from 0 to 1. Omit it to retain the shared original palette. Limb-effect catalog configurations accept `color` for attached smoke and sparks and `inertia.color` for detached fragments. These settings do not change other styles. Detached fragments remain limited to 24 per actor and 144 globally.

A style may set `hudScale` between 0.5 and 2 to multiply its default presentation size; the player setting and viewport fitting still apply. HUD providers can use `ProjectYakuza.HeatUI.heatSegments(heat, count)` to draw bounded subdivisions of a 0–100 Heat value without altering gameplay stocks.

Enemy reaction pools may include `stagger`, in addition to the punch, kick, blade and blunt families. With `enemyReactions` enabled, a move whose resolved hit response is stagger selects from this pool. Supply matching zombie staggerback nodes keyed by `ProjectYakuzaEnemyReaction` and `ProjectYakuzaEnemyHitClip`. The core applies native stagger physics first and retains the animation until the reaction state exits. Omit the pool to retain native stumble animations. Knockdown, stun and aerial responses retain priority.

Detached limb fragments now emit six per sample and are bounded to 36 per actor and 216 globally.

Styles may set `inertialParticles` with `intervalMs` (20–200), `scale` (0.08–0.5) and an RGB `color` table (three components in 0–1). This supplies a default for effect configurations without their own inertia setting. Existing per-effect inertia settings retain priority. Emission is eight fragments per accepted sample, capped at 48 per actor and 288 globally.

The optional fifth argument to `Juggling.hit` is pre-hit standing evidence. Pass true only when the victim was standing before a confirmed hit. It permits an eligible launch or owned followup to supersede a knockdown flag imposed by that hit; it never overrides death, the real floor, launch cooldown or juggle limits. The server records this evidence from its native hit hook.

Aerial presentation holds the original pose in native idle with deferred locomotion disabled. It clears transient stagger and knockdown flags while the owned presentation is active, and yields on real floor/death, expiry or interruption. Native clip weight remains until phase replacement.

The observer generator strips owner transitions, preventing remote cosmetic nodes from targeting gameplay nodes. Use observer blend times for visual handoffs. Reducing hudScale below 1 now happens after viewport fitting, preserving the requested percentage reduction at small resolutions.
# Entry and idle handoffs

Style entries use native early transition out with stop-on-exit disabled. Their end marker releases the timed action when the source track begins fading, so its remaining frames continue under the incoming stance. The shared controller accepts an end marker even if Lua did not sample the start marker. Keep entry duration and node playback speed consistent with the original clip; the native track scales the fade threshold by playback speed.

Completed native attacks clear ProjectYakuzaMove instead of preselecting a first light attack during recovery. A pending or active attack supplies the next selector. Rush clips can use matching incoming and outgoing blend durations to maintain complementary weights without altering impact or cancel timing.

The stance handoff builder applies entry fades, the original Dragon stationary idle and Akiyama rush blends after the base animation and observer builders. It changes selector configuration only. Original motion bytes are retained.


Styles may set `hudHealthLength` between 120 and 800 to size their health gauge independently of the default Dragon HUD. `ProjectYakuzaIdleBase` is owned by the core runtime: stationary style idle can remain present under a style-entry action, while other timed actions clear the gate. Full-body stationary selectors should explicitly include descendants of Bip01.

A grab definition may provide `throwAnimation` and `throwMotion`. Throw motion uses the same validated numeric `{fps,frames}` pair-offset format as strike motion, sampled in original seconds. Victim nodes must require `ProjectYakuzaGrabStyle` along with their phase and ownership flags. Add-ons supply their own animation identifiers and paired data; core code does not assume a Dragon clip.

Aerial presentation may enable `landingKnockdown` to enter PZ's ground state after the authored landing completes. Cancel, death and remote ownership guards still apply. Move views may override `heatAuraColor`; individual moves can override it while active. Attack-effect configurations may opt into `ribbon=true` with `trailMs` from 65 to 360. Ribbons retain bounded world-space limb history, reuse supplied textures and expire independently from the shorter smoke tail.


Launcher moves can opt into `aerialChainAt` with an original post-impact marker named `ProjectYakuzaAerialReady`. The core buffers Light/Heavy while that launcher plays, then permits recovery cancellation only when a confirmed owned target is eligible for the aerial view. Add-ons supply the original jump/attack motion as the first aerial follow-up. Speeds and contact markers remain data supplied by the style.

`Juggling.beginAttack` records a server-owned miss deadline for follow-ups and enders. A matching confirmed contact clears it. Finishing an unconfirmed swing shortens the deadline with a contact-delivery grace period. Pause extends the deadline; missing closes the window with `missed_attack`, allowing the aerial provider to play its landing. `groundSeconds` configures the minimum native prone recovery after landing, in seconds.

Automatic encounter music uses separate per-style random bags, while manual controls retain their own shuffle/repeat settings. Audio preparation reuses original registered clips through a muted local emitter. It runs at one native clip per tick outside attacks, preserves metadata across saves and limits upcoming music preparation to two style playlists. No audio assets or Java bridge are added.

Native stagger-back is an upright launchable reaction even when a transient knockdown flag is set. Juggling.stumbling identifies that specific native state while excluding dead or grounded victims. Only a valid launch plan can use the exception; native hit evidence, cooldowns and ownership remain authoritative. Aerial ownership reapplies deferred-movement suppression after changing native states, whose exit functions may reset it.

Unarmed idle selectors can remain active under native turning substates. Their movement, crouching, weapon and action gates still apply; removing turning gates preserves the style base pose without replacing native foot turns. Style-owned victim selectors should stretch their original moving segment over the style juggle window to avoid an early final-pose hold.

Styles may opt into `locomotion=true` to use the core rested-run gate with their original run/sprint selectors. Native fatigue, injury and movement speeds remain authoritative. `hitEffectColor` supplies a validated RGB triple for ordinary impact bursts and fallback hit smoke; `heatAuraColor` remains independent. An explicit contact anchor always places the impact burst at that world point. Attack-effect data can set `impactOnlyParticles=true` to keep limb smoke while emitting loose sparks and drifting particles only through the impact renderer.

Running attack definitions use `runupMs` for sustained movement eligibility. Source-frame `ProjectYakuzaRunProgress` markers feed the shared collision-checked forward step. Grab strike `recoveryMs` also controls paired spacing when returning to hold, so placement and native pose fades can share a duration.

The shared HUD remains pinned to its viewport margin. It registers as a native back-most UI element so inventory and loot windows cover it without changing its position or scale.

Weapon profiles explicitly supply `finisherChains`, `directionalFinishers`, `crouchedTaunts` and `tauntReactions` when needed. Those controllers are not inherited from the unarmed style, since their action variants may be absent from a weapon profile. Existing registration validation applies to the resulting view.

Unanchored ordinary weapon hits resolve a victim body contact shared by their burst and blood effects. An explicit authored contact takes priority; limb coating retains its own animation track. Duplicate swing callbacks cannot advance an already active swing before its recovery handoff.
