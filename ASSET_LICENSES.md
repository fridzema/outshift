# Asset registry

| Content | Origin | Distribution notes |
|---|---|---|
| Vehicles, wheels, road shader, buildings, markings, props, NPCs and player | Original procedural project scripts | Generated at runtime except the Kestrel GLB. See assets/manifest.json |
| Sound, effects, interface, screenshots | Original synthesis, geometry, controls and engine captures | No sampled recordings or reference game assets |
| Default font and runtime | Godot 4.7.2 built-ins | Engine supplied separately. Retain engine MIT license and bundled third-party notices when distributing an executable. See https://godotengine.org/license/ |

No third-party asset purchases or downloads. No project license grant is made here.

## Local Apple builds

The OUTSHIFT emblem in outshift.svg, pavement.gdshader, contact.gdshader and procedural WAV loops are original project assets. The development builds use official Godot 4.7.2 standard export templates from https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable. The archive digest is pinned in build_apple.sh. Godot is MIT licensed. Include its license and required third-party notices before distributing any builds. See https://godotengine.org/license/ and https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt.

Kestrel R320 is an original Blender 4.3.2 mesh with procedural materials. The editable source and generation instructions live in tools/kestrel. Blender and its glTF exporter are authoring tools only. Motor Works uses original geometry and shader code. No new runtime library or external art license is required.

## Mission III

All three cars now use original geometry, materials and Blender sources. See assets/manifest.json for provenance and tools/kestrel/README.md for reproduction. Blender 4.3.2 and its bundled glTF exporter are authoring dependencies. Generated mesh LODs are imported by Godot. The player mesh, bone rig, animations, workshop surfaces, trees, projected wet reflection and glazing shader are original project code. No new external art, recordings, runtime libraries or redistribution terms. The artist inspection rig uses the game meshes against a plain environment. District captures are actual game views.

## Mission IV

Network WebP previews are resized from OUTSHIFT Mission III studio and district captures. No new external artwork. npm package versions and registry integrity hashes are recorded in backend/package-lock.json. Dependencies and database binaries are not included in the Godot pack.
