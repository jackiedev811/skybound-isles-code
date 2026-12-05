extends "res://aircraft_visuals/bell407_source100/aircraft.gd"
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Immutable source134 integration. Construction and native mechanisms remain source100.
const IDENTITY135 = preload("res://aircraft_visuals/bell407_source135/identity135.gd")
const MANIFEST135 := "res://assets/original/bell407_master135/manifest135.json"
const ORIGINAL_MANIFEST135 := "res://assets/original/bell407_master100/manifest.json"
const NO_T_ROLE135 := "BELL407_Cabin_warm_gray096"
const CONTRACT_KEYS135 := ["airframe_family", "coordinate_system", "materials", "texture_dependencies", "runtime_only_geometry", "primary_controls", "flaps", "gear", "doors", "propellers", "cockpit_controls", "live_displays", "physical_contract", "navigation_lights", "cargo", "suspension_rigs", "fans", "boom", "static_groups", "runtime_semantics", "access", "cockpit_camera_pitch", "hardware_owner_specs", "rotor_visual_owners", "all_visible_geometry_source_owned_except", "cabin_lights"]
var source135_ready := false
var source135_error := "not_loaded"
var source135_resources: Dictionary = {}

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return CONTRACT100.geometry_contract(profile)

func validate_manifest100(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != IDENTITY135.SCHEMA or int(manifest.get("stage", -1)) != 134 or int(manifest.get("integration_stage", -1)) != 135: return "manifest135_identity"
	if manifest.get("aircraft_id", "") != "bell407gxi": return "aircraft_identity"
	if manifest.get("source_blend_sha256", "") != IDENTITY135.SOURCE_SHA256 or manifest.get("source_blend_sha256", "") == IDENTITY100.SOURCE_SHA256: return "source_identity"
	if manifest.get("integration135", {}) != IDENTITY135.INTEGRATION: return "integration_identity"
	for key: String in ["exports", "resource_map", "dependency_sha256", "source_objects", "materials"]:
		if not manifest.get(key) is Dictionary: return "manifest_type:" + key
	var groups: Array = manifest.exports.keys(); groups.sort()
	if groups != IDENTITY100.GROUPS: return "group_set"
	var providers: Array = manifest.resource_map.keys(); providers.sort()
	if providers != groups: return "provider_group_set"
	if manifest.dependency_sha256 != IDENTITY135.DEPENDENCY_SHA256: return "dependency_identity"
	var no_t_error := _validate_no_t_recipe135(manifest.materials.get(NO_T_ROLE135, {}))
	if not no_t_error.is_empty(): return no_t_error
	if not FileAccess.file_exists(ORIGINAL_MANIFEST135): return "missing_old_manifest"
	if FileAccess.get_sha256(ORIGINAL_MANIFEST135) != IDENTITY100.MANIFEST_SHA256: return "old_manifest_hash"
	var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(ORIGINAL_MANIFEST135))
	if not old is Dictionary: return "old_manifest_parse"
	for key: String in CONTRACT_KEYS135:
		if not manifest.has(key) or manifest[key] != old[key]: return "unchanged_contract:" + key
	if manifest.source_objects.size() != old.source_objects.size(): return "source_object_set"
	for object_name: String in old.source_objects:
		if not manifest.source_objects.has(object_name): return "missing_source_object:" + object_name
		if object_name in ["Wall_shell", "Joined_ceiling_and_rear_firewall098"]:
			for key: String in ["runtime_export", "materials", "object_matrix"]:
				if manifest.source_objects[object_name].get(key) != old.source_objects[object_name][key]: return "edited_object_contract:" + object_name + ":" + key
		elif manifest.source_objects[object_name] != old.source_objects[object_name]: return "old71_object_record:" + object_name
	for group: String in groups:
		if not manifest.exports[group] is Dictionary: return "export_entry_type:" + group
		if not manifest.resource_map[group] is Dictionary: return "provider_entry_type:" + group
		var item: Dictionary = manifest.exports[group]
		var provider: Dictionary = manifest.resource_map[group]
		if provider != IDENTITY135.RESOURCE_MAP[group]: return "provider_identity:" + group
		if group in ["shell", "interior"]:
			for key: String in ["parent", "source_objects", "materials"]:
				if item.get(key) != old.exports[group][key]: return "new_owner_or_material:" + group + ":" + key
		elif item != old.exports[group]: return "old24_manifest_drift:" + group
		if item != IDENTITY135.EXPORTS[group]: return "export_identity:" + group
	return ""

func _validate_no_t_recipe135(recipe: Dictionary) -> String:
	for key: String in recipe:
		if key.ends_with("_texture"): return "no_t_consumer:" + key
	for key: String in ["normal_enabled", "anisotropy_enabled", "detail_enabled", "bent_normal_enabled", "heightmap_enabled", "clearcoat_enabled", "transparent"]:
		if bool(recipe.get(key, false)): return "no_t_consumer:" + key
	if float(recipe.get("clearcoat", 0.0)) != 0.0: return "no_t_consumer:clearcoat"
	if float(recipe.get("normal_scale", 0.0)) != 0.0: return "no_t_consumer:normal_scale"
	return ""

