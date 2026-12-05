extends RefCounted
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Fixed family paths, saved-source identity and complete export preflight.
const SUSPENSION = preload("res://aircraft_visuals/fighter_source078/suspension.gd")
const COMPONENTS := ["fuselage", "engine_0", "wing_left", "wing_right", "tail_horizontal", "tail_vertical", "gear_left", "gear_right", "gear_nose"]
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
	return SUSPENSION.v3(value)

static func gear_id(item: Dictionary) -> String:
	return str(item.get("leg_id", item.get("id", "")))

static func gear_origin(item: Dictionary) -> Vector3:
	return v3(item.get("origin_game_xyz", item.get("pivot_game_xyz", [])))

static func control_group(item: Dictionary) -> String:
	return str(item.get("group", item.get("export", "")))

static func validate(manifest: Dictionary, config: Dictionary) -> String:
	var family := str(config.get("aircraft_id", ""))
	if family not in ["f16c", "f35a"]: return "unknown_aircraft"
	if str(config.get("directory", "")) != "res://assets/original/" + family + "_master078/": return "wrong_source_directory"
	var identity: Dictionary = config.get("identity", {})
	for field: String in ["manifest_sha256", "source_blend_sha256", "exporter_sha256", "optical_shader_sha256"]:
		if not hash_valid(identity.get(field)): return "unfrozen_source_identity:" + field
	if manifest.get("schema") != "fighter_master_runtime.v1": return "wrong_schema"
	if int(manifest.get("stage", 0)) != 78: return "wrong_stage"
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
		if str(item.get("file", "")) != family + "_" + group + "078.glb": return "wrong_export_path:" + group
		if not hash_valid(item.get("sha256")) or int(item.get("bytes", 0)) <= 0: return "invalid_export_identity:" + group
		if int(item.get("triangles", 0)) <= 0 or int(item.get("export_meshes", 0)) <= 0: return "empty_export:" + group
		if str(item.get("runtime_parent", "")) not in COMPONENTS + ["interior", "glazing"]: return "invalid_damage_parent:" + group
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
		if not role.begins_with("F16_" if family == "f16c" else "F35_"): return "invalid_material_role:" + role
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
	return _validate_displays(manifest, family)

static func _validate_contract(manifest: Dictionary, config: Dictionary) -> String:
	var physical: Dictionary = manifest.physical_contract
	var contract: Dictionary = config.contract
	for field: String in ["reference_id", "length", "wingspan", "height", "gear_height"]:
		if physical.get(field) != contract.get(field): return "changed_physical_contract:" + field
	if not numbers_valid(physical.get("cockpit_eye"), 3) or v3(physical.cockpit_eye).distance_to(contract.cockpit_eye) > 0.000001: return "changed_cockpit_eye"
	if float(physical.get("cockpit_pitch", 1)) != -0.2: return "changed_cockpit_pitch"
	for field: String in ["nose_z", "tail_z"]:
		if physical.get(field) != contract.geometry_datum.get(field): return "changed_geometry_datum:" + field
	var receiver: Variant = physical.get("refuel_receiver")
	if receiver is Dictionary: receiver = receiver.get("position")
	if not numbers_valid(receiver, 3) or v3(receiver).distance_to(contract.refuel_receiver.position) > 0.000001: return "changed_refuel_anchor"
	return ""

static func _validate_controls(manifest: Dictionary) -> String:
	var seen: Dictionary = {}
	for value in manifest.primary_controls:
		if not value is Dictionary: return "invalid_control_record"
		var control: Dictionary = value
		var group := control_group(control)
		if seen.has(group) or not manifest.exports.has(group): return "invalid_control_group:" + group
		seen[group] = true
		var kind := str(control.get("kind", control.get("type", "")))
		if kind not in ["leading_edge_flap", "f16_flaperon", "flaperon", "f16_tailplane", "tailplane", "rudder", "sidestick", "throttle"]: return "unknown_control_kind:" + group
		if kind in ["sidestick", "throttle"]: continue
		var axis: Variant = control.get("axis_game_xyz", control.get("hinge_axis_game_xyz"))
		if not numbers_valid(axis, 3) or v3(axis).length_squared() < 0.25: return "invalid_control_axis:" + group
		if control.has("pivot_game_xyz"):
			if not numbers_valid(control.pivot_game_xyz, 3) or v3(control.pivot_game_xyz).distance_to(v3(manifest.exports[group].pivot_game_xyz)) > 0.000001: return "inconsistent_control_pivot:" + group
		for field: String in ["gain", "flap_gain", "roll_gain", "pitch_gain", "flap_gain_radians", "roll_gain_radians", "pitch_gain_radians", "yaw_gain_radians"]:
			if control.has(field) and not numbers_valid([control[field]], 1): return "nonfinite_control_gain:" + group
		if kind == "leading_edge_flap" and control.get("runtime_driver") != "static_until_explicit_LEF_driver": return "unsupported_leading_edge_driver"
	for group: String in ["flaperon_left", "flaperon_right", "tailplane_left", "tailplane_right"]:
		if not seen.has(group): return "missing_primary_control:" + group
	return ""

