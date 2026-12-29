# Original Yakuza 0 karaoke UI

The local import is already installed in `42/media/textures/PYKaraoke`. See [local setup](../../README.md#local-setup) for the song and animation dependencies. Python and Pillow are needed only to repeat the import.

The import contains 35 PNG files: 26 unique DDS conversions, two original PNG keyboard atlases, and seven exact sprite crops. Sources are the karaoke UI atlases in `media/data/2dpar/ui_e.par`, six song-title artworks in `media/data/minigame/karaoke_e.par`, and the keyboard plus Xbox/PlayStation button atlases in `media/data/2dpar/sprite_c.par`. The crops allow Zomboid to rotate the original microphone, maraca and five result plaques. The manifest lists every source and output; two identical DDS textures occur in both menu and result bundles and share their output files.

From the Zomboid mods folder, run this with a Python environment containing Pillow:

```powershell
python .\ProjectYakuzaKaraoke\tools\ui\import_ui.py 'D:\Yakuza 0'
```

Replace the game directory with your local Yakuza 0 PC installation. The importer reads the karaoke UI archives, decompresses their PARC/SLLZ members, and converts the original DDS images to RGBA PNG without resizing or redrawing them. It never writes to the game installation. Restart Zomboid after importing.

`--output` selects another PNG destination. `--raw` optionally preserves the extracted source files in a separate directory. The default destination is the addon's `42/media/textures/PYKaraoke` directory. The generated `source-manifest.json` records the source archive hashes, members, image dimensions, and DDS/PNG hashes.

The textures are original Yakuza 0 artwork, © SEGA. The importer and Lua integration do not change ownership of that artwork. This importer handles visual resources. The [separate sound importer](../audio/README.md) handles original nonmusical hit and menu effects; the addon's existing song library and original input charts operate independently.

`KaraokeAssets.lua` defines the sprite regions used by `KaraokeUI.lua`. `KaraokeMenu.lua` reproduces the original CD-sleeve song and results screens from measured 1280 × 720 SBB layout coordinates. The playing screen cycles through two lead-vocal or three interjection rail positions, with cyan or magenta musical-note cursors, square PC keys or round controller prompts, original success markers, feedback lettering and the full-body kappa. The original title card displays during the count-in.

The renderer preserves navigation, pause behavior, timing and scoring, and falls back to native drawing if an asset is unavailable. The original game's SBB animation code is not executed. Native Zomboid fonts supply menu text; the original PC glyph atlas supplies key legends when available. The six-song list scrolls through the original five-row table. Details and limits are recorded in [SBB-LAYOUT.md](SBB-LAYOUT.md) and the [timestamped video-reference notes](VIDEO-REFERENCE.md).
