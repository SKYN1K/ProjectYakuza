# v1.2.22

- Fixed Akiyama’s weapon stance masking the walking legs. Stationary and moving poses now use separate conditions and the moving upper-body mask leaves the legs free.
- Corrected bat, knife and katana grips using the supplied native weapon geometry and original Yakuza 5 weapon motions.
- Corrected weapon attachments in Akiyama’s Heat Actions. The knife follows its original independent stab-and-withdrawal motion instead of staying bound to the falling victim; the bat uses its original scene hand. The embedded knife phase is fitted smoothly to PZ’s body proportions.
- Refined Akiyama’s stomp contact against the native victim’s visible head surface while preserving the original CMN timing.

Validated offline with native animation/import checks and rendered grip/contact sequences. PZ was not launched.

# v1.2.21

- Added a separate **Running heavy attack** combat-voice category (`CombatRunningHeavyAttack`) for Dragon’s dropkick and Akiyama’s running heavy.
- Running light attacks keep their existing category. Voice packs without the new recording fall back to their running-attack lines, then special-move lines.
- Updated the voice-author manifest and documentation. No voice recordings or separate voice packs were changed.

Validated offline against the actual CVF registry and playback code.

# v1.2.20

- Fixed Akiyama’s stomp placement: it preserves the downed zombie’s heading and aligns the stomping foot with its head.
- Restored the stomp’s complete original wind-up so its contact and opening cues keep their original timing.
- Fixed hidden helper geometry lifting characters above the floor during Akiyama’s wall Heat Action.
- Audited all five Akiyama Heat Actions against their original **cmn.bin** files. Damage, sound cues, voice callbacks and impact markers follow the retained source frames; sounds use their matching body anchors.
- Added a unique **Akiyama (Y5) - Project Yakuza** item, separate from **Dragon (DE) - Project Yakuza**, with its own item ID and portrait. Existing Akiyama saves using the shared Dragon item are repaired automatically.

Validated offline. Live visuals and multiplayer latency still need in-game confirmation. Server and clients need matching mod versions.

# v1.2.19

- Fixed grab presses being lost near the end of another action.
- Fixed multiplayer grab requests failing while style equipment was still syncing, and stale denials cancelling newer requests.
- Akiyama now uses an original Yakuza 5 forward-lunge and missed-grab recovery through the shared grab logic, with his own holding, hit and throw animations.
- Fixed skipped grab contact frames and Akiyama’s wall Heat Action being rejected in multiplayer at valid staging distances.
- Lowered the default Music volume to **36%**.
- Added a separate **UI sound volume** slider, defaulting to **70%**, for menus, style switching and QTE prompts. Existing saved volume preferences are preserved.

Validated offline. Live multiplayer still needs confirmation. Server and clients need matching mod versions.

# v1.2.18

Akiyama gains his original Yakuza 5 wall-kick Heat Action while holding a zombie near a solid wall. It costs one main Heat bar. Actor and victim retain the same 498-frame source map and original speed, with all nine actual impacts. The source's opening camera relocation is removed from both movement paths, and its two repeated final-kick camera shots are removed from both clips together. A 650 ms shared entry eases from the current grabbed positions into the wall staging. The victim follows the actor's native phase, including pauses and animation-state rebuilds; ending floor direction is matched to the native prone pose.

Akiyama's weapon aiming stance now yields to attacks and Heat Actions. The previous stance could override the attack's legs and weapon bones. Bat, knife and katana ordinary attacks, holding poses and guards now use their original animated weapon bone with the supplied native grip point pinned to the hand. Two-hand source frames align the weapon shaft to the support-hand contact. Light attacks retain their outgoing animation through the existing blend instead of stopping it abruptly. Original body/leg poses, playback speeds and damage timing are retained.

Offline validation: 752 focused owner and 755 server wall checks; 3,000 native mixed weapon/aim poses in both track orders; 383 Akiyama lifecycle, 2,161 multiplayer authority, 94 owner and 89 server generic Heat Action checks; 1,485 shared cinematic and 7,166 presentation checks. Native imports cover 114 add-on clips and 460 isolated selectors. Original source checks preserve 35,856 wall limb samples and 60,428 existing source-body samples; original PCM, grip anchors, common movement-cut removal, replay splice, wall bounds, shared clocks and pause/state-rebuild behavior are verified. No Project Zomboid game was launched; live visuals and multiplayer latency still require in-game confirmation.

# v1.2.17

The optional Akiyama add-on gains four generic Heat Actions from the supplied original Yakuza 5 scenes: a face-up grounded stomp, bat strikes, a knife sequence and katana slashes. Hold RMB and press the configured Heat Action binding outside a combo. The stomp spends two small Heat blocks; weapon actions spend four, equal to one main bar plus one small block. Supported vanilla weapon mappings remain explicit. The neutral Heavy launcher still requires one main bar and falls back to a free regular Heavy below that threshold.

The shared framework now exposes its paired cinematic handler to added styles. The add-on supplies eight original actor/victim clips, paired movement paths, original CMN timing and damage weights, 26 unchanged decoded PCM sound variants, blue limb trails and victim-local impact anchors. Bat attachment uses the original left-hand weapon track. The knife follows its original independent prop motion relative to the victim after the stab. All scene animations retain native playback speed. New isolated victim selectors and event-free observers cover multiplayer playback.

Offline validation: 94 focused single-player and 89 focused multiplayer Heat Action checks, 382 Akiyama lifecycle checks, 2,161 multiplayer authority checks, 1,485 shared cinematic checks and 7,166 presentation checks. Native validation covers 112 add-on animation clips and 452 isolated selectors, original motion/CMN/archive provenance, native body floor support, weapon grip anchors and original PCM format/sample counts. Player packages exclude documentation, extraction files, previews, phone development files and framework instructions. Project Zomboid was not launched; live multiplayer and visual appearance still require in-game confirmation.

# v1.2.16

Akiyama's style icon uses the user-supplied square Yakuza 6 portrait, resized to 128 by 128 pixels with its framing retained and image metadata removed. The equipped/inventory style item follows the active style's supplied selector icon, restoring its original Dragon texture when the selected style has no custom icon. Ordinary weapons keep their native icons. Pending textures retain the original item icon until ready; resolved textures and item/style changes are cached.

The large style-preview image, animations, combat behavior and audio are unchanged. No artwork is generated. Offline checks cover source-to-output pixels, native PNG decoding and channels, the inventory texture API, style switching/restoration, texture readiness, repeat-update caching and ordinary-item isolation. Project Zomboid is not launched.

# v1.2.15

Akiyama's neutral Heavy uses an already included grounded finishing kick when fewer than one main Heat bar is available. It does not launch the victim or consume Heat. With one full bar, the same button retains the original launcher and spends one main bar. Combo finishers, aerial enders, running attacks and weapon heavies keep their existing behavior.

Heat-based action fallbacks are supplied as style data through the shared framework. The regular heavy has a distinct gameplay selector and event-free multiplayer observers while reusing the existing motion and blue limb effect. No visual or audio assets are created or altered.

Offline validation: 378 production Akiyama lifecycle checks, 2,161 multiplayer authority checks, 182 weapon checks and 3,279 grab checks. Native validation confirms 104 unchanged animation clips and 420 isolated owner/victim/observer selectors. Checks cover zero and partial Heat, the exact one-bar threshold, free fallback damage, rejected native starts and multiplayer move resolution. Project Zomboid was not launched.

# v1.2.14

Akiyama remains an optional add-on requiring the Project Yakuza core. The install bundle and Workshop package include both selectable mods; enabling only the core retains Dragon (DE).

Akiyama's moving weapon stance now includes the pelvis and full spine chain, keeping the original bat and katana prop grips attached through native walking blends. Run and sprint restore native stride synchronization with 180 ms entry and exit blends in both styles. Native movement speed and fatigue fallbacks remain in use. Dragon's HUD and cooldown rows move upward together by 16 scaled pixels.

