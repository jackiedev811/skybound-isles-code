extends RefCounted
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Fixed family paths, saved-source identity and complete export preflight.
const COMPONENTS := ["fuselage", "engine_0", "engine_1", "canard_left", "canard_right", "wing_left", "wing_right", "tail_horizontal", "tail_vertical", "gear_left", "gear_right", "gear_nose"]
const OPTICAL_SHADER := "res://aircraft_visuals/fighter_canopy_glass.gdshader"
const COORDINATES := "metres; full game xyz; Blender(x,-z,y), glTFYup restores gamexyz; moving parent offset=-pivot"

static func digest(path: String) -> String:
	if not FileAccess.file_exists(path): return ""
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(FileAccess.get_file_as_bytes(path))
	return context.finish().hex_encode()

static func hash_valid(value: Variant) -> bool:
	if not value is String or value.length() != 64: return false
	for character in value:
		if character not in "0123456789abcdef": return false
	return true

static func numbers_valid(value: Variant, size: int) -> bool:
	if not value is Array or value.size() != size: return false
	for number in value:
		if not (number is float or number is int) or not is_finite(float(number)): return false
	return true

static func v3(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))

static func gear_id(item: Dictionary) -> String:
	return str(item.get("leg_id", item.get("id", "")))

static func gear_origin(item: Dictionary) -> Vector3:
	return v3(item.get("origin_game_xyz", item.get("pivot_game_xyz", [])))

static func control_group(item: Dictionary) -> String:
	return str(item.get("group", item.get("export", "")))

