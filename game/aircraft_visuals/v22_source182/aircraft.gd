extends "res://family_aircraft.gd"
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## V22 source182 candidate adapter for authored source181; source123 API preserved; registry owns admission. Shared lifecycle; no procedural airframe.
const IDENTITY123 = preload("identity182.gd")
const CONTRACT123 = preload("res://aircraft_visuals/v22_source123/contracts123.gd")
const GROUPS123 = IDENTITY123.GROUPS
const LIVE123 := ["LiveV22MFD0", "LiveV22MFD1", "LiveV22MFD2", "LiveV22MFD3", "LiveV22CentralDisplay"]
const PARTS123 := ["fuselage", "wing_left", "wing_right", "tail_horizontal", "tail_vertical", "engine_0", "engine_1", "gear_left", "gear_right", "gear_nose"]
const GEAR_HEIGHT := 2.10
var source123_ready := false
var source123_error := "not_built"
var source123_groups: Dictionary = {}
var source123_manifest: Dictionary = {}
var source123_materials: Dictionary = {}
var _aircraft123 := ""
var _contract123: Dictionary = JSON.parse_string(IDENTITY123.ORIGINAL_JSON)
var _instances123: Dictionary = {}
var _owners123: Dictionary = {}
var _import_proofs123: Dictionary = {}
var _material_proofs123: Dictionary = {}
var _inactive_material_normalizations123: Dictionary = {}
var _live123: Array[MeshInstance3D] = []
var _nacelles: Array[Node3D] = []
var _v22_rotors: Array[Node3D] = []
var _v22_cyclics: Array[Node3D] = []
var _v22_flaperons: Array[Node3D] = []
var _v22_power_levers: Array[Node3D] = []
var _nacelle_fraction := 1.0

static func geometry_contract(profile: Dictionary = {}) -> Dictionary:
	return CONTRACT123.geometry_contract(profile)

func build(profile: Dictionary) -> void:
	_destroy_build123()
	_aircraft123 = str(profile.get("reference_id", ""))
	source123_error = ""
	if _aircraft123 not in ["mv22b", "cv22b"] or str(profile.get("family", "")) != "propeller":
		_reject123("profile_identity_or_family"); return
	var error := _prepare123()
	if not error.is_empty(): _reject123(error); return
	_time = 0.0; _instrument_clock = 0.0; _nacelle_fraction = 1.0
	super.build(profile)
	if not source123_error.is_empty(): _reject123(source123_error); return
	error = _verify_owners123(true)
	if error.is_empty(): error = verify_constructed123()
	if not error.is_empty(): _reject123(error); return
	source123_ready = true
	_stats.merge({"source_stage":181, "integration_stage":182, "source_only":true,
		"original_geometry":false, "geometry_authority":"saved source181 nacelles plus 26 inherited source123 groups; imported ArrayMesh",
		"source_sha256":IDENTITY123.SOURCE_SHA256, "source_group_count":28,
		"runtime_only_geometry":LIVE123.duplicate(), "cockpit_fov":68.0}, true)