static func _validate_gear(manifest: Dictionary, family: String) -> String:
	if manifest.gear.size() != 3: return "wrong_gear_count"
	var seen_legs: Dictionary = {}
	var seen_groups: Dictionary = {}
	for value in manifest.gear:
		if not value is Dictionary: return "invalid_gear_record"
		var gear: Dictionary = value
		var id := gear_id(gear)
		if id not in ["gear_left", "gear_right", "gear_nose"] or seen_legs.has(id): return "invalid_gear_id"
		seen_legs[id] = true
		if not numbers_valid(gear.get("origin_game_xyz", gear.get("pivot_game_xyz")), 3): return "invalid_gear_origin:" + id
		for field: String in ["wheel_center_game_xyz", "knee_game_xyz"]:
			if not numbers_valid(gear.get(field), 3): return "invalid_gear_point:" + id
		if not gear.get("suspension") is Dictionary: return "missing_source_span_bindings:" + id
		var suspension: Dictionary = gear.suspension
		for field: String in ["max_travel_m", "free_stroke_m"]:
			if not numbers_valid([suspension.get(field)], 1) or float(suspension[field]) < 0: return "invalid_suspension_limit:" + id
		if float(suspension.free_stroke_m) > float(suspension.max_travel_m): return "invalid_free_stroke:" + id
		for field: String in ["upper_anchor_game_xyz", "elbow_game_xyz", "lower_anchor_game_xyz"]:
			if not numbers_valid(suspension.get(field), 3): return "invalid_suspension_anchor:" + id
		var origin := gear_origin(gear)
		var bottom := v3(gear.wheel_center_game_xyz) - origin
		var knee := v3(gear.knee_game_xyz) - origin
		var radius := float(gear.get("wheel_radius_m", gear.get("radius_m", -1)))
		var half_width := float(gear.get("wheel_half_width_m", gear.get("half_width_m", -1)))
		if radius <= 0 or half_width <= 0: return "invalid_wheel_envelope:" + id
		# Verify the unchanged visual-fit limits from the original family helper.
		var travel := maxf(0.0, (knee.y - 0.04) - (bottom.y + 0.10) - 0.05)
		var clearance := absf(knee.x) - (0.072 if family == "f16c" else 0.076) - half_width
		var free_stroke := travel if clearance >= 0.005 else maxf(0.0, knee.y - (0.052 if family == "f16c" else 0.055) - (bottom.y + radius) - 0.005)
		if absf(travel - float(suspension.max_travel_m)) > 0.000002 or absf(free_stroke - float(suspension.free_stroke_m)) > 0.000002: return "changed_suspension_limits:" + id
		if not suspension.get("span_bindings") is Array or suspension.span_bindings.is_empty(): return "missing_source_span_bindings:" + id
		for binding in suspension.span_bindings:
			if not binding is Dictionary: return "invalid_span_record:" + id
			var group := str(binding.get("group", ""))
			var role := str(binding.get("role", ""))
			if not manifest.exports.has(group) or seen_groups.has(group) or manifest.exports[group].runtime_parent != id: return "invalid_span_group:" + group
			if role not in SUSPENSION.ROLES: return "unknown_span_role:" + group
			seen_groups[group] = true
			if role in SUSPENSION.SPAN_ROLES:
				if not numbers_valid(binding.get("start_game_xyz"), 3) or not numbers_valid(binding.get("end_game_xyz"), 3): return "missing_span_endpoints:" + group
				if v3(binding.start_game_xyz).distance_to(v3(binding.end_game_xyz)) < 0.000001: return "zero_length_span:" + group
	for group: String in manifest.exports:
		if str(manifest.exports[group].runtime_parent).begins_with("gear_") and not seen_groups.has(group): return "unbound_source_gear:" + group
	return ""

static func _validate_displays(manifest: Dictionary, family: String) -> String:
	var expected := [{"name": "PanoramicGameFlightDisplay", "position_game_xyz": [0, 0.46, -5.21], "size_m": [0.508, 0.2032]}]
	if family == "f16c":
		expected = [{"name": "LivePrimaryFlightDisplay", "position_game_xyz": [-0.245, 0.12, -4.211], "size_m": [0.29, 0.29]},
			{"name": "LiveEngineSystemDisplay", "position_game_xyz": [0.245, 0.12, -4.211], "size_m": [0.29, 0.29]}]
	if manifest.live_displays.size() != expected.size(): return "wrong_live_display_count"
	var names: Array[String] = []
	for index in expected.size():
		if not manifest.live_displays[index] is Dictionary: return "invalid_display_record"
		var item: Dictionary = manifest.live_displays[index]
		if item.get("name") != expected[index].name: return "changed_live_display:" + str(index) + ":name"
		for field: String in ["position_game_xyz", "size_m"]:
			var reference: Array = expected[index][field]
			if not numbers_valid(item.get(field), reference.size()): return "invalid_live_display:" + str(index) + ":" + field
			# JSON numbers are floats; GDScript literal zero can be an int. Compare
			# their exact numeric values rather than Array element Variant types.
			for axis in reference.size():
				if float(item[field][axis]) != float(reference[axis]): return "changed_live_display:" + str(index) + ":" + field
		if item.has("viewport_px"):
			if not numbers_valid(item.viewport_px, 2) or float(item.viewport_px[0]) != 1536.0 or float(item.viewport_px[1]) != 512.0: return "changed_display_viewport"
		names.append(str(item.name))
	if manifest.runtime_only_geometry != names: return "unexpected_runtime_geometry"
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
