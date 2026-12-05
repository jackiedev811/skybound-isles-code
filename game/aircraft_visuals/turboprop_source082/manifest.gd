extends RefCounted
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Stage082 family-local source/rig preflight. No catalogue or visual gate bypass.
const REFERENCES := ["dhc6_400_wheels", "dhc6_guardian_400", "dhc6_400_amphibian", "dhc6_400_amphibian_extended_fuel", "atr42_600", "atr72_600f"]
const DIRECTORY := "res://assets/original/turboprop_master082/"
const MECHANICS_PATH := "res://aircraft_visuals/turboprop_source082/mechanics_contract082.json"
const COORDINATES := "metres; full game xyz; Blender(x,-z,y), glTFYup restores gamexyz; moving parent offset=-pivot"
const RIG_FIELDS := ["primary_controls", "flaps", "gear", "doors", "propellers", "cockpit_controls", "live_displays", "cargo", "runtime_only_geometry", "physical_contract"]
const GROUP_RIG_FIELDS := ["runtime_parent", "runtime_node", "parent_group", "pivot_game_xyz", "attach_offset_game_xyz", "float_component", "assembly_only"]

static func hash_valid(value: Variant) -> bool:
	if not value is String or value.length() != 64: return false
	for character in value:
		if character not in "0123456789abcdef": return false
	return true

static func numbers(value: Variant, count: int) -> bool:
	if not value is Array or value.size() != count: return false
	for number in value:
		if not (number is int or number is float) or not is_finite(float(number)): return false
	return true

static func integer_number(value: Variant, minimum := 0) -> bool:
	if not (value is int or value is float): return false
	return is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= float(minimum)

