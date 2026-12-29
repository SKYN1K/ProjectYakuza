# Original karaoke layout evidence

These observations come from the local English Yakuza 0 PC archive
`media/data/2dpar/ui_e.par`, SHA-256
`1b6c1061c190a191738468b9f51fc1786dc4c5cf22b4a36bd63e44f9af2c2ba9`.
The importer can preserve its karaoke SBB files with `--raw`.

| Extracted SBB | SHA-256 |
| --- | --- |
| `pjcm_mg_karaoke_menu.sbb` | `189cc8e022d0532c6469873b043d46069b1641273fbada745ac371ac8783c646` |
| `pjcm_mg_karaoke.sbb` | `d4a9bef31d0e8c11abdca746fabfb4aec11c7ab2e7b40915155de6b5be5f7783` |
| `pjcm_mg_karaoke_result.sbb` | `a39c51af74721ed778407bf0504a10ae6a2369768a25e610bc75ed36f4e05510` |

The SBB files have a `SURB` header and big-endian fields. The reference canvas
is 1280 by 720 (16-bit dimensions at offsets `0x52`, `0x54`). A normalized
four-float UV table is addressed by `0x18`, with its count at `0x24`.
The animation-group count is at `0x28`; the group table pointer is at `0x98`.
Groups have 144-byte records containing a root pointer and state count at
byte 5. Nodes link child and sibling pointers, an ID, flags, and a pixel pivot.
Ordinary nodes have 68-byte headers, then 16 channels of 16 bytes per state.
Some text nodes have an extended header. Coordinates below are derived by
composing parent transforms and pivots, not by treating every stored word as
a float: animated channels contain pointers to curves.

The menu has 39 UVs and 11 groups. The performance layout has 188 UVs and 31
groups. The source includes older unused character artwork; the green kappa
uses performance groups 10–12, not the earlier grey character groups.

## Song selection

All rectangles below are x, y, width, height in the 1280×720 canvas.

| Element | Stable rectangle or position | Source detail |
| --- | --- | --- |
| CD sleeve | 318, 54.3, 644, 583.8 | Group 1 root at 640,342, scale .7; node `0x10001` at file `0x1e34`; pivot 460,417; local y 6; native 920×834 |
| Right half-disc | 920, 79.5, 265, 525 | Group 0 stable state 2 root 902,342; child at local 18,0; pivot 0,262.5 |
| Song table fill | 367,195,546,229.6 | Group 2; pink RGBA `ffdbe6ff` |
| Song table header | 365.6,193.2,548.8,22.4 | Dark RGBA `282828ff` |
| Song rows | Centers y 235,278,320,362,404 | Five visible rows; title anchors around x422, score anchors x711 |
| Song selection | 546×42, centered on chosen row | Group 4; border 553×46.9, RGBA `ff6be6ff` |
| Difficulty fills | 367,452,273,62.3 and 639,452,273,62.3 | Blue `a2e6ffff`, cream `ffe9beff` |
| Difficulty choices | Centers 502,496 and 778,496 | Choice 270×36; border 280×46 |
| Selected disc label | 976,293.6,191.2,100.8 | Native 239×126, scale .8, pivot 0,63 |

The original menu exposes five rows and a separate difficulty selection. The
addon's six songs therefore need a scrolling five-row window. The song and
score text are populated at runtime; several old heading UV regions in the
English atlas are blank. Their native text content and font selection cannot
be recovered from these SBB files alone.

Exact source rectangles:

- `2d_k2_karaoke_disc01`: 12,20,920,834.
- `2d_k2_karaoke_disc02`: 8,1,400,794.
- `2d_k2_karaoke_label`, UVs 33–38: Cinderella 2,-1,252,134;
  Judgement 261,0,252,134; Rouge 2,142,252,134; Bakamitai 261,143,252,134;
  x3 Shine 3,287,252,134; Mermaid 261,286,252,134. Values just outside the
  atlas edge require clipping or the original sampler's edge behavior.

## Performance

### PC keyboard prompts

