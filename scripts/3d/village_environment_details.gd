extends Node3D

## Validation-level environment dressing for the expanded starting village.
## The main road and player spawn remain on the imported flat terrain. This
## module adds additive relief, field plots, crops and small clutter without
## touching battle/data systems or replacing the Blender asset library.

const HILL_SEGMENTS := 16

var _collision_root: Node3D
var _hill_material: StandardMaterial3D
var _field_material: StandardMaterial3D
var _furrow_material: StandardMaterial3D
var _crop_material: StandardMaterial3D
var _rock_material: StandardMaterial3D
var _wood_material: StandardMaterial3D
var _ceramic_material: StandardMaterial3D
var _straw_material: StandardMaterial3D

func _ready() -> void:
	_create_materials()
	_collision_root = Node3D.new()
	_collision_root.name = "GeneratedTerrainCollision"
	add_child(_collision_root)
	_build_hills()
	_build_fields()
	_build_small_clutter()

func _create_materials() -> void:
	_hill_material = _make_material(Color("#385b35"), 0.95)
	_field_material = _make_material(Color("#674522"), 1.0)
	_furrow_material = _make_material(Color("#8a5c2c"), 1.0)
	_crop_material = _make_material(Color("#5f8735"), 0.88)
	_rock_material = _make_material(Color("#56605c"), 0.96)
	_wood_material = _make_material(Color("#754626"), 0.9)
	_ceramic_material = _make_material(Color("#9c4c32"), 0.8)
	_straw_material = _make_material(Color("#b48a3e"), 0.95)

func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _build_hills() -> void:
	var hills := Node3D.new()
	hills.name = "Hills"
	add_child(hills)
	_add_hill(hills, "HillWest", Vector3(-41.0, 0.0, -3.0), 7.5, 2.8)
	_add_hill(hills, "HillEast", Vector3(43.0, 0.0, -17.0), 6.3, 3.4)
	_add_hill(hills, "HillNorthEast", Vector3(35.0, 0.0, 28.0), 5.8, 2.2)

func _add_hill(parent: Node3D, node_name: String, center: Vector3, radius: float, height: float) -> void:
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface_tool.set_material(_hill_material)
	var collision_faces := PackedVector3Array()
	var top_radius := radius * 0.28
	var bottom_y := -0.04
	var top_y := height
	var apex := Vector3(0.0, top_y + 0.12, 0.0)

	for index in range(HILL_SEGMENTS):
		var angle := TAU * float(index) / float(HILL_SEGMENTS)
		var next_angle := TAU * float(index + 1) / float(HILL_SEGMENTS)
		var bottom_a := Vector3(cos(angle) * radius, bottom_y, sin(angle) * radius)
		var bottom_b := Vector3(cos(next_angle) * radius, bottom_y, sin(next_angle) * radius)
		var top_a := Vector3(cos(angle) * top_radius, top_y, sin(angle) * top_radius)
		var top_b := Vector3(cos(next_angle) * top_radius, top_y, sin(next_angle) * top_radius)

		_add_triangle(surface_tool, collision_faces, bottom_a, top_b, bottom_b)
		_add_triangle(surface_tool, collision_faces, bottom_a, top_a, top_b)
		_add_triangle(surface_tool, collision_faces, top_a, apex, top_b)

	surface_tool.generate_normals()
	var mesh := surface_tool.commit()
	if mesh == null:
		push_warning("VILLAGE_ENVIRONMENT: failed to generate " + node_name)
		return

	var hill_visual := MeshInstance3D.new()
	hill_visual.name = node_name
	hill_visual.mesh = mesh
	hill_visual.position = center
	parent.add_child(hill_visual)

	var hill_body := StaticBody3D.new()
	hill_body.name = node_name + "Collision"
	hill_body.position = center
	_collision_root.add_child(hill_body)
	var hill_shape := CollisionShape3D.new()
	var concave_shape := ConcavePolygonShape3D.new()
	concave_shape.set_faces(collision_faces)
	hill_shape.shape = concave_shape
	hill_body.add_child(hill_shape)

