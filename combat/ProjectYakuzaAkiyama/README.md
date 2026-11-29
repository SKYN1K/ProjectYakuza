# Project Yakuza - Akiyama (Yakuza 5)

Version 1.2.14. Mod ID: ProjectYakuzaAkiyama. Requires ProjectYakuza 1.2.14 or newer. Enable both mods, then hold Z and assign Akiyama through the wheel's bottom settings slot. Multiplayer peers and the server need matching versions of both mods.

The style includes eight rush kicks, four finisher branches with double and reverse kicks, a third finisher after the fourth branch, a neutral launcher, an original jump-in and three further aerial kicks and an aerial ender, a ground kick, quicksteps and their attacks, three running kicks, a running-heavy knee, guards, stance entry and standing/crouched taunts. Original limb poses and source playback speed remain; post-contact cancel windows and native blends handle chained attacks. Entry runs at 0.7 times source speed. The complete add-on has 104 native clips, including its paired grab and enemy-reaction assets.

Heavy launches a standing target. Light advances the owned Air Strike chain; Heavy selects its ender. The 1.4-second refreshable input window has an absolute six-second limit. Interruption, timeout, death and style changes release captured AI/movement flags. Original Y5 common-enemy motions supply the rise, airborne hits and landing. Root-only offsets join their heights without changing floor Z or navigation layers. Native collision, range and target limits still apply; supplemental aerial damage requires server ownership. Launch and aerial aura turn red, and the launcher leg leaves a longer red line trail.

Grabs use original Y5 Akiyama lapel kicks and throw with original paired victim clips and common Y5 hold/walk/release motions. Two original hits repeat while holding; the third source hit ends the hold and is excluded. The core supplies ownership, phase timing, cleanup and bounded spacing. Numeric pair alignment is collision-safe rather than exact hand-surface pinning.

Taunts require a nearby pursuing threat and attract eligible nearby zombies. A living grounded target within three tiles and a clear path selects the original crouched taunt. Shared core targeting and threat rules apply. The add-on does not register cinematic Heat Actions or Extreme Heat.

The HUD uses original Y5 gauge textures, a long main Heat section and six smaller slanted sections with animated cyan fire and native italic Str/Fcs/Spr labels. These display the existing three logical stocks. The calibrated base size is another 10 percent smaller and the health strip is longer. Shared scaling and viewport fitting apply. Inventory windows draw over the pinned HUD. Original artwork remains: no larger matching emblem was found in the supplied Y5 archives, so its native 44-pixel crop is drawn with less enlargement and pixel-aligned bounds. Regular aura, limb trails and impact bursts are blue; launch and aerial aura remain red. No voice pack or CVF dependency is included.

Original Y5 Akiyama running and common sprint motions use PZ's native elapsed-time travel tracks and exact selector speeds, retaining fatigue and injury fallbacks. Custom poses remain selected during corners and slower sprint blends. Running attacks require 650 milliseconds of sustained running. Original source-frame progress events drive their collision-checked half-tile forward step. The right-running kick trail follows its actual striking left leg. Grab hits retain their source tails while fading into hold over 280 milliseconds; paired spacing follows that same return interval.

Speed Star and Affected Fight use the supplied original MP3s without re-encoding. The style preview is the supplied portrait reduced to 512 by 288; its selector icon is an approved crop of original Y5 UI artwork. Asset provenance and meaningful offline checks are in docs. Offline tests cover native importing, selectors, source preservation, actual blend poses, Kahlua combat lifecycle and MP authority. Final visual appearance and real network latency require in-game confirmation. PZ was not launched during validation.

Version 1.2.9 also reduces attack/grab damage by 10 percent, matches Dragon quickstep duration/distance, permits early buffered aerial entry and keeps fallen victims prone through a native recovery delay. Both supplied battle themes participate in automatic combat music.

Heavy-impact sounds use original Akiyama special-kick cues. The old fight-finishing impact pool is excluded.

Bat, knife and blade profiles use original Y5 weapon motions from Akiyama's battle archive and the original common bat idle. Each has three light swings, a heavy, aiming/strafe stance, entry and four guard phases. Existing vanilla item mappings and native item damage apply. Weapon impacts and blood anchor to the victim, with blue smoke on the wielding arm. The complete network catalog has 83 owner playback definitions.

The HUD has a small scaled rightward offset and remains behind inventory. Run/sprint startup uses an 80 ms independent-clock blend; native travel speed remains.

The neutral heavy launcher requires one full main Heat bar and consumes it once. Each of the six smaller HUD blocks represents one third of a main bar. Existing `heatStocks` action costs accept fractional main-bar units: `2/3` spends two small blocks, and `4/3` spends one main bar plus one small block. This add-on currently supplies Air Strike and grab attacks, without cinematic Heat Actions.
