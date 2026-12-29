# Mid-song sequence timing

The add-on starts the song clock with audio playback, after the count-in. The screen begins fading 500 ms before the cue. At the cue the camera cuts to the survivor on a temporary set, or to an available user video for slots 4–6. After the listed interval the stage returns. The input latency setting affects note judgement and lyrics independently of the camera.

| Song | Cue from audio start | Duration | Set in Project Yakuza | Source sequence family |
| --- | ---: | ---: | --- | --- |
| Baka Mitai | 1:05.000 | 53.67 s | Oak lounge, recessed bar and bottle | m53020 / m53021 |
| Judgement | 0:59.600 | 44.33 s | Brick room, red guitar and drums | m53000 / m53001 / m53002 |
| 24-Hour Cinderella | 1:11.900 | 36.67 s | Indigo arcade dance floor | m53010 |
| Heartbreak Mermaid | 1:04.400 | ~40.80 s | Beach mural, rattan chair and blue lights | pM53040 / pM53041 |
| x3 Shine | 0:56.833 | ~37.87 s | Gallery backdrop and black guitar | pM53030 / pM53031 |
| Rouge of Love | 1:27.533 | ~47.70 s | Crimson lounge with wall lamps | pM53050 / pM53051 |

## What controls the original timing

In the local Windows build of Yakuza 0, the karaoke module in `media/data/module/w64/cima_minigame_release_retail.dll` looks up both the performer and song. The scene table at relative virtual address `0x1f8580` maps each combination to a sequence. The song names at `0x1f85c8` supply the index order for the millisecond cues at `0x15f7d8`. The crossing tests at `0x2f920` and `0x36c7b` use the cue minus 500 ms. The latter also has character and state checks.

The loader at `0x2f4a8` distinguishes the two kinds of sequence by the name prefix. The in-engine bundles in `media/data/hact.par` have a common timeline and camera tracks. The 30 fps timing headers give 1610, 1330 and 1100 frame intervals for the first three rows above. The other three use descriptors in `media/data/minigame/karaoke_e.par` paired with movie variants under `media/data/movie_w64`. Each pair represents alternative performances of a song. Movie lengths above are estimates based on video packet counts at nominal 30 fps.

These are static file observations. The add-on treats the early crossing as a transition cue and gives every survivor one scene per song. The full album recordings can differ in arrangement from the shorter game versions. Camera cuts, gestures, sets and lighting are original to this add-on. No original camera tracks, character animations or movie files were ported.

### Build and timing checks

The inspected module has SHA-256 `093060ab57711a6fb6c082cee25c7dcac4b600a62589f221641fc0f9fbfef17c`. Addresses above refer to that build. In all six 3D bundles, the camera header at offset `0x20` gives 30 fps and one more sample than the final frame number in `cmn.bin` at `0x0c`. Dividing that final number by 30 gives the elapsed time. The movie durations use 1,224, 1,136 and 1,431 video packets respectively. The exact transition effect and any additional eligibility rules in the running game remain unverified.

## Karaoke interface

REA found the karaoke UI, menu, scoring and results class names in the same Windows module at file offsets `0x15f900` through `0x15f940`. In `media/data/2dpar/ui_e.par`, the packed `pjcm_mg_karaoke.sbb` starts at `0x1970000`. The two dimensions at offsets `0x52` and `0x54` in the unpacked layout give a 1280 × 720 reference frame. The archive's SHA-256 is `1b6c1061c190a191738468b9f51fc1786dc4c5cf22b4a36bd63e44f9af2c2ba9`.

The layout supports a wide timing track and an upper-right reaction area. Native PC key glyphs and controller icons come from `sprite_c.par`; timing and row transitions were also compared with the [user's video reference](https://www.youtube.com/watch?v=E-6OrS1kHso), downloaded as video only. DDS textures are decoded to RGBA PNG, existing native PNGs are copied exactly, and selected standalone sprites are cropped without resampling. [The import manifest](42/media/textures/PYKaraoke/source-manifest.json) records the source archives, member names, dimensions and file hashes; [the importer](tools/ui/README.md) can reproduce the conversion.

[KaraokeAssets.lua](42/media/lua/client/ProjectYakuza/KaraokeAssets.lua) maps the imported sprite regions. [KaraokeMenu.lua](42/media/lua/client/ProjectYakuza/KaraokeMenu.lua) reproduces the original CD-sleeve song and results screens using measured SBB positions, pivots, colors and texture coordinates. [KaraokeUI.lua](42/media/lua/client/ProjectYakuza/KaraokeUI.lua) follows the reference's cycling phrase rails, music-note cursors, hold bars, success markers, overlapping hit feedback and full-body kappa. The intro uses the original song-title artwork. See [layout evidence](tools/ui/SBB-LAYOUT.md) for the source measurements and visual references.

These are Lua renderers using Zomboid's UI API, not an SBB interpreter. The original runtime animation easing and menu fonts are not reproduced exactly. Menu text uses Zomboid's fonts, while S D J L legends use the original PC key glyphs with a Zomboid-text fallback. The mod's input chart, scoring and six-song availability remain its own. K stays available to Viewpoint. Lyric rendering uses only locally supplied LRC lines.

[KaraokeInput.lua](42/media/lua/client/ProjectYakuza/KaraokeInput.lua) polls the installed PZ 42 `JoypadButton` enums, claims UI focus while open, and restores it on exit. Keyboard prompts are square; connected-controller prompts use the original round Xbox or PlayStation faces. Button edges and per-device held states prevent repeated polls or mixed inputs from duplicating hits or releasing another device's held note. [KaraokeAudio.lua](42/media/lua/client/ProjectYakuza/KaraokeAudio.lua) routes successful input feedback and menu actions to 18 original percussion/UI cues, using five source loop intervals. The four-lane instrument mapping is an adaptation; it was not established by the original sound bank.

## Implementation

* [KaraokeCutaway.lua](42/media/lua/client/ProjectYakuza/KaraokeCutaway.lua) schedules the transition, poses and optional video. It uses absolute song time so dropped frames do not accumulate drift.
* [KaraokeSets.lua](42/media/lua/client/ProjectYakuza/KaraokeSets.lua) temporarily hides tagged stage pieces and adds Zomboid scenery and lights. Clearing the set restores the stage.
* [KaraokeScenes.lua](42/media/lua/client/ProjectYakuza/KaraokeScenes.lua) directs Viewpoint. The three shot lists adapt to scene length and available space.
* [KaraokeVideo.lua](42/media/lua/client/ProjectYakuza/KaraokeVideo.lua) requests an optional silent cache through Viewpoint. A missing or unreadable cache selects the survivor set at the current song position.
