"""Render preview PNGs of all built meshes using bpy headless rendering."""
import bpy, bmesh, math, os

def get_scene():
    return bpy.context.scene

def setup_render(scene):
    """Configure scene for clean rendering with Workbench engine."""
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'MATERIAL'
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.filepath = ""
    # Camera
    cam_data = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    return cam

def render_mesh(glb_path, out_png):
    """Import a GLB, center it, and render a preview."""
    bpy.ops.wm.read_homefile(use_empty=True)
    scene = get_scene()

    # Import GLB
    bpy.ops.import_scene.gltf(filepath=glb_path)
    objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    if not objs:
        print(f"  WARNING: No mesh objects found in {glb_path}")
        return False
    obj = objs[0]

    # Setup render after import
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'MATERIAL'
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.filepath = ""

    # Camera
    cam_data = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam

    # Center and scale
    from mathutils import Vector
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    bbox = [obj.matrix_world @ Vector(v) for v in obj.bound_box]
    min_c = bbox[0].copy()
    max_c = bbox[6].copy()
    center = (min_c + max_c) / 2.0
    obj.location -= center

    radius = max(max_c - center)
    if radius > 2.0:
        scale = 2.0 / radius
        obj.scale = (scale, scale, scale)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    bbox = [obj.matrix_world @ Vector(v) for v in obj.bound_box]
    min_c = bbox[0].copy()
    max_c = bbox[6].copy()
    center = (min_c + max_c) / 2.0
    obj.location -= center

    # Iso view camera
    dist = 3.5
    cam.location = (dist * 0.6, -dist * 0.6, dist * 0.5)
    direction = cam.location.normalized()
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()

    # Render
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    print(f"  Rendered: {out_png}")
    return True

meshes = [
    ("human/human_base", "/home/user/Game/ci-logs/preview_human.png"),
    ("monsters/feline_quad", "/home/user/Game/ci-logs/preview_feline.png"),
    ("monsters/horned_beast", "/home/user/Game/ci-logs/preview_horned.png"),
    ("monsters/rat_humanoid", "/home/user/Game/ci-logs/preview_rat.png"),
    ("monsters/crocodile", "/home/user/Game/ci-logs/preview_croc.png"),
    ("monsters/raven", "/home/user/Game/ci-logs/preview_raven.png"),
    ("monsters/demonic_brute", "/home/user/Game/ci-logs/preview_demon.png"),
    ("monsters/wolf", "/home/user/Game/ci-logs/preview_wolf.png"),
    ("monsters/bull", "/home/user/Game/ci-logs/preview_bull.png"),
    ("monsters/fox", "/home/user/Game/ci-logs/preview_fox.png"),
    ("monsters/skeleton_knight", "/home/user/Game/ci-logs/preview_skeleton.png"),
    ("monsters/plague_doctor", "/home/user/Game/ci-logs/preview_plague.png"),
]

os.makedirs("/home/user/Game/ci-logs", exist_ok=True)
results = []
for name, out in meshes:
    glb = f"/home/user/Game/assets/meshes/{name}.glb"
    print(f"Rendering {name}...")
    ok = render_mesh(glb, out)
    results.append((name, ok))

print("\n=== RENDER RESULTS ===")
for name, ok in results:
    status = "OK" if ok else "FAIL"
    print(f"  {name}: {status}")
print(f"\n{sum(1 for _,ok in results if ok)}/{len(results)} rendered")