The karaoke SBB also contains round controller templates. The PC port's square
keyboard prompts come from the separate global `media/data/2dpar/sprite_c.par`
archive. The importer now preserves the original PNG bytes for
`2d_cf_keyglyphs64.png` (512×512) and `2d_cf_keyfont64.png` (512×1024), recording
the archive hash and each PNG hash in `source-manifest.json` under `pc_source`,
`pc_sha256`, and `native_pngs`.

The square key background occupies 0,0,64,64 in `2d_cf_keyglyphs64`. It has a
black face, gray top shine and muted gold rounded-square rim. In `keyfont64`,
ASCII characters start at space in a 16-column grid of 32×64 cells. The
addon's bindings use S 96,192,32,64; D 128,128,32,64; J 320,128,32,64;
L 384,128,32,64. These are original PC keyboard assets, independent of the
round controller-note regions listed below.

### Karaoke layout templates

Track positions are set by game code: the lane, pointer, note and judgment
templates have zero root positions in the SBB. Their screen coordinates must
be checked against the running game or visual reference. The SBB does establish:

- Note socket: 43×43 outer layer at opacity 200/255, 38×38 inner layer.
- Lane: 15 pixels high. On `2d_jm_mg_karaoke`, cap 604,148,9,15 and fill
  613,148,1,15. The swept blue segment uses `2d_jm_karaoke_01` cap
  238,6,9,15 and fill 247,6,1,15.
- Moving pointer: rises 150 pixels above the lane; 13-pixel outer shaft,
  11-pixel inner shaft, musical-note medallion centered 16 pixels above the lane.
  The blue outer shaft tint is `0e1d56ff`, inner `96ebfaff`, glow `2be6faff`.
- Hold bar: source cap 187,244,21,41; fill 185,244,1,41 on
  `2d_jm_karaoke_01`, rendered at .5 scale, hence 20.5 pixels high.
- Completed-note microphone: UV146 is 578,4,57,125 on
  `2d_jm_karaoke_01`. Its effective scale is .552 with 35-degree rotation.
  The exact standalone `mic_complete.png` crop exists for rotated rendering.
- English judgment UVs on `2d_jm_karaoke_01`: GREAT 5,102,126,29;
  GOOD 16,138,103,29; BAD 28,172,76,29; MISTAKE 4,208,126,29.

Normal green kappa group 11 starts at 1114,156, with a body animation starting
at local y91. Its initial-frame assembled parts are:

| Part | Source rectangle in `2d_jm_karaoke_01` | Initial screen rectangle |
| --- | --- | --- |
| Feet | 761,222,131,81; alternating 892,223,131,81 | 1051.5,251.5,131,81 |
| Microphone arm | 731,306,131,163 | 992.5,108.5,131,163 |
| Torso | 934,13,86,82 | 1076,197,86,82 |
| Head | 650,7,132,133 | 1053,83,132,133 |
| Eyes | 928,176,91,37 | 1067.5,115.5,91,37 |
| Mouth | 661,155,78,58 | 1073,139,78,58 |
| Head plate | 746,153,173,58 | 1031.5,68,173,58 |

The right arm uses source 690,216,71,92, pivot 35.5,46, attached to body
local 22,-35 with a 13.19-degree initial rotation and child offset 12,31.
Rendering follows feet, microphone arm, torso, right arm, head, eyes, mouth,
plate. The original loop animates the body, arm, eye and foot state.

## Results

The results keep the same CD sleeve, at 318,56.1,644,583.8. The result table
is 367,206,546,191.8, pink `ffdbe6ff`, with black header
365.6,204.2,548.8,22.4. Song and difficulty text anchors are 459,248 and
460,291. Red `c6121dff` label tags at x370 have centers y247,290,331 and
size82.8×21. Judgment heading centers are x507.7,624.6,737.3,849.3 at y332.7;
count anchors are around x502.8,621.8,738.7,859.8 at y376.1.