static func validate(manifest: Dictionary, config: Dictionary) -> String:
	var family := str(config.get("aircraft_id", ""))
	if family not in ["f22a", "su27s", "rafale_c"]: return "unknown_aircraft"
	if str(config.get("directory", "")) != "res://assets/original/" + family + "_master080/": return "wrong_source_directory"
	var identity: Dictionary = config.get("identity", {})
	for field: String in ["manifest_sha256", "source_blend_sha256", "exporter_sha256", "optical_shader_sha256"]:
		if not hash_valid(identity.get(field)): return "unfrozen_source_identity:" + field
	if manifest.get("schema") != "fighter_master_runtime.v1": return "wrong_schema"
	if int(manifest.get("stage", 0)) != 80: return "wrong_stage"
	if manifest.get("aircraft_id") != family: return "wrong_aircraft"
	if manifest.get("acceptance") != "SAVED_SOURCE_REQUIRES_EXTERNAL_ADMISSION": return "invalid_source_authority_label"
	if manifest.get("source_unchanged_by_export") != true: return "unverified_saved_source_export"
	if manifest.get("coordinate_system") != COORDINATES: return "wrong_coordinate_system"
	for field: String in ["source_blend_sha256", "source_blend_path", "exporter_sha256", "exporter_path"]:
		if manifest.get(field) != identity.get(field): return "source_identity_mismatch:" + field
	for field: String in ["exports", "materials", "texture_dependencies", "physical_contract", "source_objects"]:
		if not manifest.get(field) is Dictionary: return "missing_dictionary:" + field
	for field: String in ["primary_controls", "flaps", "gear", "live_displays", "runtime_only_geometry"]:
		if not manifest.get(field) is Array: return "missing_array:" + field
	if not manifest.flaps.is_empty(): return "unsupported_additional_flap_model"
	if not identity.get("export_groups") is Array or manifest.exports.size() != identity.export_groups.size(): return "wrong_export_group_count"
	for group: String in identity.export_groups:
		if not manifest.exports.get(group) is Dictionary: return "missing_group:" + group
		var item: Dictionary = manifest.exports[group]
		if str(item.get("file", "")) != family + "_" + group + "080.glb": return "wrong_export_path:" + group
		if not hash_valid(item.get("sha256")) or int(item.get("bytes", 0)) <= 0: return "invalid_export_identity:" + group
		if int(item.get("triangles", 0)) <= 0 or int(item.get("export_meshes", 0)) <= 0: return "empty_export:" + group
		if str(item.get("runtime_parent", "")) not in config.components + ["interior", "glazing", "OccupiedInterior", "ExteriorGlazing"]: return "invalid_damage_parent:" + group
		if not numbers_valid(item.get("pivot_game_xyz"), 3) or not numbers_valid(item.get("attach_offset_game_xyz"), 3): return "invalid_attachment:" + group
		if (v3(item.pivot_game_xyz) + v3(item.attach_offset_game_xyz)).length() > 0.000001: return "non_inverse_attachment:" + group
		if not item.get("materials") is Array or item.materials.is_empty(): return "missing_materials:" + group
		if not item.get("source_objects") is Array or item.source_objects.is_empty(): return "missing_source_objects:" + group
		for role: String in item.materials:
			if not manifest.materials.has(role): return "unknown_material:" + role
		for object_name: String in item.source_objects:
			if not manifest.source_objects.get(object_name) is Dictionary: return "missing_source_object:" + object_name
			if manifest.source_objects[object_name].get("runtime_export") != group: return "source_object_owner_mismatch:" + object_name
	for role: String in manifest.materials:
		if not role.begins_with(str({"f22a":"F22_", "su27s":"SU27_", "rafale_c":"RAFALE_"}[family])): return "invalid_material_role:" + role
		if not manifest.materials[role] is Dictionary: return "invalid_material_recipe:" + role
		var recipe: Dictionary = manifest.materials[role]
		if recipe.get("color_space") != "linear" or not numbers_valid(recipe.get("color_rgba"), 4): return "invalid_material_color:" + role
		for field: String in ["roughness", "metallic", "normal_scale", "clearcoat", "clearcoat_roughness", "emission_energy"]:
			if not numbers_valid([recipe.get(field)], 1): return "incomplete_material_recipe:" + role
		for field: String in ["transparent", "double_sided", "texture_repeat"]:
			if not recipe.get(field) is bool: return "invalid_material_flag:" + role
		if not numbers_valid(recipe.get("emission_rgba"), 4): return "invalid_material_emission:" + role
		for field: String in ["albedo_texture", "normal_texture", "orm_texture"]:
			if recipe.has(field) and not manifest.texture_dependencies.has(str(recipe[field])): return "unhashed_texture:" + role
		if recipe.has("runtime_shader"):
			if recipe.runtime_shader != OPTICAL_SHADER or not recipe.get("runtime_shader_parameters") is Dictionary: return "invalid_optical_shader:" + role
			var parameters: Dictionary = recipe.runtime_shader_parameters
			if parameters.size() != 3 or not numbers_valid(parameters.get("glass_tint"), 4): return "invalid_optical_parameters:" + role
			for parameter: String in ["glass_roughness", "edge_opacity"]:
				if not numbers_valid([parameters.get(parameter)], 1): return "invalid_optical_parameters:" + role
	for path: String in manifest.texture_dependencies:
		if not path.begins_with("res://assets/") or ".." in path or "\\" in path or not hash_valid(manifest.texture_dependencies[path]): return "invalid_texture_dependency"
	var error := _validate_contract(manifest, config)
	if not error.is_empty(): return error
	error = _validate_controls(manifest)
	if not error.is_empty(): return error
	error = _validate_gear(manifest, family)
	if not error.is_empty(): return error
	error = _validate_displays(manifest, family)
	if not error.is_empty(): return error
	return _validate_navigation(manifest, config)

static func _same_json(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float): return float(a) == float(b)
	if a is Array and b is Array:
		if a.size() != b.size(): return false
		for index in a.size():
			if not _same_json(a[index], b[index]): return false
		return true
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size(): return false
		for key in a:
			if not b.has(key) or not _same_json(a[key], b[key]): return false
		return true
	return a == b

