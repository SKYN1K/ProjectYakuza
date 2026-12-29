# Player Heat Action catalog

[Heat actions.json](Heat%20actions.json) contains 144 distinct menu names keyed by the exact lowercase player scene names from `fighter/hact.chp`. It covers 110 English completion rows with their scene variants plus nine team scenes. There are 120 gear-2 entries and 24 gear-3 entries.

| Grab | Floor | Wall | Weapon | Prop | Counter | Team | Crowd |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 13 | 12 | 11 | 33 | 32 | 24 | 9 | 10 |

## Evidence and interpretation

The build reads `work/styles/source_heat/{evidence,heat}.json`, reparses the supplied CHP, resolves item and ability rows in the local `bootpar/boot.par`, and compares 142 exact CMN16 timelines from `hact.par` against their saved offsets, hashes and signed values. The checks use zero-based row indices throughout.

- English titles come from `complete_heat.bin_c`. Its Japanese companion matches 83 normalized CHP completion flags directly. For 52 other variants, the scene family, player/target conditions, skills, Japanese labels and control text identify the completion row. This is a semantic join. English and Japanese scenario flags diverge on late Breaker and Slugger rows. `h2120_knock_togetoge` is the least certain identification. The arena fence and rear grab match Essence of Styx, while the older trigger describes a wire fence. Nine team scenes have descriptive English names derived from the characters and synchronized moves. Variant suffixes and menu groups are editorial choices.
- The catalog keeps the original sign tokens from `ability.bin_c` in `sourceControl`. The shorter `control` describes the source trigger in plain English. It does not specify the B42 binding. Held items, equipment carried by the enemy, fixtures, partner, stance and directional requirements are separated into their applicable fields. `itemIds` records the CHP item names and English inventory names where `item.bin_c` supplies them.
- `styles` describes source applicability. The build uses 28 exclusive `exp.bin_c` skill checks, 45 explicit CHP masks and 64 completion groups. The other seven are inferred from the three story allies and four general team triggers. Story and generic team tags describe likely source use. The mod can make these actions available to other styles.
- `sourceGear` converts CHP trigger 33 to a 1-based gear. `gear` also applies English text that specifies a higher requirement. Only Maul changes from the generic second-gear gate to third gear, as required by ability row 379. The original three-hostile trigger is retained. The separate `cost` field uses hundredths of one stock.
- The build walks each Heat event to its named CMN parent. There are 154 player events and one ally event. At frame 164 of `h1495_2p_tougi`, the ally pays 150 and the player pays 100. Five moves contain multiple player charges. The fixed menu price uses the first player debit, and `playerTimelineCost` records their sum. The two values differ for Dragon Back Crush (50/450), both low-table Head Crush variants (100/300), Beast Head Smash (50/250) and third-bar Twin Sticks (25/100). Whether each later debit executes depends on the source sequence. `heatEvents` preserves signed values, source frames and actual role names.
- Two names have no exact CMN member. `h22020_gs_zetsugi_sude` uses the 100 debit of `h3320_kari_soul`. `h2300_throw_window_w` uses the 250 debit of `h2300_throw_window`. Both match the animation converters' aliases. Their original CHP keys and triggers remain separate. `costInferred` is true and the exact-event list is empty for both.
- `enemies` counts primary or required trigger roles, treating CHP role type 5 as secondary. `enemyTracks` counts the complete recorded enemy cast. Aerial Whirl, Flying Fist and Beast Knockout (Front) each animate three enemies with one primary target. The conversion check uses the complete cast and independently checks ally presence.

## Original catalog verification

The original authoring tools and source archives are separate from this repository. The catalog check regenerated the data in memory and required a byte-for-byte match. It passed for the 144 scene keys, all 110 source completion rows, gear and cost ranges, eight groups, unique names, player versus ally accounting and 136 available bulk conversion records. The eight pre-existing paired moves are represented in the catalog despite using separate asset paths. No running world, input binding, network behavior or placement was tested by this catalog check.