The launcher requires and consumes one main Heat bar. Smaller HUD blocks represent accumulated Heat; action costs continue to support fractional main-bar units. Multiplayer checks the available bar and charges once per accepted launcher. Launcher and aerial limb smoke, sparks and drifting particles use red; ordinary Akiyama attacks remain blue. Limb tracking now covers additional native blend layers and waits longer for delayed attack clips to appear.

Offline validation: 365 production Akiyama lifecycle checks, 2,159 multiplayer authority checks, 51,173 source-clock limb-effect checks including all 37 Akiyama attack tracks, 1,018 native running-leg/palette checks, 33 HUD placement checks, 236,166 HUD containment checks, 182 weapon checks, 834 blood/impact checks, 3,279 grab checks, 225 quickstep checks and 66 locomotion gate checks. Native imports verify six locomotion clips and 180 selector cases; 160 masked bat/katana poses keep the grip within 0.003 mm. Project Zomboid was not launched; visual behavior and live multiplayer still require in-game confirmation.

# v1.2.13

The HUD moves 20 logical pixels to the right, scaled with the shared HUD setting and clamped inside each viewport. Its normal height and back-most inventory layering remain.

Running and sprinting enter through an 80 ms blend with independent animation clocks. This targets the brief pause when starting to run; native travel and playback speed values remain unchanged. Native ten-second loop sampling confirms continuous displacement without stopped frames.

Ordinary weapon impacts now provide the zombie's body contact to both the impact and blood renderers instead of using the palm fallback. Explicit Heat Action points retain priority. Duplicate native swing callbacks during an active, uncompleted swing cannot consume another combo step, preserving the second bat swing.

Akiyama adds original Y5 bat, knife and blade weapon profiles: three light attacks, a heavy, aiming/strafe stance, weapon entry and four-phase moving guard for each. Thirty approved original weapon motions retain their source frames/body data, with supplied native finger grips and hand/prop alignment. Source MEP windows determine contacts where available. Blue right-arm smoke uses native 120 Hz tracks; flying sparks remain at victim impacts. Existing vanilla weapon item mappings and the shared core weapon runtime handle equipment, damage and multiplayer. Profiles explicitly supply their finisher/taunt controllers instead of inheriting incompatible unarmed definitions. Cinematic weapon Heat Actions are not added to Akiyama.

Offline validation covers original archives and source poses, native importing and selector isolation, hand/prop matrices, all weapon combo steps, duplicate callbacks, MP weapon snapshots, victim impact placement, scaled HUD position, native run-entry settings and continuous loop travel. Player packages contain runtime files only. PZ is not launched; final appearance and live latency remain unverified.

# v1.2.12

Bat Heat Action impacts now always honor the sampled victim contact point, even when a limb state is stale, replaced or absent. The bat keeps its arm smoke trail but emits no loose arm sparks or drifting limb particles during the backswing. Flying impact particles remain at the actual hit. Other supplied contact anchors have the same precedence; unanchored attacks keep their previous fallback.

Dragon and Akiyama running and sprinting use original PZ Translation_Data movement at the same elapsed seconds and exact native node/blend speed values. Custom body poses and clip timing are unchanged. Native slow-run travel accompanies the custom run pose during cornering, and sprint recovery blends use the custom run. Turn flags no longer deselect the custom base. Native injury, fatigue, trees, burden, aim and weapon guards remain.

Akiyama heavy impacts use his existing original special-kick bank. The previous heavy pool contained a four-second atk_finish cue and a finish_blow cue; both are removed from the player add-on, along with their unused registration. Launcher and other heavy contacts no longer select those finishing sounds. The separate voice pack is unchanged.

The HUD stays pinned to its normal viewport position and is inserted behind inventory windows with PZ's native UI ordering. Inventory size and visibility no longer move or hide it. Shared scaling and viewport fitting remain.

Offline checks cover native elapsed-time travel, exact native selector rates, unchanged body matrices, corner selector continuity, source audio hashes, bat contact precedence, suppressed windup sparks, HUD position/layer registration, SP/MP lifecycle and runtime-only packaging. PZ is not launched; live visuals and latency still need an in-game check.

# v1.2.11

Akiyama's HUD is another 10 percent smaller, with a longer health strip and one main Heat section plus six smaller slanted sections. Original flames and labels fit their backing. Native emblem sizing and pixel-aligned geometry reduce oversampling; no higher-resolution matching emblem was found in the supplied Y5 archives. Both HUDs avoid visible inventory and loot panels, account for collapsed title bars and split-screen bounds, and hide only when no clear placement fits.

Akiyama uses the original Y5 run and common sprint motions with native PZ movement, fatigue and injury fallbacks. Dragon and Akiyama running attacks require 650 milliseconds of sustained running. Akiyama's source-frame progress markers now drive the existing collision-checked forward step. His right-running kick trail follows the striking left leg. His limb trails and zombie impact effects are blue; the separately configured aerial aura remains red.

Akiyama grab strikes fade their live source tails into the holding pose over 280 milliseconds. Actor, victim and paired spacing share that return duration. Dragon's bat Heat Action now retains the native bat articulation while pinning the model's authored grip point to the right hand. Body samples, paired victim motion and source timing remain unchanged. Bat bursts use the victim's original contact bone at the source damage frames, with a longer trail lead-in and blunt feedback.

Missing launcher voice roles fall back to ordinary attack grunts rather than mixed heavy dialogue. The core suppresses only the selected character's relief cue while that player's living aerial victim remains owned, including landing; other voice roles remain available.

Offline validation covers source hashes and preserved body poses, native animation and selector imports, native bat grip error, grab return blending, SP/MP authority, running input and movement, effect anchors, audio context and HUD geometry at 35 viewport/scale combinations. No game launch, live multiplayer or frame-time measurement was performed. Player packages contain runtime files only.

# v1.2.10

Akiyama's whole HUD is 10 percent smaller at every shared scale and viewport setting. The main dark plate extends below the slanted Heat row, keeping health, Heat, flames and the separate stat strip on their backgrounds. Original textures and stock lengths are unchanged.

Dragon and Akiyama keep their existing unarmed idle stance selected while native 90-degree and 180-degree turn substates run. Releasing RMB sideways no longer creates a gap in custom base-pose selection. Native turning feet and rotation remain, along with movement, crouching, action and weapon isolation.

Existing airborne victim clips now move across the unchanged 1.4-second juggle input window instead of reaching their end early. Only native selector playback rates change: original rise and airborne hit samples remain intact, and landing keeps its original speed.

Launchers accept an upright victim already in the native stagger-back state, including its temporary knockdown flag. Native hit evidence, launch cooldowns, ownership and floor/death checks still apply. Leaving native stagger-back re-enables deferred movement internally; aerial ownership now reapplies its movement override after that exit and restores the correct post-stagger value when released. This fixes a state handoff that could disrupt the rise.

Offline checks cover 35 viewport/scale combinations with background containment and exact scale-ratio checks, native stance selection across side/back turns, airborne playback duration, native importing and source hashes, and SP/MP launch guards. PZ is not launched; live appearance and multiplayer latency still need an in-game check after restart.

# v1.2.9

Akiyama's HUD has a long main Heat stock and two shorter extensions, with diagonal ends and cuts. The main stock takes 62 percent of usable gauge length. Filled portions carry cyan fire from the existing original 64-frame Y6 sequence at 30 UI frames per second. Empty sections stay dark. The shared HUD scale setting remains; the original Y5 geometry is calibrated to Dragon's apparent base size and uses the shared health-gauge length. Cooldown text retains the common core scale. Fire, stat labels and cooldowns remain within viewport bounds without covering health. No texture or audio files are created or changed.

