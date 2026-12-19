# Tropical Sanctuary

A Roblox underwater spawn scene for exploring a reef on foot. An R6 diver starts on a mosaic court surrounded by coral, schools of fish and the remains of a sunken temple.

![Blender preview of a diver on the mosaic court facing the reef](reef-preview.png)

*Blender preview. Roblox builds the reef during play, with its own lighting and camera.*

## Play in Roblox Studio

1. Download the project with **Code → Download ZIP** and extract it.
2. Open **Tropical Sanctuary.rbxlx** in Roblox Studio.
3. Press **F5** to play and give the reef a moment to appear. Start walking toward the arch or press **F** to orbit the court.

| Control | Action |
| --- | --- |
| W A S D | Walk along the seabed |
| Shift | Sprint while moving |
| Q / E | Turn |
| Right mouse drag / wheel | Orbit / zoom |
| F | Toggle the automatic camera orbit |
| R | Return to the spawn court and reset the camera |

This is an exploration and animation prototype. It uses reduced gravity and ground movement. Swimming, quests and an economy are outside this version.

## How the reef works

- [Keeper](Keeper.luau) creates the R6 character and handles the return to spawn.
- [Footfall](Footfall.luau) drives the camera, stride, turning and landing poses.
- [Coral](Coral.luau) builds shared editable meshes from vertex data and places the reef and dive equipment.
- [Shoal](Shoal.luau) animates the wildlife. Fish tails sweep sideways, whale flukes move vertically, and a wave travels across each manta wing.
- [Tides](Tides.luau) adds water lighting, drifting particles, footfall dust and ambient sound.

If you see the court but no reef, open **Output** during play and look for messages tagged `[Lagoon]`. The client needs to be able to allocate editable meshes. The model data is embedded in the place file.

## Rebuild from source

The included place can be opened directly. To edit the scripts or geometry, work from the extracted project folder. With Node.js installed, run `node build.mjs` to make **Rebuilt Sanctuary.rbxlx**. The builder reads the five Luau files, `lagoon_data.json` and `lite.json`. It checks mesh indices and scene references while packaging.

For model changes, [lagoon.py](lagoon.py) builds the detailed Blender scene and [lite.py](lite.py) generates lighter mesh variants. Use a disposable copy of this folder. Each script starts with an empty Blender scene and regenerates files in that copy. Run them as separate background processes with Blender available on your path.

```sh
blender --background --factory-startup --python lagoon.py
blender --background --factory-startup --python lite.py
node build.mjs
```

The first command creates **Tropical Sanctuary.blend** and a preview. Keep the supplied preview when sharing the project, since Blender may embed local paths in freshly rendered images.
