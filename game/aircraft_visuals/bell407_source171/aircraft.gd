extends "res://aircraft_visuals/bell407_source170/aircraft.gd"
## Saved-source171 matched front shell/glazing; inherits exact170 gear/contact behavior.
const EXPECTED171 = preload("res://aircraft_visuals/bell407_source171/identity171.gd")
const MANIFEST171 := "res://assets/original/bell407_master171/manifest171.json"
const PRIOR_MANIFEST171 := "res://assets/original/bell407_master170/manifest170.json"
const CHANGED_GROUPS171 := ["shell", "glass"]
var source171_ready := false
var source171_error := "not_loaded"

func validate_manifest100(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != EXPECTED171.SCHEMA or int(manifest.get("stage", -1)) != 171: return "manifest171_identity"
	if manifest.get("aircraft_id", "") != "bell407gxi": return "aircraft_identity"
	if manifest.get("source_blend_sha256", "") != EXPECTED171.SOURCE_SHA256: return "source_identity"
	for key: String in ["exports", "resource_map", "dependency_sha256", "source_objects", "materials"]:
		if not manifest.get(key) is Dictionary: return "manifest_type:" + key
	var groups: Array = manifest.exports.keys(); groups.sort()
	if groups != IDENTITY100.GROUPS: return "group_set"
	var providers: Array = manifest.resource_map.keys(); providers.sort()
	if providers != groups: return "provider_group_set"
	if manifest.dependency_sha256 != EXPECTED171.DEPENDENCY_SHA256: return "dependency_identity"
	if manifest.source_objects != EXPECTED171.SOURCE_OBJECTS: return "saved_object_identity"
	if manifest.materials != EXPECTED171.MATERIALS: return "saved_material_identity"
	if not FileAccess.file_exists(PRIOR_MANIFEST171): return "missing_prior170_manifest"
	if FileAccess.get_sha256(PRIOR_MANIFEST171) != EXPECTED171.PRIOR_MANIFEST_SHA256: return "prior170_manifest_hash"
	var prior: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRIOR_MANIFEST171))
	if not prior is Dictionary: return "prior170_manifest_parse"
	for key: String in EXPECTED171.PRESERVED_CONTRACT_KEYS:
		if not manifest.has(key) or manifest[key] != prior[key]: return "unchanged_contract:" + key
	for key: String in EXPECTED171.CHANGED_CONTRACT:
		if manifest.get(key) != EXPECTED171.CHANGED_CONTRACT[key]: return "changed_contract_identity:" + key
	for role: String in prior.materials:
		if not manifest.materials.has(role) or manifest.materials[role] != prior.materials[role]: return "old_material_drift:" + role
	if manifest.materials != prior.materials: return "material_scope"
	for object_name: String in prior.source_objects:
		var old_record: Dictionary = prior.source_objects[object_name]
		if str(old_record.get("runtime_export", "")) not in CHANGED_GROUPS171:
			if manifest.source_objects.get(object_name) != old_record: return "unchanged_source_object:" + object_name
	for object_name: String in manifest.source_objects:
		if not prior.source_objects.has(object_name) and str(manifest.source_objects[object_name].get("runtime_export", "")) not in CHANGED_GROUPS171: return "new_object_outside_scope:" + object_name
	for group: String in groups:
		if not manifest.exports[group] is Dictionary or not manifest.resource_map[group] is Dictionary: return "export_or_provider_type:" + group
		if manifest.exports[group] != EXPECTED171.EXPORTS[group]: return "export_identity:" + group
		if manifest.resource_map[group] != EXPECTED171.RESOURCE_MAP[group]: return "provider_identity:" + group
		if group not in CHANGED_GROUPS171:
			if manifest.exports[group] != prior.exports[group] or manifest.resource_map[group] != prior.resource_map[group]: return "old24_group_drift:" + group
		else:
			for key: String in ["parent", "pivot", "coordinate_contract", "owner_local_to_parent", "owner_parent_path", "owner_rest_to_aircraft", "owner_roles"]:
				if manifest.exports[group].get(key) != prior.exports[group].get(key): return "owner_contract:" + group + ":" + key
	if manifest.get("skid_rig170", {}) != EXPECTED171.SKID_RIG: return "skid_rig_identity"
	if manifest.get("physical_contract", {}) != EXPECTED171.PHYSICAL: return "physical_contract_identity"
	return _validate_no_t_recipe135(manifest.materials.get(NO_T_ROLE135, {}))

func _prepare_source100() -> String:
	_free_unmounted100()
	source100_instances.clear(); source100_manifest.clear(); source135_resources.clear()
	if not FileAccess.file_exists(MANIFEST171): return "missing_manifest171"
	if FileAccess.get_sha256(MANIFEST171) != EXPECTED171.MANIFEST_SHA256: return "manifest171_hash"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST171))
	if not parsed is Dictionary: return "manifest171_parse"
	var error := validate_manifest100(parsed)
	if not error.is_empty(): return error
	for path: String in EXPECTED171.DEPENDENCY_SHA256:
		error = _validate_dependency135(path, str(EXPECTED171.DEPENDENCY_SHA256[path]))
		if not error.is_empty(): return error
	for group: String in IDENTITY100.GROUPS:
		var provider: Dictionary = EXPECTED171.RESOURCE_MAP[group]
		var packed := ResourceLoader.load(str(provider.resource_path), "PackedScene") as PackedScene
		if packed == null: return "missing_import:" + group
		var node := packed.instantiate() as Node3D
		if node == null: return "invalid_import:" + group
		source100_instances[group] = node
		if _count_triangles(node) != int(parsed.exports[group].triangles): return "import_triangle_identity:" + group
		error = _validate_import_tree171(node, group)
		if not error.is_empty(): return error
		source135_resources[group] = {"resource_path":provider.resource_path, "packed_path":packed.resource_path, "scene_file_path":node.scene_file_path, "kind":provider.kind, "triangles":provider.triangles, "raw":provider.raw, "descriptor":provider.descriptor, "scene":provider.scene, "md5":provider.md5, "importer":provider.importer}
	source100_manifest = parsed
	return ""

func _validate_import_tree171(node: Node, group: String) -> String:
	if node is MeshInstance3D:
		if not node.mesh is ArrayMesh: return "non_imported_mesh:" + group
		for surface: int in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(surface)
			if material == null: return "missing_material:" + group
			if not material.resource_name in EXPECTED171.EXPORTS[group].materials: return "import_material:" + group
			if material.resource_name == NO_T_ROLE135 and group in ["shell", "interior"]:
				var error := _validate_no_t_material135(material)
				if not error.is_empty(): return error
	for child: Node in node.get_children():
		var error := _validate_import_tree171(child, group)
		if not error.is_empty(): return error
	return ""

func build(profile: Dictionary) -> void:
	source171_ready = false
	super.build(profile)
	source171_error = source170_error
	source171_ready = source170_ready and source171_error.is_empty()
	if source171_ready:
		_stats.merge({"source_stage":171, "integration_stage":171, "source_sha256":EXPECTED171.SOURCE_SHA256, "source_manifest_sha256":EXPECTED171.SOURCE_MANIFEST_SHA256, "integration_manifest_sha256":EXPECTED171.MANIFEST_SHA256, "geometry_authority":"saved Blender source171 front shell and glazing;24 verified source170 groups and all skid/contact behavior retained", "source_group_count":26, "source_only":true}, true)
