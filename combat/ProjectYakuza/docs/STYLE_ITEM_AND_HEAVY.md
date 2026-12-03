# Style equipment and ordinary heavy (0.47.0)

Dragon of Dojima still uses its style item for unarmed combat. Selecting the style equips a temporary clean item; it stays favourited and normal drop/external-transfer actions are blocked. Blood is removed after a native hit, with a throttled cleanliness refresh. Real weapons and their dirt, blood and favourites are unaffected.

Manually unequipping the item disables the style and deletes the item. It is not forced back into the hand. The selector top circle now says Unequip style and performs the same disable/removal; a real weapon stays equipped. Left/right assignments and bottom setup are unchanged.

Native timed weapon equips settle before the lifecycle reacts. A supported weapon keeps the style and removes unused style items. Removing that real weapon restores the temporary unarmed item without entry replay. Unsupported equipment disables the style. The multiplayer server owns token deletion and acknowledges equipment; clients do not delete inventory items locally.

While aiming with the unarmed style item, tap-release MMB with no active combo performs the supplied Kiryu normal heavy. Source P_KRU_BTL_SUD_ath_hvy_md.gmt supplies all 51 frames; the original BEP contact begins at frame 9. Playback uses 1.6 speed and x1.25 base damage. Holding MMB still charges; lights retain their branch finishers and doubles. The neutral heavy opens no double branch. Tiger Drop retains initial-press priority.

Only approved source-motion conversions/prop corrections are included. No image, audio, model or invented body-motion asset was generated. See the provenance JSON files and VALIDATION_0.74.0.md. No game was launched; assess live grip/blend and MP presentation after restarting matching installations.

The Dragon item displays Dragon (DE) - Project Yakuza and uses the full type ProjectYakuza.Dragon_DE_Style. The former item definition is absent. An equipped style with an empty hand recreates its current item through the normal equip lifecycle. Equipped-hand drawing fits the existing visible logo to 94 percent of the slot width; inventory textures and source pixels remain unchanged.

## Unique style items

A style can supply itemType with its exact module.item script identifier. Explicit identifiers must be unique among registered styles. Dragon uses ProjectYakuza.Dragon_DE_Style; Akiyama uses ProjectYakuza.Akiyama_Y5_Style. Both display names follow Character (engine/game) - Project Yakuza. Declare the native item and supplied icon in the add-on. The framework chooses the correct item in both local and authoritative multiplayer equipment flows, cleans obsolete tokens and repairs an existing saved style with the previous shared item. Item icons follow the item’s own style identity during equipment handoffs.