Combat starts use a random per-style song bag, independent of the phone's manual shuffle preference. Akiyama's bag includes both Speed Star and Affected Fight, avoiding immediate repeats. Switching styles during playback starts a random destination-style track before stopping the previous handle, preserving the current mix and ducking. Manual playback controls remain. Saving no longer stops music or discards prepared selections.

The first Akiyama aerial follow-up now uses the original P_AKI_CMB_air_00 jump-in segment, retaining original samples 0..18 at 30 fps. Its contact uses the highest striking-foot sample inside the original MEP window. Light or Heavy can buffer the jump during launcher playback. After a confirmed launch, the original contact-plus-two-frame marker allows a blended handoff without waiting for the full recovery. The other attacks retain their original playback speeds.

Airborne victims use the original airborne front/back knockback segments rather than standing head/body reactions. Regular reaction clips cannot override an active aerial presentation. Missing an aerial attack starts the original fall after a short contact-confirmation grace period; the server tracks this deadline in multiplayer. No-input expiry also starts the fall. Completed landings enter PZ's prone state with a minimum two-second native recovery timer. Damage, death, ownership, pause and cleanup guards remain.

Akiyama's attack and grab damage is reduced by 10 percent. His normal kick multiplier is 0.63 compared with Dragon's 0.75. Running Heavy remains stronger than his ordinary running knee. His original quickstep motions now match Dragon's 1.2-tile distance and approximately 0.435-second duration in all four directions. Other combat timings and reactions are preserved.

First-use audio work is moved outside attacks. A private muted emitter warms one original clip per tick, then stops it before the emitter can start playback. Resolved sound metadata survives saves. Upcoming music is prepared for at most two style playlists, prioritizing the equipped/assigned styles; large music loads wait for a combat lull. PZ's native file cache then serves those sounds during hits. This targets verified synchronous loading and cache-reset costs; it does not establish that every live-game stutter is eliminated.

Offline validation covers native motion imports, original source frames and body poses, original texture hashes, actual production input/MP authority, early aerial buffering, missed-hit falls and prone recovery, random playlists and uninterrupted style-switch mixing, muted audio preparation, cache retention, pause and cleanup. HUD geometry is checked at 35 viewport/scale combinations. PZ is not launched; final visual appearance and actual frame times need an in-game check after restart.

# v1.2.8

Akiyama uses original Yakuza 5 lapel-grab enter, hold, walk, release, two repeatable kicks and throw, with paired victim motions. The previous borrowed Dragon grab nodes are removed. Shared grab logic accepts per-style throw animation and paired throw offsets; local and remote victims carry an explicit grab-style selector. Victim scene heading is normalized once to account for PZ's opposing runtime heading. Original poses and playback speed remain intact; numeric spacing is bounded to prevent body overlap. Strike contacts use measured original foot-height peaks because matching actor MEP events are absent.

Air Strike uses original common-enemy launch, head/body damage and landing motions instead of actor recovery clips. The source launch rises to its original highest pelvis sample and holds that pose; the original hit motions and landing join that height with root-only offsets. Landing returns the victim to PZ's ground state. Neutral heavy uses a different full original heavy-air kick with its own original MEP contact window. Launch and aerial kick aura/effects turn red. The launch leg leaves a narrow red world-space line for 220 ms, longer than the normal 65 ms smoke tail, using an existing supplied spark texture.

The Yakuza 5 HUD follows the reference's compact grey emblem, gold health with orange damage echo, faded dark plate and native bold-italic Str/Fcs/Spr labels. Heat stocks have slanted ends and diagonal cuts; the original gauge and soft-surface sprites animate within those sections. The nine smaller progress increments remain within the gauge. Viewport fitting and the existing 15 percent style scale reduction remain. Dragon's health bar is 25 percent longer; its frame uses fixed-width end caps and its stock glows use centered, restrained original radial sprites.

Both styles keep their stationary stance warmed underneath entry using the shared idle-base gate. Explicit full-body bone weights remove the unwanted vanilla base contribution during the return. Original clips and playback speed remain unchanged. Unarmed Dragon finisher trails begin at the measured pre-impact limb acceleration, while collision timing remains unchanged. Akiyama's shared taunt now requires a nearby pursuing threat and attracts eligible nearby zombies. Dragon Extreme Heat activation retains the original Yakuza 6 charge/flare cues and removes the extra Kiwami 2 activation layers.

Offline validation covers original archive hashes, source-frame/body preservation, native animation imports and selector isolation, native multi-track stance blending, single-player/MP authority and cleanup, diagonal gauge geometry at 35 viewport/scale combinations, source texture pixels, trail lifetime/world anchors, and the affected core combat controllers. No game launch or live multiplayer session was performed; final visual alignment and audio balance still need in-game confirmation.

# v1.2.7

Dragon and Akiyama style entries now use the native early-fade event, allowing the original last frames to keep playing as the stance takes over. Playback speeds and animation bytes are unchanged. The shared entry controller also handles a completion marker delivered before its first Lua update, so a short or delayed entry cannot remain locked waiting for a missed start marker. Owner and observer nodes share the fade settings.

Dragon has a stationary combat idle without RMB, using the existing original combat loop with its full body pose. It yields to aiming, movement, sneaking, turning, attacks and timed actions, and only applies to the unarmed Dragon profile. The prior RMB aim and strafe selectors remain unchanged.

The core combat controller clears a completed attack's animation selector immediately, instead of rearming an old kick or the first rush attack while the native state is leaving melee. Pending and active attacks still select their proper moves. Akiyama's eight rush kicks now share complementary 120 ms incoming/outgoing blends. Contact markers, combo cancel windows and playback speeds are unchanged; observer nodes inherit the same settings.

Akiyama's HUD uses more original Yakuza 5 gauge assets: the orange health fill, grey gauge texture, diagonal health tip and original Heat begin/end caps. The three additional PNGs retain the supplied DDS pixels and dimensions exactly. The 15 percent scale reduction and small Heat progress bars remain. The backing layout and stat labels are still runtime geometry and native text; a finished frame image or Str/Fcs/Spr image strip was not found in the checked HUD atlases.

Offline validation covers native live-tail fade weights and early-event arming, entry cancellation and missed-start delivery, native idle selection and exclusions, production attack/finisher/aerial routing, MP authority, viewport and empty/full-gauge bounds, original gauge pixel equality and native PNG decoding. PZ is not launched; final visual blending still needs confirmation after restarting the game.

# v1.2.6

Akiyama’s HUD is 15 percent smaller, including when viewport fitting limits its size. The Yakuza 5 reference drives the compact dark plate and original grey emblem, thin orange health fill, cyan Heat fill and abbreviated Str / Fcs / Spr strip. The nine small Heat progress bars remain as a thin row below the main Heat bar. Cooldowns sit below the compact block without overlapping it. Style scale reductions now apply after viewport fitting; enlargements remain limited by the viewport. No texture bytes or gameplay Heat values change.

Nine finisher-to-followup handoffs use the post-contact original source frame nearest the next clip’s opening pose, measured from native 120 Hz joint data. Native transition blends are 140 ms, or 240 ms for reverse finishers. Finishers also gate movement during playback and fade out over 220 ms after their contact frame. Original animation frames, contact timing and playback speed are unchanged. The measured frame choices and pose errors are recorded in the Akiyama provenance report. Observer generation removes owner transitions as well as events, so replicas cannot transition into gameplay nodes.

While stationary with Akiyama equipped, the character uses the original combat idle even without RMB. The native idle selector yields to aiming, movement, sneaking, turning and timed actions; it does not force aim or limit ordinary movement. A separate source loop specifically identified as unlocked/non-lock-on has not been verified, so this reuses the supplied Akiyama combat loop.

Confirmed regular hits can replace a vanilla stagger flag created by that same hit, instead of silently losing their custom flinch. A reaction already in the native hit state no longer dispatches a second wasHit event. Launches and followups may supersede a newly imposed native knockdown only with pre-hit standing evidence and an eligible juggle window; dead or already-on-floor targets remain excluded. Expired network snapshots and blocked launch cooldowns do not clear legitimate knockdowns. Server evidence records pre-hit standing state.

