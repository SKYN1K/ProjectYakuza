# Project Yakuza Karaoke Camera

The compiled client add-on lives in `42/media/viewpoint/addons/py.karaoke`. Enable Viewpoint and Project Yakuza Karaoke in the game. In Viewpoint's add-on manager, accept **Project Yakuza Karaoke Camera** if you want the stage shots. The add-on asks for Lua and camera access. Without it, karaoke stays in your current view.

The stage faces south. For wide shots, leave two extra rows clear south of the microphone. The camera uses a closer framing in tight spaces.

Edit `42/media/lua/client/ProjectYakuza/KaraokeScenes.lua` to change the shot sequence, angles, heights and timing. It sends a world position, yaw, pitch and vertical field of view to the managed add-on. Viewpoint restores the prior camera when the add-on releases its claims. A watchdog releases them after 240 frames without an update.

## Mid-song camera work

The `cutaways` table contains three sequences. The ballad opens in a wood-paneled lounge, cuts to the bottle and finishes on a portrait. Rock alternates front-row views with a close guitar shot and an elevated view of the drum kit. Disco uses two lateral moves across the dance floor. The director limits upward pitch to keep the horizon behind the temporary walls.

`KaraokeCutaway.current()` supplies the performer position, style, elapsed beats and duration. Each sequence scales to the allotted time and cuts on whole beats. Each shot entry has an end beat followed by its opening and closing camera positions. Each position gives X, Y, camera height, horizontal focus offset, focus height and vertical field of view. The performer is at the origin facing south. Use tile units for heights and offsets, and degrees for the lens.

On tight sets the camera stays beside the microphone and uses a wider lens. A cutaway takes priority over audience shots. A video overlay holds the stage camera steady until the overlay ends.

The stage's red and blue lamps switch off for the cutaway so the set can use its own lighting. They return with the stage even when the optional camera is unavailable.

## Rebuild

Use JDK 21 with `javac` and `jar` on your PATH. Run the following in PowerShell from this folder, adjusting the Workshop path if necessary. Only the add-on's own class is packaged.

```powershell
$viewpoint = 'D:\SteamLibrary\steamapps\workshop\content\108600\3809306528\mods\Viewpoint\42\media\java\client\Viewpoint.jar'
$out = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([IO.Path]::GetRandomFileName()))
$destination = '..\..\42\media\viewpoint\addons\py.karaoke\KaraokeCamera.jar'
javac --release 17 -classpath $viewpoint -d $out.FullName KaraokeCamera.java
if ($LASTEXITCODE -ne 0) { throw 'Camera compilation failed' }
jar --create --no-manifest --date=2026-01-01T00:00:00Z --file $destination -C $out.FullName py/karaoke/KaraokeCamera.class
if ($LASTEXITCODE -ne 0) { throw 'Camera packaging failed' }
```

Changing the add-on may prompt Viewpoint to ask for consent again.
