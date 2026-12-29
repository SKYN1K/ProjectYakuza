# Project Yakuza Karaoke

This single-player add-on uses the active Project Yakuza installation. The local and Workshop versions can each load it. The game places no stages automatically.

## Local setup

Copy `42` and `common` into `Zomboid/mods/ProjectYakuzaKaraoke`. Enable Project Yakuza and the Karaoke add-on. The local song library and Bard animation stay outside the repository. On Windows, open PowerShell in the installed add-on folder, set `$workshop` to your installed Workshop content directory and run the following once. This skips links that already exist.

```powershell
$workshop = 'D:\SteamLibrary\steamapps\workshop\content\108600'
$links = @{
    '42\media\anims_X\Bard' = '3176639185\mods\BardInteractiveMusic\media\anims_X'
    '42\media\sound\PYK_Library' = '3769258022\mods\123\common\media\sound\123\0KaraokeMix\A-Side'
}
foreach ($link in $links.GetEnumerator()) {
    $target = Join-Path $workshop $link.Value
    if (-not (Test-Path -LiteralPath $target -PathType Container)) { throw "Missing $target" }
    if (-not (Test-Path -LiteralPath $link.Key)) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $link.Key) | Out-Null
        New-Item -ItemType Junction -Path $link.Key -Target $target
    }
}
```

Restart the game after changing the local links. Songs need the music library for playback. The electric guitar pose needs the Bard animation.

## Start a song

1. Stand on the middle tile of a clear three-tile row. Keep the three tiles immediately south clear too. Extra space to the south gives the camera and audience room.
2. Run `PYKaraoke.spawn()` in the game's Lua console. The standing microphone, two speaker cabinets and six-tile rug stay in the save. Close the console before playing so it doesn't cover the prompts.
3. Right-click a stage tile and choose **Sing karaoke**, or run `PYKaraoke.sing()` within three tiles. The survivor walks to the mic.
4. Choose a song with Up and Down or the mouse wheel. The original CD-sleeve menu shows five songs at a time and scrolls to the sixth. **V** previews its mid-song scene silently. Switch between Casual and Showtime with Left and Right. **Enter** starts the four-beat count-in over the original song-title artwork. The visible songs, difficulty choices and footer controls are clickable.
5. Press **S D J L** when the moving music-note cursor reaches the matching square keycap. Hold long notes to the far end of their bar. Phrase rails cycle through fixed screen positions, with upcoming notes shown in advance. Left, Down, Up and Right also work in that order. K stays free for Viewpoint's Ground mode. The bracket keys or the timing buttons in the song list shift timing by 10 ms.

Esc goes back to the song list, then leaves the stage. **While paused, Enter resumes and Esc closes karaoke without unpausing the world.** Both actions also have clickable buttons. Best scores are saved per survivor, song and difficulty.

A connected controller automatically switches the prompts to the original round Xbox or PlayStation icons. The four lanes use **X / A / Y / B**, or **Square / Cross / Triangle / Circle** on PlayStation. In the song list, the D-pad selects songs and difficulty, A/Cross starts, X/Square previews, B/Circle leaves, and the bumpers adjust timing. Start pauses or resumes; Back returns to the list. While paused, A/Cross resumes and B/Circle closes karaoke. Disconnecting restores keyboard prompts and releases any held controller note. The addon prefers the survivor's assigned controller, then the first connected pad, without changing the survivor's controller binding.

| Lua console call | Action |
| --- | --- |
| `PYKaraoke.spawn()` | Build a stage under the local player. |
| `PYKaraoke.sing()` | Walk to the nearest mic and open the song list. |
| `PYKaraoke.stop()` | Exit karaoke immediately, including while paused. |
| `PYKaraoke.remove()` | Remove the nearest tagged stage within three tiles. |

## Original karaoke UI

The interface uses karaoke textures imported from the local **Yakuza 0** PC installation. The song menu and results reproduce the original CD-sleeve composition using the game's 1280 × 720 layout data. The playing screen follows the [supplied video reference](https://www.youtube.com/watch?v=E-6OrS1kHso), including cycling phrase rails, music-note cursors, hold prompts, success markers, judgment lettering, full-body kappa and song-title artwork. The imported PNGs are in `42/media/textures/PYKaraoke`. They load directly in Zomboid; no extra add-on is needed. Restart Zomboid after updating the files so cached textures and Lua reload.

