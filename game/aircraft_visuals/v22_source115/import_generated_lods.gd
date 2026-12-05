@tool
extends EditorScenePostImport
## Jet086 source-only import repair for exactly collinear generated LOD triangles.
## Source/base topology and packed vertex/attribute buffers remain untouched.
## Godot 4.6 ArrayMesh storage is round-tripped directly to avoid a second
## normal/tangent encoding pass. Re-audit this storage contract on engine upgrades.
const ASSETS := ["res://assets/original/v22_source115/mv22b/mv22b_cargo_0115.glb", "res://assets/original/v22_source115/mv22b/mv22b_cargo_1115.glb", "res://assets/original/v22_source115/mv22b/mv22b_cargo_2115.glb", "res://assets/original/v22_source115/mv22b/mv22b_cargo_3115.glb", "res://assets/original/v22_source115/mv22b/mv22b_cyclic_0115.glb", "res://assets/original/v22_source115/mv22b/mv22b_cyclic_1115.glb", "res://assets/original/v22_source115/mv22b/mv22b_flaperon_left_inner115.glb", "res://assets/original/v22_source115/mv22b/mv22b_flaperon_left_outer115.glb", "res://assets/original/v22_source115/mv22b/mv22b_flaperon_right_inner115.glb", "res://assets/original/v22_source115/mv22b/mv22b_flaperon_right_outer115.glb", "res://assets/original/v22_source115/mv22b/mv22b_fuselage115.glb", "res://assets/original/v22_source115/mv22b/mv22b_gear_left115.glb", "res://assets/original/v22_source115/mv22b/mv22b_gear_nose115.glb", "res://assets/original/v22_source115/mv22b/mv22b_gear_right115.glb", "res://assets/original/v22_source115/mv22b/mv22b_glazing115.glb", "res://assets/original/v22_source115/mv22b/mv22b_nacelle_left115.glb", "res://assets/original/v22_source115/mv22b/mv22b_nacelle_right115.glb", "res://assets/original/v22_source115/mv22b/mv22b_near_details115.glb", "res://assets/original/v22_source115/mv22b/mv22b_occupied_interior115.glb", "res://assets/original/v22_source115/mv22b/mv22b_power_lever_0115.glb", "res://assets/original/v22_source115/mv22b/mv22b_power_lever_1115.glb", "res://assets/original/v22_source115/mv22b/mv22b_proprotor_left115.glb", "res://assets/original/v22_source115/mv22b/mv22b_proprotor_right115.glb", "res://assets/original/v22_source115/mv22b/mv22b_rear_ramp115.glb", "res://assets/original/v22_source115/mv22b/mv22b_tail_horizontal115.glb", "res://assets/original/v22_source115/mv22b/mv22b_tail_vertical115.glb", "res://assets/original/v22_source115/mv22b/mv22b_wing_left115.glb", "res://assets/original/v22_source115/mv22b/mv22b_wing_right115.glb", "res://assets/original/v22_source115/cv22b/cv22b_cargo_0115.glb", "res://assets/original/v22_source115/cv22b/cv22b_cargo_1115.glb", "res://assets/original/v22_source115/cv22b/cv22b_cargo_2115.glb", "res://assets/original/v22_source115/cv22b/cv22b_cargo_3115.glb", "res://assets/original/v22_source115/cv22b/cv22b_cyclic_0115.glb", "res://assets/original/v22_source115/cv22b/cv22b_cyclic_1115.glb", "res://assets/original/v22_source115/cv22b/cv22b_flaperon_left_inner115.glb", "res://assets/original/v22_source115/cv22b/cv22b_flaperon_left_outer115.glb", "res://assets/original/v22_source115/cv22b/cv22b_flaperon_right_inner115.glb", "res://assets/original/v22_source115/cv22b/cv22b_flaperon_right_outer115.glb", "res://assets/original/v22_source115/cv22b/cv22b_fuselage115.glb", "res://assets/original/v22_source115/cv22b/cv22b_gear_left115.glb", "res://assets/original/v22_source115/cv22b/cv22b_gear_nose115.glb", "res://assets/original/v22_source115/cv22b/cv22b_gear_right115.glb", "res://assets/original/v22_source115/cv22b/cv22b_glazing115.glb", "res://assets/original/v22_source115/cv22b/cv22b_nacelle_left115.glb", "res://assets/original/v22_source115/cv22b/cv22b_nacelle_right115.glb", "res://assets/original/v22_source115/cv22b/cv22b_near_details115.glb", "res://assets/original/v22_source115/cv22b/cv22b_occupied_interior115.glb", "res://assets/original/v22_source115/cv22b/cv22b_power_lever_0115.glb", "res://assets/original/v22_source115/cv22b/cv22b_power_lever_1115.glb", "res://assets/original/v22_source115/cv22b/cv22b_proprotor_left115.glb", "res://assets/original/v22_source115/cv22b/cv22b_proprotor_right115.glb", "res://assets/original/v22_source115/cv22b/cv22b_rear_ramp115.glb", "res://assets/original/v22_source115/cv22b/cv22b_tail_horizontal115.glb", "res://assets/original/v22_source115/cv22b/cv22b_tail_vertical115.glb", "res://assets/original/v22_source115/cv22b/cv22b_wing_left115.glb", "res://assets/original/v22_source115/cv22b/cv22b_wing_right115.glb"]
var failures: Array[String] = []
var removals: Array[Dictionary] = []

