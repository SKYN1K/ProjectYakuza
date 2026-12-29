# Akira Nishikiyama for Project Yakuza

This Build 42 add-on gives your survivor the Nishikiyama Fighting style. It uses the survivor's existing appearance and equipment. It needs Project Yakuza with API 3.

## Installation

1. Close the game and place the `ProjectYakuzaNishikiyama` folder in the Zomboid mods folder. Check for `mods/ProjectYakuzaNishikiyama/42/mod.info`.
2. Enable **Project Yakuza** and **Project Yakuza - Akira Nishikiyama** for your world.
3. Hold **Z** and select the bottom settings slot. Assign **Nishikiyama Fighting** to a wheel slot. Hold Z again to equip it.

## Controls

These are the default Project Yakuza bindings. Remapped keys follow the base mod.

| Input | Action |
| --- | --- |
| Hold right mouse and click left mouse | Rush attack. Click again to continue the rush. |
| Middle mouse while aiming | Heavy attack. During a rush this selects a finisher for the current strike. |
| Middle mouse again | Second finisher after light 1 or light 3. Buffer this input during the first finisher. |
| Change aim after a light and click left mouse | Turn left for an intercept, right for an overhand, or behind for a back kick. |
| Space and direction, then light | Quickstep and evasive attack. |
| Run for at least 0.65 seconds, then light or heavy | Running attack. The base mod chooses a light variant. Heavy selects the tackle. |
| Aim at a prone target and attack | Ground strike. |
| X / Q | Guard / taunt. |
| G, then left mouse or G | Grab, then strike or throw. |
| Middle mouse while holding a target | Use the Heat Action named in the prompt. Clear space is required for the whole motion. |

## Rushes and finishers

Nishikiyama has a four-hit rush. The first branch uses the alternate two-hit sequence. After two lights, heavy gives a jumping knee. After three, press heavy twice for both kicks of the counter. After four, heavy gives the power strike.

The best tested spacing is **0.76 to 0.90 tile** between the two actor origins. Start around 0.82 tile. A knocked-back or moving target can leave reach. A wall, obstruction or another target can also change the result.

## Heat and gears

The HUD uses Majima's orange health strip and three blue Heat rows. The style icon area stays empty. A red strip briefly shows the health lost to recent hits.

The segmented gauge uses the supplied three 7,000-point bands. Gear 2 starts at one filled segment and Gear 3 at two. Full Heat unlocks the Running Tackle. The selected name appears under the native Heat prompt. If there is no room, the selector tries the next move and hides the prompt if none fits.

| Heat held | Heat Action | Cost in segments |
| --- | --- | --- |
| Below one segment | No Heat Action | — |
| One segment | Rising Uppercut | 1 |
| Two segments | Counter Throw | 2 |
| Three full segments | Running Tackle | 2 |

Rising Uppercut adapts Nishikiyama's left strike in the supplied three-person partner scene. The player and target run together without Kiryu's simultaneous punch. Counter Throw and Running Tackle use the supplied paired combat commands. Their Heat triggers and two-segment prices are add-on balance choices.

Nishikiyama's Heat glows red. After six idle seconds the unfinished segment drains at 1,800 of 21,000 points per second. Full segments stay available until spent. Project Yakuza keeps the Heat percentage when you switch styles. Attack speed scales from 1.00 to 1.15 as Heat fills.

Nishikiyama was an NPC in the supplied command data. The add-on gives him player controls, a three-segment Heat gauge and the framework's grab strikes and throws. Ordinary damage uses 0.30 plus 0.03 times the source hit amount. Successful hits generate 15 gauge percentage points per point of PZ damage, with a two-damage cap.

The paired motions keep planted feet near the floor. Counter Throw and Rising Uppercut still lift the target during the throw and flip. The timing, contact points and Heat costs are unchanged.

## Battle music

Battle music is optional. To use your own local recording, put it at the path in [the music script](../optional-music/42/media/scripts/ProjectYakuza_Nishikiyama_Music.txt) and merge `optional-music/42` into the installed add-on’s `42` folder. The loop timing is specific to the original recording. Use Project Yakuza’s music controls to choose a playlist or stop playback.

## Source coverage

Nishikiyama Fighting uses BTL/E_NSK and the four sway clips. The get-up punch used after a backward step starts at source frame 16, after the inverted roll.

The 232 player Heat records contain one match for the companion identity, a60410_hact_nishiki. The two-player adaptation covers source frames 110 through 214. Contact at source frame 143 becomes clip frame 33, or 1.10 seconds. The source requests Gear 2, 500 damage and a 100-point scene debit, represented by one stock in the mod.

Three other named story scenes, h23271_nishiki_help_hact, h23281_nishiki_bin_hact and its 01 variant, do not contain a damaging strike delivered by Nishikiyama. They are excluded. The paired Counter Throw uses the receiving track's amount of 30 at frame 25. The tackle has a reaction cue at frame 16 with no damage amount, so the add-on assigns 30. Paired damage uses the source amount divided by 100 as a PZ multiplier.

The add-on does not change installed profiles, include the base mod, replace player models or install a particle system.
