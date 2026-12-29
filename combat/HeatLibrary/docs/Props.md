# Heat Action equipment

**Give test items** is on by default in the Heat Actions menu. Selecting a library move adds any missing usable equipment to your inventory. Turning the option back on supplies the current selection too. The items stay in your inventory after testing. Your style weapon stays equipped. This covers 59 moves using 32 B42 item IDs.

`TestItems.lua` handles those grants. Turning off **Give test items** leaves the scene models enabled. Equipment picked up during a move, enemy weapons and nearby fixtures are excluded from grants.

The shared prop code now lives in Majima under `42/media/lua/client/HeatLibrary`. Automatic actions use equipment you carry. Right-click the item and choose **Ready for Heat** or equip it in your secondary hand. Clear an unrelated offhand item before using a paired move. **Give test items** applies only to manual library selections.

## Identifying placeholders

The menu marks 24 moves with **[Placeholder]**. Hover over the move to see the substitute and the original equipment, even with **Give test items** off. For example, Bowling lists **Basketball [placeholder for bowling ball]**.

New substitutes keep their localized item name with **[Heat placeholder]** appended. The game saves the custom name and the original equipment description in the item's `PYHeatLibraryPlaceholder` mod data. Existing items, including items from earlier versions, keep their names and data. A usable item already in a bag counts toward the required number. If you own one of a pair, only the newly added second item gets the label.

| Original equipment | Inventory placeholder | Moves |
| --- | --- | ---: |
| Brass knuckles | Boxing gloves | 7 |
| Oversized object in Bone Crush | Car battery | 1 |
| Pot of boiling water in Scalding | Pot of ordinary water | 1 |
| Beer crate | Six-pack of beer | 2 |
| Shop sign | Sheet metal | 1 |
| Bowling ball | Basketball | 1 |
| Syringe | Scalpel | 1 |
| Tabletop stove | Blowtorch | 1 |
| Stun gun | Electric sheep shears | 1 |
| Nunchaku | Two short bats | 2 |
| Kali sticks | Two wooden rods | 3 |
| Tonfa | Two nightsticks | 2 |
| Street pole in Dual Stab | Long stick | 1 |

The label depends on what the move requests. A nightstick meets a general one-handed weapon requirement. It gets a label when supplied for a tonfa move. Hack Hit uses a metal bat and fighting knife, both matching its bat and blade requirement.

Scalding counts any usable pot containing pure water, even if partially filled. If all your pots are empty, broken or contain another liquid, the library supplies a separate pot of water. Your existing pots and their contents stay unchanged.

## What appears in the scene

`Props.lua` lists 63 primary-hand mappings, including three existing Majima scenes. `PropPlayback.lua` adds eight offhand and eleven enemy-hand mappings. Together they use 34 stock B42 models. The character's weapon remains in the primary slot during playback. Its model changes temporarily. Slugger uses a metal bat, and Mad Dog keeps the Demonfire model for dagger attacks. The alternate Blade Steal draws the knife at source frame 80.

The second stick, tonfa or blade only appears if the offhand is free. The first zombie's weapon only appears if its primary hand is free. Dagger Deflection puts the knife on the attacking zombie. The extra hand models use detached, temporary unarmed items. They are separate from each character's bare hands, the menu equipment and loot. Normal action cleanup releases these before damage settlement. Forced stops, death, save, style changes and menu exits also release them. Cleanup leaves any replacement hand item alone.

The brass-knuckle scene uses the steel knuckle model, which has no matching inventory item. The boxing gloves appear only in inventory. Nunchaku use two short bat handles. Kali sticks and tonfa use two wooden sticks and two nightsticks respectively.

The models are rigid. They cannot simulate a chain, change an umbrella's shape, shatter or fly out of the hand. Small objects such as nails can overlap fingers. Where the source only specifies a class of weapon, the scene uses a plank, barbell, pipe or baton.

## Verification

The installed B42 importer loaded all 34 model meshes and the 27 adjusted animation files. Each model had a matching texture and resolved through a detached B42 hand weapon. The 29 adjusted attachment tracks follow the stock palm offsets at 120 Hz. All 30,593 fitted positions were checked. Every byte outside the selected attachment tracks stayed unchanged, preserving the existing body poses and contact timing. The original actor knife tracks in scenes 014, 093, 098 and 099 were left intact. Scene 097 uses the new right-hand track on the first zombie.

B42 Kahlua tests used simulated characters to check model assignments, occupied slots, delayed drawing, interruption, save, death, replacement items and cleanup. Live character rendering and clothing clearance still need an in-game check.