Airborne presentation owns a native idle state with the original victim poses, rather than repeatedly requesting ordinary hit reactions. The user-authorized victim-root adaptation supplies the missing vertical movement: rise by 0.65 native model units over 0.28 seconds, remain elevated through the followups, then descend over 0.43 seconds in the original landing clip. Limb poses, rotations, horizontal motion, frame counts and timing remain intact. Its poses retain weight until the next phase. Late native stagger/knockdown flags no longer cancel an otherwise active held juggle; the real floor, death, timeout and interruption checks remain. No extra damage, victim teleport or floor-Z changes are added.

Drifting fragments are 25 percent larger and emit eight particles rather than six. Caps are 48 per actor and 288 globally, with the existing drag, gravity, curved flight, rotation, expiry and cleanup. Dragon opts into the shared controller with white fragments; Akiyama retains light blue. Styles can provide an inertialParticles configuration without duplicating effect catalogs.

Offline validation covers real-layout viewport fitting, guarded native reaction/juggle lifecycle, standing-hit and late-flag regressions, original source-frame preservation, native imports and idle/observer selectors, measured post-contact handoffs, particle color/size/caps and runtime package privacy. PZ is not launched, so final rendered transitions and visual juggle alignment still need in-game confirmation after restart.

# v1.2.5

Akiyama’s Yakuza 5 HUD now occupies approximately the same space as Dragon’s HUD instead of enlarging the small layout with a separate 1.25 multiplier. Both styles use the same user-scale and viewport-fitting calculation, top-left bounds, health-bar position/length and cooldown-row positions.

The original circular Y5 emblem is drawn at 90 layout units instead of 26. The health gauge uses an 18-unit fill region, the continuous Heat gauge is 12 units high, and the nine small Heat bars are 10 units high. The Heat section is wider and the Strength–Focus–Spirit strip is larger and placed above the shared cooldown rows. The visible upper block extends roughly from y=29 to y=164 at default scale, comparable to Dragon’s body ending near y=162; both place cooldowns at y=200. Existing source pixels are scaled at render time without generating or editing assets.

Offline checks use the actual core layout function across 35 combinations of viewport size and user scale, including a 320×240 viewport and 4K. They verify matching Dragon health/cooldown bounds, the larger emblem, Heat-segment geometry, label spacing, pending-texture handling and resolution fitting. Combat behavior, animation data, audio, Heat gain and costs are unchanged. PZ is not launched.

# v1.2.4

Akiyama enables the existing shared contact-blood effects and style-owned Yakuza 5 enemy reactions: four original head/body/leg flinches and two stronger head-stagger motions. Light hits use short flinches; finishing kicks, quickstep attacks and running lights use explicit native stagger forces. The running heavy uses knockdown. Original reaction motion plays at its source 30 fps with native-skeleton retargeting and upward-only floor support. Standing clips never override aerials, grabs, Heat Action victims, stuns, ground states or knockdowns.

The shared reaction system accepts an optional stagger pool alongside existing contact-family pools. It applies native force and stagger state before selecting the supplied stagger clip, preserving native movement and avoiding extra damage, victim teleportation or repeated wasHit events. Multiplayer uses the existing authoritative response packet, registered reaction IDs and impact deduplication. Only styles supplying a stagger pool use these custom stumble clips.

Seven positional combat sound events use 21 original PCM waveforms decoded from Yakuza 5’s Akiyama battle-impact bank and common combat bank. They cover regular impacts, special kicks, swing whooshes, guard hits, grabs, finishing hits and body falls. Randomized sound bags avoid adjacent repeats and retain the shared hit-volume slider and multiplayer cue validation. No voice-pack assets are changed.

All eight grounded rush-chain handoffs become eligible one original source frame after collision, with original attack playback speed and blending preserved. Only a queued followup requests the earlier transition; an unqueued attack can finish. Incoming hit timing and gameplay hit count are unchanged.

Akiyama’s HUD is 25 percent larger before the existing viewport and user-scale limits. Its Heat bar is thicker and gains nine smaller progress bars, three per full Heat stock. A small bar fills with 100/9 Heat, providing quicker visible progress without increasing gain or changing stock costs. Core style data can provide hudScale in the range 0.5 to 2. The shared heatSegments helper produces bounded segment fractions.

Detached inertial fragments increase from four to six per emission, with modestly higher opacity and the previous small varied fragments, curled flight, drag, gravity and rotation. Limits rise from 24 to 36 per actor and from 144 to 216 globally. Existing pause, visibility, style-change and interruption cleanup remain.

Offline validation covers original archive hashes, native PCM identity and script loading, source reaction body/frame preservation and 120 Hz support, native animation import and selector isolation, SP and MP reaction lifecycle/deduplication, original-speed rush handoffs, sound bags, Heat segment boundaries, HUD scaling, particle bounds and runtime-only package privacy. PZ is not launched; final visual blending and audio balance require an in-game check after restarting.

# v1.2.3

The first attack after a style switch keeps its requested move. The framework now refreshes the equipment/style snapshot during selection, preventing a late first-swing equipment refresh from clearing a running heavy or other pending attack. A production regression reproduces the old first-M1 substitution and verifies running Heavy immediately after switching to both Dragon and Akiyama.

Akiyama’s RMB stance accepts the framework’s queued move selector. His running-heavy knee retains the running-attack flag required for non-aiming input and movement ownership. Grounded light-chain handoffs become available at the later of two source frames after contact or 32 percent of the clip, preserving the original animation speed and native contact timing. Regular Heavy blends toward the ready stance over its final 220 ms, after its collision, rather than ending at full pose weight.

Retargeted player poses receive only the upward root translation needed to keep their lowest toe/ankle at least 0.01 native units above the floor. The maximum adjustment is 0.10884 native units. Rotations, local limb motion, frame order, airborne movement and contact timing remain intact. The support envelope covers native interpolation at 120 Hz without adding animation frames. Per-frame adjustments and original source hashes are recorded separately; attack effect tracks are resampled from the corrected clips.

Akiyama’s attached attack smoke, released fragments and normal Heat aura use light blue. Style authors can set heatAuraColor to an RGB triple; attack-effect configs can set color independently of inertia.color. The reusable inertial controller emits four smaller fragments with independently varied velocity, curved flight, drag and lifetime. It is bounded to 24 particles per actor and 144 total, with the existing cleanup and pause/map rules.

The Yakuza 5 HUD uses a compact original circular emblem, thin yellow health bar, shorter cyan Heat bar and Strength–Focus–Spirit visual strip, replacing the large portrait panel. It shares Kiryu’s scaled top-left anchor and keeps cooldown rows below the gauge. The strip is presentation text, not a new set of gameplay stats. Original DDS emblem pixels are cropped at native resolution. Akiyama’s playlist gains Affected Fight as its second track, copying the supplied MP3 audio without re-encoding. The optional local phone build lists it with the existing Yakuza 5 cover.

Validation uses the actual Kahlua runtime, native animation and texture importers, original source/frame checks, first-input style-switch regressions, HUD scaling checks and runtime package privacy checks. PZ is not launched; final rendered blending and appearance require an in-game check after restart.

# v1.2.2

Akiyama’s attacks retain their original speed, contact frames and durations. Queued combo handoffs become available earlier after contact through the existing shared recovery-cancel controller, with 80 ms incoming and 100 ms outgoing blending. Finishers expose an explicit post-contact followup marker. Unchained attacks and finishers no longer request an early animation exit. Explicit combo and quickstep cancel windows remain. His original stance entry plays at 0.7× speed, approximately 0.571 seconds. Standing RMB aim uses the full original stance; moving aim keeps an upper-body mask for native locomotion.