func _validate_dependency135(path: String, expected: String) -> String:
	# Stable runtime SCN and JSON retain their direct raw-byte checks.
	if path.get_extension() in ["gd", "uid", "glb", "png", "import", "md5", "ctex"]:
		var identity_error152 := Portable152.verify_identity(path, expected)
		if not identity_error152.is_empty(): return "dependency_hash:" + path + ":" + identity_error152
		return ""
	if not FileAccess.file_exists(path): return "missing_dependency:" + path
	if FileAccess.get_sha256(path) != expected: return "dependency_hash:" + path
	return ""

func _prepare_source100() -> String:
	_free_unmounted100()
	source100_instances.clear(); source100_manifest.clear(); source135_resources.clear()
	if not FileAccess.file_exists(MANIFEST135): return "missing_manifest"
	if FileAccess.get_sha256(MANIFEST135) != IDENTITY135.MANIFEST_SHA256: return "manifest_hash"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST135))
	if not parsed is Dictionary: return "manifest_parse"
	var error := validate_manifest100(parsed)
	if not error.is_empty(): return error
	# Reject every missing or changed input before constructing a single group.
	for path: String in IDENTITY135.DEPENDENCY_SHA256:
		error = _validate_dependency135(path, str(IDENTITY135.DEPENDENCY_SHA256[path]))
		if not error.is_empty(): return error
	for group: String in IDENTITY100.GROUPS:
		var provider: Dictionary = IDENTITY135.RESOURCE_MAP[group]
		var packed := ResourceLoader.load(str(provider.resource_path), "PackedScene") as PackedScene
		if packed == null: return "missing_import:" + group
		var node := packed.instantiate() as Node3D
		if node == null: return "invalid_import:" + group
		source100_instances[group] = node
		if _count_triangles(node) != int(parsed.exports[group].triangles): return "import_triangle_identity:" + group
		error = _validate_import_tree135(node, group)
		if not error.is_empty(): return error
		source135_resources[group] = {"resource_path":provider.resource_path, "packed_path":packed.resource_path, "scene_file_path":node.scene_file_path, "kind":provider.kind, "triangles":provider.triangles, "raw":provider.raw, "descriptor":provider.descriptor, "scene":provider.scene, "md5":provider.md5, "importer":provider.importer}
	source100_manifest = parsed
	return ""

func _validate_import_tree135(node: Node, group: String) -> String:
	if node is MeshInstance3D:
		if not node.mesh is ArrayMesh: return "non_imported_mesh:" + group
		for surface: int in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(surface)
			if material == null: return "missing_material:" + group
			if not material.resource_name in IDENTITY135.EXPORTS[group].materials: return "import_material:" + group
			if group in ["shell", "interior"] and material.resource_name == NO_T_ROLE135:
				var error := _validate_no_t_material135(material)
				if not error.is_empty(): return error
	for child: Node in node.get_children():
		var error := _validate_import_tree135(child, group)
		if not error.is_empty(): return error
	return ""

func _validate_no_t_material135(material: Material) -> String:
	if not material is StandardMaterial3D or material.resource_name != NO_T_ROLE135 or material.next_pass != null or material.get_script() != null: return "no_t_material_identity"
	var typed: StandardMaterial3D = material
	for feature: String in ["normal_enabled", "anisotropy_enabled", "detail_enabled", "bent_normal_enabled", "heightmap_enabled", "clearcoat_enabled"]:
		if typed.get(feature) != false: return "no_t_material_consumer:" + feature
	for property: Dictionary in typed.get_property_list():
		if (int(property.usage) & PROPERTY_USAGE_STORAGE) != 0 and typed.get(property.name) is Texture2D: return "no_t_material_texture:" + str(property.name)
	if typed.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or typed.albedo_color.a != 1.0: return "no_t_material_alpha"
	return ""

func build(profile: Dictionary) -> void:
	source135_ready = false
	super.build(profile)
	source135_error = source100_error
	source135_ready = source100_ready and source135_error.is_empty()
	if source135_ready:
		_stats.merge({"source_stage":134, "integration_stage":135, "source_sha256":IDENTITY135.SOURCE_SHA256, "source_manifest_sha256":IDENTITY135.ORIGINAL_SOURCE_MANIFEST_SHA256, "integration_manifest_sha256":IDENTITY135.MANIFEST_SHA256, "geometry_authority":"saved Blender source and imported ArrayMesh", "source_group_count":26, "source_only":true}, true)

func release_source135() -> void:
	# Normal node destruction retains mounted material references through teardown.
	_free_unmounted100()
	queue_free()
