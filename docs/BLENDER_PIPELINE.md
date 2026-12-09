# Blender bpy prop-kit generator

Script: `tools/blender/build_refuge_kit.py` (original procedural art, no downloads).
Targets **Blender / bpy 4.3+**. The installed Blender skills target newer releases;
this generator deliberately uses the older data/bmesh/glTF APIs.

## Run on your PC

From a terminal in the extracted project directory (replace `blender` with the
full path to your Blender executable if it isn't on PATH):

```sh
blender --background --python-exit-code 1 --python tools/blender/build_refuge_kit.py -- --out exports/blender
```

Windows PowerShell example (adjust the Blender installation folder):

```powershell
& "C:\Program Files\Blender Foundation\Blender 4.3\blender.exe" --background --python-exit-code 1 --python tools/blender/build_refuge_kit.py -- --out exports/blender
```

Alternatively, open Blender → Scripting → Text → Open, select the script and
press **Run Script**. Save the script as an actual file first so its default
output directory can be resolved. Defaults to `exports/blender` in the project.

If output already exists, choose another `--out` directory or explicitly add
`--overwrite`. The script does **not** clear your scene, edit your existing
objects, change your current .blend filename, install addons, or contact a server.
It creates a separate generated scene and writes that scene as a separate library.

## Outputs

- `AshEcho_PropKit.blend`: editable, meter-scale asset-kit scene on a layout grid.
- `rust_sword.glb`: original bevelled grip, guard, blade, fuller and pommel.
- `food_cache.glb`: planked food crate and stylized loaves.
- `blade_rack.glb`: standing wooden rack with brass pegs.
- `beacon_base.glb`: stepped pedestal, pillar and brazier.
- `shrine_arch.glb`: stone columns, lintel and crest.
- `report.json`: Blender version, triangle/object counts, dimensions and file sizes.

Models use simple Principled PBR materials, no textures or external files.
Each export is at the origin, in meters, with unit transforms; glTF converts
Blender Z-up to Godot Y-up. Collisions remain an engine-authoring task. No rigs,
character models or animations are included. The kit is an **asset pipeline**,
not a live connection to your Blender.

## Integration status / validation

The playable first-person scene still uses its lightweight Godot-built blockout
and sword. These GLBs are **not automatically substituted into it**. Copy an
export into a Godot asset folder and instance it in a scene to start replacing
art; preserve the original interaction coordinates/colliders. Do not assume
that generating models changes gameplay or fixes editor plugins.

The generator checks each part for closed manifold edges, positive volume,
non-degenerate triangles, unit scale and a per-asset budget of 10,000 triangles.
It re-reads each GLB header/JSON and checks its meshes and file size. CI runs the
script with pinned bpy 4.3 and publishes the resulting kit. These are numerical
checks, **not a completed visual art review**: inspect silhouettes, part joins,
shading, scale and first-person weapon placement in Blender/Godot before replacing
the blockout. Intentional part intersections and lack of UVs for untextured props
are documented in the report.