All 35 attacks receive native 120 Hz striking-leg samples and attached layered smoke. A reusable bounded Lua particle controller releases additional smoke and sparks with measured limb velocity, drag, gravity, rotation and independent world anchors. Existing original smoke/spark assets are reused. Particles are capped at 12 per actor and 96 total, stop emitting while paused or hidden, and clean up on interruption, death, style changes and expiry. Original animation and texture bytes are unchanged by this effect controller.

Akiyama has a running-heavy knee through the existing Heavy binding. It uses his supplied running-knee motion with a distinct native move ID, stronger damage and finisher reaction. Light running variants keep all three existing choices. His style opts into the reusable shared unarmed grab preset, including reach, hold, strikes, release and throw. These reuse existing core animations and spacing, with style-scoped owner and multiplayer observer nodes; they are not presented as original Yakuza 5 Akiyama grab motions.

The style enables original game combat cues and the shared Heat aura. Its HUD provider uses original Yakuza 5 health and Heat gauge textures, the approved character portrait, a continuous Heat bar, HUD scaling and the existing Quickstep cooldown row. Source DDS pixels are preserved; panel geometry and labels are drawn in Lua. No new artwork or sound was synthesized.

Rendering waits briefly while a resolution change settles. Style UI sessions and cached HUD texture references are refreshed, and pending, failed, destroyed or error textures are rejected before drawing. Limb effects, Heat aura and Heat screen effects share the resolution guard. Offline validation does not establish the final GPU appearance or live animation blending; restart PZ before checking the changes.

# v1.2.1

Akiyama uses the supplied Speed Star recording as his battle theme. MP3 audio packets are copied without re-encoding; decoded PCM matches the supplied original. Embedded artwork and metadata are excluded from the runtime audio. The cue uses the existing music category and volume controls.

The shared music API exposes cached all-style and per-style libraries. All-style browsing deduplicates identical sound IDs. Explicit manual playback retains its selected library for next/previous, shuffle and repeat; Auto returns to the equipped style’s combat playlist. Favorites use registered sound IDs across the library. Registration changes invalidate library caches. The optional local phone development build offers a cycling Playlist filter and P shortcut without interrupting the current recording.

Akiyama’s upper-body idle yields while a combat move is selected, and active full-body nodes have higher blend priority than idle. The original motion files, animation speed, attack contact frames and multiplayer observer clips are unchanged. His existing original P_AKI_stand_btl_st motion remains the style-entry animation. The selector uses an approved 128×128 crop of his original Yakuza 5 character portrait; no dedicated fighting-style badge was found in the checked UI archives.

Offline checks cover actual native selector isolation while stationary or moving, original imports and frame preservation, pose sampling with a stationary base, music playback lifecycles, phone filtering and input bounds, PNG decoding, original audio equality and runtime package privacy. PZ was not launched; live animation behavior and sound balance still require confirmation after restarting the game.

# v1.2.0

Akiyama has a supplied 512×288, lossless 8-bit RGB PNG style preview (170,504 bytes). The phone reads the registered preview path through its existing style presentation API. Player archives contain runtime files only, with no Markdown files, author instructions, tools or provenance reports.

The local installer can update an explicitly selected, already-installed Steam Workshop core copy as well as local mods and upload staging. This prevents an older subscribed core from masking the new framework and making Akiyama fail to register in both settings and the phone. Only matching mod IDs are touched; changed files are backed up and installed bytes are verified. Steam can replace this local repair on a later download until the Workshop item is updated.

The main download now bundles Project Yakuza - Akiyama (Yakuza 5) as a separately enableable mod with require=ProjectYakuza. Enable both mods, then assign Akiyama through the style wheel's bottom settings slot. Combat and Workshop ZIPs contain both runtime folders; standalone emotes and the separate voice pack remain excluded.

Akiyama uses 53 supplied original Yakuza 5 motions for eight grounded kicks, four normal/double/reverse finisher branches plus the fourth branch's original third finisher, a neutral launcher, four Air Strike followups and an ender, floor kick, four directional quicksteps and counter kicks, three running kicks, guard, stance, entry, standing and crouched taunts. Original frame order and 30 fps timing are preserved through the existing Y5 retargeter. Original MEP attack windows or documented source-foot contact calibration drive one native collision per strike. No artwork, textures, audio or body motion was generated.

Air Strike selects a player-specific move view after a confirmed owned launch. Supplied attacker/victim animations provide aerial presentation on the native ground plane. Followups expire after 1.4 seconds, cannot extend the six-second absolute deadline and cannot relaunch indefinitely. Captured victim movement/AI flags are restored on landing, timeout, death, interruption, style change and world exit. Server supplemental aerial damage and primary confirmations require the matching owned window. Native primary damage retains the framework's existing client-owned architecture.

The optional add-on does not register cinematic Heat Actions, grabs, Extreme Heat, weapon profiles, music or voice recordings. Its airborne presentation does not add ragdoll physics or change floor Z. The standard running-heavy/dropkick route is unconfigured. See the add-on README for controls and adaptation limits.

The core supplies configurable 2..8-stage finisher sequences, a shared aerial presentation/cleanup controller, validated scoped style views, configurable stun duration/presentation and an optional requiresWindow flag for aerial followup/ender definitions. Akiyama only registers style data and supplied assets; the reusable mechanics also serve future styles. Server checks reject skipped finisher stages and preserve stun metadata through confirmed results. Styles without these opt-ins keep their existing move selection and hit eligibility. Core and add-on version metadata use 1.2.0. The bundle installer preserves Workshop metadata, backs up only changed files and verifies both installed runtime payloads byte for byte.

Styles can opt into crouched taunts in the core framework. The existing taunt input selects a living grounded enemy within a configured radius and clear path, faces the target and plays the supplied crouched variant. Akiyama enables it with his original P_AKI_provoke_down motion. CombatCrouchedTaunt has its own voice entry; missing recordings remain silent. All 28 reserved CVF entries and the author manifest now include separate finisher stages, aerial roles, stuns, ground/running/quickstep attacks, grabs, throws, counters, charged attacks and guard cues. Playback uses the selected character and owning client. No separate voice pack was modified.

Preventive multiplayer fixes preserve authoritative aerial/stun deadlines while equipment snapshots are delayed, recover a missed launch from later hits, send current victim snapshots to late observers, age deferred packets and order aerial/stun transitions with shared revisions. Session reset cleans replica ownership. No live multiplayer defect was reported; these cases are covered by offline regressions.

Offline validation covers native imports/selectors, supplied archive and retarget hashes, original body tracks, event-free observers, production input/juggle lifecycles, server ownership gates, runtime privacy filtering and bundle installation regressions. Detailed counts and publication/install status are recorded in update-validation-1.2.0.json. PZ was not launched; live appearance, balance and real host/client timing still need confirmation.

# v1.1.4

The movement controller ends travel when the actual animation track reaches the second footstep, so a faster animation clock cannot leave a trailing push.

The grab push ends when the second foot plants: original source frame 25 at 30 fps, about 0.833 seconds into the attempt. Foot and toe height traces identify the first right-foot plant at frame 15 and the second left-foot plant at frame 25. Travel is reduced to 0.7 tiles, preserving the current 0.84-tile-per-second speed while stopping about 417 ms earlier than 1.1.3.

The original 1.6-second animation and contact window remain unchanged. No forward push is added during the remaining recovery. Existing target clearance, collision, pause and multiplayer ownership rules remain. Original animation, model, texture and audio files are unchanged.

Offline checks verify the source footstep traces, all movement updates through the stop point, no trailing recovery movement, grab lifecycle and multiplayer authority. Live appearance still needs confirmation after restarting PZ.

# v1.1.3

Dragon's grab slide travels 1.05 tiles over 1.25 seconds. Compared with the previous 1.1424-tile slide over 1.6 seconds, forward speed increases by about 18 percent and the push finishes 350 ms earlier. The original 1.6-second animation completes with no extra forward push during its remaining recovery. Contact timing, target clearance, collision checks and animation speed remain unchanged.