static func _validate_contract(manifest: Dictionary, config: Dictionary) -> String:
	# Frozen metadata is an exact binding, not a replacement physical contract.
	# Admission separately compares the own static contract to the legacy snapshot.
	var snapshot: Dictionary = config.identity.get("mechanical_snapshot", {})
	for field: String in ["physical_contract", "primary_controls", "gear", "live_displays", "nozzles", "gear_doors", "cockpit_controls", "navigation_lights", "runtime_only_geometry"]:
		if not snapshot.has(field) or not _same_json(manifest.get(field), snapshot[field]): return "changed_source_mechanics:" + field
	var physical: Dictionary = manifest.physical_contract
	var contract: Dictionary = config.contract
	for field: String in ["reference_id", "length", "wingspan", "height"]:
		if not _same_json(physical.get(field), contract.get(field)): return "changed_physical_contract:" + field
	var eye: Variant = physical.get("cockpit_eye", physical.get("cockpit_eye_game_xyz"))
	if not numbers_valid(eye, 3) or v3(eye).distance_to(contract.cockpit_eye) > 0.000001: return "changed_cockpit_eye"
	var pitch: float = float(physical.get("cockpit_pitch", physical.get("cockpit_pitch_rad", 1)))
	if pitch != (-0.20 if config.aircraft_id == "rafale_c" else -0.13): return "changed_cockpit_pitch"
	if physical.has("gear_height") and float(physical.gear_height) != float(contract.gear_height): return "changed_gear_height"
	for field: String in ["nose_z", "tail_z"]:
		if physical.has(field) and float(physical[field]) != float(contract.geometry_datum[field]): return "changed_geometry_datum:" + field
	if not snapshot.get("attachments") is Dictionary or snapshot.attachments.size() != manifest.exports.size(): return "missing_frozen_attachments"
	for group: String in manifest.exports:
		var item: Dictionary = manifest.exports[group]
		var attachment: Dictionary = {"runtime_parent":item.runtime_parent, "pivot_game_xyz":item.pivot_game_xyz, "attach_offset_game_xyz":item.attach_offset_game_xyz}
		if item.has("runtime_node"): attachment.runtime_node = item.runtime_node
		if not _same_json(attachment, snapshot.attachments.get(group)): return "changed_source_attachment:" + group
	return ""

static func _validate_controls(manifest: Dictionary) -> String:
	var seen: Dictionary = {}
	var allowed := ["leading_edge_flap", "flaperon", "aileron", "stabilator", "tailplane", "rudder", "canard", "elevon", "gear_door", "nozzle", "sidestick", "stick", "throttle", "cockpit_stick", "cockpit_throttle"]
	for value in manifest.primary_controls:
		if not value is Dictionary: return "invalid_control_record"
		var control: Dictionary = value
		var group := control_group(control)
		if seen.has(group) or not manifest.exports.has(group): return "invalid_control_group:" + group
		seen[group] = true
		var kind := str(control.get("kind", ""))
		if kind not in allowed: return "unknown_control_kind:" + group
		if kind in ["sidestick", "stick", "throttle", "cockpit_stick", "cockpit_throttle"]: continue
		var axis: Variant = control.get("axis_game_xyz")
		if not numbers_valid(axis, 3) or v3(axis).length_squared() < 0.25: return "invalid_control_axis:" + group
		if control.has("pivot_game_xyz") and (not numbers_valid(control.pivot_game_xyz, 3) or v3(control.pivot_game_xyz).distance_to(v3(manifest.exports[group].pivot_game_xyz)) > 0.000002): return "inconsistent_control_pivot:" + group
		for field: String in ["gain", "flap_gain", "roll_gain", "pitch_gain", "yaw_gain", "extension_gain", "min_angle_rad", "max_angle_rad"]:
			if control.has(field) and not numbers_valid([control[field]], 1): return "nonfinite_control_gain:" + group
	var required: Array = ["canard_left", "canard_right", "elevon_left_0", "elevon_right_0", "rudder"] if manifest.aircraft_id == "rafale_c" else ["flaperon_left", "flaperon_right", "rudder_left", "rudder_right"]
	for group: String in required:
		if not seen.has(group): return "missing_primary_control:" + group
	return ""

static func _validate_gear(manifest: Dictionary, _family: String) -> String:
	if manifest.gear.size() != 3: return "wrong_gear_count"
	var seen: Dictionary = {}
	for value in manifest.gear:
		if not value is Dictionary: return "invalid_gear_record"
		var gear: Dictionary = value
		var id := gear_id(gear)
		if id not in ["gear_left", "gear_right", "gear_nose"] or seen.has(id): return "invalid_gear_id"
		seen[id] = true
		if not numbers_valid(gear.get("origin_game_xyz", gear.get("pivot_game_xyz")), 3): return "invalid_gear_origin:" + id
		if not numbers_valid(gear.get("wheel_center_game_xyz"), 3): return "invalid_wheel_center:" + id
		var radius: float = float(gear.get("wheel_radius_m", gear.get("radius_m", -1)))
		if not is_finite(radius) or radius <= 0: return "invalid_wheel_envelope:" + id
		if not manifest.exports.has(id) or manifest.exports[id].runtime_parent != id: return "unbound_source_gear:" + id
	return ""

