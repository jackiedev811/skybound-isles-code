extends "res://aircraft_visuals/bell407_source135/aircraft.gd"
## Saved-source169: two bounded visible groups; original100 mechanisms inherited.
const EXPECTED169 = preload("res://aircraft_visuals/bell407_source169/identity169.gd")
const MANIFEST169 := "res://assets/original/bell407_master169/manifest169.json"
const PRIOR_MANIFEST169 := "res://assets/original/bell407_master135/manifest135.json"
const CHANGED_GROUPS169 := ["interior", "cockpit_hardware"]
const NEW_SEAT_ROLE169 := "BELL407_Standard_cabin_charcoal169"
var source169_ready := false
var source169_error := "not_loaded"

func validate_manifest100(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != EXPECTED169.SCHEMA or int(manifest.get("stage", -1)) != 169: return "manifest169_identity"
	if manifest.get("aircraft_id", "") != "bell407gxi": return "aircraft_identity"
	if manifest.get("source_blend_sha256", "") != EXPECTED169.SOURCE_SHA256: return "source_identity"
	for key: String in ["exports", "resource_map", "dependency_sha256", "source_objects", "materials"]:
		if not manifest.get(key) is Dictionary: return "manifest_type:" + key
	var groups: Array = manifest.exports.keys(); groups.sort()
	if groups != IDENTITY100.GROUPS: return "group_set"
	var providers: Array = manifest.resource_map.keys(); providers.sort()
	if providers != groups: return "provider_group_set"
	if manifest.dependency_sha256 != EXPECTED169.DEPENDENCY_SHA256: return "dependency_identity"
	if manifest.source_objects != EXPECTED169.SOURCE_OBJECTS: return "saved_object_identity"
	if manifest.materials != EXPECTED169.MATERIALS: return "saved_material_identity"
	if not FileAccess.file_exists(PRIOR_MANIFEST169): return "missing_prior135_manifest"
	if FileAccess.get_sha256(PRIOR_MANIFEST169) != EXPECTED169.PRIOR_MANIFEST_SHA256: return "prior135_manifest_hash"
	var prior: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRIOR_MANIFEST169))
	if not prior is Dictionary: return "prior135_manifest_parse"
	for key: String in EXPECTED169.PRESERVED_CONTRACT_KEYS:
		if not manifest.has(key) or manifest[key] != prior[key]: return "unchanged_contract:" + key
	for role: String in prior.materials:
		if not manifest.materials.has(role) or manifest.materials[role] != prior.materials[role]: return "old_material_drift:" + role
	if manifest.materials.size() != prior.materials.size() + 1 or not manifest.materials.has(NEW_SEAT_ROLE169): return "new_material_scope"
	for object_name: String in prior.source_objects:
		var old_record: Dictionary = prior.source_objects[object_name]
		if str(old_record.get("runtime_export", "")) not in CHANGED_GROUPS169:
			if manifest.source_objects.get(object_name) != old_record: return "unchanged_source_object:" + object_name
	for object_name: String in manifest.source_objects:
		if not prior.source_objects.has(object_name) and str(manifest.source_objects[object_name].get("runtime_export", "")) not in CHANGED_GROUPS169: return "new_object_outside_scope:" + object_name
	for group: String in groups:
		if not manifest.exports[group] is Dictionary or not manifest.resource_map[group] is Dictionary: return "export_or_provider_type:" + group
		if manifest.exports[group] != EXPECTED169.EXPORTS[group]: return "export_identity:" + group
		if manifest.resource_map[group] != EXPECTED169.RESOURCE_MAP[group]: return "provider_identity:" + group
		if group not in CHANGED_GROUPS169:
			if manifest.exports[group] != prior.exports[group] or manifest.resource_map[group] != prior.resource_map[group]: return "old24_group_drift:" + group
		else:
			for key: String in ["parent", "pivot", "coordinate_contract", "owner_local_to_parent", "owner_parent_path", "owner_rest_to_aircraft", "owner_roles"]:
				if manifest.exports[group].get(key) != prior.exports[group].get(key): return "owner_contract:" + group + ":" + key
	return _validate_no_t_recipe135(manifest.materials.get(NO_T_ROLE135, {}))

func _prepare_source100() -> String:
	_free_unmounted100()
	source100_instances.clear(); source100_manifest.clear(); source135_resources.clear()
	if not FileAccess.file_exists(MANIFEST169): return "missing_manifest169"
	if FileAccess.get_sha256(MANIFEST169) != EXPECTED169.MANIFEST_SHA256: return "manifest169_hash"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST169))
	if not parsed is Dictionary: return "manifest169_parse"
	var error := validate_manifest100(parsed)
	if not error.is_empty(): return error
	for path: String in EXPECTED169.DEPENDENCY_SHA256:
		error = _validate_dependency135(path, str(EXPECTED169.DEPENDENCY_SHA256[path]))
		if not error.is_empty(): return error
	for group: String in IDENTITY100.GROUPS:
		var provider: Dictionary = EXPECTED169.RESOURCE_MAP[group]
		var packed := ResourceLoader.load(str(provider.resource_path), "PackedScene") as PackedScene
		if packed == null: return "missing_import:" + group
		var node := packed.instantiate() as Node3D
		if node == null: return "invalid_import:" + group
		source100_instances[group] = node
		if _count_triangles(node) != int(parsed.exports[group].triangles): return "import_triangle_identity:" + group
		error = _validate_import_tree169(node, group)
		if not error.is_empty(): return error
		source135_resources[group] = {"resource_path":provider.resource_path, "packed_path":packed.resource_path, "scene_file_path":node.scene_file_path, "kind":provider.kind, "triangles":provider.triangles, "raw":provider.raw, "descriptor":provider.descriptor, "scene":provider.scene, "md5":provider.md5, "importer":provider.importer}
	source100_manifest = parsed
	return ""

func _validate_import_tree169(node: Node, group: String) -> String:
	if node is MeshInstance3D:
		if not node.mesh is ArrayMesh: return "non_imported_mesh:" + group
		for surface: int in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(surface)
			if material == null: return "missing_material:" + group
			if not material.resource_name in EXPECTED169.EXPORTS[group].materials: return "import_material:" + group
			if material.resource_name == NO_T_ROLE135 and group in ["shell", "interior"]:
				var error := _validate_no_t_material135(material)
				if not error.is_empty(): return error
	for child: Node in node.get_children():
		var error := _validate_import_tree169(child, group)
		if not error.is_empty(): return error
	return ""

func build(profile: Dictionary) -> void:
	source169_ready = false
	super.build(profile)
	source169_error = source100_error
	source169_ready = source100_ready and source169_error.is_empty()
	if source169_ready:
		_stats.merge({"source_stage":169, "integration_stage":169, "source_sha256":EXPECTED169.SOURCE_SHA256, "source_manifest_sha256":EXPECTED169.SOURCE_MANIFEST_SHA256, "integration_manifest_sha256":EXPECTED169.MANIFEST_SHA256, "geometry_authority":"saved Blender source169 and two imported ArrayMesh groups;24 verified source135 group providers retained", "source_group_count":26, "source_only":true}, true)