Style authors may configure attemptMoveDurationMs separately from attemptDurationMs, and attemptDistance separately from the original motion data. Movement duration must be positive and no longer than the animation; an explicit distance must be finite, positive and at most two tiles. Omitting these fields retains the original motion's distance and animation-length travel.

Offline checks cover all movement updates through slide completion and recovery, invalid movement settings, grab lifecycle and multiplayer authority. No original animation, model, texture or audio files change. Live appearance remains to be checked in-game after a restart.

# v1.1.2

Grab initiation uses steady forward travel over its original 1.6-second duration and total distance. The animation's planted-foot pauses and the one-frame prediction limit no longer stop movement between updates. Collision checks cover the full pending displacement; each update submits one complete native movement request. Target spacing, interruption, pause handling and late-ownership protection remain.

Grab-hit returns begin 300 ms before source playback ends and blend for 240 ms while the outgoing tail keeps playing. Native percentage events select the holding pose before the source track ends. Paired placement follows samples of the actual eased native mixer with the outgoing tail still moving. The original animation clips and playback speed are unchanged.

Paired grab damage applies the configured amount without calling the ordinary weapon-hit reaction. This prevents a second native flinch from interrupting the victim clip. Single-player and server paths share the same damage helper; lethal hits finalize death once, and repeated MP contacts remain rejected.

Native checks cover live fade weights, four mixed midpoint poses, 100 return samples across two base poses, unchanged holding grips and owner/victim/observer selection. Lifecycle checks cover steady queued movement, contact timing, health changes without native flinch calls and one-time death. Offline checks do not establish the final live appearance or network timing; restart the game and update every MP peer.

# v1.1.1

Grab strikes hand off to the holding node directly from their native end event. Actor, victim and multiplayer observer selectors freeze their outgoing hit pose during the existing 240 ms return fade. The Lua controller recognizes a completed native handoff even if the new hold-start marker has already replaced the strike-end marker. Repeated multiplayer victim-pose packets cannot re-enter the same finished strike phase.

Forward grab reach follows the original footsteps between repeated animation timestamps. Prediction is limited to one source frame and remains bounded by the original travel curve, target spacing and collision checks. Pausing preserves the sampling clock; delayed ownership never adds a catch-up jump. Original clips, animation speed, hit timing, damage and reach distance are unchanged.

Validated offline with grab lifecycle, multiplayer and native selector/handoff checks. No game session or new visual/audio assets were produced. Live single-player and multiplayer appearance still needs confirmation after restarting PZ.

# v1.1

Sandbox options display the Project Yakuza page, readable Dragon (DE) Tiger Drop controls, Heat Actions, Grabs and Extreme Heat, with their full tooltips. Translations now use the installed Build 42 JSON format. This also restores the existing readable mod-option and sound labels. IDs, enabled defaults, timing limits and cooldown defaults remain unchanged.

Multiplayer grab and Heat Action requests carry their current validated combat snapshot. The server can approve an intent when its separate state update has not arrived, and uses the supplied unit aim direction rather than a delayed character-facing update. Equipment ownership, sandbox switches, heat costs, combo state, target range, collision paths, event ordering and victim leases still apply. Update the host/server and every client to 1.1, then restart them.

Version metadata, player ZIP and Workshop upload folder use 1.1. Player packages retain vanilla bat, katana and knife Heat Actions; custom objects and development instructions remain excluded. No animation, model, texture or audio assets change.

Offline validation includes the native translator and sandbox parser, production client-to-server request tests, Kahlua compilation, Heat Action lifecycle checks, runtime filtering and package privacy checks. A live multiplayer session was not launched; verify real host/client triggering after updating all peers.

# v1.0.14

Holding and walking grips fit the original native palm to an upper-collar mesh surface instead of aligning the wrist to the neck bone. The holding torso uses stable native parent transforms; original torso and right-arm motion remain, while a two-bone fit keeps the left palm at the contact. The victim chest retains its original grip pose during standing and native walking. Seven existing clips retain their original identifiers, source frame counts and 30 fps timing. No artwork, textures or audio changed.

Grab strikes keep their original animation clips, speed, damage frames and single-hit policy. Source skin contact points determine their paired placement. The return to hold now uses a matched 240 ms fade for both bodies, with contact curves sampled from the native AnimationPlayer blend. Walking stays locked until the outgoing full-body strike has faded. One fresh strike or Heat Action input during this return is queued and consumed after recovery, preventing a new hit from cutting off the fade. Pause preserves the remaining return time.

Offline checks cover 210 native standing/walking palm placements, 100 native return frames across two base poses, source frame preservation, grip constraints, recovery movement locks, queued input, pause and multiplayer authority. The measured native grip discrepancy is below 0.000004 tiles for these reference bodies and poses. An approved offline preview uses supplied PZ male/female bodies. Live clothing, different character models and network latency still need gameplay verification; PZ was not launched.

# v1.0.13

Grab strikes follow the dominant visible animation track, preventing a faint restarted or fading track from moving their clock backward. Ordinary attack effects retain their existing track policy. Grab strikes use separate strike1..strike4 completion markers. The controller handles a matching end marker before reading an animation track, so a restarted or fading non-looping track cannot keep the completed strike active. A near-end track rollback also returns to hold, while strike placement never rewinds. Delayed markers from a different strike are ignored. Damage remains limited to one original source contact per accepted strike; frames and animation speed are unchanged.

Holding now uses the character's normal world aim direction instead of the animation-facing direction. Both characters share that axis, and each strike retains the axis captured at its start. Control polling and authoritative grab poses reassert the paired facing; native damage immediately restores victim placement. Paired actor/victim nodes disable additional native torso twisting, preserving the original full-body strike masks and source clips.

Offline regressions cover repeated/fading tracks, stale completion markers, all four strikes, distinct aim/animation directions in eight headings, authoritative timing, native selector isolation, source placement and original media hashes. PZ was not launched; visible blending and cursor alignment require gameplay verification.

# v1.0.12

The four grab strikes restore their established full-body animation nodes for the owner and multiplayer observers. Source clip frames, speed and collision timing remain unchanged. Instead of changing the actor skeleton, the held zombie follows a per-frame hand/collar placement curve derived from each original paired clip. The 120 ms handoff blend remains. The incompatible grab-strike hand-trail parent overrides are removed with the masks they belonged to.

Stationary and walking holds restore the centered 0.48-tile forward / 0.019354-tile lateral placement. The large side offsets from 1.0.10 are removed. The open-space Heat Action placement fix and native forced-aim ownership remain.

Grab reach uses the original in-place clip's planted-foot timing rather than a fixed 0.28-tile ease-out. A clear miss travels about 1.1424 tiles across the original 1.6-second attempt/recovery. Movement uses collision-checked steps of at most 0.04 tiles, preserves nearby-target clearance, stops at attachment or obstruction and skips late samples instead of catching up. Contact still resolves only in original source frames 10-12.

Heat Action tint increases from 20 to 36 percent maximum opacity and shake from 7 to 12 zoom-scaled pixels. Shake now updates both current and previous camera position samples and remains applied through the tint draw until render completion, with guarded restoration and existing map/pause/ownership cleanup. These changes address weak or smoothed-out camera motion; live appearance still needs gameplay verification.

Offline validation covers all source placement frames in eight headings, authoritative/client timing, source footsteps and collision/pause handling, restored native owner/observer selectors, original animation hashes, native camera APIs, screen-effect cleanup and hand-trail parent selection. No model, motion, image or audio assets changed. PZ was not launched.

# v1.0.11

Grab-strike hand trails now use the same native parent frame as their corrected animation masks. Existing numeric source curves remain unchanged. Native layered-pose checks now include all four grab strikes alongside standing/walking and mixed-pose light attacks. This release includes the early reach, stable grip/strike staging and open-space placement fixes described below.

