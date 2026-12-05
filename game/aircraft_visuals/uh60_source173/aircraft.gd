extends "lamp173.gd"
## Original130 Spot and fixture plus two source-backed physical side lamps. No132 base.
const VALUE150 = preload("identity173.gd")
var source150_ready := false
var source150_error := "not_configured"
var pair150_root: Node3D
var pair150_meshes: Array[MeshInstance3D] = []
var pair150_lights: Array[OmniLight3D] = []
var _config150: Dictionary = {}
var _geometry150: Dictionary = {}
var _descriptor150: Dictionary = {}
var _authority150: Dictionary = {}

func _configure151() -> String:
	source150_error = ""
	var config := IDENTITY128.runtime_config151()
	var error := super._configure151()
	if not error.is_empty(): return error
	_config150 = config.duplicate(true)
	source150_error = ""
	for kind: String in ["geometry", "descriptor"]:
		var path := str(config.get("pair_" + kind + "_path", ""))
		var pin := str(config.get("pair_" + kind + "_sha256", ""))
		if pin.length() != 64 or FileAccess.get_sha256(path) != pin: return _reject150("source_hash:" + kind)
	if FileAccess.get_sha256(str(config.omni_authority_path)) != str(config.omni_authority_sha256): return _reject150("authority_hash")
	_geometry150 = _read128(str(config.pair_geometry_path))
	_descriptor150 = _read128(str(config.pair_descriptor_path))
	_authority150 = _read128(str(config.omni_authority_path))
	if _geometry150.get("meshes", []).size() != 4 or _descriptor150.get("lamps", []).size() != 2: return _reject150("source_counts")
	for data: Dictionary in [_geometry150, _descriptor150]:
		for kind: String in ["master", "check"]:
			if data["source_" + kind].path != config["pair_" + kind + "_path"] or data["source_" + kind].sha256 != config["pair_" + kind + "_sha256"]: return _reject150("source_identity:" + kind)
	for i: int in 2:
		var row: Dictionary = _descriptor150.lamps[i]
		if not VALUE150.equal(row.godot.properties, _authority150.target_properties): return _reject150("light_authority")
		if not VALUE150.approx_json(row.godot.position, _authority150.positions[i], .000001): return _reject150("light_position")
	for mesh: Dictionary in _geometry150.meshes:
		for surface: Dictionary in mesh.surfaces:
			if not VALUE150.equal(surface.material, _geometry130.surfaces[0].material) and not VALUE150.equal(surface.material, _geometry130.surfaces[1].material): return _reject150("new_material_recipe")
	if config.has("pair_scene_path") and FileAccess.get_sha256(str(config.pair_scene_path)) != str(config.pair_scene_sha256): return _reject150("saved_scene_hash")
	return ""

