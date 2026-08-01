@tool
extends RefCounted

## Builds a simple heightfield ArrayMesh. Materials, collision and navigation
## are intentionally owned by later integration tasks.

const TERRAIN_DATA_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data.gd")

func build_heightfield_mesh(terrain: Dictionary) -> ArrayMesh:
	var normalized: Dictionary = TERRAIN_DATA_SCRIPT.new().normalize_chunk(terrain)
	if not bool(normalized.get("ok", false)):
		return null
	var data: Dictionary = normalized["terrain"]
	var resolution := int(data.get("resolution", 0))
	var spacing := float(data.get("sample_spacing_m", 1.0))
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(resolution - 1):
		for x in range(resolution - 1):
			_add_triangle(surface_tool, data, x, z, x + 1, z, x, z + 1, resolution, spacing)
			_add_triangle(surface_tool, data, x + 1, z, x + 1, z + 1, x, z + 1, resolution, spacing)
	surface_tool.generate_normals()
	return surface_tool.commit()

func _add_triangle(surface_tool: SurfaceTool, terrain: Dictionary, x0: int, z0: int, x1: int, z1: int, x2: int, z2: int, _resolution: int, spacing: float) -> void:
	var p0 := Vector3(float(x0) * spacing, float(terrain["height_samples"][z0 * int(terrain["resolution"]) + x0]), float(z0) * spacing)
	var p1 := Vector3(float(x1) * spacing, float(terrain["height_samples"][z1 * int(terrain["resolution"]) + x1]), float(z1) * spacing)
	var p2 := Vector3(float(x2) * spacing, float(terrain["height_samples"][z2 * int(terrain["resolution"]) + x2]), float(z2) * spacing)
	surface_tool.set_uv(Vector2(float(x0) / float(terrain["resolution"] - 1), float(z0) / float(terrain["resolution"] - 1)))
	surface_tool.add_vertex(p0)
	surface_tool.set_uv(Vector2(float(x1) / float(terrain["resolution"] - 1), float(z1) / float(terrain["resolution"] - 1)))
	surface_tool.add_vertex(p1)
	surface_tool.set_uv(Vector2(float(x2) / float(terrain["resolution"] - 1), float(z2) / float(terrain["resolution"] - 1)))
	surface_tool.add_vertex(p2)
