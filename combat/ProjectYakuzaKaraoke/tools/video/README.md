# Optional karaoke video

The stage camera works on its own. To play a silent background clip during a song's cutaway, use your own unencrypted CRI USM video. No clips are bundled.

1. Put your clips in `%USERPROFILE%\Zomboid\mod_storage\ProjectYakuzaKaraoke`. The table below lists the filenames. You can supply any subset.
2. With the game closed, run `python .\ProjectYakuzaKaraoke\tools\video\import_video.py` from your Zomboid mods folder. This uses the local Python and FFmpeg installations. Run it again after changing a clip.
3. In Viewpoint’s add-on manager, enable **Project Yakuza Karaoke Video** if you agree to its Lua, files and drawing permissions. You can keep **Project Yakuza Karaoke Camera** enabled.

| File | Song | Approximate cut length |
| --- | --- | --- |
| `PYK_04.usm` | Heartbreak Mermaid | 41 seconds |
| `PYK_05.usm` | x3 Shine | 38 seconds |
| `PYK_06.usm` | Rouge of Love | 48 seconds |

The importer reads just those file slots and skips links. It takes up to the first 48 seconds of each clip, discards audio and fits the picture inside 640 × 360. Playback scales the clip duration to the cut. For best timing, use clips close to the listed lengths.

The importer stores a silent JPEG frame cache per slot in `%USERPROFILE%\Zomboid\viewpoint-addons\py.karaokevideo`. It adjusts quality and frame rate from 20 down to 12 fps to fit Viewpoint's 16 MiB per-file limit. If a clip cannot be imported, the last successful cache remains intact. To remove an imported clip, delete only its cache file, `slot4.bin`, `slot5.bin` or `slot6.bin`, with the game closed. You can disable the video add-on to use the live camera for every song.

## Rebuild

The optional Java add-on is already compiled. To rebuild with JDK 21, run from this directory in PowerShell, adjusting the Viewpoint installation path as needed. Changing the jar can prompt Viewpoint to request permission again.

```powershell
$viewpoint = 'D:\SteamLibrary\steamapps\workshop\content\108600\3809306528\mods\Viewpoint\42\media\java\client\Viewpoint.jar'
$out = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([IO.Path]::GetRandomFileName()))
$destination = '..\..\42\media\viewpoint\addons\py.karaokevideo\KaraokeVideo.jar'
javac --release 17 -classpath $viewpoint -d $out.FullName KaraokeVideo.java
if ($LASTEXITCODE -ne 0) { throw 'Video compilation failed' }
jar --create --no-manifest --date=2026-01-01T00:00:00Z --file $destination -C $out.FullName py/karaokevideo/KaraokeVideo.class
if ($LASTEXITCODE -ne 0) { throw 'Video packaging failed' }
```
