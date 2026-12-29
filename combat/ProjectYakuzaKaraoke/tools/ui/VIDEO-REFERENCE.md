# Performance reference

Visual reference supplied by the user: [Yakuza 0 karaoke video](https://www.youtube.com/watch?v=E-6OrS1kHso). A local silent, video-only copy was inspected at 1920 × 1080 / approximately 60 fps. No song audio was downloaded. The source remains a visual reference; its note charts and lyrics were not transcribed.

The renderer combines these observations with the original atlas regions and component geometry documented in [SBB-LAYOUT.md](SBB-LAYOUT.md). Coordinates below are normalized to the original 1280 × 720 canvas. This distinguishes measured appearance from the adaptation needed for the addon's existing charts.

## Direct observations

| Reference time | Observation |
| --- | --- |
| 00:50 | Lead-vocal rails occupy y=480 and y=630, starting around x=113. A cyan music-note cursor moves over the active row. Successful prompts become tilted microphones. Pink rings, a white core and the original GREAT lettering appear around the hit position. |
| 00:54–00:59 | Rails recycle in place: the upper row finishes, the lower row becomes active, the completed upper row clears, and a new upcoming row appears in its slot. The active row does not move back to the top after every phrase. |
| 05:00 | Baka Mitai briefly has an extra instrumental guide at y=330 above the two vocal rows. This is a song-specific scripted transition, rather than evidence that every lead-vocal phrase always uses three rows. |
| 05:19 and 07:20 | Sustains use a blue bar with the Hold label inside it. Prompts occur at both ends. The cursor settles onto the rail during a sustain and rises between separate prompts. |
| 09:35 | Interjections occupy three slots at y=330, 480 and 630. Their swept rail and music-note cursor are magenta. Completed prompts become clapping hands, maracas, megaphones or a tambourine. A hold remains blue inside the magenta row. |
| 11:30 and 13:40 | The same three-row interjection composition is used across the remaining support songs. |

The rail ends depend on each phrase rather than sharing a fixed right edge. Judgments sit close above the hit point and can overlap during quick sequences. The full-body kappa uses a normal expression during the early sequence and a celebratory expression after sustained success.

A before/after comparison at 09:29 and 09:35 establishes that the reference's left arrow becomes a maraca, down becomes clapping hands, and right becomes a tambourine. At 09:29 an extra instrumental guide also appears above the three upcoming lyric rows. Those scripted guides are separate from the addon's regular two/three-row cycle.

Finite diagnostic stills were saved outside the mod under `PY-checks-20261227/Karaoke/video-reference/hud-frames`, including `ref-0050.png`, `ref-0055.png`, `ref-0300.png`, `ref-0319.png`, `ref-0440.png`, `ref-0575.png`, `ref-0690.png`, `ref-0820.png` and `transition-54-59.png`. They are review material, not runtime assets.

## Renderer adaptation

- Lead songs use two fixed row slots; the three support songs use three. The existing chart page selects its slot cyclically. Completed rows remain briefly, fade, and are reused for upcoming pages.
- The existing chart determines horizontal timing and rail length. The rail ends half a beat after the last prompt or hold end, bounded by the chart page. No protected reference rhythm was reconstructed.
- Cursor bounce follows the interval between existing chart prompts and pauses during a hold. Blue and magenta cursor/rail regions come from the original atlas.
- Successful lead notes use the original microphone. The addon's support lanes use clap, maraca, tambourine and megaphone sprites in S D J L / X A Y B order. This mapping is adapted to its percussion bindings: clap, maraca, tambourine and snare respectively. The original source bank's selected percussion cues do not include a megaphone cue, so the fourth lane retains that original visual with snare feedback. An active hold shows its completed start marker while preserving the endpoint prompt until release.
- Hit effects use the original SBB group 21 textures and scale/color endpoints. Their frame units are interpreted at the reference's approximately 60 fps cadence. The addon stores effect timestamps in the panel without changing chart results or scoring.
- Kappa component positions follow the original SBB assembly. Its beat bob and the twelve-hit celebration threshold are adaptations; the native game's complete animation controller was not imported.
- Lyrics come only from the user's local LRC files. Current and upcoming text uses the original row positions and a timestamp-based color sweep. The addon's font rasterization and line timing therefore depend on those files and the Zomboid font setting.
- Temporary instrumental guides and song-specific original phrase events are not reconstructed. Count-in uses the imported original title artwork.

## Keyboard and controller prompts

The user explicitly requested square PC keys with the rest of the supplied video's presentation, then requested round prompts when a gamepad is connected. Accordingly, keyboard play uses the original PC key-shell and font atlases with S D J L. Connected Xbox pads use the original X A Y B face sprites; PlayStation pads use square, cross, triangle and circle. Both follow the same four lane positions and existing chart. These are original common-UI sprites from the local game installation, not recreated icons.

Missing or unready artwork falls back to readable native shapes and text. Off-screen previews replay the actual Lua draw calls and help check composition; they are not screenshots of a running Zomboid session.
