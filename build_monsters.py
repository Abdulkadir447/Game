import bpy, bmesh, math

def get_scene():
    return bpy.context.scene

def make_box(name, dims, loc, rot=(0,0,0), scene=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    m = bpy.data.meshes.new(name+"_m")
    bm.to_mesh(m); bm.free()
    o = bpy.data.objects.new(name, m)
    o.location = loc; o.rotation_euler = rot; o.scale = dims
    scene.collection.objects.link(o)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return o

def make_cyl(name, r, d, loc, rot=(0,0,0), segs=6, scene=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r, radius2=r, depth=d)
    m = bpy.data.meshes.new(name+"_m")
    bm.to_mesh(m); bm.free()
    o = bpy.data.objects.new(name, m)
    o.location = loc; o.rotation_euler = rot
    scene.collection.objects.link(o)
    return o

def make_cone(name, r1, r2, d, loc, rot=(0,0,0), segs=6, scene=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=d)
    m = bpy.data.meshes.new(name+"_m")
    bm.to_mesh(m); bm.free()
    o = bpy.data.objects.new(name, m)
    o.location = loc; o.rotation_euler = rot
    scene.collection.objects.link(o)
    return o

def make_sphere(name, r, loc, segs=6, scene=None):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    m = bpy.data.meshes.new(name+"_m")
    bm.to_mesh(m); bm.free()
    o = bpy.data.objects.new(name, m)
    o.location = loc
    scene.collection.objects.link(o)
    return o

def join_all(parts, name, scene=None):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    bpy.ops.object.shade_smooth()
    return o

def export_glb(obj, path):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB')

results = []

# 1. FELINE QUADRUPED (Image D — lion/cat-like)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.30
parts = []
head = make_box("feline_head", (h*1.2, h*0.9, h*1.0), (-h*3.5, 0, h*2.2), scene=scene)
parts.append(head)
for s in [-1,1]:
    ear = make_cone("feline_ear_"+str(s), 0, h*0.15, h*0.5, (-h*3.5+s*h*0.3, 0, h*2.8), rot=(math.radians(20*s),0,0), segs=4, scene=scene)
    parts.append(ear)
neck = make_box("feline_neck", (h*0.8, h*0.7, h*0.8), (-h*2.0, 0, h*2.0), scene=scene)
parts.append(neck)
torso = make_box("feline_torso", (h*3.5, h*0.9, h*1.0), (0, 0, h*1.5), scene=scene)
parts.append(torso)
leg_len = h*1.5
for sx in [-1, 1]:
    for fx in [-1.0, 0.8]:
        leg = make_box("feline_leg_"+str(sx)+"_"+str(fx), (h*0.3, h*0.3, leg_len), (-h*1.2 + fx*h*1.8, sx*h*0.4, h*0.75 - leg_len*0.5), scene=scene)
        parts.append(leg)
tail = make_cone("feline_tail", h*0.12, 0, h*3.0, (h*2.0, 0, h*1.5), rot=(0, math.radians(20), 0), segs=6, scene=scene)
parts.append(tail)
obj = join_all(parts, "FelineQuad", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/feline_quad.glb")
results.append(("feline_quad", len(obj.data.vertices), len(obj.data.polygons)))

# 2. HORNED BEAST (Image E — hunched, horns, cyan, fangs)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.35
parts = []
head = make_box("horned_head", (h*1.4, h*1.0, h*1.2), (-h*3.0, 0, h*1.5), scene=scene)
parts.append(head)
for s in [-1,1]:
    horn = make_cone("horned_horn_"+str(s), h*0.15, 0, h*1.5, (-h*3.0+s*h*0.4, 0, h*2.6), rot=(math.radians(30), 0, math.radians(15*s)), segs=6, scene=scene)
    parts.append(horn)
neck = make_box("horned_neck", (h*1.0, h*0.9, h*0.7), (-h*1.5, 0, h*1.5), scene=scene)
parts.append(neck)
torso = make_box("horned_torso", (h*3.5, h*1.0, h*1.0), (0, 0, h*1.0), scene=scene)
parts.append(torso)
for s in [-1,1]:
    leg = make_box("horned_foreleg_"+str(s), (h*0.4, h*0.4, h*1.6), (-h*1.5, s*h*0.5, h*0.2 - h*0.8), scene=scene)
    leg.rotation_euler = (0, 0, math.radians(15))
    parts.append(leg)
for s in [-1,1]:
    leg = make_box("horned_hindleg_"+str(s), (h*0.45, h*0.45, h*1.6), (h*1.2, s*h*0.5, h*0.2 - h*0.8), scene=scene)
    leg.rotation_euler = (0, 0, math.radians(-10))
    parts.append(leg)
tail = make_cone("horned_tail", h*0.1, 0, h*1.0, (h*2.2, 0, h*1.0), rot=(0, math.radians(10), 0), segs=6, scene=scene)
parts.append(tail)
obj = join_all(parts, "HornedBeast", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/horned_beast.glb")
results.append(("horned_beast", len(obj.data.vertices), len(obj.data.polygons)))

# 3. RAT-LIKE HUMANOID (Image F — hunched, long arms, rodent, tail)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.30
parts = []
head = make_box("rat_head", (h*0.8, h*0.7, h*1.0), (0, 0, h*5.0), scene=scene)
parts.append(head)
snout = make_cone("rat_snout", h*0.25, 0, h*0.6, (0, -h*0.3, h*5.0), rot=(math.radians(90),0,0), segs=6, scene=scene)
parts.append(snout)
for s in [-1,1]:
    ear = make_sphere("rat_ear_"+str(s), h*0.2, (s*h*0.35, 0, h*5.5), segs=6, scene=scene)
    parts.append(ear)
neck = make_box("rat_neck", (h*0.3, h*0.3, h*0.5), (0, -h*0.1, h*4.4), scene=scene)
parts.append(neck)
torso = make_box("rat_torso", (h*0.7, h*0.5, h*1.5), (0, 0, h*3.5), scene=scene)
parts.append(torso)
arm_len = h*2.8
for s in [-1,1]:
    upper = make_box("rat_arm_upper_"+str(s), (h*0.2, h*0.2, arm_len*0.5), (s*h*0.5, -h*0.1, h*3.8), rot=(0,0,math.radians(20*s)), scene=scene)
    parts.append(upper)
    fore = make_box("rat_arm_fore_"+str(s), (h*0.18, h*0.18, arm_len*0.5), (s*h*0.8, -h*0.3, h*2.2), rot=(0,0,math.radians(20*s)), scene=scene)
    parts.append(fore)
    hand = make_box("rat_hand_"+str(s), (h*0.2, h*0.2, h*0.3), (s*h*1.0, -h*0.4, h*1.3), scene=scene)
    parts.append(hand)
for s in [-1,1]:
    thigh = make_box("rat_thigh_"+str(s), (h*0.25, h*0.25, h*0.8), (s*h*0.25, 0, h*2.2), scene=scene)
    parts.append(thigh)
    calf = make_box("rat_calf_"+str(s), (h*0.2, h*0.2, h*0.8), (s*h*0.25, 0, h*1.3), scene=scene)
    parts.append(calf)
    foot = make_box("rat_foot_"+str(s), (h*0.25, h*0.3, h*0.15), (s*h*0.25, 0, h*0.85), scene=scene)
    parts.append(foot)
tail = make_cone("rat_tail", h*0.08, 0, h*4.0, (0, h*0.3, h*2.0), rot=(0, math.radians(30), 0), segs=6, scene=scene)
parts.append(tail)
obj = join_all(parts, "RatHumanoid", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/rat_humanoid.glb")
results.append(("rat_humanoid", len(obj.data.vertices), len(obj.data.polygons)))

# 4. CROCODILIAN (Image G — spiked back, long jaw, tail spines)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.25
parts = []
head = make_box("croc_head", (h*3.0, h*0.8, h*0.8), (-h*4.0, 0, h*1.0), scene=scene)
parts.append(head)
# Lower jaw
jaw = make_box("croc_jaw", (h*2.8, h*0.6, h*0.4), (-h*4.0, 0, h*0.4), scene=scene)
parts.append(jaw)
# Dorsal spikes
for i in range(5):
    spike = make_cone("croc_spike_"+str(i), 0, h*0.15, h*0.6, (-h*2.0 + i*h*0.8, 0, h*1.3), rot=(0,0,0), segs=4, scene=scene)
    parts.append(spike)
# Torso
torso = make_box("croc_torso", (h*3.0, h*0.9, h*1.0), (0, 0, h*1.0), scene=scene)
parts.append(torso)
# Legs
for s in [-1,1]:
    for fx in [-1.0, 1.0]:
        leg = make_box("croc_leg_"+str(s)+"_"+str(fx), (h*0.3, h*0.3, h*0.8), (-h*0.5+fx*h*1.5, s*h*0.5, h*0.2), scene=scene)
        parts.append(leg)
# Tail (long, tapered, with spikes)
tail = make_cone("croc_tail", h*0.4, 0, h*4.0, (h*2.5, 0, h*1.0), rot=(0, math.radians(5), 0), segs=8, scene=scene)
parts.append(tail)
for i in range(3):
    tspike = make_cone("croc_tail_spike_"+str(i), 0, h*0.1, h*0.3, (h*2.5 + i*h*1.0, 0, h*1.3), segs=4, scene=scene)
    parts.append(tspike)
obj = join_all(parts, "Crocodile", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/crocodile.glb")
results.append(("crocodile", len(obj.data.vertices), len(obj.data.polygons)))

# 5. RAVEN (Image H/O — bird, spread wings, fan tail)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.15
parts = []
# Body
body = make_box("raven_body", (h*1.5, h*0.8, h*2.0), (0, 0, 0), scene=scene)
parts.append(body)
# Head
head = make_box("raven_head", (h*0.8, h*0.6, h*0.6), (0, -h*0.3, h*1.2), scene=scene)
parts.append(head)
# Beak
beak = make_cone("raven_beak", 0, h*0.1, h*0.5, (0, -h*0.5, h*1.2), rot=(math.radians(90),0,0), segs=4, scene=scene)
parts.append(beak)
# Wings (2, spread)
for s in [-1,1]:
    wing = make_box("raven_wing_"+str(s), (h*3.0, h*0.1, h*1.5), (0, s*h*2.0, h*0.2), rot=(0, math.radians(10*s), 0), scene=scene)
    parts.append(wing)
# Tail (fan)
tail = make_box("raven_tail", (h*0.3, h*0.1, h*1.2), (0, 0, -h*1.2), scene=scene)
parts.append(tail)
obj = join_all(parts, "Raven", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/raven.glb")
results.append(("raven", len(obj.data.vertices), len(obj.data.polygons)))

# 6. DEMONIC BRUTE (Image I — armored, horns, lava cracks, side arms)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.40
parts = []
# Central head
head = make_box("demon_head", (h*1.0, h*0.8, h*1.0), (0, 0, h*4.5), scene=scene)
parts.append(head)
# Horns (central crest)
for s in [-1,1]:
    horn = make_cone("demon_horn_"+str(s), h*0.12, 0, h*1.2, (s*h*0.3, 0, h*5.5), rot=(math.radians(20), 0, math.radians(20*s)), segs=6, scene=scene)
    parts.append(horn)
# Torso (wide, crouched)
torso = make_box("demon_torso", (h*2.0, h*1.2, h*1.5), (0, 0, h*3.0), scene=scene)
parts.append(torso)
# Side arms (large, reaching down)
for s in [-1,1]:
    arm = make_box("demon_arm_"+str(s), (h*0.5, h*0.5, h*2.5), (s*h*1.3, 0, h*2.0), scene=scene)
    parts.append(arm)
    hand = make_box("demon_hand_"+str(s), (h*0.6, h*0.4, h*0.5), (s*h*1.3, 0, h*0.5), scene=scene)
    parts.append(hand)
# Legs (short, bent)
for s in [-1,1]:
    leg = make_box("demon_leg_"+str(s), (h*0.5, h*0.5, h*1.0), (s*h*0.5, 0, h*0.8), scene=scene)
    parts.append(leg)
    foot = make_box("demon_foot_"+str(s), (h*0.5, h*0.4, h*0.3), (s*h*0.5, 0, h*0.3), scene=scene)
    parts.append(foot)
obj = join_all(parts, "DemonicBrute", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/demonic_brute.glb")
results.append(("demonic_brute", len(obj.data.vertices), len(obj.data.polygons)))

# 7. WOLF (Image J — mane, spiral markings, howling pose)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.28
parts = []
head = make_box("wolf_head", (h*1.2, h*0.9, h*1.0), (-h*3.5, 0, h*2.2), scene=scene)
parts.append(head)
# Ears
for s in [-1,1]:
    ear = make_cone("wolf_ear_"+str(s), 0, h*0.12, h*0.4, (-h*3.5+s*h*0.3, 0, h*2.7), rot=(math.radians(15*s),0,0), segs=4, scene=scene)
    parts.append(ear)
# Mane (raised fur ridge)
mane = make_box("wolf_mane", (h*2.0, h*0.6, h*0.8), (-h*1.5, 0, h*2.4), scene=scene)
parts.append(mane)
# Neck
neck = make_box("wolf_neck", (h*0.8, h*0.7, h*0.8), (-h*2.0, 0, h*2.0), scene=scene)
parts.append(neck)
# Torso
torso = make_box("wolf_torso", (h*3.5, h*0.9, h*1.0), (0, 0, h*1.5), scene=scene)
parts.append(torso)
# Legs
for s in [-1,1]:
    for fx in [-1.0, 0.8]:
        leg = make_box("wolf_leg_"+str(s)+"_"+str(fx), (h*0.3, h*0.3, h*1.4), (-h*1.2+fx*h*1.8, s*h*0.4, h*0.7-h*0.7), scene=scene)
        parts.append(leg)
# Tail (bushy)
tail = make_cone("wolf_tail", h*0.15, 0, h*2.5, (h*2.0, 0, h*1.5), rot=(0, math.radians(15), 0), segs=6, scene=scene)
parts.append(tail)
obj = join_all(parts, "Wolf", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/wolf.glb")
results.append(("wolf", len(obj.data.vertices), len(obj.data.polygons)))

# 8. BULL (Image K — bovine, horns, stocky)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.35
parts = []
head = make_box("bull_head", (h*1.2, h*1.0, h*1.0), (-h*3.0, 0, h*1.8), scene=scene)
parts.append(head)
# Upper horns
for s in [-1,1]:
    horn = make_cone("bull_horn_"+str(s), h*0.12, 0, h*1.2, (-h*3.0+s*h*0.4, 0, h*2.8), rot=(math.radians(25), 0, math.radians(20*s)), segs=6, scene=scene)
    parts.append(horn)
# Lower horns
for s in [-1,1]:
    lhorn = make_cone("bull_lhorn_"+str(s), h*0.08, 0, h*0.6, (-h*3.0+s*h*0.5, 0, h*1.5), rot=(math.radians(-30), 0, math.radians(30*s)), segs=6, scene=scene)
    parts.append(lhorn)
neck = make_box("bull_neck", (h*1.0, h*0.9, h*0.7), (-h*1.5, 0, h*1.8), scene=scene)
parts.append(neck)
torso = make_box("bull_torso", (h*3.0, h*1.2, h*1.2), (0, 0, h*1.5), scene=scene)
parts.append(torso)
for s in [-1,1]:
    for fx in [-1.0, 1.0]:
        leg = make_box("bull_leg_"+str(s)+"_"+str(fx), (h*0.4, h*0.4, h*1.5), (-h*0.5+fx*h*1.2, s*h*0.6, h*0.2-h*0.75), scene=scene)
        parts.append(leg)
obj = join_all(parts, "Bull", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/bull.glb")
results.append(("bull", len(obj.data.vertices), len(obj.data.polygons)))

# 9. FOX (Image L — low-poly, bushy tail)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.20
parts = []
head = make_box("fox_head", (h*1.0, h*0.7, h*0.8), (h*3.0, 0, h*1.5), scene=scene)
parts.append(head)
for s in [-1,1]:
    ear = make_cone("fox_ear_"+str(s), 0, h*0.1, h*0.35, (h*3.0+s*h*0.2, 0, h*2.0), rot=(math.radians(10*s),0,0), segs=4, scene=scene)
    parts.append(ear)
neck = make_box("fox_neck", (h*0.6, h*0.5, h*0.5), (h*2.0, 0, h*1.3), scene=scene)
parts.append(neck)
torso = make_box("fox_torso", (h*2.5, h*0.7, h*0.8), (h*0.5, 0, h*1.2), scene=scene)
parts.append(torso)
for s in [-1,1]:
    for fx in [-0.5, 0.8]:
        leg = make_box("fox_leg_"+str(s)+"_"+str(fx), (h*0.2, h*0.2, h*0.7), (h*0.5-fx*h*1.0, s*h*0.3, h*0.4-h*0.35), scene=scene)
        parts.append(leg)
tail = make_cone("fox_tail", h*0.2, 0, h*2.0, (-h*1.0, 0, h*1.2), rot=(0, math.radians(15), 0), segs=8, scene=scene)
parts.append(tail)
obj = join_all(parts, "Fox", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/fox.glb")
results.append(("fox", len(obj.data.vertices), len(obj.data.polygons)))

# 10. SKELETON KNIGHT (Image N — hooded skull, pauldrons, tabard, sword)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.25
parts = []
# Skull
skull = make_box("skel_skull", (h*0.7, h*0.6, h*0.8), (0, 0, h*5.5), scene=scene)
parts.append(skull)
# Hood
hood = make_cone("skel_hood", h*0.5, h*0.4, h*0.8, (0, 0, h*5.5), segs=8, scene=scene)
parts.append(hood)
# Neck
neck = make_box("skel_neck", (h*0.3, h*0.3, h*0.3), (0, 0, h*5.0), scene=scene)
parts.append(neck)
# Torso
torso = make_box("skel_torso", (h*1.0, h*0.6, h*1.5), (0, 0, h*4.0), scene=scene)
parts.append(torso)
# Pauldrons
for s in [-1,1]:
    paul = make_box("skel_pauldron_"+str(s), (h*0.4, h*0.3, h*0.4), (s*h*0.6, 0, h*4.5), scene=scene)
    parts.append(paul)
# Arms
for s in [-1,1]:
    arm = make_box("skel_arm_"+str(s), (h*0.2, h*0.2, h*1.2), (s*h*0.5, 0, h*3.5), scene=scene)
    parts.append(arm)
    hand = make_box("skel_hand_"+str(s), (h*0.2, h*0.2, h*0.2), (s*h*0.5, 0, h*2.8), scene=scene)
    parts.append(hand)
# Legs
for s in [-1,1]:
    leg = make_box("skel_leg_"+str(s), (h*0.2, h*0.2, h*1.2), (s*h*0.2, 0, h*2.5), scene=scene)
    parts.append(leg)
    foot = make_box("skel_foot_"+str(s), (h*0.2, h*0.3, h*0.2), (s*h*0.2, 0, h*1.9), scene=scene)
    parts.append(foot)
# Tabard
tabard = make_box("skel_tabard", (h*0.8, h*0.1, h*0.6), (0, 0, h*3.0), scene=scene)
parts.append(tabard)
# Sword (separate)
sword = make_box("skel_sword", (h*0.05, h*0.05, h*2.0), (h*1.0, 0, h*3.5), scene=scene)
parts.append(sword)
obj = join_all(parts, "SkeletonKnight", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/skeleton_knight.glb")
results.append(("skeleton_knight", len(obj.data.vertices), len(obj.data.polygons)))

# 11. PLAGUE DOCTOR (Image B — hooded, beaked, cloak, staff)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = get_scene()
h = 0.35
parts = []
# Hood (large)
hood = make_cone("plague_hood", h*0.8, h*0.5, h*1.2, (0, 0, h*4.0), segs=8, scene=scene)
parts.append(hood)
# Beak (long cone forward)
beak = make_cone("plague_beak", h*0.15, 0, h*1.0, (0, -h*0.4, h*3.8), rot=(math.radians(90),0,0), segs=6, scene=scene)
parts.append(beak)
# Torso (barrel)
torso = make_box("plague_torso", (h*0.8, h*0.8, h*1.0), (0, 0, h*2.5), scene=scene)
parts.append(torso)
# Cloak (flared)
cloak = make_cone("plague_cloak", h*0.6, h*0.9, h*1.5, (0, 0, h*1.5), segs=8, scene=scene)
parts.append(cloak)
# Sleeves (flared)
for s in [-1,1]:
    sleeve = make_cone("plague_sleeve_"+str(s), h*0.25, h*0.35, h*0.8, (s*h*0.5, 0, h*3.0), rot=(0,0,math.radians(20*s)), segs=6, scene=scene)
    parts.append(sleeve)
# Legs
for s in [-1,1]:
    leg = make_box("plague_leg_"+str(s), (h*0.2, h*0.2, h*0.8), (s*h*0.2, 0, h*0.5), scene=scene)
    parts.append(leg)
# Staff
staff = make_cyl("plague_staff", h*0.04, h*2.5, (h*0.6, 0, h*2.0), segs=6, scene=scene)
parts.append(staff)
staff_head = make_sphere("plague_staff_head", h*0.12, (h*0.6, 0, h*3.2), segs=6, scene=scene)
parts.append(staff_head)
obj = join_all(parts, "PlagueDoctor", scene=scene)
export_glb(obj, "/home/user/Game/assets/meshes/monsters/plague_doctor.glb")
results.append(("plague_doctor", len(obj.data.vertices), len(obj.data.polygons)))

print("=== ALL MESH BUILD RESULTS ===")
for name, v, f in results:
    print(f"  {name}: {v} verts, {f} faces, {f*3} tris")
total_v = sum(r[1] for r in results)
total_f = sum(r[2] for r in results)
print(f"\nTotal: {len(results)} monster meshes, {total_v} verts, {total_f} faces, {total_f*3} tris")
