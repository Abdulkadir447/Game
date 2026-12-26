class_name WaterPlane
extends MeshInstance3D

## Flat water plane at y=0 for greybox demo.
## No textures, no animation - flat blue-grey color.

const WATER_HEIGHT: float = 0.0

func _ready() -> void:
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = Vector2(1024.0, 1024.0)
	mesh.subdivide_width = 32
	mesh.subdivide_depth = 32
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.5, 0.7, 0.6)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	material.metallic = 0.0

	set_mesh(mesh)
	set_surface_override_material(0, material)
	position = Vector3(0.0, WATER_HEIGHT, 0.0)
	name = "WaterPlane"