The addon keeps its S D J L controls, original timing charts and scoring. Its six-song list scrolls through the original five-row menu. Local LRC files supply the current and upcoming lyric lines; no lyrics are added by the UI. Missing textures fall back to drawn prompts. See the [UI import notes](tools/ui/README.md) to repeat the import and the [original layout evidence](tools/ui/SBB-LAYOUT.md) for measured geometry and its limits.

Original percussion and menu effects are imported from the local game's karaoke bank. Successful taps use clap, maraca, tambourine and snare samples for the four lanes; held notes use the original loop regions and stop on release, pause or exit. This lane-to-instrument assignment is the addon's adaptation. Effects follow Project Yakuza's UI sound volume; song playback follows its music volume. The [sound import notes](tools/audio/README.md) record the exact cues and source hashes.

## The audience and camera

Zombie attacks on the singer are suppressed during the count-in, song and scene preview. Up to 15 nearby walkers within 12 tiles can approach open spots in front of the stage on the same floor and in the same room. Others close to the microphone can stop in place. The mod creates no zombies. **They can attack again as soon as the song or preview ends or you cancel.** The song list and results offer no protection.

The song list shows the camera's status. For cinematic shots, open Viewpoint with **Delete**, select **Addons**, then activate **Project Yakuza Karaoke Camera** if it is inactive. It requests camera and Lua access. The next frame can pick up an add-on activated during a song. Without it, the song runs in your current view. See [KaraokeScenes.lua](42/media/lua/client/ProjectYakuza/KaraokeScenes.lua) and the [camera source and build notes](tools/camera/README.md).

## Mid-song scenes

Each song cuts to an original scene starring your survivor. The set, lights, poses and visible hand props change while the notes continue. You stay in place with your inventory intact. The performer uses a handheld mic. The stand reappears when the performance ends. Older stages automatically swap their tagged directional carpet pieces for a seamless fill when you reach the mic.

For the full set, leave four clear tiles on either side of the singer and two rows behind them. In a tight space the set uses fewer props. **V** in the song list plays just the scene. The preview has no song audio or scoring and returns to the list on its own. Esc ends it early.

The electric guitar pose uses the installed **Bard Interactive Music** animation by Jean Fauquenot, © 2024, under the [MIT license](Bard-LICENSE.txt). A directory junction in `42/media/anims_X/Bard` points to Workshop item `3176639185`'s animation folder. Keep it installed. Its gameplay mod does not need to be enabled. The guitar and mic models are Zomboid's, with hand positions configured in [PYK_PerformanceProps.txt](42/media/scripts/PYK_PerformanceProps.txt).

See [scene times and source notes](SEQUENCING.md). The last three songs also support [optional USM clips you supply](tools/video/README.md). Leave **Project Yakuza Karaoke Video** off unless you have imported clips. All six scenes work without it.

## Local music and optional lyrics

The six full album recordings play through a local Windows junction in `42/media/sound/PYK_Library`. Its target is the installed Workshop item `3769258022` under `mods/123/common/media/sound/123/0KaraokeMix/A-Side`. Keep that library installed at the same path. The mod uses Project Yakuza's music volume. The timing charts and camera moves are original. No game movies, scripted sequences or songs are bundled.

To display your own timed lyrics, put UTF-8 LRC files in `Zomboid/mod_storage/ProjectYakuzaKaraoke`. Use timestamps relative to the full recordings. The player reads the file at the start of each song and accepts timestamps such as `[00:12.50]`. No lyrics are included.

| File | Song |
| --- | --- |
| PYK_01.lrc | Baka Mitai |
| PYK_02.lrc | Judgement |
| PYK_03.lrc | 24-Hour Cinderella |
| PYK_04.lrc | Heartbreak Mermaid |
| PYK_05.lrc | x3 Shine |
| PYK_06.lrc | Rouge of Love |