func build(profile: Dictionary) -> void:
	source150_ready = false; source150_error = ""
	super.build(profile)
	if not source130_ready:
		if source150_error.is_empty(): source150_error = "original130:" + source130_error
		return
	if not _config150.has("pair_scene_path"):
		_reject150("saved_scene_required"); return
	var scene := ResourceLoader.load(str(_config150.pair_scene_path), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if scene == null: _reject150("pair_scene_type"); return
	var raw: Node = scene.instantiate()
	if not raw is Node3D:
		if is_instance_valid(raw): raw.free()
		_reject150("pair_scene_root"); return
	pair150_root = raw as Node3D
	add_child(pair150_root)
	for row: Dictionary in _geometry150.meshes: pair150_meshes.append(pair150_root.get_node_or_null(NodePath(str(row.object_name))) as MeshInstance3D)
	for i: int in 2:
		var fixture: Node3D = pair150_root.get_node_or_null("UH60SideFixture150_Neg" if i == 0 else "UH60SideFixture150_Pos") as Node3D
		if not is_instance_valid(fixture): _reject150("pair_fixture_binding"); return
		pair150_lights.append(fixture.get_node_or_null(NodePath(str(_descriptor150.lamps[i].object_name))) as OmniLight3D)
	scene = null
	source150_error = verify_pair150(); source150_ready = source150_error.is_empty()
	if not source150_ready:
		_reject150(source150_error); return
	_stats.merge({"integration_stage":173, "source_stage":173, "source_sha256":IDENTITY128.SOURCE_SHA256, "inherited_base_source_sha256":IDENTITY128.SOURCE_SHA256, "source150_master_sha256":str(_config150.pair_master_sha256), "source150_check_sha256":str(_config150.pair_check_sha256), "inherited_base_source_stage":173, "inherited_base_integration_stage":173, "original_lamp_source_stage":130, "mesh_count":_count_meshes(self), "triangles":_count_triangles(self), "local_light_count":3}, true)
	return

func verify_light130() -> String:
	if not source128_ready: return "base128_not_ready"
	var error := verify_constructed128()
	if not error.is_empty(): return "base128:" + error
	if not is_instance_valid(lamp130_root) or lamp130_root.get_parent() != self or _root.is_ancestor_of(lamp130_root): return "lamp_aircraft_parent"
	if not is_instance_valid(lamp130_light) or lamp130_light.get_parent() != lamp130_root or lamp130_meshes.size() != 1: return "lamp_bindings"
	error = _inspect130()
	if not error.is_empty(): return error
	if _count_meshes(lamp130_root) != 1 or _count_triangles(lamp130_root) != 20: return "original130_geometry_counts"
	var added_meshes: int = _count_meshes(pair150_root) if is_instance_valid(pair150_root) else 0
	var added_triangles: int = _count_triangles(pair150_root) if is_instance_valid(pair150_root) else 0
	if _count_meshes(self) != 137 + added_meshes or _count_triangles(self) != int(source128_contract.counts.source_triangles) + 32 + added_triangles: return "full_aircraft_geometry_counts"
	return ""

func verify_pair150() -> String:
	if not is_instance_valid(pair150_root) or pair150_root.get_parent() != self or pair150_root.transform != Transform3D.IDENTITY: return "pair_parent"
	if pair150_meshes.size() != 4 or pair150_lights.size() != 2: return "pair_counts"
	var light_count := 0
	for node: Node in find_children("*", "Light3D", true, false):
		light_count += 1
		if node != lamp130_light and node not in pair150_lights: return "unexpected_light"
	if light_count != 3: return "aircraft_light_count"
	for i: int in 4:
		var node: MeshInstance3D = pair150_meshes[i]
		var row: Dictionary = _geometry150.meshes[i]
		if not is_instance_valid(node): return "mesh_binding:" + str(i)
		if not node.mesh is ArrayMesh: return "mesh_type:" + str(i)
		if str(node.name) != row.object_name or node.transform != transform128(row.transform) or node.mesh.get_surface_count() != row.surfaces.size(): return "mesh_identity"
		if not node.visible or node.cast_shadow != int(row.get("cast_shadow", 1)) or node.layers != int(row.get("layers", 1)): return "mesh_flags"
		if node.material_override != null or node.material_overlay != null: return "mesh_override"
		for si: int in row.surfaces.size():
			var surface: Dictionary = row.surfaces[si]
			var arrays: Array = node.mesh.surface_get_arrays(si)
			if arrays.size() != Mesh.ARRAY_MAX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array or not arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array or not arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array or not arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array or not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array: return "array_type:" + str(i) + ":" + str(si)
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]; var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]; var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if positions.size() != surface.positions.size() or indices.size() != surface.indices.size() or normals.size() != positions.size() or uv.size() != positions.size() or tangents.size() != positions.size()*4: return "array_count"
			for v: int in positions.size():
				if positions[v].distance_to(_v3128(surface.positions[v])) > .000003 or normals[v].distance_to(_v3128(surface.normals[v])) > .00015: return "position_normal"
				if uv[v].distance_to(Vector2(surface.uv[v][0],surface.uv[v][1])) > .000003: return "uv"
				var tangent := Vector3(tangents[v*4], tangents[v*4+1], tangents[v*4+2])
				if tangent.distance_to(_v3128(surface.tangents[v])) > .00015 or not is_equal_approx(tangents[v*4+3], float(surface.tangents[v][3])): return "tangent"
			for v: int in indices.size():
				if indices[v] != int(surface.indices[v]): return "index"
			var material: Material = node.get_active_material(si)
			if not material is StandardMaterial3D: return "material_type:" + str(i) + ":" + str(si)
			for key: String in surface.material:
				if not VALUE150.approx_json(VALUE150.json_value(material.get(key)), surface.material[key], .000001): return "material:" + key
	for i: int in 2:
		var light: OmniLight3D = pair150_lights[i]
		if not is_instance_valid(light): return "light_binding:" + str(i)
		var fixture: Node3D = pair150_root.get_node_or_null("UH60SideFixture150_Neg" if i == 0 else "UH60SideFixture150_Pos") as Node3D
		if not is_instance_valid(fixture): return "pair_fixture_binding"
		if light.get_parent() != fixture: return "fixture_light_binding"
		var descriptor: Dictionary = _descriptor150.lamps[i].godot
		var axes: Array = descriptor.basis_columns
		if light.position != _v3128(descriptor.position) or light.basis != Basis(_v3128(axes[0]), _v3128(axes[1]), _v3128(axes[2])): return "light_transform"
		for key: String in _authority150.target_properties:
			if key == "light_projector":
				if light.get(key) != null: return "light_projector"
			elif not VALUE150.approx_json(VALUE150.json_value(light.get(key)), _authority150.target_properties[key], .000001): return "light_property:" + key
	if _count_meshes(pair150_root) != 4 or _count_triangles(pair150_root) != int(_geometry150.counts.triangles): return "pair_geometry_counts"
	return verify_light130()