func validate_manifest123(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != "v22_complete_master_runtime182.v1": return "manifest_schema"
	if not manifest.get("aircraft_id") is String: return "manifest_aircraft_identity_type"
	var id := str(manifest.get("aircraft_id", ""))
	if id not in ["mv22b", "cv22b"]: return "manifest_aircraft_identity"
	if not _aircraft123.is_empty() and id != _aircraft123: return "manifest_profile_identity"
	for field: String in ["stage", "source_stage", "integration_stage"]:
		var value: Variant = manifest.get(field)
		if not (value is int or value is float): return "manifest_stage_type:" + field
		if value != (182 if field == "integration_stage" else 181): return "manifest_stage:" + field
	if manifest.get("source_blend_sha256", "") != IDENTITY123.SOURCE_SHA256: return "manifest_source_identity"
	if not manifest.get("exports") is Dictionary or not _same_keys123(manifest.exports, GROUPS123): return "manifest_export_groups"
	if not manifest.get("materials") is Dictionary: return "manifest_materials_type"
	# Parse the pinned original JSON text with the same decoder as the manifest.
	# This retains exact keys/values while avoiding JSON-number vs Variant-literal types.
	var expected: Dictionary = JSON.parse_string(IDENTITY123.EXPECTED_JSON[id])
	for field: String in ["materials", "hardware_owner_specs", "owner_nodes", "runtime_owner_nodes", "live_displays", "physical_contract", "runtime_only_geometry", "nav_emitters", "source_objects", "exports", "texture_dependencies"]:
		if manifest.get(field) != expected[field]: return "manifest_identity:" + field
	# Exact full schema binding also rejects omitted/extra fields and altered provenance.
	if manifest != expected: return "manifest_identity"
	return ""

func _prepare123() -> String:
	var identity_script: Script = IDENTITY123
	var path: String = identity_script.resource_path.get_base_dir().path_join("manifests/" + _aircraft123 + "/manifest182.json")
	var error := _hash_error123(path, str(IDENTITY123.MANIFEST_SHA256[_aircraft123]))
	if not error.is_empty(): return "manifest:" + error
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary: return "manifest_parse"
	error = validate_manifest123(parsed)
	if not error.is_empty(): return error
	source123_manifest = parsed
	for shared: String in IDENTITY123.SHARED_PINS:
		error = _hash_error123(shared, str(IDENTITY123.SHARED_PINS[shared]))
		if not error.is_empty(): return "shared_contract:" + error
	error = _verify_manifest_metadata123()
	if not error.is_empty(): return error
	error = _verify_nav_manifest123()
	if not error.is_empty(): return error
	for role: String in parsed.materials:
		error = _verify_recipe123(parsed.materials[role])
		if not error.is_empty(): return "material_recipe:" + role + ":" + error
		var recipe: Dictionary = parsed.materials[role]
		if recipe.has("original_runtime"):
			var normalized := _runtime_recipe123(recipe.original_runtime)
			var changes: Dictionary = {}
			for key: String in ["emission_rgb", "emission_energy_multiplier"]:
				if recipe.original_runtime[key] != normalized[key]: changes[key] = {"manifest_value":recipe.original_runtime[key], "captured_value":normalized[key]}
			if not changes.is_empty(): _inactive_material_normalizations123[role] = changes
	for group: String in GROUPS123:
		var record: Dictionary = parsed.exports[group]
		var binding: Dictionary = IDENTITY123.IMPORTS[_aircraft123][group]
		var asset: String = str(record.asset_path)
		if asset != str(binding.asset_path): return "import_asset_identity:" + group
		error = _hash_error123(asset, str(record.sha256))
		if not error.is_empty(): return "export:" + group + ":" + error
		var facts152: Dictionary = {}
		if Portable152.is_payload_mode():
			# Original GLB length and import settings stay certified source facts, with mapped scene validation.
			facts152 = Portable152.source_descriptor_text(asset, str(record.sha256))
			if not str(facts152.get("error", "missing_source_facts")).is_empty(): return "export_open:" + group + ":" + str(facts152.get("error", "missing_source_facts"))
			if int(facts152.get("source_bytes", -1)) != int(record.bytes): return "export_bytes:" + group
		else:
			var file := FileAccess.open(asset, FileAccess.READ)
			if file == null: return "export_open:" + group
			var length := file.get_length(); file.close()
			if length != int(record.bytes): return "export_bytes:" + group
		error = _hash_error123(asset + ".import", str(binding.descriptor_sha256))
		if not error.is_empty(): return "descriptor:" + group + ":" + error
		var descriptor := ConfigFile.new()
		if Portable152.is_payload_mode():
			var descriptor_text152 := str(facts152.get("descriptor_text", ""))
			if str(facts152.get("descriptor_sha256", "")) != str(binding.descriptor_sha256) or descriptor_text152.sha256_text() != str(binding.descriptor_sha256): return "descriptor:" + group + ":hash_mismatch:" + asset + ".import"
			if descriptor.parse(descriptor_text152) != OK: return "descriptor_parse:" + group
		elif descriptor.load(asset + ".import") != OK: return "descriptor_parse:" + group
		if str(descriptor.get_value("deps", "source_file", "")) != asset or str(descriptor.get_value("remap", "path", "")) != str(binding.scene_path): return "import_path:" + group
		if str(descriptor.get_value("remap", "type", "")) != "PackedScene" or not bool(descriptor.get_value("params", "meshes/force_disable_compression", false)): return "import_type_or_precision:" + group
		if str(descriptor.get_value("params", "import_script/path", "")) != str(binding.import_script_path): return "import_script_path:" + group
		error = _hash_error123(str(binding.import_script_path), str(binding.import_script_sha256))
		if not error.is_empty(): return "import_script:" + group + ":" + error
		error = _hash_error123(str(binding.scene_path), str(binding.scene_sha256))
		if not error.is_empty(): return "import_scene:" + group + ":" + error
		var packed := ResourceLoader.load(str(binding.scene_path), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if packed == null: return "import_scene_load:" + group
		var state := packed.get_state()
		for index: int in state.get_node_count():
			if str(state.get_node_type(index)) not in ["Node3D", "MeshInstance3D"] or state.get_node_instance(index) != null: return "packed_node_type:" + group
			for property: int in state.get_node_property_count(index):
				if str(state.get_node_property_name(index, property)) == "script" and state.get_node_property_value(index, property) != null: return "packed_node_script:" + group
		var instance: Node = packed.instantiate()
		if not instance is Node3D:
			if is_instance_valid(instance): instance.free()
			return "import_root_type:" + group
		_instances123[group] = instance
		error = _inspect_source123(instance, group)
		if not error.is_empty(): return error
		_import_proofs123[group] = _geometry_signature123(instance)
	return ""

func _make_materials(_accent: Color) -> void:
	_materials.clear()

func _build_lights() -> void:
	# All four original lenses are saved source meshes in their true owner groups.
	pass

func _build_airframe_geometry() -> void:
	_length = CONTRACT123.LENGTH; _span = CONTRACT123.FIXED_SPAN; _radius = 1.30
	_eye = geometry_contract(_profile).cockpit_eye
	_owners123 = {"root":_root, "occupied_interior":_interior, "glazing":_glazing, "near_details":_details}
	for row: Dictionary in source123_manifest.runtime_owner_nodes:
		var key := str(row.key)
		if _owners123.has(key):
			if not _close_transform123(_owners123[key].transform, _transform123(row.local_to_parent)):
				source123_error = "shared_owner_rest:" + key; return
			continue
		if not _owners123.has(row.parent_key): source123_error = "owner_order:" + key; return
		var node := Node3D.new(); node.name = str(row.runtime_name)
		_owners123[row.parent_key].add_child(node)
		node.transform = _transform123(row.local_to_parent)
		_owners123[key] = node
		if key in PARTS123: _parts[key] = node
		if key.begins_with("gear_"): node.set_meta("gear_origin", node.position)
		if key.begins_with("flaperon_"):
			node.set_meta("hinge_basis", node.basis)
			node.set_meta("side", -1.0 if key.contains("_left_") else 1.0)
	for key: String in ["gear_left", "gear_right", "gear_nose"]: _gear.append(_owners123[key])
	for key: String in ["nacelle_left", "nacelle_right"]: _nacelles.append(_owners123[key])
	for key: String in ["proprotor_left", "proprotor_right"]: _v22_rotors.append(_owners123[key])
	for key: String in ["flaperon_left_inner", "flaperon_left_outer", "flaperon_right_inner", "flaperon_right_outer"]: _v22_flaperons.append(_owners123[key])
	for key: String in ["cyclic_0", "cyclic_1"]: _v22_cyclics.append(_owners123[key])
	for key: String in ["power_lever_0", "power_lever_1"]: _v22_power_levers.append(_owners123[key])
	for key: String in ["cargo_0", "cargo_1", "cargo_2", "cargo_3"]: _payload.append(_owners123[key])
	_ramp = _owners123.rear_ramp
	for group: String in GROUPS123:
		var spec: Dictionary = source123_manifest.hardware_owner_specs[group]
		var rest := _transform123(spec.owner_rest_to_aircraft)
		if not _close_transform123(rest.affine_inverse(), _transform123(spec.owner_rest_inverse)):
			source123_error = "source_inverse:" + group; return
		var owner: Node3D = _owners123[group]
		var actual_rest := _to_aircraft123(owner)
		# Original post-build ramp is identity; saved source used its closed pose.
		if group == "rear_ramp": actual_rest.basis = Basis(Vector3.RIGHT, -1.08)
		if not _close_transform123(actual_rest, rest): source123_error = "source_owner_rest:" + group; return
		var mount := Node3D.new(); mount.name = "SavedSourceInverseRest123_" + group
		mount.transform = _transform123(spec.owner_rest_inverse)
		mount.set_meta("inverse_rest_application_count", 1); mount.set_meta("source_export_group", group)
		owner.add_child(mount)
		var instance: Node3D = _instances123[group]
		mount.add_child(instance)
		source123_groups[group] = {"owner":owner, "mount":mount, "instance":instance}
		source123_error = _bind_materials123(instance, group)
		if not source123_error.is_empty(): return
	_build_live123()

func _build_live123() -> void:
	_display_viewport = SubViewport.new(); _display_viewport.name = "V22LiveAvionics"
	_display_viewport.size = Vector2i(1536,512); _display_viewport.disable_3d = true
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas = preload("res://instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	for row: Dictionary in _contract123.live_displays:
		var screen := MeshInstance3D.new(); screen.name = str(row.identifier)
		var quad := QuadMesh.new(); quad.size = Vector2(float(row.quad_size[0]), float(row.quad_size[1]))
		screen.mesh = quad; screen.transform = _transform123(row.local_to_parent)
		var material := StandardMaterial3D.new()
		material.albedo_texture = _display_viewport.get_texture()
		material.uv1_scale = _vector123(row.uv_scale); material.uv1_offset = _vector123(row.uv_offset)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		screen.material_override = material
		_interior.add_child(screen); _live123.append(screen)

func _verify_owners123(check_rest: bool) -> String:
	if not _same_keys123(_owners123, _contract123.owners.keys()) or not _same_keys123(_parts, PARTS123) or not _same_keys123(_base_transforms, PARTS123): return "constructed_owner_or_damage_set"
	for key: String in _contract123.owners:
		var row: Dictionary = _contract123.owners[key]
		var node := _owners123.get(key) as Node3D
		if not is_instance_valid(node): return "constructed_owner_missing:" + key
		var expected_parent: Node = self if row.parent_key == "aircraft" else _owners123[row.parent_key]
		if node.get_parent() != expected_parent: return "constructed_owner_parent:" + key
		if check_rest and (not _close_transform123(node.transform, _transform123(row.local_to_parent)) or not _close_transform123(_to_aircraft123(node), _transform123(row.local_to_aircraft))): return "constructed_owner_rest:" + key
		if key in PARTS123 and not _close_transform123(_base_transforms[key], _transform123(row.local_to_parent)): return "constructed_damage_base:" + key
	for spec: Array in [[_gear,["gear_left","gear_right","gear_nose"]], [_nacelles,["nacelle_left","nacelle_right"]], [_v22_rotors,["proprotor_left","proprotor_right"]], [_v22_flaperons,["flaperon_left_inner","flaperon_left_outer","flaperon_right_inner","flaperon_right_outer"]], [_v22_cyclics,["cyclic_0","cyclic_1"]], [_v22_power_levers,["power_lever_0","power_lever_1"]], [_payload,["cargo_0","cargo_1","cargo_2","cargo_3"]]]:
		if spec[0].size() != spec[1].size(): return "constructed_mechanism_count"
		for i: int in spec[1].size():
			if spec[0][i] != _owners123[spec[1][i]]: return "constructed_mechanism_owner:" + str(spec[1][i])
	if _ramp != _owners123.rear_ramp: return "constructed_ramp_owner"
	if not _rotors.is_empty() or not _blades.is_empty() or not _propellers.is_empty() or not _flaps.is_empty() or not _passengers.is_empty(): return "generic_mechanism_leak"
	if _door != null or _boom != null or _stick != null or _collective != null: return "generic_owner_leak"
	for node: Node3D in _gear:
		if not node.has_meta("gear_origin") or not (node.get_meta("gear_origin") as Vector3).is_equal_approx(_transform123(_contract123.owners[str(node.name)].local_to_parent).origin): return "gear_origin"
	for key: String in ["flaperon_left_inner", "flaperon_left_outer", "flaperon_right_inner", "flaperon_right_outer"]:
		var node: Node3D = _owners123[key]
		if not node.has_meta("hinge_basis") or not (node.get_meta("hinge_basis") as Basis).is_equal_approx(_transform123(_contract123.owners[key].local_to_parent).basis): return "flaperon_hinge:" + key
		if float(node.get_meta("side",0.0)) != (-1.0 if key.contains("_left_") else 1.0): return "flaperon_side:" + key
	if not _eye.is_equal_approx(Vector3(-0.48,0.9,-5.3)): return "cockpit_eye"
	return ""

func verify_constructed123() -> String:
	if not _same_keys123(source123_groups, GROUPS123) or not _same_keys123(_instances123, GROUPS123): return "constructed_groups"
	var error := validate_manifest123(source123_manifest)
	if not error.is_empty(): return "constructed_" + error
	error = _verify_owners123(false)
	if not error.is_empty(): return error
	var expected_meshes := 0; var expected_triangles := 10
	for group: String in GROUPS123:
		var row: Dictionary = source123_groups[group]
		if not is_instance_valid(row.owner) or not is_instance_valid(row.mount) or not is_instance_valid(row.instance): return "constructed_instance:" + group
		if row.owner != _owners123[group] or row.mount.get_parent() != row.owner or row.instance.get_parent() != row.mount or row.mount.get_child_count() != 1: return "constructed_owner:" + group
		if int(row.mount.get_meta("inverse_rest_application_count",0)) != 1 or not _close_transform123(row.mount.transform,_transform123(source123_manifest.exports[group].owner_rest_inverse)): return "constructed_inverse:" + group
		error = _inspect_source123(row.instance,group)
		if not error.is_empty(): return "post_batch:" + error
		if _geometry_signature123(row.instance) != _import_proofs123[group]: return "post_batch_geometry_changed:" + group
		error = _verify_bound_materials123(row.instance)
		if not error.is_empty(): return error
		expected_meshes += int(source123_manifest.exports[group].export_meshes)
		expected_triangles += int(source123_manifest.exports[group].triangles)
	var queue: Array[Node] = [_root]
	var actual_meshes := 0
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		for child: Node in node.get_children(): queue.append(child)
		if not node is MeshInstance3D or node in _live123: continue
		actual_meshes += 1
		var group := str(node.get_meta("source_export_group", ""))
		if not source123_groups.has(group) or not source123_groups[group].instance.is_ancestor_of(node): return "post_batch_non_source_mesh:" + str(node.name)
		if not source123_groups[group].owner.is_ancestor_of(node): return "post_batch_geometry_owner:" + group
	if actual_meshes != expected_meshes or _count_meshes(_root) != expected_meshes + 5 or _count_triangles(_root) != expected_triangles: return "post_batch_geometry_totals"
	return _verify_live123(true)

func _geometry_signature123(root_node: Node3D) -> String:
	var queue: Array[Node] = [root_node]
	var rows: Array = []
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		for child: Node in node.get_children(): queue.append(child)
		if not node is MeshInstance3D: continue
		var mesh: ArrayMesh = node.mesh
		rows.append([str(root_node.get_path_to(node)), node.transform, node.visible,
			node.cast_shadow, node.layers, node.gi_mode, _mesh_payload123(mesh)])
	var hash := HashingContext.new(); hash.start(HashingContext.HASH_SHA256)
	hash.update(var_to_bytes(rows))
	return hash.finish().hex_encode()

func _mesh_payload123(mesh: ArrayMesh, include_shadow: bool = true) -> Array:
	var storage: Array = mesh.get("_surfaces")
	var surfaces: Array = []
	for i: int in mesh.get_surface_count():
		var material := mesh.surface_get_material(i)
		surfaces.append([material.resource_name if material != null else "", mesh.surface_get_primitive_type(i),
			mesh.surface_get_arrays(i), storage[i].get("lods",[])])
	var shadow: Variant = null
	if include_shadow and mesh.shadow_mesh != null:
		shadow = _mesh_payload123(mesh.shadow_mesh, false)
	return [mesh.get_blend_shape_count(), surfaces, shadow]

func _destroy_build123() -> void:
	source123_ready = false
	for value: Variant in _instances123.values():
		if is_instance_valid(value) and value is Node and value.get_parent() == null: value.free()
	if is_instance_valid(_root):
		if _root.get_parent() != null: _root.get_parent().remove_child(_root)
		_root.free()
	_root = null; _interior = null; _glazing = null; _details = null
	_display_viewport = null; _display_canvas = null
	_door = null; _ramp = null; _boom = null; _stick = null; _collective = null
	_parts.clear(); _base_transforms.clear(); _materials.clear(); _rotors.clear(); _blades.clear(); _propellers.clear()
	_gear.clear(); _flaps.clear(); _payload.clear(); _passengers.clear(); _instruments.clear(); _telemetry.clear()
	_nacelles.clear(); _v22_rotors.clear(); _v22_cyclics.clear(); _v22_flaperons.clear(); _v22_power_levers.clear()
	_instances123.clear(); _owners123.clear(); _live123.clear(); _import_proofs123.clear(); _material_proofs123.clear()
	source123_groups.clear(); source123_materials.clear(); source123_manifest.clear(); _stats.clear()
	_inactive_material_normalizations123.clear()

func _reject123(error: String) -> void:
	_destroy_build123()
	source123_error = error
	push_error("V22 source123 rejected: " + error)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for value: Variant in _instances123.values():
			if is_instance_valid(value) and value is Node and value.get_parent() == null: value.free()

func source_summary123() -> Dictionary:
	return {"schema":"v22_source_summary123.v1", "source_stage":181, "integration_stage":182,
		"source_ready":source123_ready, "construction_error":source123_error, "source_only":source123_ready,
		"aircraft_id":_aircraft123, "source_sha256":IDENTITY123.SOURCE_SHA256,
		"manifest_sha256":IDENTITY123.MANIFEST_SHA256.get(_aircraft123,""),
		"source_groups":source123_groups.keys(), "runtime_live_planes":LIVE123.duplicate() if _live123.size() == 5 else [],
		"source_nav_emitters":source123_manifest.get("nav_emitters",[]), "owner_inverse_applications":1,
		"inactive_material_normalizations":_inactive_material_normalizations123.duplicate(true),
		"verification_scope":"actual construction after shared batching; external admission gates separate"}

func _verify_live123(after_mount: bool) -> String:
	if not is_instance_valid(_display_viewport) or _display_viewport.get_parent() != _interior or _display_viewport.size != Vector2i(1536,512) or not _display_viewport.disable_3d: return "live_viewport"
	if str(_display_viewport.name) != "V22LiveAvionics" or _display_viewport.render_target_update_mode != SubViewport.UPDATE_ONCE: return "live_viewport_mode"
	if not is_instance_valid(_display_canvas) or _display_canvas.get_parent() != _display_viewport or _display_canvas.get_script().resource_path != "res://instrument_display.gd": return "live_canvas"
	if not after_mount: _live123.clear()
	for i: int in LIVE123.size():
		var plane := _interior.get_node_or_null(LIVE123[i]) as MeshInstance3D
		if plane == null or not plane.mesh is QuadMesh or plane.get_parent() != _interior: return "live_plane:" + LIVE123[i]
		var row: Dictionary = _contract123.live_displays[i]
		if not _close_transform123(plane.transform, _transform123(row.local_to_parent)): return "live_transform:" + LIVE123[i]
		if not (plane.mesh as QuadMesh).size.is_equal_approx(Vector2(row.quad_size[0],row.quad_size[1])): return "live_size:" + LIVE123[i]
		var material := plane.get_active_material(0) as StandardMaterial3D
		if material == null or material.albedo_texture != _display_viewport.get_texture() or material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED: return "live_material:" + LIVE123[i]
		if not material.uv1_scale.is_equal_approx(_vector123(row.uv_scale)) or not material.uv1_offset.is_equal_approx(_vector123(row.uv_offset)): return "live_channels:" + LIVE123[i]
		if after_mount:
			if plane != _live123[i]: return "live_identity:" + LIVE123[i]
		else: _live123.append(plane)
	return ""

func _inspect_source123(root_node: Node3D, group: String) -> String:
	var queue: Array[Node] = [root_node]
	var meshes := 0; var triangles := 0; var zero_area := 0
	var roles: Array = []
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		if node.get_class() not in ["Node3D", "MeshInstance3D"] or node.get_script() != null: return "source_node_type:" + group
		if not _close_transform123((node as Node3D).transform, Transform3D.IDENTITY): return "nonidentity_export_transform:" + group
		for child: Node in node.get_children(): queue.append(child)
		if not node is MeshInstance3D: continue
		var mesh_node := node as MeshInstance3D
		if not mesh_node.mesh is ArrayMesh or mesh_node.skin != null: return "source_mesh_type:" + group
		var mesh := mesh_node.mesh as ArrayMesh
		if mesh.get_blend_shape_count() != 0: return "source_blend_shapes:" + group
		meshes += 1
		for surface: int in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES: return "source_primitive:" + group
			var material := mesh.surface_get_material(surface) as StandardMaterial3D
			if material == null or str(material.resource_name) not in source123_manifest.exports[group].materials: return "source_material_role:" + group
			if str(material.resource_name) not in roles: roles.append(str(material.resource_name))
			var arrays: Array = mesh.surface_get_arrays(surface)
			for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TANGENT]:
				if arrays[channel] == null: return "source_channel_missing:" + group
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			if vertices.is_empty() or normals.size() != vertices.size() or uvs.size() != vertices.size() or tangents.size() != vertices.size()*4: return "source_channel_count:" + group
			for index: int in vertices.size():
				if not vertices[index].is_finite() or not normals[index].is_finite() or not uvs[index].is_finite(): return "source_channel_nonfinite:" + group
				for axis: int in 4:
					if not is_finite(tangents[index*4+axis]): return "source_tangent_nonfinite:" + group
			for channel: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
				if arrays[channel] != null and not arrays[channel].is_empty(): return "source_skin_channels:" + group
			var indices := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] != null: indices = arrays[Mesh.ARRAY_INDEX]
			if indices.is_empty():
				indices.resize(vertices.size())
				for index: int in vertices.size(): indices[index] = index
			if indices.size()%3 != 0: return "source_indices_count:" + group
			for index: int in range(0,indices.size(),3):
				for corner: int in 3:
					if indices[index+corner] < 0 or indices[index+corner] >= vertices.size(): return "source_index_range:" + group
				var a: Vector3 = vertices[indices[index]]
				var b: Vector3 = vertices[indices[index+1]]
				var c: Vector3 = vertices[indices[index+2]]
				if (b-a).cross(c-a).length_squared() == 0.0: zero_area += 1
			triangles += int(indices.size()/3)
	var record: Dictionary = source123_manifest.exports[group]
	if meshes != int(record.export_meshes) or triangles != int(record.triangles) or zero_area != int(record.zero_area_triangles): return "source_geometry_counts:" + group + ":%d:%d:%d" % [meshes,triangles,zero_area]
	if not _same_set123(roles,record.materials): return "source_material_set:" + group
	return ""

func _bind_materials123(node: Node, group: String) -> String:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.set_meta("source_export_group", group)
		mesh_node.set_meta("integration_stage", 182)
		mesh_node.material_override = null
		for surface: int in mesh_node.mesh.get_surface_count():
			var role: String = mesh_node.mesh.surface_get_material(surface).resource_name
			if not source123_materials.has(role): source123_materials[role] = _source_material123(role,source123_manifest.materials[role])
			mesh_node.set_surface_override_material(surface,source123_materials[role])
	for child: Node in node.get_children():
		var error := _bind_materials123(child,group)
		if not error.is_empty(): return error
	return ""

func _source_material123(role: String, recipe: Dictionary) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = role
	if recipe.has("original_runtime"):
		# These are exact Godot values, already sRGB where Godot expects it.
		# Do not run original runtime colors through a second color conversion.
		var original: Dictionary = _runtime_recipe123(recipe.original_runtime)
		for key: String in original:
			if key in ["id","name","path","class","palette_keys","transparent"] or key.ends_with("_texture"): continue
			if key == "albedo_rgba": material.albedo_color = _color123(original[key])
			elif key == "emission_rgb": material.emission = _color123(original[key])
			elif key == "transparency_mode": material.transparency = int(original[key])
			elif key in ["uv1_scale","uv1_offset","uv2_scale","uv2_offset"]: material.set(key,_vector123(original[key]))
			else: material.set(key,original[key])
	else:
		material.albedo_color = _color123(recipe.color_rgba).linear_to_srgb()
		material.roughness = float(recipe.roughness); material.metallic = float(recipe.metallic)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if bool(recipe.transparent) else BaseMaterial3D.TRANSPARENCY_DISABLED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED if bool(recipe.double_sided) else BaseMaterial3D.CULL_BACK
		material.clearcoat_enabled = float(recipe.clearcoat) > 0.0; material.clearcoat = float(recipe.clearcoat)
		material.clearcoat_roughness = float(recipe.clearcoat_roughness)
		material.emission_enabled = float(recipe.emission_energy) > 0.0
		material.emission = _color123(recipe.emission_rgba).linear_to_srgb()
		material.emission_energy_multiplier = float(recipe.emission_energy)
		material.texture_repeat = bool(recipe.texture_repeat)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Source123 is scalar PBR. Runtime live textures belong only to retained planes.
	material.albedo_texture = null; material.normal_texture = null; material.normal_enabled = false
	material.roughness_texture = null; material.metallic_texture = null; material.ao_texture = null
	material.emission_texture = null; material.ao_enabled = false
	return material

func _runtime_recipe123(original: Dictionary) -> Dictionary:
	# The exporter records inactive Principled emission as white/zero, while
	# captured Godot uses black/one with emission disabled. Preserve the exact
	# captured inactive values; only this inert representation is normalized.
	# The manifest remains untouched. All active values must match exactly.
	var recipes: Dictionary = _contract123.material_recipes[_aircraft123]
	for expected: Dictionary in recipes.values():
		if original.get("palette_keys",[]) != expected.get("palette_keys",[]): continue
		var normalized: Dictionary = original.duplicate(true)
		if original.get("emission_enabled",null) == false and expected.get("emission_enabled",null) == false:
			normalized["emission_rgb"] = expected.emission_rgb
			normalized["emission_energy_multiplier"] = expected.emission_energy_multiplier
		var comparable: Dictionary = normalized.duplicate(true); comparable.erase("id")
		var captured: Dictionary = expected.duplicate(true); captured.erase("id")
		if comparable == captured: return normalized
	return {}

func _verify_recipe123(recipe: Dictionary) -> String:
	if recipe.has("original_runtime"):
		if not recipe.original_runtime is Dictionary: return "original_runtime_type"
		var original: Dictionary = recipe.original_runtime
		if not original.has("id"): return "original_runtime_id"
		if _runtime_recipe123(original).is_empty(): return "original_runtime_active_settings_not_exact"
		for key: String in original:
			if key.ends_with("_texture") and original[key] != {}: return "unsupported_original_texture"
		if bool(original.get("normal_enabled",false)) or bool(original.get("ao_enabled",false)): return "unsupported_original_map"
		return ""
	if str(recipe.get("color_space","")) != "linear": return "color_space"
	for key: String in ["color_rgba","roughness","metallic","transparent","double_sided","clearcoat","clearcoat_roughness","emission_rgba","emission_energy","texture_repeat"]:
		if not recipe.has(key): return "missing:" + key
	if not _numbers123(recipe.color_rgba,4) or not _numbers123(recipe.emission_rgba,4): return "color"
	for key: String in ["roughness","metallic","clearcoat","clearcoat_roughness","emission_energy"]:
		if not (recipe[key] is float or recipe[key] is int) or not is_finite(float(recipe[key])) or float(recipe[key]) < 0.0: return "scalar:" + key
	for key: String in ["transparent","double_sided","texture_repeat"]:
		if not recipe[key] is bool: return "boolean:" + key
	return ""

func _verify_manifest_metadata123() -> String:
	if source123_manifest.get("texture_dependencies",null) != {}: return "manifest_unexpected_textures"
	if not source123_manifest.get("hardware_owner_specs") is Dictionary or not _same_keys123(source123_manifest.hardware_owner_specs,GROUPS123): return "manifest_owner_specs"
	if not source123_manifest.get("source_objects") is Dictionary or source123_manifest.source_objects.is_empty(): return "manifest_source_objects"
	var assigned: Array = []
	for group: String in GROUPS123:
		var record: Dictionary = source123_manifest.exports[group]
		if not source123_manifest.hardware_owner_specs[group] is Dictionary: return "manifest_owner_spec_type:" + group
		var owner: Dictionary = source123_manifest.hardware_owner_specs[group]
		for key: String in ["runtime_owner","source_owner_name","owner_rest_to_aircraft","owner_rest_inverse","geometry_space","inverse_rest_application_count"]:
			if not owner.has(key) or not record.has(key) or owner[key] != record[key]: return "manifest_owner_binding:" + group + ":" + key
		if str(record.geometry_space) != "full_aircraft_rest" or int(record.inverse_rest_application_count) != 1 or str(record.source_owner_name).is_empty(): return "manifest_coordinate_rule:" + group
		if not record.get("source_objects") is Array or record.source_objects.is_empty(): return "manifest_group_objects:" + group
		var triangles := 0
		for name: Variant in record.source_objects:
			if not name is String or name in assigned or not source123_manifest.source_objects.has(name): return "manifest_object_assignment:" + group
			if str(name).begins_with("Live") or str(name).contains("ANALYTIC"): return "manifest_baked_live_or_proxy:" + str(name)
			var object_record: Variant = source123_manifest.source_objects[name]
			if not object_record is Dictionary or str(object_record.get("runtime_export","")) != group: return "manifest_object_group:" + str(name)
			triangles += int(object_record.get("triangles",-1)); assigned.append(name)
		if triangles != int(record.get("triangles",-1)): return "manifest_source_triangle_count:" + group
	if not _same_set123(assigned,source123_manifest.source_objects.keys()): return "manifest_unassigned_source_objects"
	var displays: Variant = source123_manifest.get("live_displays")
	if not displays is Array or displays.size() != 5: return "manifest_live_records"
	for i: int in LIVE123.size():
		var row: Variant = displays[i]
		var expected: Dictionary = _contract123.live_displays[i]
		if not row is Dictionary or str(row.get("name","")) != LIVE123[i] or str(row.get("runtime_parent","")) != "OccupiedInterior": return "manifest_live_identity"
		if int(row.get("channel",-1)) != int(expected.channel) or row.get("size") != expected.quad_size or row.get("position") != expected.local_to_parent.origin: return "manifest_live_contract"
		if row.get("source_record") != expected or row.get("local_to_parent") != expected.local_to_parent: return "manifest_live_original_record"
	return ""

func _verify_nav_manifest123() -> String:
	var rows: Variant = source123_manifest.get("nav_emitters")
	if not rows is Array or rows.size() != 4: return "source_nav_count"
	var expected: Dictionary = {"nacelle_left":"nacelle_left", "nacelle_right":"nacelle_right", "dorsal":"near_details", "tail":"tail_horizontal"}
	var seen: Array = []
	for row: Variant in rows:
		if not row is Dictionary: return "source_nav_record"
		var id: String = str(row.get("id",""))
		if not expected.has(id) or id in seen or str(row.get("group","")) != str(expected[id]): return "source_nav_owner"
		var role: String = str(row.get("material",""))
		if not source123_manifest.materials.has(role) or role not in source123_manifest.exports[expected[id]].get("materials",[]): return "source_nav_material"
		var recipe: Dictionary = source123_manifest.materials[role]
		var palette: String = "green" if id == "nacelle_right" else "white" if id == "tail" else "red"
		if not recipe.get("original_runtime") is Dictionary or recipe.original_runtime.get("palette_keys",[]) != [palette]: return "source_nav_original_recipe:" + id
		var source_object: String = str(row.get("source_object",""))
		if source_object.is_empty() or source_object not in source123_manifest.exports[expected[id]].source_objects: return "source_nav_object:" + id
		if role not in source123_manifest.source_objects[source_object].get("materials",[]): return "source_nav_object_material:" + id
		seen.append(id)
	return ""

func _verify_bound_materials123(node: Node) -> String:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.material_override != null: return "bound_material_override"
		for surface: int in mesh_node.mesh.get_surface_count():
			var role: String = mesh_node.mesh.surface_get_material(surface).resource_name
			var material := mesh_node.get_surface_override_material(surface) as StandardMaterial3D
			if material == null or material != source123_materials[role]: return "bound_surface_identity:" + role
			var recipe: Dictionary = source123_manifest.materials[role]
			if recipe.has("original_runtime"):
				var original: Dictionary = _runtime_recipe123(recipe.original_runtime)
				for key: String in original:
					if key in ["id","name","path","class","palette_keys","transparent"] or key.ends_with("_texture"): continue
					var property: String = {"albedo_rgba":"albedo_color", "emission_rgb":"emission", "transparency_mode":"transparency"}.get(key,key)
					var expected: Variant = original[key]
					if key in ["albedo_rgba","emission_rgb"]: expected = _color123(expected)
					elif key in ["uv1_scale","uv1_offset","uv2_scale","uv2_offset"]: expected = _vector123(expected)
					var actual: Variant = material.get(property)
					if expected is Color:
						if not (actual as Color).is_equal_approx(expected): return "bound_original_color:" + role + ":" + key
					elif expected is Vector3:
						if not (actual as Vector3).is_equal_approx(expected): return "bound_original_vector:" + role + ":" + key
					elif expected is float or expected is int:
						if actual == null or absf(float(actual)-float(expected)) > 0.000002: return "bound_original_scalar:" + role + ":" + key
					elif actual != expected: return "bound_original_property:" + role + ":" + key
			else:
				if not material.albedo_color.is_equal_approx(_color123(recipe.color_rgba).linear_to_srgb()): return "bound_color:" + role
				if not material.emission.is_equal_approx(_color123(recipe.emission_rgba).linear_to_srgb()): return "bound_emission:" + role
				for key: String in ["roughness","metallic","clearcoat","clearcoat_roughness"]:
					if absf(float(material.get(key))-float(recipe[key])) > 0.000002: return "bound_scalar:" + role + ":" + key
				if material.clearcoat_enabled != (float(recipe.clearcoat)>0.0) or material.emission_enabled != (float(recipe.emission_energy)>0.0): return "bound_enabled:" + role
				if absf(material.emission_energy_multiplier-float(recipe.emission_energy)) > 0.000002 or material.texture_repeat != bool(recipe.texture_repeat): return "bound_recipe:" + role
				var alpha: int = BaseMaterial3D.TRANSPARENCY_ALPHA if bool(recipe.transparent) else BaseMaterial3D.TRANSPARENCY_DISABLED
				var cull: int = BaseMaterial3D.CULL_DISABLED if bool(recipe.double_sided) else BaseMaterial3D.CULL_BACK
				if material.transparency != alpha or material.cull_mode != cull: return "bound_alpha_or_double_sided:" + role
			if material.albedo_texture != null or material.normal_texture != null or material.emission_texture != null or material.normal_enabled or material.ao_enabled: return "bound_unexpected_texture:" + role
	for child: Node in node.get_children():
		var error := _verify_bound_materials123(child)
		if not error.is_empty(): return error
	return ""

func _hash_error123(path: String, expected: String) -> String:
	if expected.length() != 64 or not expected.is_valid_hex_number(false): return "unbound_sha256:" + path
	# Stable runtime JSON and imported SCN are checked directly below.
	if path.get_extension() in ["gd", "glb", "import", "png", "ctex", "md5", "uid"]:
		var identity_error152 := Portable152.verify_identity(path, expected)
		if not identity_error152.is_empty(): return "hash_mismatch:" + path + ":" + identity_error152
		return ""
	if path.is_empty() or not FileAccess.file_exists(path): return "missing:" + path
	if FileAccess.get_sha256(path) != expected: return "hash_mismatch:" + path
	return ""

func _same_set123(left: Array, right: Array) -> bool:
	var a: Array = left.duplicate(); var b: Array = right.duplicate(); a.sort(); b.sort()
	return a == b

func _same_keys123(value: Dictionary, expected: Array) -> bool:
	return _same_set123(value.keys(),expected)

func _numbers123(value: Variant, count: int) -> bool:
	if not value is Array or value.size() != count: return false
	for number: Variant in value:
		if not (number is float or number is int) or not is_finite(float(number)): return false
	return true

func _valid_transform123(value: Variant) -> bool:
	if not value is Dictionary or not _numbers123(value.get("origin"),3): return false
	var columns: Variant = value.get("basis_columns")
	if not columns is Array or columns.size() != 3: return false
	for column: Variant in columns:
		if not _numbers123(column,3): return false
	return absf(_transform123(value).basis.determinant()) > 0.0000001

func _vector123(value: Array) -> Vector3:
	return Vector3(float(value[0]),float(value[1]),float(value[2]))

func _color123(value: Array) -> Color:
	return Color(float(value[0]),float(value[1]),float(value[2]),float(value[3]))

func _transform123(value: Dictionary) -> Transform3D:
	return Transform3D(Basis(_vector123(value.basis_columns[0]),_vector123(value.basis_columns[1]),_vector123(value.basis_columns[2])),_vector123(value.origin))

func _to_aircraft123(node: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current: Node = node
	while current != self and current is Node3D:
		result = (current as Node3D).transform * result
		current = current.get_parent()
	return result

func _close_transform123(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) <= 0.000002 and a.basis.x.distance_to(b.basis.x) <= 0.000002 and a.basis.y.distance_to(b.basis.y) <= 0.000002 and a.basis.z.distance_to(b.basis.z) <= 0.000002

## Original V22 motion and access methods, byte-for-byte from guarded original.

func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,nacelle_blend:float=1.0)->void:
	super.animate(dt,engine_spool,gear_down,flaps,nacelle_blend)
	_nacelle_fraction=clampf(float(_telemetry.get("nacelle_blend",_telemetry.get("nacelle",nacelle_blend))),0.0,1.0)
	for i in _nacelles.size():
		_nacelles[i].rotation.x=_nacelle_fraction*PI*0.5
		_v22_rotors[i].rotation.z=fmod(_v22_rotors[i].rotation.z+dt*engine_spool*36.0*(1.0 if i==0 else -1.0),TAU)
	if is_instance_valid(_ramp):_ramp.rotation.x=lerpf(-1.08,asin((GEAR_HEIGHT-1.0)/3.04),_door_fraction)
	var controls:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO)
	for cyclic in _v22_cyclics:cyclic.rotation=Vector3(controls.y*0.23,0,-controls.x*0.25)
	for lever in _v22_power_levers:lever.rotation.x=-0.32*float(_telemetry.get("throttle",engine_spool))
	for flap in _v22_flaperons:
		var angle:float=float(_telemetry.get("flap_extension",float(flaps)))*0.145+controls.x*float(flap.get_meta("side"))*0.12
		flap.basis=Basis(flap.get_meta("hinge_basis"))*Basis(Vector3.RIGHT,clampf(angle,-0.25,0.65))

func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-0.15,0,0)),_eye)

func cabin_bounds()->AABB:return geometry_contract(_profile).cabin_bounds

func cabin_entry()->Vector3:return Vector3(0,0.42,-3.2)

func door_exit()->Vector3:return Vector3(0,-GEAR_HEIGHT+1.65,8.0)

func cargo_loading_point()->Vector3:return Vector3(0,-GEAR_HEIGHT,11.2)

func get_geometry_stats()->Dictionary:
	var result:=super.get_geometry_stats();result.merge({"reference_id":_profile.get("reference_id","mv22b"),"fixed_wing":true,"tilting_nacelles":2,"proprotor_blades_each":3,"vertical_fins":2,"has_rotor":true,"has_operational_ramp":true,"nacelle_fraction":_nacelle_fraction,"dimension_contract":geometry_contract(_profile)},true);return result
