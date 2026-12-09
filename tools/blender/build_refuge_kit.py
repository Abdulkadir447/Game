"""Original low-poly prop kit for Ash & Echo. Blender 4.3+ / bpy 4.3.

Blender CLI (from the repository root):
  blender --background --python-exit-code 1 --python tools/blender/build_refuge_kit.py -- --out exports/blender
Or open this script in Blender's Text Editor and Run Script. Output defaults to
exports/blender beside the repository. It never clears the user's scene, edits
existing objects, changes the active file, or overwrites output without --overwrite.
The generated GLBs are an art kit, NOT automatically substituted into the game.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import struct
import sys


def read_glb(path):
    data = Path(path).read_bytes()
    magic, version, size = struct.unpack_from('<4sII', data)
    assert (magic, version, size) == (b'glTF', 2, len(data))
    chunk_size, chunk_kind = struct.unpack_from('<II', data, 12)
    assert chunk_kind == 0x4E4F534A
    return json.loads(data[20:20 + chunk_size])


def run(out, overwrite=False):
    import bpy
    import bmesh
    from mathutils import Vector

    if bpy.app.version < (4, 3, 0):
        raise RuntimeError('Blender 4.3 or newer required')
    out = Path(out).expanduser().resolve()
    stems = ['rust_sword', 'food_cache', 'blade_rack', 'beacon_base', 'shrine_arch']
    targets = [out / (name + '.glb') for name in stems]
    targets += [out / 'AshEcho_PropKit.blend', out / 'report.json']
    if not overwrite and any(p.exists() for p in targets):
        raise FileExistsError('Generated output already exists. Use --overwrite or another --out folder.')
    out.mkdir(parents=True, exist_ok=True)
    # Separate generated scene/collections. Do not delete or alter existing work.
    scene = bpy.data.scenes.new('AshEcho_PropKit')
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0
    materials = {}
    for name, rgb, metallic in [
        ('Wood', (0.28, 0.14, 0.065), 0), ('WoodLight', (0.45, 0.28, 0.12), 0),
        ('Iron', (0.12, 0.17, 0.19), 0.65), ('Steel', (0.56, 0.65, 0.67), 0.8),
        ('Brass', (0.6, 0.36, 0.10), 0.65), ('Stone', (0.36, 0.45, 0.46), 0),
        ('LightStone', (0.57, 0.65, 0.63), 0), ('Food', (0.67, 0.36, 0.12), 0),
    ]:
        mat = bpy.data.materials.new('M_AshEcho_' + name)
        mat.diffuse_color = (*rgb, 1)
        mat.use_nodes = True
        node = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        node.inputs['Base Color'].default_value = (*rgb, 1)
        node.inputs['Metallic'].default_value = metallic
        node.inputs['Roughness'].default_value = 0.65
        materials[name] = mat
    assets = {}
    current = None

    def part(name, center, size, color, bevel=0.018):
        mesh = bpy.data.meshes.new('SM_' + current.name + '_' + name)
        bm = bmesh.new()
        try:
            bmesh.ops.create_cube(bm, size=1)
            for vertex in bm.verts:
                vertex.co.x *= size[0]
                vertex.co.y *= size[1]
                vertex.co.z *= size[2]
            if bevel:
                bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size) / 4), segments=1, affect='EDGES')
            bmesh.ops.triangulate(bm, faces=list(bm.faces))
            bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
            for vertex in bm.verts:
                vertex.co += Vector(center)
            bm.to_mesh(mesh)
        finally:
            bm.free()
        mesh.update()
        obj = bpy.data.objects.new(mesh.name, mesh)
        current.objects.link(obj)
        obj.data.materials.append(materials[color])
        return obj

    for stem in stems:
        current = bpy.data.collections.new('ASSET_' + stem)
        scene.collection.children.link(current)
        assets[stem] = current
        if stem == 'rust_sword':
            part('Pommel', (0, 0, .045), (.11, .09, .09), 'Brass')
            part('Grip', (0, 0, .17), (.075, .07, .21), 'Wood')
            part('Guard', (0, 0, .29), (.34, .10, .07), 'Brass')
            part('Blade', (0, 0, .70), (.095, .045, .76), 'Steel', .012)
            part('Tip', (0, 0, 1.10), (.055, .035, .09), 'Steel', .012)
            part('Fuller', (0, -.025, .68), (.022, .008, .62), 'Iron', .002)
        elif stem == 'food_cache':
            for x in [-.65, .65]:
                for y in [-.40, .40]:
                    part('Corner', (x, y, .45), (.13, .13, .9), 'Wood')
            for z in [.14, .37, .60, .83]:
                for y in [-.42, .42]:
                    part('LongPlank', (0, y, z), (1.4, .10, .19), 'WoodLight')
                for x in [-.67, .67]:
                    part('EndPlank', (x, 0, z), (.1, .75, .19), 'Wood')
            part('Base', (0, 0, .065), (1.4, .85, .13), 'Wood')
            for x in [-.4, 0, .4]:
                part('Loaf', (x, 0, .82), (.32, .4, .21), 'Food', .07)
        elif stem == 'blade_rack':
            for x in [-.52, .52]:
                part('Foot', (x, 0, .07), (.2, .75, .14), 'Wood')
                part('Upright', (x, 0, .66), (.15, .18, 1.2), 'WoodLight')
            for z in [.35, 1.05]:
                part('Crossbar', (0, 0, z), (1.3, .2, .15), 'Wood')
            for x in [-.3, 0, .3]:
                part('Peg', (x, -.16, 1.05), (.07, .3, .08), 'Brass')
        elif stem == 'beacon_base':
            for i, width in enumerate([3, 2.5, 1.9]):
                part('Step', (0, 0, .12 + i * .20), (width, width, .24), 'Stone', .04)
            part('Pillar', (0, 0, 1.25), (.8, .8, 1.3), 'Iron', .035)
            part('Bowl', (0, 0, 1.98), (1.4, 1.4, .22), 'Brass', .05)
            for x in [-.65, .65]:
                part('RimX', (x, 0, 2.17), (.12, 1.4, .23), 'Iron')
            for y in [-.65, .65]:
                part('RimY', (0, y, 2.17), (1.2, .12, .23), 'Iron')
        else:
            for x in [-1.15, 1.15]:
                part('Foot', (x, 0, .10), (.7, .85, .2), 'Stone')
                for i in range(5):
                    part('PillarBlock', (x, 0, .25 + i * .58), (.44, .58, .55), 'LightStone')
                part('Capital', (x, 0, 3.03), (.7, .8, .22), 'Stone')
            part('Lintel', (0, 0, 3.34), (3, .75, .4), 'LightStone', .05)
            part('Crest', (0, 0, 3.65), (.6, .4, .25), 'Brass', .04)

    report = {'blender': bpy.app.version_string, 'unit_scale': 1, 'assets': {},
              'accepted_notes': ['Flat vertex-color/PBR materials; no textures or UVs required.',
                                 'Multi-part hard-surface kit: intentional joints/intersections; not watertight as an assembly.',
                                 'No character rigging or animations. Visual review still required.']}
    with bpy.context.temp_override(scene=scene, view_layer=scene.view_layers[0]):
        for stem, collection in assets.items():
            meshes = list(collection.objects)
            triangles = 0
            lower = Vector((float('inf'),) * 3)
            upper = Vector((float('-inf'),) * 3)
            for obj in scene.objects:
                obj.select_set(False, view_layer=scene.view_layers[0])
            for obj in meshes:
                assert tuple(obj.scale) == (1, 1, 1)
                mesh = obj.data
                mesh.calc_loop_triangles()
                triangles += len(mesh.loop_triangles)
                bm = bmesh.new()
                try:
                    bm.from_mesh(mesh)
                    assert all(edge.is_manifold for edge in bm.edges), obj.name
                    assert all(face.calc_area() > 1e-10 for face in bm.faces), obj.name
                    assert bm.calc_volume(signed=True) > 0, obj.name
                finally:
                    bm.free()
                for vertex in mesh.vertices:
                    for axis in range(3):
                        lower[axis] = min(lower[axis], vertex.co[axis])
                        upper[axis] = max(upper[axis], vertex.co[axis])
                obj.select_set(True, view_layer=scene.view_layers[0])
            assert triangles < 10000, (stem, triangles)
            target = out / (stem + '.glb')
            result = bpy.ops.export_scene.gltf(filepath=str(target), export_format='GLB',
                                              use_selection=True, use_active_scene=True, export_yup=True,
                                              export_animations=False, export_cameras=False,
                                              export_lights=False)
            assert result == {'FINISHED'}, result
            gltf = read_glb(target)
            assert len(gltf.get('meshes', [])) == len(meshes) and target.stat().st_size > 100
            report['assets'][stem] = {'triangles': triangles, 'objects': len(meshes),
                                      'dimensions_m': [round(v, 4) for v in upper - lower],
                                      'bytes': target.stat().st_size, 'file': target.name}
        # Separate presentation grid for the .blend library; exports remain at origin.
        for i, collection in enumerate(assets.values()):
            for obj in collection.objects:
                obj.location.x = (i % 3) * 4
                obj.location.y = (i // 3) * 5
        scene.view_layers[0].update()
        bpy.data.libraries.write(str(out / 'AshEcho_PropKit.blend'), {scene}, fake_user=True)
    report['materials'] = len(materials)
    (out / 'report.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps(report, indent=2))
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, default=Path(__file__).resolve().parents[2] / 'exports/blender')
    parser.add_argument('--overwrite', action='store_true')
    args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
    run(args.out, args.overwrite)


if __name__ == '__main__':
    main()