func pair_witness150() -> Dictionary:
	assert(verify_pair150() == "")
	var lights: Array = []; var meshes: Array = []
	for light: OmniLight3D in pair150_lights:
		var properties := {}
		for key: String in _authority150.target_properties:
			properties[key] = "<Object#null>" if key == "light_projector" else VALUE150.json_value(light.get(key))
		lights.append({"name":str(light.name), "class":light.get_class(), "id_i64":signed_id150(light), "parent_id_i64":signed_id150(light.get_parent()), "position":light.position, "basis_columns":VALUE150.json_value(light.basis), "aircraft_transform":VALUE150.relative_to_actor130(self,light), "properties":properties})
	for node: MeshInstance3D in pair150_meshes:
		var surfaces: Array = []
		for si: int in node.mesh.get_surface_count():
			var material: Material = node.get_active_material(si)
			surfaces.append({"geometry_sha256":VALUE150.hash_value130(node.mesh.surface_get_arrays(si)), "material_id_i64":signed_id150(material)})
		meshes.append({"name":str(node.name), "node_id_i64":signed_id150(node), "mesh_id_i64":signed_id150(node.mesh), "surfaces":surfaces})
	return {"source_geometry_sha256":_config150.pair_geometry_sha256, "source_descriptor_sha256":_config150.pair_descriptor_sha256, "source_master_sha256":_config150.pair_master_sha256, "source_check_sha256":_config150.pair_check_sha256, "property_authority_sha256":_config150.omni_authority_sha256, "actual_geometry_matches_source":true, "fixture_count":2, "mount_count":2, "mesh_count":4, "triangles":_count_triangles(pair150_root), "local_light_count":3, "physical_omni_count":2, "virtual132_count":0, "lights":lights, "meshes":meshes}

func signed_id150(value: Object) -> String:
	var identity: int = value.get_instance_id()
	assert(identity != 0 and is_instance_id_valid(identity) and instance_from_id(identity) == value)
	return str(identity)

func _reject150(error: String) -> String:
	release_candidate128(); source150_error = error
	source128_error = "pair150:" + error; source130_error = "pair150:" + error
	return error

func release_candidate128() -> void:
	source150_ready = false
	pair150_meshes.clear(); pair150_lights.clear()
	if is_instance_valid(pair150_root):
		if pair150_root.get_parent() != null: pair150_root.get_parent().remove_child(pair150_root)
		pair150_root.free()
	pair150_root = null
	_geometry150.clear(); _descriptor150.clear(); _authority150.clear()
	super.release_candidate128()
