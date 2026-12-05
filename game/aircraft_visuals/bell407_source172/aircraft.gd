extends "res://aircraft_visuals/bell407_source171/aircraft.gd"
## Saved-source172 visible rotor assembly; inherits exact171 shell and170 gear/contact behavior.
const EXPECTED172 = preload("res://aircraft_visuals/bell407_source172/identity172.gd")
const MANIFEST172 := "res://assets/original/bell407_master172/manifest172.json"
const PRIOR_MANIFEST172 := "res://assets/original/bell407_master171/manifest171.json"
const CHANGED_GROUPS172 := ["main_mast", "main_hub", "main_blade_0", "main_blade_1", "main_blade_2", "main_blade_3", "tail_shaft", "tail_blades"]
var source172_ready := false
var source172_error := "not_loaded"

func validate_manifest100(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != EXPECTED172.SCHEMA or int(manifest.get("stage", -1)) != 172: return "manifest172_identity"
	if manifest.get("aircraft_id", "") != "bell407gxi": return "aircraft_identity"
	if manifest.get("source_blend_sha256", "") != EXPECTED172.SOURCE_SHA256: return "source_identity"
	for key: String in ["exports", "resource_map", "dependency_sha256", "source_objects", "materials"]:
		if not manifest.get(key) is Dictionary: return "manifest_type:" + key
	var groups: Array = manifest.exports.keys(); groups.sort()
	if groups != IDENTITY100.GROUPS: return "group_set"
	var providers: Array = manifest.resource_map.keys(); providers.sort()
	if providers != groups: return "provider_group_set"
	if manifest.dependency_sha256 != EXPECTED172.DEPENDENCY_SHA256: return "dependency_identity"
	if manifest.source_objects != EXPECTED172.SOURCE_OBJECTS: return "saved_object_identity"
	if manifest.materials != EXPECTED172.MATERIALS: return "saved_material_identity"
	if not FileAccess.file_exists(PRIOR_MANIFEST172): return "missing_prior171_manifest"
	if FileAccess.get_sha256(PRIOR_MANIFEST172) != EXPECTED172.PRIOR_MANIFEST_SHA256: return "prior171_manifest_hash"
	var prior: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRIOR_MANIFEST172))
	if not prior is Dictionary: return "prior171_manifest_parse"
	for key: String in EXPECTED172.PRESERVED_CONTRACT_KEYS:
		if not manifest.has(key) or manifest[key] != prior[key]: return "unchanged_contract:" + key
	for key: String in EXPECTED172.CHANGED_CONTRACT:
		if manifest.get(key) != EXPECTED172.CHANGED_CONTRACT[key]: return "changed_contract_identity:" + key
	for role: String in prior.materials:
		if not manifest.materials.has(role) or manifest.materials[role] != prior.materials[role]: return "old_material_drift:" + role
	if manifest.materials != prior.materials: return "material_scope"
	for object_name: String in prior.source_objects:
		var old_record: Dictionary = prior.source_objects[object_name]
		if str(old_record.get("runtime_export", "")) not in CHANGED_GROUPS172:
			if manifest.source_objects.get(object_name) != old_record: return "unchanged_source_object:" + object_name
	for object_name: String in manifest.source_objects:
		if not prior.source_objects.has(object_name) and str(manifest.source_objects[object_name].get("runtime_export", "")) not in CHANGED_GROUPS172: return "new_object_outside_scope:" + object_name
	for group: String in groups:
		if not manifest.exports[group] is Dictionary or not manifest.resource_map[group] is Dictionary: return "export_or_provider_type:" + group
		if manifest.exports[group] != EXPECTED172.EXPORTS[group]: return "export_identity:" + group
		if manifest.resource_map[group] != EXPECTED172.RESOURCE_MAP[group]: return "provider_identity:" + group
		if group not in CHANGED_GROUPS172:
			if manifest.exports[group] != prior.exports[group] or manifest.resource_map[group] != prior.resource_map[group]: return "old18_group_drift:" + group
		else:
			for key: String in ["parent", "pivot", "coordinate_contract", "owner_local_to_parent", "owner_parent_path", "owner_rest_to_aircraft", "owner_roles"]:
				if manifest.exports[group].get(key) != prior.exports[group].get(key): return "owner_contract:" + group + ":" + key
	if manifest.get("skid_rig170", {}) != EXPECTED172.SKID_RIG: return "skid_rig_identity"
	if manifest.get("physical_contract", {}) != EXPECTED172.PHYSICAL: return "physical_contract_identity"
	return _validate_no_t_recipe135(manifest.materials.get(NO_T_ROLE135, {}))

func _prepare_source100() -> String:
	_free_unmounted100()
	source100_instances.clear(); source100_manifest.clear(); source135_resources.clear()
	if not FileAccess.file_exists(MANIFEST172): return "missing_manifest172"
	if FileAccess.get_sha256(MANIFEST172) != EXPECTED172.MANIFEST_SHA256: return "manifest172_hash"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST172))
	if not parsed is Dictionary: return "manifest172_parse"
	var error := validate_manifest100(parsed)
	if not error.is_empty(): return error
	for path: String in EXPECTED172.DEPENDENCY_SHA256:
		error = _validate_dependency135(path, str(EXPECTED172.DEPENDENCY_SHA256[path]))
		if not error.is_empty(): return error
	for group: String in IDENTITY100.GROUPS:
		var provider: Dictionary = EXPECTED172.RESOURCE_MAP[group]
		var packed := ResourceLoader.load(str(provider.resource_path), "PackedScene") as PackedScene
		if packed == null: return "missing_import:" + group
		var node := packed.instantiate() as Node3D
		if node == null: return "invalid_import:" + group
		source100_instances[group] = node
		if _count_triangles(node) != int(parsed.exports[group].triangles): return "import_triangle_identity:" + group
		error = _validate_import_tree172(node, group)
		if not error.is_empty(): return error
		source135_resources[group] = {"resource_path":provider.resource_path, "packed_path":packed.resource_path, "scene_file_path":node.scene_file_path, "kind":provider.kind, "triangles":provider.triangles, "raw":provider.raw, "descriptor":provider.descriptor, "scene":provider.scene, "md5":provider.md5, "importer":provider.importer}
	source100_manifest = parsed
	return ""

func _validate_import_tree172(node: Node, group: String) -> String:
	if node is MeshInstance3D:
		if not node.mesh is ArrayMesh: return "non_imported_mesh:" + group
		for surface: int in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(surface)
			if material == null: return "missing_material:" + group
			if not material.resource_name in EXPECTED172.EXPORTS[group].materials: return "import_material:" + group
			if material.resource_name == NO_T_ROLE135 and group in ["shell", "interior"]:
				var error := _validate_no_t_material135(material)
				if not error.is_empty(): return error
	for child: Node in node.get_children():
		var error := _validate_import_tree172(child, group)
		if not error.is_empty(): return error
	return ""

func build(profile: Dictionary) -> void:
	source172_ready = false
	super.build(profile)
	source172_error = source171_error
	source172_ready = source171_ready and source172_error.is_empty()
	if source172_ready:
		_stats.merge({"source_stage":172, "integration_stage":172, "source_sha256":EXPECTED172.SOURCE_SHA256, "source_manifest_sha256":EXPECTED172.SOURCE_MANIFEST_SHA256, "integration_manifest_sha256":EXPECTED172.MANIFEST_SHA256, "geometry_authority":"saved Blender source172 visible rotor groups;18 verified source171 groups and all rotor controls/skid/contact behavior retained", "source_group_count":26, "source_only":true}, true)