func _add_triangle(surface_tool: SurfaceTool, collision_faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface_tool.add_vertex(a)
	surface_tool.add_vertex(b)
	surface_tool.add_vertex(c)
	collision_faces.append(a)
	collision_faces.append(b)
	collision_faces.append(c)

func _build_fields() -> void:
	var fields := Node3D.new()
	fields.name = "Fields"
	add_child(fields)
	_add_field(fields, "FieldWest", Vector3(-35.0, 0.0, -8.0), Vector2(13.0, 8.0), 4)
	_add_field(fields, "FieldEast", Vector3(35.0, 0.0, -22.0), Vector2(12.0, 9.0), 5)
	_add_field(fields, "FieldNorth", Vector3(-35.0, 0.0, 22.0), Vector2(12.0, 8.0), 4)

func _add_field(parent: Node3D, field_name: String, center: Vector3, field_size: Vector2, row_count: int) -> void:
	_add_box(parent, field_name + "Soil", center + Vector3(0.0, 0.035, 0.0), Vector3(field_size.x, 0.07, field_size.y), _field_material)
	var border_y := center.y + 0.10
	_add_box(parent, field_name + "BorderNorth", center + Vector3(0.0, border_y, -field_size.y * 0.5), Vector3(field_size.x + 0.3, 0.18, 0.20), _furrow_material)
	_add_box(parent, field_name + "BorderSouth", center + Vector3(0.0, border_y, field_size.y * 0.5), Vector3(field_size.x + 0.3, 0.18, 0.20), _furrow_material)
	_add_box(parent, field_name + "BorderWest", center + Vector3(-field_size.x * 0.5, border_y, 0.0), Vector3(0.20, 0.18, field_size.y), _furrow_material)
	_add_box(parent, field_name + "BorderEast", center + Vector3(field_size.x * 0.5, border_y, 0.0), Vector3(0.20, 0.18, field_size.y), _furrow_material)

	var row_spacing := field_size.y / float(row_count + 1)
	for row in range(row_count):
		var row_z := center.z - field_size.y * 0.5 + row_spacing * float(row + 1)
		_add_box(parent, field_name + "Furrow" + str(row), Vector3(center.x, center.y + 0.13, row_z), Vector3(field_size.x - 1.1, 0.12, 0.24), _furrow_material)
		for column in range(3):
			var column_ratio := float(column - 1) * 0.34
			_add_crop_tuft(parent, field_name + "Crop" + str(row) + "_" + str(column), Vector3(center.x + field_size.x * column_ratio, center.y + 0.20, row_z))

func _add_crop_tuft(parent: Node3D, node_name: String, position: Vector3) -> void:
	var crop := _add_cylinder(parent, node_name, position, 0.07, 0.11, 0.48, _crop_material)
	crop.rotation_degrees = Vector3(0.0, fmod(float(node_name.hash()), 360.0), -5.0)

func _build_small_clutter() -> void:
	var clutter := Node3D.new()
	clutter.name = "SmallClutter"
	add_child(clutter)

	_add_rock(clutter, "Rock01", Vector3(-45.0, 0.24, -7.0), Vector3(1.4, 0.48, 0.9), 14.0)
	_add_rock(clutter, "Rock02", Vector3(-42.0, 0.18, 10.0), Vector3(0.9, 0.36, 0.72), -22.0)
	_add_rock(clutter, "Rock03", Vector3(44.0, 0.20, -8.0), Vector3(1.1, 0.40, 0.75), 32.0)
	_add_rock(clutter, "Rock04", Vector3(28.0, 0.18, 29.0), Vector3(0.8, 0.36, 0.62), 8.0)

	_add_crate_stack(clutter, "CratesTeaHouse", Vector3(7.8, 0.35, -13.0))
	_add_crate_stack(clutter, "CratesWarehouse", Vector3(38.5, 0.35, -4.0))
	_add_log(clutter, "LogByWater", Vector3(26.5, 0.28, 10.5), 28.0)
	_add_pot_cluster(clutter, "PotsByField", Vector3(-28.5, 0.18, -7.0))

func _add_rock(parent: Node3D, node_name: String, position: Vector3, size: Vector3, rotation_degrees_y: float) -> void:
	var rock := _add_box(parent, node_name, position, size, _rock_material, deg_to_rad(rotation_degrees_y))
	rock.rotation.z = deg_to_rad(8.0)

func _add_crate_stack(parent: Node3D, node_name: String, position: Vector3) -> void:
	_add_box(parent, node_name + "Lower", position, Vector3(0.75, 0.65, 0.75), _wood_material, deg_to_rad(-4.0))
	_add_box(parent, node_name + "Upper", position + Vector3(0.32, 0.62, 0.06), Vector3(0.65, 0.58, 0.65), _wood_material, deg_to_rad(7.0))

func _add_log(parent: Node3D, node_name: String, position: Vector3, rotation_degrees_y: float) -> void:
	var log := _add_box(parent, node_name, position, Vector3(2.8, 0.42, 0.48), _wood_material, deg_to_rad(rotation_degrees_y))
	log.rotation.z = deg_to_rad(-5.0)

func _add_pot_cluster(parent: Node3D, node_name: String, position: Vector3) -> void:
	_add_cylinder(parent, node_name + "A", position, 0.24, 0.34, 0.42, _ceramic_material)
	_add_cylinder(parent, node_name + "B", position + Vector3(0.58, 0.02, 0.12), 0.18, 0.28, 0.34, _ceramic_material)
	_add_cylinder(parent, node_name + "C", position + Vector3(-0.42, 0.01, 0.25), 0.16, 0.25, 0.30, _straw_material)

func _add_box(parent: Node3D, node_name: String, position: Vector3, size: Vector3, material: Material, rotation_y: float = 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.rotation.y = rotation_y
	parent.add_child(instance)
	return instance

func _add_cylinder(parent: Node3D, node_name: String, position: Vector3, top_radius: float, bottom_radius: float, height: float, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 8
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance
