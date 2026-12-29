# Original karaoke sound effects

From the `ProjectYakuzaKaraoke` addon directory, run with Python and an existing `vgmstream-cli` executable:

```powershell
python tools/audio/import_sfx.py 'D:\Yakuza 0' --decoder 'C:\path\to\vgmstream-cli.exe'
```

The importer reads the local game's `media/data/soundpar/sound.par`, selects
`4a17.acb` (`minig_karaoke`), and imports only 18 named nonmusical percussion/UI
effects into `42/media/sound/PYKaraokeSFX`. `--output` overrides that directory.
It never changes the installation. Song audio, vocals, phone sounds, result
count sounds and result jingles are outside the explicit whitelist.

Each selected HCA header must explicitly declare cipher type 0 before decoding.
The importer refuses encrypted or unrecognized headers. No keys are accepted.
The source bank's gain is 0.8; exported PCM has no gain, filtering, resampling
or synthesis applied. All outputs are mono PCM16 at the original rate.

| Original cue | Cue ID | AWB ID | Duration (s) | Rate |
|---|---:|---:|---:|---:|
| hand01 | 3 | 2 | 0.228406 | 32000 |
| hand02 | 4 | 3 | 0.222594 | 32000 |
| hand_long | 5 | 4 | 1.987906 | 32000 |
| mar_single01 | 6 | 15 | 0.215781 | 32000 |
| mar_single02 | 7 | 16 | 0.250969 | 32000 |
| mar_long01 | 8 | 14 | 1.100281 | 32000 |
| tamb_long01 | 9 | 19 | 1.185188 | 32000 |
| tamb_long02 | 10 | 20 | 1.138406 | 32000 |
| tamb_single01 | 11 | 21 | 0.500813 | 32000 |
| tamb_single02 | 12 | 22 | 0.497594 | 32000 |
| snea_long | 20 | 17 | 2.002656 | 32000 |
| snea_single01 | 24 | 18 | 0.263125 | 32000 |
| menu_cancel | 18 | 8 | 0.272917 | 48000 |
| menu_select | 21 | 13 | 0.153229 | 48000 |
| menu_decide | 22 | 9 | 0.666000 | 48000 |
| karaoke_ui_jacket_in | 25 | 10 | 0.168750 | 48000 |
| karaoke_ui_ld_out | 26 | 11 | 0.077083 | 48000 |
| karaoke_ui_result_stamp | 27 | 12 | 2.197146 | 48000 |

The five long effects retain their source attack and full decoded waveform.
Their standard RIFF `smpl` chunks contain one forward, infinite loop. Source
intervals below are `[start, end)` in samples; the WAV chunk stores `end - 1`
as required by that format. Adding metadata leaves every PCM byte unchanged.

| Cue | Loop start | Loop end (exclusive) |
|---|---:|---:|
| hand_long | 14996 | 63433 |
| mar_long01 | 2626 | 35037 |
| tamb_long01 | 7569 | 37755 |
| tamb_long02 | 5983 | 36257 |
| snea_long | 17947 | 63885 |

The bank assigns the hand, maraca and tambourine long synths to
`karaoke_se_loop_limit`; the snare long synth has no named voice-limit group.
The cue sequences contain one track and no button/lane labels or AISAC
selection mappings. The addon's S/D/J/L-to-clap/maraca/tambourine/snare
assignment is an adaptation, not a verified original mapping. There is no named miss cue
in this bank, so none is invented or substituted.

`source-manifest.json` records source archive, bank, decoder, HCA, WAV and PCM
SHA-256 hashes, exact sample counts, cue identities, and loop intervals.
Validation independently decoded each isolated HCA waveform and confirmed
that all 18 imported WAV PCM streams match exactly, all recorded hashes match,
and the five RIFF loop intervals equal their original HCA loop intervals.
Runtime UI volume and stopping playback on release/pause/exit are handled by
the Lua integration; the importer does not implement gameplay behavior.
