@tool
extends EditorScenePostImport
## Stage168 cockpit-only import repair for exactly collinear generated LOD triangles.
## Derived from authenticated canonical076 algorithm; original four-asset helper stays byte-identical.
## Source/base topology and packed vertex/attribute buffers remain untouched.
## Godot 4.6 ArrayMesh storage is round-tripped directly to avoid a second
## normal/tangent encoding pass. Re-audit this storage contract on engine upgrades.
const ASSETS := ["pc12_cockpit076.glb"]
const EXPECTED_REPAIRS := [{"mesh": "cockpit_PC12_Panel", "shadow": false, "surface": 0, "level": 0, "triangle_ordinals": [10312, 28924], "triangles_before": 32140, "triangles_after": 32138}, {"mesh": "cockpit_PC12_Panel", "shadow": false, "surface": 0, "level": 1, "triangle_ordinals": [14741, 15326], "triangles_before": 16070, "triangles_after": 16068}, {"mesh": "cockpit_PC12_Panel", "shadow": false, "surface": 0, "level": 2, "triangle_ordinals": [7113, 7537], "triangles_before": 8034, "triangles_after": 8032}, {"mesh": "cockpit_PC12_Panel", "shadow": false, "surface": 0, "level": 3, "triangle_ordinals": [2070, 2285], "triangles_before": 2660, "triangles_after": 2658}, {"mesh": "cockpit_PC12_Panel", "shadow": true, "surface": 0, "level": 0, "triangle_ordinals": [14673, 28020], "triangles_before": 32140, "triangles_after": 32138}, {"mesh": "cockpit_PC12_Panel", "shadow": true, "surface": 0, "level": 1, "triangle_ordinals": [14097, 15361], "triangles_before": 16070, "triangles_after": 16068}, {"mesh": "cockpit_PC12_Panel", "shadow": true, "surface": 0, "level": 2, "triangle_ordinals": [6605, 7594], "triangles_before": 8034, "triangles_after": 8032}, {"mesh": "cockpit_PC12_Panel", "shadow": true, "surface": 0, "level": 3, "triangle_ordinals": [1599, 2433], "triangles_before": 2660, "triangles_after": 2658}]
var failures: Array[String] = []
var removals: Array[Dictionary] = []

func _post_import(scene: Node) -> Object:
	failures.clear()
	removals.clear()
	var source := get_source_file()
	if source.get_base_dir() != "res://assets/original/pc12_master076" or source.get_file() not in ASSETS:
		push_error("PC12 LOD postprocess attached outside its single authorized cockpit asset: " + source)
		return null
	if Engine.get_version_info().major != 4 or Engine.get_version_info().minor != 6:
		push_error("PC12 LOD postprocess requires revalidation for this Godot storage version")
		return null
	_visit(scene)
	if removals.size() != EXPECTED_REPAIRS.size():
		failures.append("Unexpected finite cockpit repair count")
	else:
		for i in EXPECTED_REPAIRS.size():
			for key in EXPECTED_REPAIRS[i]:
				if removals[i].get(key) != EXPECTED_REPAIRS[i][key]:
					failures.append("Unexpected finite cockpit repair: " + str(i) + ":" + str(key))
	if not failures.is_empty():
		push_error("PC12 LOD postprocess rejected: " + "; ".join(failures))
		return null
	scene.set_meta("pc12_generated_lod_repair", {"policy": "exact_zero_area_indices_only.v1", "source": source, "removals": removals})
	print("PC12_LOD_REPAIR ", source.get_file(), " ", JSON.stringify(removals))
	return scene

func _visit(node: Node) -> void:
	if node is MeshInstance3D and str(node.name) == "cockpit_PC12_Panel":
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