# v1.0.10

Grab reach movement starts on the first visible source frames and eases forward over 240 ms, before contact at frames 10-12. It no longer waits until the miss is known. The 0.28-tile cap, small collision-checked increments, pause handling and no late-frame catch-up remain. A nearby target limits approach clearance without being acquired or frozen before source contact.

Stationary and walking grip offsets now use the actual masked native pose. Their transition is shared by client and server. Grab strikes retain the native root, pelvis and lower spine while playing the original upper-body and leg joints, keeping their original speed and contacts. Twelve owner/observer nodes share these masks. Dragon strike phases retain the held victim root instead of moving it between unrelated source offsets. Native no-knockback damage temporarily suppresses default staggering and restores its previous permission even on failure.

The open-space Yakuza 5 sacrifice throw now derives its scene axis from the original initial actor/victim separation and the held pair. This keeps the actor in position and the victim on the held side instead of reversing their placement. Wall placement remains unchanged. Held-target validation retains ownership, range and path checks without applying the ordinary unheld frontal cone to an already acquired victim.

Offline validation covers early reach motion, four-heading movement, obstacles, pause, eight-heading open-scene placement, stable strike roots, transient hit-reaction suppression, MP leases, 804 native parent-transform checks and original clip hashes. Source animation frames, speeds, damage/contact timings and Heat costs are unchanged. PZ was not launched; live animation blending and networking still require gameplay verification.

# v1.0.9

Running attacks use a 160 ms moving run-up and a 180 ms early-input buffer. An 80 ms sampling grace tolerates a duplicate update with no displacement without granting idle run-up. Accepted actions can submit their native swing in the same update; transient native readiness can retry only inside the original input deadline. Releasing aim, losing eligibility, changing floor or teleporting discards the buffer. Holding an attack cannot repeat it. Light running recovery accepts aim input at the existing source recovery marker; the dropkick retains its committed landing recovery.

Dragon's three light running strikes deal 1.25 times native damage with a 0.55 backward stagger. The dropkick deals 1.75 times damage with a 0.85 knockdown. Original native Strength/exhaustion calculations, stamina costs, animation speeds, travel curves and collision windows remain in use. Confirmed contacts use existing punch/heavy or kick impact pools once per swing, including crowds. No hit awards feedback on a miss.

Failed grabs take a wall-checked forward step of up to 0.28 tiles, from the end of the source contact window through 800 ms. Successful attachments and pending MP approvals do not receive this movement; late denials cannot cause a delayed lunge. Holding a Dragon grab now owns native forced aim and temporarily disables run/sprint, keeping combat movement after RMB release. Cleanup restores the prior forced-aim and movement permissions, including restrictions owned by other features.

Heat Action tint increases from 12 to 20 percent maximum opacity and shake from 5 to 7 zoom-scaled pixels. The impact tail lasts about 0.49 to 0.62 seconds, with the existing 120 ms anticipation. Camera/blend restoration, local ownership, pause/map/menu suppression and the no-spark policy remain intact.

The playlist display title Receive You Ver. 7 is now Rolling Eyes Fall Down the Dragon Wall. Its sound ID and recording are unchanged, preserving saved favorites. Offline checks cover input/lifecycle, damage restoration, authoritative reaction profiles, feedback deduplication, native control APIs, grab source playback and bounded screen effects. PZ was not launched; final feel and multiplayer movement need gameplay verification.

# v1.0.8

Music adds saved shuffle, Repeat Off/All/One and song favorites. Defaults preserve ordered manual listening and shuffled combat playback until Shuffle is explicitly changed. Shuffled playback visits every song before refilling and avoids an immediate repeat; Previous follows the actual playback history. Repeat One affects natural completion, while an explicit Next still changes songs. Repeat Off ends at the playlist or shuffle-bag boundary. Original audio bytes, gains and combat fade timing are unchanged.

Grabs confirm attachment once, with the existing supplied grip cue and a brief GRAB CONNECTED notice. Failed reaches show MISSED GRAB without an impact sound; multiplayer waits for ownership approval before reporting an outcome. Held prompts show the current strike and throw bindings. Notices remain visible briefly after releasing aim and hide behind the map or menu.

Near-simultaneous standing flinches share a 90 ms restart gate, including different source clips. A short stable-exit grace preserves reaction continuity across native hit-state handoffs. Stuns, native knockback, floor states, juggling and paired scenes keep priority. Damage, hit force, original motion, contact timing and grab spacing are unchanged.

Offline Kahlua checks cover shuffled exhaustion/refill, actual history, repeat modes, saved preferences, failed-channel replacement, grab outcomes/cleanup, aim-independent notices, reaction continuity and MP authority. Runtime package/privacy and source-comment checks are required before publication. PZ was not launched; live feel and networking still need gameplay verification.

# v1.0.7

Music exposes local playback controls and a read-only current-track snapshot for interfaces and style add-ons. The included playlist now carries the original artist, album and complete recording duration for all twenty supplied songs. The corrupted Kiwami title is replaced with a readable title. Audio bytes, gains and normal combat fade timing remain unchanged.

Manual playback runs the equipped style playlist outside combat, advances in playlist order and supports previous/next selection. Stop suspends automatic restart until Play, Auto or a style change. Auto returns to the existing combat lifecycle. Replacement playback stops the previous owned channel only after the new channel starts successfully. Elapsed progress is estimated from the playback clock and excludes observed game pauses; arbitrary timestamp seeking is not exposed by the Lua interface.

Grab holding and walking now mask only the upper spine and props. The native root, pelvis, lower spine and legs retain their native transforms, addressing the reported whole-body sideways tilt. Hold distance increases from 0.291238 to 0.48 tiles to reduce body overlap. Existing source animation bytes, grab contact windows, strikes and throw timing are unchanged. Final visual grip placement still requires live verification.

Validation covers playback selection, wrapping, channel replacement, manual/automatic ownership, pause, natural completion and cleanup; original source music metadata; native holding-root and leg preservation; grab and multiplayer regressions. PZ was not launched.

# v1.0.6

Grab attempts use the complete original Yakuza 6 failed-reach and recovery motion. The original BEP frames 10–12 determine when a target can connect; success branches to the paired entry, while misses play the full 1.6-second recovery. The holding mask now owns the complete arm parent chain without replacing native walking legs. Hand/neck spacing removes the extra gap. Holding maintains the combat stance after RMB release and restores native aim input on cleanup, including MP grant/cancel paths.

Heat Action tint and shake begin up to 120 ms before contact and last roughly 0.4–0.52 seconds afterward. Repeated hits preserve the preceding tail during anticipation. Cancelling an unconfirmed contact clears its effect. Damage, source animation speeds, audio contacts and the existing Extreme Heat blood effect are unchanged.

The health bar uses the existing silver frame with fixed end caps and a gray left backing. HUD scale is configurable from 50 to 200 percent under Presentation. Health, heat, cooldowns and their text scale together, fitting both viewport dimensions; quickstep charges stay beside the label and its READY/countdown remains right-aligned.

Validation: Kahlua lifecycle, MP authority, HUD/option/layout and impact-envelope checks; native animation/XML selection and camera APIs; 49 original grab-attempt frames and 1,666 retarget body transforms; twenty mixed hold/walk hand transforms. Original texture/audio bytes remain unchanged. PZ was not launched; live appearance and performance still need gameplay testing.

# v1.0.5

Grab entry blends the victim from its actual position into the full forward/lateral grip offset over 180 ms, shared by the client and server. This removes the fixed distance-per-tick approach and final side snap. Delayed grants recheck range, facing, visibility and walls. Pausing preserves entry/approval clocks, and a finished miss releases controls promptly even if its animation track disappears.

