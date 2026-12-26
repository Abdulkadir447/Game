# Dual Mesh Tooling — bpy (organic) + sculta (CAD)

Two headless mesh tools, each for its domain. Both run in this sandbox with
**zero external requirements** (no display, no GPU, no apt).

## Division of labor

| Tool | Domain | Use for |
|---|---|---|
| **bpy** (headless Blender 5.0.1) | Non-CAD / organic | Characters, creatures, props, environments, sculpted forms, retopology, UVs, cloth, rigging |
| **sculta** (0.5.1, WASM) | CAD / mechanical | Gears, flanges, enclosures, brackets, threads, pipes, lofts, booleans, watertight solids |

## bpy (headless Blender)

### Setup (already done — environment may be re-provisioned)

The sandbox has no X11/GL system libraries and `apt` is network-blocked. bpy
is installed via pip but needs stub `.so` files for the missing system libs.

**Re-provisioning reset check** (if `import bpy` fails after a sandbox reset):

```bash
# 1. Re-install bpy (819 MB)
pip3 install --break-system-packages bpy

# 2. Rebuild stub .so files (see /home/user/stubs/)
#    The stub generation script extracts undefined symbols from the bpy
#    bundle, excludes symbols already provided by bundled/system libs,
#    and builds libGL.so.1 with a version script for xkbcommon symbols.
bash /home/user/stubs/build_stubs.sh

# 3. Test
LD_LIBRARY_PATH=/home/user/stubs python3 -c "import bpy; print(bpy.app.version_string)"
```

### Usage

```bash
# Wrapper sets up the environment
/home/user/stubs/bpy.sh your_script.py

# Or source the env
source /home/user/stubs/env.sh
python3 your_script.py
```

### Key env vars for headless
- `BLENDER_GPU_DEVICE=none` — skip GPU device init
- `BLENDER_GPU_API=none` — skip GPU API init
- `LD_LIBRARY_PATH=/home/user/stubs` — stub system libs

### Stub architecture
- `/home/user/stubs/allstubs.c` — 259 stub functions (excludes all symbols
  already provided by bundled libs in `bpy/lib/` or system libs)
- `/home/user/stubs/stubs.map` — version script for 21 xkbcommon symbols
  (`V_0.5.0` version node)
- `/home/user/stubs/libGL.so.1` — main stub (all 259 symbols, xkb versioned)
- Empty stub `.so` files for truly-missing libs (libGLX, libXt, libcuda,
  libvulkan, etc.) — symbols resolve from libGL.so.1
- **Critical**: empty stubs for bundled libs (libtbb, libMaterialXCore, etc.)
  MUST be removed so the real bundled libs load via RUNPATH (`$ORIGIN/lib`)

## sculta (CAD / mechanical)

### Usage

```bash
# Single CAD operation
npx -y sculta-3d eval --scene --out part.glb --render preview.png script.sculta

# Interactive spec reference
npx -y sculta-3d spec
npx -y sculta-3d spec --topic patterns
npx -y sculta-3d spec --topic stdlib
```

### Key CLI flags
- `--scene` — export ALL named parts (without it, only last-modified part)
- `--out` / `-o` — output file (.glb, .obj, .stl, .step, .3mf, .blend)
- `--render PNG` — studio preview render (--view quad|front|back|right|left|top|iso)
- `--draw SVG` — 3-view orthographic blueprint
- `--critique` — craftsmanship lint + contact checks
- `--strict` — enforce watertight manifold (default)
- `--unit` — m|cm|mm|um|in|ft (default: m)
- `--profile` — general|mechanical|print|visual

### Grammar highlights
- `box(sx,sy,sz)`, `cyl(r,h)`, `cone`, `sphere`, `torus`, `pipe`, `gear`
- `extrude2d([(x,y),...], z0, z1)`, `revolve([(r,z),...])`, `loft`
- `thread(r0,r1,pitch,turns)`, `text3d("TEXT")`, `tube([(x,y,z),...])`
- Booleans: `| add(b)`, `| cut(b)`, `| intersect(b)`
- Features: `bevel`, `shell`, `subsurf`, `extrude`, `inset`, `mirror`
- Patterns: `pattern_linear`, `pattern_radial`, `decimate`
- Materials: `mat("name", color=(r,g,b), metallic=, roughness=)`
- Helpers: prefix with `_` to keep local (excluded from exports)

## Skills

### Active bpy skills (in `skills/blender/skills/`)
- `blender-core` — foundation: running bpy headless, context overrides, verification
- `blender-scene-setup` — units, collections, naming, origins, hygiene
- `blender-pipeline-automation` — headless CLI, batch jobs, format conversion
- `blender-export-pipelines` — GLB/FBX/USD export presets (Godot/web: GLB, meshopt, Draco)
- `blender-asset-qa` — mandatory review gate: z-fighting, normals, manifold, UVs
- `blender-sculpting` — organic models, remesh, symmetrize, headless-safe ops
- `blender-hardsurface-modeling` — blockout-to-detail, modifier stacks
- `blender-geometry-nodes` — procedural scattering, parametric tools
- `blender-character-rigging` — Rigify, skinning, IK/FK
- `blender-clothing` — garments, skin-weight transfer, layered clothing
- `blender-retopology-uv` — auto retopo, unwrap, packing, lightmap UV2
- `blender-game-optimization` — triangle/material budgets, LOD, decimation

### Active sculta skill (in `tooling/vendor/sculta/`)
- `sculta` — full CAD modeling skill: primitives, booleans, features, materials,
  verified recipes (gears, flanges, enclosures, threads), troubleshooting

## Workflow: exporting to Godot

Both tools export **GLB** (glTF Binary), the format Godot 4.3 imports natively.

1. **Organic mesh** → bpy: model, retopologize, UV, optimize, export GLB
2. **CAD mesh** → sculta: model, critique, export GLB (--scene for assemblies)
3. Drop the .glb into Godot's `res://assets/meshes/` and import.
