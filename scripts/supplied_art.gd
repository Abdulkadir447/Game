class_name SuppliedArt
extends RefCounted
## Only selected working copies ship. Raw models/ and original sidecars never enter ZIP.
const FOREARM: PackedScene = preload("res://assets/models/edenvale/forearm.glb")
const HAND: PackedScene = preload("res://assets/models/edenvale/hand.glb")
const HUMAN: PackedScene = preload("res://assets/models/edenvale/human.glb")
const SLIME: PackedScene = preload("res://assets/models/edenvale/slime.glb")
const ORC: PackedScene = preload("res://assets/models/edenvale/orc.glb")
const TREE: PackedScene = preload("res://assets/models/edenvale/tree.glb")
const PINE: PackedScene = preload("res://assets/models/edenvale/pine.glb")
const BUSH: PackedScene = preload("res://assets/models/edenvale/bush.glb")
const FERN: PackedScene = preload("res://assets/models/edenvale/fern.glb")
const ROCK: PackedScene = preload("res://assets/models/edenvale/rock.glb")
const PEBBLE: PackedScene = preload("res://assets/models/edenvale/pebble.glb")
const MUSHROOM: PackedScene = preload("res://assets/models/edenvale/mushroom.glb")
const GRASS: PackedScene = preload("res://assets/models/edenvale/grass.glb")
# Selected working copies from the user's eight ZIP upload; no full archives ship.
const COTTAGE_A: PackedScene = preload("res://assets/models/archive/cottage_a.glb")
const COTTAGE_B: PackedScene = preload("res://assets/models/archive/cottage_b.glb")
const WELL: PackedScene = preload("res://assets/models/archive/well.glb")
const MARKET: PackedScene = preload("res://assets/models/archive/market.glb")
const BENCH: PackedScene = preload("res://assets/models/archive/bench.glb")
const BARREL: PackedScene = preload("res://assets/models/archive/barrel.glb")
const CRATE: PackedScene = preload("res://assets/models/archive/crate.glb")
const CART: PackedScene = preload("res://assets/models/archive/cart.glb")
const SWORD: PackedScene = preload("res://assets/models/archive/sword.glb")



static func find_animation(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = find_animation(child)
		if found != null:
			return found
	return null


static func find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child: Node in node.get_children():
		var found: Skeleton3D = find_skeleton(child)
		if found != null:
			return found
	return null


static func bounds(node: Node3D, relative: Transform3D = Transform3D.IDENTITY) -> AABB:
	var transform: Transform3D = relative * node.transform
	var result := AABB()
	if node is MeshInstance3D:
		result = transform * (node as MeshInstance3D).get_aabb()
	for child: Node in node.get_children():
		if child is Node3D:
			var child_box: AABB = bounds(child, transform)
			if child_box.size.length() > 0.001:
				result = child_box if result.size.length() < 0.001 else result.merge(child_box)
	return result


static func fit(scene: PackedScene, height: float) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.name = "SuppliedModel"
	var content: Node3D = scene.instantiate() as Node3D
	wrapper.add_child(content)
	var box: AABB = bounds(content)
	if box.size.y > 0.001:
		var ratio: float = height / box.size.y
		content.scale *= ratio
		content.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z) * ratio
	return wrapper


static func materials(node: Node, tunic: Color, elder: bool = false) -> void:
	if node is MeshInstance3D:
		var instance: MeshInstance3D = node as MeshInstance3D
		for i in range(instance.mesh.get_surface_count()):
			var original: Material = instance.get_active_material(i)
			if original is StandardMaterial3D:
				var edited: StandardMaterial3D = original.duplicate() as StandardMaterial3D
				edited.metallic = 0.0
				edited.roughness = 0.9
				if original.resource_name == "Tunic":
					edited.albedo_color = tunic
				elif original.resource_name == "Hair" and elder:
					edited.albedo_color = Color("d0cfc3")
				instance.set_surface_override_material(i, edited)
	for child: Node in node.get_children():
		materials(child, tunic, elder)
