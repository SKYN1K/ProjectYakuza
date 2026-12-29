# Heat Action Library

This optional single-player add-on includes 136 selectable scenes. Of those, 69 have automatic Majima triggers. The Style defaults menu also lists eight original moves outside the selectable catalog. See [Majima's Heat Action guide](../../ProjectYakuzaMajima/docs/Heat%20actions.md) for the controls.

## Install

1. Install `ProjectYakuzaMajima` 2.4.1 and `HeatLibrary` 1.4.0 together. The automatically selected scenes and their playback code ship with Majima. Restart the game after updating both folders.
2. Enable Project Yakuza, Project Yakuza - Goro Majima and Project Yakuza - Heat Action Library for the world. The library uses the Majima gear rules. If upgrading, re-enable Majima under its new ID, `ProjectYakuzaMajima`.
3. Equip a Project Yakuza style. Hold Z and tap Shift to reach Majima's four styles. If you also installed Project Yakuza - Akira Nishikiyama, assign Nishikiyama Fighting in the wheel settings.

## Select a move

Right-click the ground and open **Heat Actions**. Choose **Majima (34)**, **Kiryu (62)** or **Shared (40)**, then pick a category and a move. The groups follow the playable character in the original catalog. Moves available to both characters appear once under Shared. You can still test any group with any equipped style.

**[U]** marks the 67 moves that require manual selection. These include all nine team tests. Hover over an unmarked move to see which styles can trigger it automatically. An asterisk marks one of two adapted variants.

Each survivor saves a separate choice for each style. Switching from Thug to Slugger brings up Slugger's own choice or its normal prompts. Switching back restores Thug's choice.

Older saves kept one choice for every style without recording which style selected it. After updating, select that move again on the style where you want it.

Hold right mouse to aim from neutral and press the Heat Action binding when the prompt lights up. The default is middle mouse. If remapped, use the binding shown by Project Yakuza. Most moves start within two tiles of a standing zombie. Hover over the move for its setup. Below the required gear or without a target, Heavy still works normally.

- Wait for a fallen target to settle before starting a ground action. Beast Swing and Beast Head Smash also start on a fallen target. Head Smash needs a post.
- For Beast No Mercy and Essence of Finishing, use a face-up target for Front and a face-down target for Back. No Mercy also needs a straight stretch of solid wall beside the body. Windows and doorways do not count.
- For Lob Crush, face the standing zombie from the front or rear as indicated. A second zombie must be down near the landing spot.
- Head Crush needs a table of the indicated height. Regular dining tables and desks may suit both versions. Stabbing Table uses Mad Dog’s table check. Post moves work at a post, a streetlamp base or a utility pole. Rail moves use a low fence or railing you can vault.
- For Throwing (Window), put your back to a closed, intact, unbarricaded window. For Throwing (Drop), put your back to an open edge. For Kick Down, face the edge with the zombie between you and the drop. The move keeps both characters on the starting floor and leaves windows intact.
- For Door Slamming, open **Heat Actions → Shared → Objects (20) → 1–11**. Door A and Door B are entries 4 and 5. Face a standing zombie beside a parked KI5 car. Stand at an intact, unlocked, closed side door with room to move. The seat must be accessible. Hoods, trunks, other vehicle packs and vanilla vehicles are excluded. The move plays the car's own door animations and sounds. It leaves the lock, door condition and inventory unchanged.
- On the KI5 Nissan Skyline GT-R R32, either Door Slamming entry works on both sides. Aim near the handle. The prompt shows the clip chosen for that side. The car's right side uses Door A, and the left uses Door B. The saved menu selection stays the same.
- For a crowd or team move, bring the number of nearby zombies shown in its tooltip. Most moves look within four tiles. Up to four NPCs can participate. A nearby zombie plays each scripted partner role, receives no damage from the move and returns to its previous AI state afterward.
- Long throws and running scenes require open, unobstructed space. A blocked motion will not start. Try a clear stretch of road or a different angle.

Select **Use style defaults** to clear the current style's choice and restore its normal Heat prompts. The **Style defaults** submenu lists the moves that the equipped style can trigger. Hover for the setup, then select any entry to restore automatic prompts. For equipment moves, right-click an inventory item and choose **Ready for Heat** or use your secondary hand. Normal prompts require real gear and Heat. Thug can take a real weapon on a completed automatic disarm. Selecting a scene manually for testing only displays the prop.

In Mad Dog, when no item or ground move takes priority, automatic selection checks Dagger Deflection, Maul, Stabbing (Wall), Stabbing (Table), Dagger Blindside and Blade Flash in that order. To force a particular move for testing, pick it from its library category.

## Moves that start farther away

These six moves need a running start or a partner already near the right spot. Aim at the target. If the prompt stays dark, check the distance and the partner’s position. Choke Out (Counter) is under **Majima → Counters**. Finishing Blows is under **Kiryu → Combo finishers**. Both still use the library’s neutral aim controls.

| Move | Target distance in tiles | Where the partner starts |
| --- | ---: | --- |
| Tachibana Team-Up | 3.5–5 | Between you and the target, about 1.5 tiles from the target and slightly to one side |
| Oda Team-Up | 2.5–4 | About one tile behind you and three tiles to one side |
| Flying Punch | 4.5–6 | Beside the target |
| Rising Drop | 2.8–4.2 | Beside the target |
| Steadfast Counter | 2.4–3.8 | No partner |
| Finishing Blows | 3.8–5.3 | No partner |

## Test equipment

**Give test items** starts on. Selecting one of the 59 moves with player equipment adds missing items to your inventory. You keep them after the scene. The menu lists the items before you select the move. Turn this off to preview the models without receiving gear. Turning it back on also supplies your current selection. Each survivor keeps their setting.

The menu marks 24 moves with **[Placeholder]**. Hover over the name to see what the substitute replaces. Scalding uses ordinary water in a pot. Newly granted substitutes have **[Heat placeholder]** after the inventory name. Existing items keep their names, including items from earlier versions.

The equipped style stays active. Paired weapons get a second item when needed. Enemy weapons and scenery are excluded. See [Prop coverage](Props.md) for the substitutions.

## Try a move without spending Heat

Open **Heat Actions** and click **Ignore Heat (debug)** to switch it from **OFF** to **ON**. This lets you try any of the 136 selectable library moves at zero Heat. It skips both the initial cost and later charges without filling the gauge. You still need a valid target, the right placement and enough room. Built-in style actions keep their normal requirements.

The toggle applies to this local player across styles. Each move keeps the setting it started with. Click the option again to turn it off, or return to the main menu to reset it.

## Heat and timing

Gear 2 starts at one of three filled segments. Gear 3 starts at two. Prices use the original 300-point scene scale, with 100 points per segment. The first debit happens when the actor's native track starts. Five multistage moves debit their later player charges as those frames play. When a debit exceeds the gauge it consumes the remainder. The original signed event list, including a partner-only charge, is preserved in [Heat actions.json](Heat%20actions.json).

The library uses selection and neutral aim for weapon, object, counter, grab and team triggers. It does not require the original story state, unlock tree, inventory or quick-time inputs. The tooltip's original setup explains the source scene. The supplied gear gates, role-specific damage timings and placement requirements drive the PZ action.

## Adaptations

The supplied files have exact scene tracks for 142 of the 144 variants. The alternate window drop uses the matching standard drop. The unarmed-target kali variant uses the related two-stick action. See [Scenes.json](Scenes.json) for the recorded sources and per-scene adjustments.

The actors use B42's human rig. The scene temporarily changes hand models and restores them on exit. Hit sounds follow the scene and contact. For example, Iron Bash uses a sledgehammer impact. The library does not spawn scenery, simulate a real window fall or animate every moving prop.

The library does not load in multiplayer. Project Yakuza's current network messages cover paired actions and cannot synchronize all the extra participants here. For network play, leave this optional add-on disabled.