static func _validate_displays(manifest: Dictionary, family: String) -> String:
	var expected_count: int = 4 if family == "f22a" else 1 if family == "su27s" else 3
	if manifest.live_displays.size() != expected_count: return "wrong_live_display_count"
	var names: Array[String] = []
	for index in manifest.live_displays.size():
		var record: Dictionary = manifest.live_displays[index]
		if not record.get("name") is String or str(record.name).is_empty(): return "invalid_live_display_name"
		if not numbers_valid(record.get("position_game_xyz"), 3) or not numbers_valid(record.get("size_m"), 2): return "invalid_live_display_plane"
		var viewport: Variant = record.get("viewport_px", record.get("viewport_size"))
		if not numbers_valid(viewport, 2): return "invalid_live_viewport"
		if family == "f22a" and int(record.get("display_index", -1)) != index: return "changed_display_order"
		names.append(str(record.name))
	if not _same_json(manifest.runtime_only_geometry, names): return "unexpected_runtime_geometry"
	return ""

static func _validate_navigation(manifest: Dictionary, config: Dictionary) -> String:
	var anchors: Array = config.contract.get("navigation_light_anchors", [])
	if not manifest.get("navigation_lights") is Array or manifest.navigation_lights.size() != anchors.size(): return "missing_source_navigation_lights"
	for i in anchors.size():
		var record: Dictionary = manifest.navigation_lights[i]
		var anchor: Dictionary = anchors[i]
		if record.get("component") != anchor.component or record.get("material") != anchor.material: return "changed_navigation_owner"
		if not numbers_valid(record.get("position_game_xyz"), 3) or v3(record.position_game_xyz).distance_to(anchor.position) > .000001: return "changed_navigation_anchor"
		if float(record.get("diameter_m", 0)) != float(anchor.diameter_m): return "changed_navigation_envelope"
		var group: String = str(record.get("group", ""))
		if not manifest.exports.has(group) or manifest.exports[group].runtime_parent != anchor.component or str(record.get("source_object", "")) not in manifest.exports[group].source_objects: return "unbound_source_navigation_light"
	return ""

static func verify_assets(manifest: Dictionary, config: Dictionary) -> String:
	var error := validate(manifest, config)
	if not error.is_empty(): return error
	var directory: String = config.directory
	if digest(directory + "manifest.json") != str(config.identity.manifest_sha256): return "manifest_hash_mismatch"
	if JSON.parse_string(FileAccess.get_file_as_string(directory + "manifest.json")) != manifest: return "manifest_argument_mismatch"
	error = Portable152.verify_identity(OPTICAL_SHADER, str(config.identity.optical_shader_sha256))
	if not error.is_empty(): return "optical_shader_hash_mismatch:" + error
	for path: String in manifest.texture_dependencies:
		error = Portable152.verify_identity(path, str(manifest.texture_dependencies[path]))
		if not error.is_empty(): return "texture_hash_mismatch:" + path + ":" + error
	for group: String in manifest.exports:
		var item: Dictionary = manifest.exports[group]
		var path := directory + str(item.file)
		error = Portable152.verify_identity(path, str(item.sha256))
		if not error.is_empty(): return "export_hash_mismatch:" + group + ":" + error
		var imported := ConfigFile.new()
		if Portable152.is_payload_mode():
			# Original GLB size and import settings are certified source facts; mapped PackedScene bytes are verified separately.
			var facts152 := Portable152.source_descriptor_text(path, str(item.sha256))
			if not str(facts152.get("error", "missing_source_facts")).is_empty(): return "missing_import_metadata:" + group + ":" + str(facts152.get("error", "missing_source_facts"))
			if int(facts152.get("source_bytes", -1)) != int(item.bytes): return "export_size_mismatch:" + group
			if imported.parse(str(facts152.get("descriptor_text", ""))) != OK: return "invalid_imported_scene_type:" + group
		else:
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null or file.get_length() != int(item.bytes): return "export_size_mismatch:" + group
			if not FileAccess.file_exists(path + ".import"): return "missing_import_metadata:" + group
			if imported.load(path + ".import") != OK: return "invalid_imported_scene_type:" + group
		if imported.get_value("remap", "type", "") != "PackedScene": return "invalid_imported_scene_type:" + group
	return ""