static func validate(manifest: Dictionary, reference: String, identity: Dictionary) -> String:
	if reference not in REFERENCES: return "unknown_reference"
	if manifest.get("schema") != "turboprop_master_runtime.v1": return "wrong_schema"
	if not integer_number(manifest.get("stage")) or manifest.get("stage") != 82: return "wrong_stage"
	if manifest.get("aircraft_id") != reference: return "wrong_reference"
	if manifest.get("airframe_family") != ("dhc6" if reference.begins_with("dhc6_") else "atr"): return "wrong_airframe_family"
	if manifest.get("coordinate_system") != COORDINATES: return "wrong_coordinates"
	if manifest.get("acceptance") != "SAVED_SOURCE_REQUIRES_EXTERNAL_ADMISSION": return "wrong_acceptance"
	if manifest.get("source_unchanged_by_export") != true: return "unverified_saved_source"
	for field in ["manifest_sha256", "source_blend_sha256", "exporter_sha256"]:
		if not hash_valid(identity.get(field)): return "unfrozen_identity:" + field
	for field in ["source_blend_sha256", "exporter_sha256", "source_blend_path", "exporter_path"]:
		if manifest.get(field) != identity.get(field): return "source_identity_mismatch:" + field
	for field in ["exports", "materials", "texture_dependencies", "physical_contract", "source_objects"]:
		if not manifest.get(field) is Dictionary: return "missing_dictionary:" + field
	for field in RIG_FIELDS:
		if field != "physical_contract" and not manifest.get(field) is Array: return "missing_array:" + field
	if not FileAccess.file_exists(MECHANICS_PATH): return "missing_mechanics_contract"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MECHANICS_PATH))
	if not parsed is Dictionary or not parsed.get("references") is Dictionary: return "invalid_mechanics_contract"
	var expected: Dictionary = parsed.references.get(reference, {})
	if expected.is_empty(): return "missing_reference_contract"
	for field in RIG_FIELDS:
		if manifest[field] != expected[field]: return "mechanical_contract_changed:" + field
	if reference in ["atr42_600","atr72_600f"] and int(manifest.get("refinement_stage",0))==166:
		if not manifest.get("gear_visual166") is Dictionary or manifest.gear_visual166!=expected.get("gear_visual166") or manifest.gear_visual166.get("schema")!="atr166.visual_gear.v1":return "atr166_visual_rig_mismatch"
		if manifest.gear_visual166.get("stowed_visible_components")!=["gear_left","gear_right"] or manifest.gear_visual166.get("door_closures")!=[]:return "atr166_visible_attachment_scope"
		if manifest.gear_visual166.get("abstract_groups")!=["gear_left_body_mount166","gear_right_body_mount166"]:return "atr166_abstract_mount_scope"
	if manifest.exports.size() != expected.exports.size(): return "wrong_export_count"
	if not identity.get("export_groups") is Array or identity.export_groups.size() != expected.exports.size(): return "wrong_frozen_groups"
	for group: String in expected.exports:
		if group not in identity.export_groups: return "wrong_frozen_groups"
	var seen_owners: Dictionary = {}
	for group: String in expected.exports:
		if not manifest.exports.get(group) is Dictionary: return "missing_export:" + group
		var item: Dictionary = manifest.exports[group]
		var rig: Dictionary = {}
		for field in GROUP_RIG_FIELDS:
			if item.has(field): rig[field] = item[field]
		if rig != expected.exports[group]: return "export_rig_changed:" + group
		if not numbers(item.get("pivot_game_xyz"), 3) or not numbers(item.get("attach_offset_game_xyz"), 3): return "invalid_pivot:" + group
		for axis in 3:
			if absf(float(item.pivot_game_xyz[axis]) + float(item.attach_offset_game_xyz[axis])) > 0.000001: return "inverse_pivot_mismatch:" + group
		if bool(item.get("assembly_only", false)):
			# Meshless groups are finite original assemblies or the eight declared source162 omissions.
			if not ((reference in ["atr42_600","atr72_600f"] and int(manifest.get("refinement_stage",0))==166 and group in ["gear_left_body_mount166","gear_right_body_mount166"] and manifest.gear_visual166.get("abstract_groups")==["gear_left_body_mount166","gear_right_body_mount166"]) or ("amphibian" in reference and group == "gear_nose") or ("amphibian" in reference and int(manifest.get("refinement_stage",0))==165 and group in ["gear_left","gear_right","gear_nose","amph_main_left","amph_main_right","amph_bow_left","amph_bow_right"] and manifest.physical_contract.get("amphibian_rig165",{}).get("schema")=="dhc6_amphibian_rig165.v1") or (((reference == "dhc6_400_wheels") or (reference == "dhc6_guardian_400" and int(manifest.get("refinement_stage",0))==164)) and (group in ["gear_left", "gear_right", "gear_nose"] or (int(manifest.get("refinement_stage",0)) in [162,163,164] and group in ["gear_left_compression_lower", "gear_left_compression_upper", "gear_left_rebound", "gear_left_separator", "gear_right_compression_lower", "gear_right_compression_upper", "gear_right_rebound", "gear_right_separator"])) and manifest.physical_contract.get("wheel_rig161", {}).get("schema") == "dhc6_standard_wheel_rig161.v1")): return "unexpected_assembly:" + group
			if not integer_number(item.get("triangles")) or not integer_number(item.get("export_meshes")) or item.get("triangles") != 0 or item.get("export_meshes") != 0 or item.get("materials") != [] or item.get("source_objects") != []: return "nonempty_assembly:" + group
			if not str(item.get("file", "")).is_empty() or not str(item.get("sha256", "")).is_empty(): return "assembly_asset:" + group
			continue
		if item.get("file") != reference + "_" + group + "082.glb": return "wrong_export_path:" + group
		if not hash_valid(item.get("sha256")) or not integer_number(item.get("bytes"), 1): return "invalid_export_identity:" + group
		if not integer_number(item.get("triangles"), 1) or not integer_number(item.get("export_meshes"), 1): return "empty_export:" + group
		if not item.get("materials") is Array or item.materials.is_empty(): return "missing_materials:" + group
		for role: String in item.materials:
			if not manifest.materials.has(role): return "missing_material_recipe:" + role
		if not item.get("source_objects") is Array or item.source_objects.is_empty(): return "missing_source_owners:" + group
		var owner_triangles := 0
		var owner_roles: Dictionary = {}
		for owner_value in item.source_objects:
			if not owner_value is String or seen_owners.has(owner_value): return "duplicate_or_invalid_source_owner:" + group
			var owner_name: String = owner_value
			if not manifest.source_objects.get(owner_name) is Dictionary: return "missing_source_owner:" + owner_name
			var owner: Dictionary = manifest.source_objects[owner_name]
			if owner.get("runtime_export") != group: return "wrong_source_owner_group:" + owner_name
			if not integer_number(owner.get("triangles"), 1) or not integer_number(owner.get("source_vertices"), 1): return "invalid_source_owner_count:" + owner_name
			if not owner.get("materials") is Array or owner.materials.is_empty(): return "missing_source_owner_materials:" + owner_name
			for owner_role in owner.materials:
				if not owner_role is String or owner_role not in item.materials: return "wrong_source_owner_material:" + owner_name
				owner_roles[owner_role] = true
			if not owner.get("object_matrix") is Array or owner.object_matrix.size() != 4: return "invalid_source_owner_matrix:" + owner_name
			for row in owner.object_matrix:
				if not numbers(row, 4): return "invalid_source_owner_matrix:" + owner_name
			owner_triangles += int(owner.triangles)
			seen_owners[owner_name] = true
		if owner_triangles != int(item.triangles): return "source_triangle_ledger_mismatch:" + group
		if owner_roles.size() != item.materials.size(): return "source_material_ledger_mismatch:" + group
	if seen_owners.size() != manifest.source_objects.size(): return "unexported_source_owner"
	for role: String in manifest.materials:
		if not manifest.materials[role] is Dictionary: return "invalid_material_recipe:" + role
		var recipe: Dictionary = manifest.materials[role]
		if not numbers(recipe.get("color_rgba"), 4): return "invalid_material_color:" + role
		if recipe.get("color_space") != "linear": return "wrong_material_color_space:" + role
		for field in ["roughness", "metallic", "normal_scale"]:
			if not (recipe.get(field) is float or recipe.get(field) is int) or not is_finite(float(recipe[field])): return "invalid_material_factor:" + role
		for field in ["double_sided", "transparent", "texture_repeat"]:
			if not recipe.get(field) is bool: return "invalid_material_flag:" + role
		if recipe.has("runtime_shader"): return "unexpected_runtime_shader:" + role
		for field in ["albedo_texture", "normal_texture", "orm_texture"]:
			if recipe.has(field) and not manifest.texture_dependencies.has(str(recipe[field])): return "unhashed_texture:" + role
	return ""

static func verify_assets(manifest: Dictionary, reference: String, directory: String, identity: Dictionary) -> String:
	if directory != DIRECTORY + reference + "/": return "wrong_source_directory"
	var error := validate(manifest, reference, identity)
	if not error.is_empty(): return error
	if FileAccess.get_sha256(directory + "manifest.json") != str(identity.manifest_sha256): return "manifest_identity_mismatch"
	if JSON.parse_string(FileAccess.get_file_as_string(directory + "manifest.json")) != manifest: return "manifest_file_content_mismatch"
	for group: String in manifest.exports:
		var item: Dictionary = manifest.exports[group]
		if bool(item.get("assembly_only", false)): continue
		var asset := directory + str(item.file)
		error = Portable152.verify_identity(asset, str(item.sha256))
		if not error.is_empty(): return "export_identity:" + group + ":" + error
	for texture: String in manifest.texture_dependencies:
		if not texture.begins_with("res://assets/") or ".." in texture.split("/") or not hash_valid(manifest.texture_dependencies[texture]): return "invalid_texture_path"
		error = Portable152.verify_identity(texture, str(manifest.texture_dependencies[texture]))
		if not error.is_empty(): return "texture_identity:" + texture + ":" + error
	return ""