Grab reaches use a soft supplied arm whoosh at contact, including misses. Fully charged strikes use a distinct supplied Heat impact; partial charges retain the heavy impact. Tiger Drop layers the existing guard-break transient with a heavy confirmation. Simultaneous guard contacts share a short audio gate to avoid crowd clipping. Existing volume controls and source audio remain unchanged.

Standing hit reactions now choose among existing source clips by contact family: punches, kicks, blades and blunt weapons. Selection varies by swing and victim; the server sends the selected registered clip to owners and observers. Native knockback, knockdowns, Extreme Heat stuns, grabs and paired cinematics retain priority. Blocked/no-damage SP hits cannot force a flinch. Damage and hit-force tuning are unchanged.

Validation includes grab cadence/placement, pause and obstruction recovery, MP grants and reaction replication, reaction-family/clip whitelists, confirmed-hit gating, feedback selection and duplicate suppression. Native importers verify all reused reaction/grab clips and original sound definitions. No animation, texture or audio bytes were generated or changed. PZ was not launched; live feel still needs gameplay testing.

# v1.0.4

Heat Action impacts now briefly tint the full viewport and shake the local camera. Camera offsets apply on the simulation tick before world rendering and restore before UI drawing, with an after-render fallback. Strength and decay scale with the contact. Map/menu screens, pause, death, disabled hit effects, remote actors and split-screen suppress the treatment. Chromatic aberration is omitted. The unwanted Extreme Heat contact spark stays removed; existing blood and limb trails remain.

Dragon grab attempts play the existing half-second reach animation on hits and misses. A victim is searched and acquired at 200 ms of source animation instead of being immobilized on keypress. Misses and interruptions restore movement without touching victims. Multiplayer grants continue the same reach; denials, timeouts and late grants cannot start a surprise grab. Existing held movement, strikes, throws and Heat Actions are preserved.

Validation covers native camera access, rectangle rendering, blend restoration, viewport sizes, cleanup, grab contact timing, misses, interruptions, server grants, duplicate/late replies and existing grab/MP behavior. No visual/audio assets were generated or changed, and PZ was not launched. Live appearance remains to be tested in game.

# v1.0.3

Removed the cinematic screen tint, camera shake and contact-local RGB spark together. Genuine full-screen chromatic aberration requires graphics controls not exposed to this Lua mod. Extreme Heat and its QTE sequence now use the existing blood impact effect without an added energy/contact spark, including multiplayer observers and contacts after fuel depletion. Ordinary non-Extreme hit effects and limb trails retain their existing behavior.

Validation: production blood and impact tests cover owner/observer blood-only routing, original victim anchors, no replacement spark allocation, normal-hit preservation and cleanup. The player package excludes the retired screen-effects module. No assets were generated or modified, and no game was launched.

# v1.0.2

Default music volume is now 45 percent. Saved volume choices remain unchanged. Mods settings show Project Yakuza options, Volume sliders, Music volume, Hit volume and Voice volume even before translations are available.

Extreme Heat activation uses reliable native emitter playback and lets the original windy whoosh play through its swell instead of fading it out at the flare. Charging heavy attacks now have supplied start, full-charge and release sounds. Existing source waveforms are unchanged.

Vanilla shoves are disabled while any style is equipped, independently of the quickstep binding. Unequipping restores the previous native permission. The HUD now stacks styled Quickstep and Tiger Drop recovery counters below the heat display, with quickstep charges, countdowns and progress bars. Low-health flashing has stronger fill contrast and a clearer red frame glow.

All four normal Dragon rush links now use each original Yakuza 6 BEP follow-up opening instead of a uniform 58 percent recovery marker. The latest authored opening is selected conservatively; collision checks, animation speed and source clips are unchanged.

The style item is now Dragon (DE) - Project Yakuza, with internal ID ProjectYakuza.Dragon_DE_Style. Its existing icon fills more of the equipped-hand circle without changing inventory icons or image bytes. The redundant text Heat counter is removed. The HUD is 20 percent larger, the health bar is 25 percent longer, and cooldown rows adapt to viewport size and font height. Quickstep charges sit beside the ability name; countdown/READY remains right-aligned.

Extreme Heat passive stock lifetime is 10 percent longer: 4.125 seconds per orb, or 24.75 seconds for six full orbs before attack and damage costs. Combat music now waits 22 quiet seconds before fading. The Heat Action screen-effect hook uses the registered OnRenderTick event instead of nonexistent OnPreRender.

Validation: focused combat, audio, HUD, settings, item lifecycle and multiplayer checks; 27 viewport/font combinations; 88 player Lua files compile; 126 release-profile checks; native rush timing and audio checks. Package privacy and installed bytes are verified offline. No game launch.

# v1.0.1

Added a local Zombie Encounter Intro toggle under Options > Mods > Project Yakuza > Presentation. It defaults to enabled; disabling it closes the current title, cancels pending counting and suppresses future intro titles and cues. The preference persists between sessions.

The running dropkick now coats and trails both legs using separate native foot paths, including multiplayer observers. Both effects share the animation clock and retain independent history and cleanup.

Running light attacks and quickstep attacks now use the Light Attack binding. The running dropkick and Tiger Drop use Heavy Attack / Finisher. Tiger Drop takes priority on a correctly timed heavy press; otherwise heavy/finisher input keeps its normal behavior. Their four separate binding settings have been removed.

Control settings now display readable names such as Light Attack keybind type and Light Attack keyboard bind, including a fallback when translations are unavailable. Existing Light Attack and Heavy Attack / Finisher assignments are preserved.

Validation: native ModOptions persistence and 1,068 encounter-toggle/lifecycle checks; input checks; fresh native 257-pose dropkick import; 23,424 native projection cases; 48,804 effect tracking/lifecycle/observer checks; player-package compilation and privacy checks. Existing texture hashes are unchanged. The full Gaiden archive pixel recheck is unavailable because its source archive is no longer installed. No game launch.

# v1

Project Yakuza is a Lua combat framework for independent fighting-style add-ons for Project Zomboid Build 42. This release is version 1.0.0, Lua API 3 and multiplayer protocol 2.

## For style creators

Install the B42 runtime ZIP, then use the repository's starter add-on and style-authoring guide. Register shared style definitions, provide matching native animation nodes, and keep your add-on under its own mod ID with require=ProjectYakuza. Observer registration supplies multiplayer presentation; new gameplay mechanics still need server validation.

- [Style authoring](https://github.com/SKYN1K/ProjectYakuza/blob/main/combat/ProjectYakuza/docs/STYLE_AUTHORING.md)
- [Lua API reference](https://github.com/SKYN1K/ProjectYakuza/blob/main/combat/ProjectYakuza/docs/API_REFERENCE.md)
- [Starter add-on](https://github.com/SKYN1K/ProjectYakuza/tree/main/combat/ProjectYakuza/templates/StyleSubmod)
- [Testing and packaging](https://github.com/SKYN1K/ProjectYakuza/blob/main/combat/ProjectYakuza/docs/TESTING.md)

## Reference implementation

Dragon of Dojima demonstrates combo/finisher routing, charged attacks, quicksteps, guard, counters, grabs, paired Heat Actions, Heat, effects and style-owned audio. The player build retains vanilla bat/club, blade and knife profiles and supported bat, katana and knife Heat Actions. Experimental custom-object content and voice packs are excluded.

## Downloads

Use the named B42 ZIP for local installation or the Workshop ZIP for upload preparation. The mod metadata and package filenames use version 1.0.0 (v1). GitHub's automatic Source code archives contain developer material and are not player packages. Server and clients need matching framework and add-on versions.

[Workshop guide](https://github.com/SKYN1K/ProjectYakuza/blob/main/docs/WORKSHOP.md) · [Controls](https://github.com/SKYN1K/ProjectYakuza/blob/main/combat/ProjectYakuza/docs/CONTROLS.md) · [Validation coverage](https://github.com/SKYN1K/ProjectYakuza/blob/main/combat/ProjectYakuza/docs/VALIDATION.md)