The total-score cream box is 366,464,273,53.2; its red label is centered at
419,485 with size99×21. A lower-right sleeve anchor exists at 794,491 for
the rank stamp. The stamp template is 382×86, scale .7, rotated 15.569 degrees.
Its actual runtime anchoring is inferred from that dedicated anchor.

Rank source rectangles on `2d_karaoke_result02` are Dragon 3,2,382,86;
King 3,90,382,86; Pro 3,178,382,86; Bozo 3,265,382,86; Tone Deaf
3,352,382,86. The importer also produces exact `rank_dragon.png`,
`rank_king.png`, `rank_pro.png`, `rank_bozo.png`, and `rank_tone_deaf.png`
crops for rotated rendering, recording their source rectangles and hashes.
Result judgment sprites on `2d_k2_karaoke_menu01` are GREAT
396,5,121,33; GOOD 524,4,109,33; BAD 636,5,78,33; MISTAKE 512,207,129,33.

These are static layout observations. They do not prove the exact runtime
font, active animation state, sampling/filtering, easing, draw order overrides,
or code-positioned track coordinates. The addon retains its own input chart,
score calculation, and source-appropriate keyboard labels.

## Controller prompts and interjection effects

The original `sprite_c.par` contains `2d_cf_icon_button_xbox.dds` and
`2d_cf_icon_button_ps4.dds`, each 256×256. Both are imported to matching PNG
names. Their 64×64 top-row cells, at x0/64/128/192, are Xbox B/A/X/Y or
PlayStation circle/cross/square/triangle. Each cell already includes its
original dark round face, rim, and colored letter/symbol. These are separate
from the square keyboard textures above.

Performance group3 contains the magenta interjection cursor. On
`2d_jm_karaoke_01`, UV128 is lane cap 211,6,9,15, UV129 is stretch fill
220,6,1,15, UV134 is music face 224,285,38,38, and UV135 is its base
262,284,38,40. Both medallion sprites are white-tinted. Vertical cursor
layers use RGBA `651232ff`, `ff7afaff`, `ff65cdff`, and `ffa5ffcd`; its
40×40 glow uses `ff88ff65`.

Completed interjection instrument sprites on `2d_jm_karaoke_01` are:

| Group | Instrument | UV | Source x,y,w,h |
|---:|---|---:|---|
| 16 | Clapping hands | 140 / 141 | 272,110,86,94 / 371,120,120,89 |
| 17 | Tambourine | 142 | 279,16,106,86 |
| 18 | Maraca | 143 | 204,106,53,122 |
| 19 | Megaphones | 144 / 145 | 387,4,84,110 / 480,4,84,110 |

The instrument templates use half scale and center pivots. Paired sprites
are animation layers. Group18 additionally uses a -40-degree parent rotation
and -2/+22-degree maraca child rotations in its second state.
The importer exports UV143 as the exact 53×122 `maraca_complete.png` crop
for native rotated rendering, with provenance in the texture manifest.

Group21 supplies judgment burst effects, centered on the hit point. Its
first state uses the following source regions on `2d_jm_mg_karaoke`:

| Layer | UV | Source x,y,w,h | Declared size | Scale keys (frame:value) |
|---|---:|---|---|---|
| Pink burst | 95 | 864,0,160,160 | 200×200 | 0:0, 5:.8, 25:1 |
| Pink ring | 10 | 0,88,120,120 | 120×120 | 0:0, 35:1.6 |
| White halo | 9 | 122,88,118,120 | 118×120 | 0:0, 5:0, 25:1 |
| White core | 96 | 775,0,89,89 | 72×72 | 0:0, 5:1, 25:2 |

Burst RGB is `ff1eaa`, with alpha 0/255/200/0 at frames0/5/25/40.
Ring RGB is `ff83e2`, alpha255→0 at frames0→35. The white halo has alpha255
at frames0 and5, then0 at25. The white core has alpha255 at0/5,180 at15,
and0 at25. State1 changes the burst/ring colors to `ffc664`/`ffff00` and
reduces some white-layer alpha. Native curve interpolation data exists;
these are exact endpoint values, not a claim that runtime easing or the
frame-to-seconds conversion has been fully reproduced.