func _post_import(scene: Node) -> Object:
	failures.clear()
	removals.clear()
	var source := get_source_file()
	if source not in ASSETS:
		push_error("Jet086 LOD postprocess attached outside its staged source086 assets: " + source)
		return null
	if Engine.get_version_info().major != 4 or Engine.get_version_info().minor != 6:
		push_error("Jet086 LOD postprocess requires revalidation for this Godot storage version")
		return null
	_visit(scene)
	if not failures.is_empty():
		push_error("Jet086 LOD postprocess rejected: " + "; ".join(failures))
		return null
	scene.set_meta("jet086_generated_lod_repair", {"policy": "exact_zero_area_indices_only.v1", "source": source, "removals": removals})
	print("JET086_LOD_REPAIR ", source.get_file(), " ", JSON.stringify(removals))
	return scene

func _visit(node: Node) -> void:
	if node is MeshInstance3D:
		if not node.mesh is ArrayMesh:
			failures.append(str(node.name) + ": not ArrayMesh")
		else:
			var repaired := repair_mesh(node.mesh, str(node.name))
			if repaired != null:
				node.mesh = repaired
	for child in node.get_children():
		_visit(child)

## Scalars are deliberately binary64. Vector3.cross uses binary32 in the
## standard engine and may erase a small but nonzero area through rounding.
static func exact_zero_area(a: Vector3, b: Vector3, c: Vector3) -> bool:
	var abx: float = float(b.x) - float(a.x)
	var aby: float = float(b.y) - float(a.y)
	var abz: float = float(b.z) - float(a.z)
	var acx: float = float(c.x) - float(a.x)
	var acy: float = float(c.y) - float(a.y)
	var acz: float = float(c.z) - float(a.z)
	return aby * acz - abz * acy == 0.0 and abz * acx - abx * acz == 0.0 and abx * acy - aby * acx == 0.0

func repair_mesh(mesh: ArrayMesh, label: String, shadow: bool = false) -> ArrayMesh:
	var surfaces: Array = mesh.get("_surfaces")
	if surfaces.size() != mesh.get_surface_count():
		failures.append(label + ": unexpected surface storage")
		return null
	# Deep-copy dictionaries/arrays, retain shared material Resources. Packed
	# buffers are copy-on-write; only the changed LOD index buffers are replaced.
	surfaces = surfaces.duplicate(true)
	var changed := false
	for si in surfaces.size():
		var data: Dictionary = surfaces[si]
		var lods: Array = data.get("lods", [])
		if lods.is_empty():
			continue
		if mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES or lods.size() % 2 != 0:
			failures.append(label + ": unsupported LOD topology/container")
			return null
		var positions: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
		var width := 2 if positions.size() <= 65536 else 4
		for level in range(0, lods.size(), 2):
			if not (lods[level] is float or lods[level] is int) or not lods[level + 1] is PackedByteArray:
				failures.append(label + ": unsupported LOD encoding")
				return null
			var original: PackedByteArray = lods[level + 1]
			if original.size() % (width * 3) != 0:
				failures.append(label + ": invalid LOD triangle byte count")
				return null
			var keep := PackedByteArray()
			var removed: Array[int] = []
			for start in range(0, original.size(), width * 3):
				var ids: Array[int] = []
				for corner in 3:
					var offset := start + corner * width
					var index := original.decode_u16(offset) if width == 2 else original.decode_u32(offset)
					if index >= positions.size():
						failures.append(label + ": invalid LOD vertex index")
						return null
					ids.append(index)
				if exact_zero_area(positions[ids[0]], positions[ids[1]], positions[ids[2]]):
					removed.append(start / (width * 3))
				else:
					keep.append_array(original.slice(start, start + width * 3))
			if not removed.is_empty():
				if keep.is_empty():
					failures.append(label + ": repair would erase an entire LOD")
					return null
				lods[level + 1] = keep
				changed = true
				removals.append({"mesh": label, "shadow": shadow, "surface": si, "level": level / 2, "edge_length": lods[level], "triangle_ordinals": removed, "triangles_before": original.size() / (width * 3), "triangles_after": keep.size() / (width * 3)})
	var repaired_shadow: ArrayMesh = mesh.shadow_mesh
	if not shadow and mesh.shadow_mesh != null:
		repaired_shadow = repair_mesh(mesh.shadow_mesh, label, true)
		if repaired_shadow == null:
			return null
		changed = changed or repaired_shadow != mesh.shadow_mesh
	if not changed:
		return mesh
	var repaired := mesh.duplicate(false) as ArrayMesh
	repaired.set("_surfaces", surfaces)
	repaired.shadow_mesh = repaired_shadow
	return repaired
