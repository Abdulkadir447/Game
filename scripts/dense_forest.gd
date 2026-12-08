class_name DenseForest
extends RefCounted
## Spatially chunked GPU instancing of the supplied GLBs, not thousands of scene trees.
var tree_count: int = 0
var batch_count: int = 0
var chunk_count: int = 0
var root: Node3D


func build(parent: Node3D, layout: ForestLayout) -> void:
	root = Node3D.new()
	root.name = "DenseSuppliedForest"
	parent.add_child(root)
	var prototypes: Array[Array] = []
	for packed: PackedScene in [SuppliedArt.TREE, SuppliedArt.PINE]:
		var prototype: Node3D = SuppliedArt.fit(packed, float(layout.data["canopy_height"]))
		var entries: Array[Dictionary] = []
		collect(prototype, Transform3D.IDENTITY, entries)
		prototypes.append(entries)
		prototype.free()
	var chunks: Dictionary = {}
	var size: float = float(layout.data["chunk_size"])
	for i in range(layout.tree_positions.size()):
		var point: Vector3 = layout.tree_positions[i]
		var cell := Vector2i(floori(point.x / size), floori(point.z / size))
		if not chunks.has(cell):
			chunks[cell] = []
		chunks[cell].append(i)
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.43
	trunk.height = 4.4
	for cell: Vector2i in chunks:
		var chunk := Node3D.new()
		chunk.name = "Wood_%d_%d" % [cell.x, cell.y]
		chunk.position = Vector3((cell.x + 0.5) * size, 0, (cell.y + 0.5) * size)
		root.add_child(chunk)
		var collisions := StaticBody3D.new()
		collisions.name = "Trunks"
		chunk.add_child(collisions)
		for kind in range(2):
			var transforms: Array[Transform3D] = []
			for index: int in chunks[cell]:
				if layout.tree_kinds[index] != kind:
					continue
				var scale: float = layout.tree_scales[index]
				var basis := Basis(Vector3.UP, layout.tree_yaws[index]).scaled(Vector3(1.18, 1.0, 1.18) * scale)
				var point: Vector3 = layout.tree_positions[index] - chunk.position
				transforms.append(Transform3D(basis, point))
				var collider := CollisionShape3D.new()
				collider.shape = trunk
				collider.position = point + Vector3.UP * 2.2
				collisions.add_child(collider)
				tree_count += 1
			if transforms.is_empty():
				continue
			for entry: Dictionary in prototypes[kind]:
				var multi := MultiMesh.new()
				multi.transform_format = MultiMesh.TRANSFORM_3D
				multi.mesh = entry["mesh"]
				multi.instance_count = transforms.size()
				for i in range(transforms.size()):
					var source_transform: Transform3D = entry["transform"]
					multi.set_instance_transform(i, transforms[i] * source_transform)
				var visible_batch := MultiMeshInstance3D.new()
				visible_batch.name = "Broadleaf" if kind == 0 else "Pine"
				visible_batch.multimesh = multi
				# Whole chunks can be culled; materials and geometry are shared within a batch.
				visible_batch.visibility_range_end = 145
				chunk.add_child(visible_batch)
				batch_count += 1
	chunk_count = chunks.size()
	print("Dense forest: %d supplied trees, %d spatial chunks, %d mesh batches" % [tree_count, chunk_count, batch_count])


static func collect(node: Node3D, parent_transform: Transform3D, entries: Array[Dictionary]) -> void:
	var transform: Transform3D = parent_transform * node.transform
	if node is MeshInstance3D:
		var source: MeshInstance3D = node as MeshInstance3D
		if source.mesh != null:
			var mesh: Mesh = source.mesh
			# Imported materials usually live on the shared mesh. Preserve any explicit overrides too.
			var has_override: bool = true
			for surface in range(mesh.get_surface_count()):
				has_override = has_override or source.get_surface_override_material(surface) != null
			if has_override:
				mesh = mesh.duplicate() as Mesh
				for surface in range(mesh.get_surface_count()):
					var original: Material = source.get_active_material(surface)
					if original is StandardMaterial3D:
						var foliage: StandardMaterial3D = original.duplicate() as StandardMaterial3D
						foliage.metallic = 0.0
						foliage.normal_enabled = false
						if foliage.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
							# Leaf cards are cutouts, not glass. Avoid enormous transparent
							# overdraw/sorting costs across a dense instanced canopy.
							foliage.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
							foliage.alpha_scissor_threshold = 0.45
						mesh.surface_set_material(surface, foliage)
					else:
						mesh.surface_set_material(surface, original)
			entries.append({"mesh": mesh, "transform": transform})
	for child: Node in node.get_children():
		if child is Node3D:
			collect(child, transform, entries)
