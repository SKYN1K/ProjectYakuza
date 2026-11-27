# Project Yakuza - Akiyama (Yakuza 5)

Version 1.2.6. Mod ID: ProjectYakuzaAkiyama. Required mod: ProjectYakuza 1.2.4 or newer. This optional style ships in the main Project Yakuza download and has its own checkbox in PZ's Mods list.

Enable both mods. Hold Z, open the wheel's bottom settings slot, assign Akiyama (Yakuza 5) to a style slot and select that slot. The add-on uses the existing configurable Project Yakuza controls. Every multiplayer peer and the server need both mods enabled with matching versions.

The move set uses 53 original supplied Yakuza 5 motions: an eight-kick light chain, four finisher branches with double and reverse kicks and a third finisher after the fourth branch, a neutral launcher, four aerial followups and an aerial ender, a floor kick, four quicksteps and quickstep attacks, three running kicks, guard phases, stance, entry, standing and crouched taunts. All source frames retain their original order at 30 fps. Running Heavy uses his original running-knee motion with a separate heavy move ID, stronger damage and a finisher reaction.

Double finishers can be queued while the first finisher plays and begin after its native completion. No unverified early pose handoff is added.

Use Heavy from an idle aiming stance to launch a standing target. A confirmed hit opens the aerial chain while the owned target remains nearby. Light advances through four aerial kicks and the ending kick; Heavy selects the aerial ender. Followups refresh a 1.4-second input window within an absolute six-second limit. Ending, interruption, timeout, death and style changes release the victim's captured movement and AI flags. Relaunching is bounded by a landing cooldown. Aerial supplemental damage requires the server's owned active window.

Air Strike is an animation adaptation to PZ's combat system. Supplied victim motions provide visible lift above the ground plane. Floor Z, navigation layers and ragdoll physics are unchanged. Native collisions, target range and the existing three-target cap still govern hits. Source MEP attack windows supply collision timing where present; otherwise the original foot trajectory supplies a documented contact calibration. This does not reproduce Yakuza 5's collision system or every upgrade/branch.

The add-on does not register cinematic Heat Actions, Extreme Heat, new weapon profiles or a voice pack. Grabs reuse the shared core unarmed grab set and its original clips. It has no CVF dependency. Its source motions and provenance are independent of Dragon of Dojima, whose behavior remains configured by the core style. Disabling the add-on removes Akiyama's registration on the next load.

Taunt while aiming near a living grounded enemy within three tiles and a clear path to use the crouched taunt. Otherwise the regular taunt plays. It uses the original P_AKI_provoke_down motion and the core contextual-taunt framework. CombatCrouchedTaunt is a separate voice entry. Optional CVF hooks cover Akiyama's other move roles using the selected character's recordings; no recordings or separate voice packs are included or changed.

Asset provenance is in docs/akiyama-y5-assets.json. Validation uses the game's native animation importer and selectors, Kahlua production-code fixtures and archive/install byte checks. Offline validation does not establish live animation appearance, gameplay balance or network latency. Project Zomboid was not launched.

The style preview uses the supplied Akiyama portrait, downsampled to 512×288 and encoded as a lossless 8-bit RGB PNG. Its hashes and conversion settings are in docs/akiyama-preview.json.

Speed Star is the battle theme, using the supplied original MP3 audio without re-encoding. The selector portrait is an approved crop of original Yakuza 5 UI artwork. Provenance is in docs/speed-star-audio.json and docs/akiyama-icon.json.

Version 1.2.2 adds a Yakuza 5 gauge HUD provider, native-clock limb coatings and bounded inertial smoke/sparks, combat sounds and Heat aura. Attacks retain original speed and use earlier queued post-contact handoffs; stance entry runs at 0.7×. Original frames and native collision fractions are preserved.

Version 1.2.3 corrects non-aiming running Heavy, queued-selector RMB stance and first-swing resets after style changes. Original-speed attacks use tighter queued handoffs and upward-only floor support. Trails and Heat aura are light blue. The compact Yakuza 5 HUD shares the core HUD anchor. Affected Fight is the second playlist track.

Version 1.2.4 adds original Yakuza 5 damage/stagger animations and 21 original combat sound waveforms. Queued grounded light attacks hand off one source frame after contact at original speed. The HUD is 25 percent larger and includes nine small Heat progress bars; Heat gain and costs are unchanged. Released particles are denser but bounded.

Version 1.2.5 resizes the emblem, gauges and labels to occupy approximately Dragon’s HUD area, using identical health-bar and cooldown positions and the shared user-scale/viewport fit.

Version 1.2.6 uses a compact Y5 reference layout at 85 percent scale, measured finisher handoffs, stationary unlocked combat idle, guarded native flinch/launcher fixes and larger drifting particles. Original clips and speeds remain unchanged. Run build_akiyama_handoffs.py after rebuilding the original base assets and numeric effect samples. Then run build_akiyama_air_height.py in Blender for the authorized victim-root rise/hold/landing adaptation.
