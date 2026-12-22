class_name Greybox
extends Node

## Greybox mode for Phase 0 baseline testing.
## Swaps every StandardMaterial3D in the scene to a flat albedo color,
## removing textures, normals, roughness maps, and PBR shading cost.
## Controlled by project setting: custom/graphics/greybox (bool).
## Pass --greybox on the Godot command line to enable at startup.

const FLAT_ALBEDO: Color = Color(0.75, 0.78, 0.80, 1.0)

var enabled: bool = false

func _ready() -> void:
	enabled = ProjectSettings.get_setting("custom/graphics/greybox", false)
	if enabled:
		_apply_greybox(get_tree().root)

## CLI: godot --headless --path . --script res://scripts/greybox.gd
## Pass -greybox on the command line after the script to enable greybox mode.
func _initialize() -> void:
	var cli: Array[String] = OS.get_cmdline_args()
	if "-greybox" in cli:
		ProjectSettings.set_setting("custom/graphics/greybox", true)
		enabled = true
	await process_frame
	_apply_greybox(get_tree().root)
	print("GREYBOX: enabled")
	quit(0)

func _apply_greybox(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh: Mesh = node.mesh
		if mesh == null:
			return
		for surface in range(mesh.get_surface_count()):
			var material: Material = node.get_active_material(surface)
			if material is StandardMaterial3D:
				var flat: StandardMaterial3D = material.duplicate() as StandardMaterial3D
				flat.albedo_color = FLAT_ALBEDO
				flat.metallic = 0.0
				flat.roughness = 1.0
				flat.normal_enabled = false
				flat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				flat.emission_enabled = false
				flat.ambient_occlusion_enabled = false
				flat.subsurface_scattering_enabled = false
				flat.clearcoat_enabled = false
				flat.anisotropy_enabled = false
				flat.use_vertex_lighting = false
				node.set_surface_override_material(surface, flat)
	if node is Sprite3D:
		node.material = _flat_material()
	if node is MultiMeshInstance3D:
		var mesh: Mesh = node.multimesh.mesh if node.multimesh != null else null
		if mesh == null:
			return
		for surface in range(mesh.get_surface_count()):
			var material: Material = mesh.surface_get_material(surface)
			if material is StandardMaterial3D:
				var flat: StandardMaterial3D = material.duplicate() as StandardMaterial3D
				flat.albedo_color = FLAT_ALBEDO
				flat.metallic = 0.0
				flat.roughness = 1.0
				flat.normal_enabled = false
				flat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				flat.emission_enabled = false
				mesh.surface_set_material(surface, flat)
	for child in node.get_children():
		_apply_greybox(child)

func _flat_material() -> StandardMaterial3D:
	var flat: StandardMaterial3D = StandardMaterial3D.new()
	flat.albedo_color = FLAT_ALBEDO
	flat.metallic = 0.0
	flat.roughness = 1.0
	flat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return flat

## Toggle greybox at runtime. Returns the new state.
func toggle() -> bool:
	enabled = not enabled
	ProjectSettings.set_setting("custom/graphics/greybox", enabled)
	if enabled:
		_apply_greybox(get_tree().root)
	else:
		print("GREYBOX: disabled (materials restored on scene reload)")
	return enabled
