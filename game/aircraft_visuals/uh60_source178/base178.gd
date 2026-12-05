extends "res://aircraft_visuals/reference_rotorcraft_base.gd"
## Source-only UH60 candidate. Shared lifecycle sees exactly six live QuadMeshes.
const CONTRACT128 = preload("contracts128.gd")
const IDENTITY128 = preload("identity178.gd")
const MATERIAL128 = preload("materials128.gd")
const LIVE_CANVAS128 = preload("res://aircraft_visuals/family_instrument_display.gd")
var source128_ready := false
var source128_error := "not_configured"
var source128_contract: Dictionary = {}
var source128_manifest: Dictionary = {}
var source128_owners: Dictionary = {}
var source128_mounts: Dictionary = {}
var source128_instances: Dictionary = {}
var source128_meshes: Dictionary = {}
var source128_materials: Dictionary = {}
var source128_live: Dictionary = {}
var source128_nodes: Dictionary = {}
var source128_cohorts: Dictionary = {}
var _doors: Array[Node3D] = []
var _micro_interior_nodes: Array[Node3D] = []
var _near_interior_visible := true
var _micro_interior_near := true
var _detail_near128 := true
var _config128: Dictionary = {}
var _files128: Dictionary = {}
var _baseline_geometry128: Dictionary = {}
var _witness128: Dictionary = {}
var _materials128 = MATERIAL128.new()
var _prepared128 := false
var _building128 := false

static func rotor_definitions() -> Array: return CONTRACT128.rotor_definitions()
static func geometry_contract(profile: Dictionary = {}) -> Dictionary: return CONTRACT128.geometry_contract(profile)
static func _v3128(a: Array) -> Vector3: return Vector3(float(a[0]), float(a[1]), float(a[2]))
static func transform128(record: Dictionary) -> Transform3D:
	var c: Array = record.basis_columns
	return Transform3D(Basis(_v3128(c[0]), _v3128(c[1]), _v3128(c[2])), _v3128(record.origin))
static func _hash128(value: Variant) -> String:
	var context := HashingContext.new(); context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(value)); return context.finish().hex_encode()

func _read128(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func _configure151() -> String:
	var config := IDENTITY128.runtime_config151()
	release_candidate128()
	_config128 = config.duplicate(true); source128_error = ""
	if not FileAccess.file_exists(IDENTITY128.CONTRACT_PATH) or FileAccess.get_sha256(IDENTITY128.CONTRACT_PATH) != IDENTITY128.CONTRACT_SHA256: return reject128("contract_hash")
	source128_contract = _read128(IDENTITY128.CONTRACT_PATH)
	if source128_contract.get("schema", "") != "uh60.refinement178.contract.v1": return reject128("contract_schema")
	var path := str(config.get("manifest_path", "")); var pin := str(config.get("manifest_sha256", ""))
	if pin.length() != 64 or not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != pin: return reject128("manifest_hash")
	source128_manifest = _read128(path)
	source128_manifest = source128_manifest.get("source178", {})
	var provider_error := IDENTITY128.verify_providers151()
	if not provider_error.is_empty(): return reject128(provider_error)
	var error := validate_manifest128(source128_manifest)
	if not error.is_empty(): return reject128(error)
	error = _materials128.configure128(source128_contract.textures)
	if not error.is_empty(): return reject128(error)
	for row: Dictionary in source128_manifest.files:
		var group := str(row.group); var resource_path := str(row.resource_path)
		_files128[group] = row
		if not FileAccess.file_exists(resource_path) or FileAccess.get_sha256(resource_path) != str(row.sha256): return reject128("resource_hash:" + group)
		var file := FileAccess.open(resource_path, FileAccess.READ)
		if file == null or file.get_length() != int(row.bytes): return reject128("resource_bytes:" + group)
		var packed := ResourceLoader.load(resource_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if packed == null: return reject128("resource_scene:" + group)
		var raw_instance: Node = packed.instantiate()
		if not raw_instance is Node3D:
			if is_instance_valid(raw_instance): raw_instance.free()
			return reject128("resource_root:" + group)
		var instance := raw_instance as Node3D
		source128_instances[group] = instance
		error = _inspect_detached128(instance, group, row)
		if not error.is_empty(): return reject128(error)
	if source128_meshes.size() != 130: return reject128("detached_mesh_count")
	_baseline_geometry128 = geometry_digest128()
	_prepared128 = true
	return ""

func validate_manifest128(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != "uh60.refinement178.resource_manifest.v1": return "manifest_schema"
	if str(manifest.get("source178_sha256", "")) != IDENTITY128.SOURCE_SHA256: return "source_identity"
	if not manifest.get("source_manifest", {}) is Dictionary or str(manifest.source_manifest.get("sha256", "")) != IDENTITY128.EXPORT_MANIFEST_SHA256: return "source_manifest_identity"
	if not manifest.get("files", []) is Array or manifest.files.size() != 33: return "manifest_group_count"
	var seen: Dictionary = {}
	for item: Variant in manifest.files:
		if not item is Dictionary: return "manifest_row_type"
		var row: Dictionary = item; var group := str(row.get("group", ""))
		if seen.has(group) or not source128_contract.groups.has(group): return "manifest_group_duplicate_or_unknown:" + group
		seen[group] = true
		var expected: Dictionary = source128_contract.groups[group]
		if row.get("owner_key", "") != expected.owner_key or row.get("resource_path", "") != expected.resource_path or int(row.get("triangles", -1)) != int(expected.triangles): return "manifest_owner_or_resource:" + group
		if not row.get("source_glb", {}) is Dictionary: return "manifest_source_type:" + group
		if row.source_glb.get("sha256", "") != expected.sha256: return "manifest_source_hash:" + group
		# Authoring GLBs are pinned historical identities; saved SCNs are the runtime resources.
		if str(row.source_glb.get("path", "")).is_empty(): return "source_glb_identity:" + group
		if not row.get("meshes", []) is Array or row.meshes.size() != int(expected.mesh_count): return "manifest_mesh_count:" + group
		var objects: Dictionary = {}
		for mesh_row: Dictionary in row.meshes:
			var object_key := str(mesh_row.get("object_key", ""))
			if objects.has(object_key) or object_key not in expected.objects: return "manifest_object_duplicate_or_unknown:" + object_key
			objects[object_key] = true
			var obj: Dictionary = source128_contract.objects[object_key]
			if str(mesh_row.get("name", "")) != obj.node_name or not mesh_row.get("surfaces", []) is Array or mesh_row.surfaces.size() != obj.surface_roles.size(): return "manifest_object_surfaces:" + object_key
			for si: int in obj.surface_roles.size():
				var surface: Dictionary = mesh_row.surfaces[si]; var role := str(obj.surface_roles[si])
				if int(surface.get("surface", -1)) != si or surface.get("role", "") != role: return "manifest_surface_role:" + object_key
				if str(surface.get("recipe_sha256", "")) != str(source128_contract.materials[role].recipe_sha256) or int(surface.get("material_id", -1)) != int(source128_contract.materials[role].recipe.id): return "manifest_recipe:" + object_key
				if bool(surface.get("no_tangent", false)) == bool(obj.authored_tangents[si]) or int(surface.get("triangles", -1)) != int(obj.triangles[si]): return "manifest_surface_geometry:" + object_key
	return ""

func _inspect_detached128(instance: Node3D, group: String, row: Dictionary) -> String:
	if str(instance.name) != group or instance.get_meta("uh60_source_group", "") != group or instance.get_meta("uh60_owner_key", "") != row.owner_key or instance.get_meta("uh60_source_glb_sha256", "") != row.source_glb.sha256: return "import_root_identity:" + group
	var pending: Array[Node] = [instance]; var count := 0; var surface_count := 0; var triangles := 0
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node.get_class() not in ["Node3D", "MeshInstance3D"] or node.get_script() != null: return "import_node_type:" + group
		if (node as Node3D).transform != Transform3D.IDENTITY: return "import_extra_transform:" + group
		for child: Node in node.get_children(): pending.append(child)
		if not node is MeshInstance3D: continue
		var mesh_node := node as MeshInstance3D
		var key := str(mesh_node.get_meta("object_key", ""))
		if not source128_contract.objects.has(key) or source128_meshes.has(key): return "import_object_key:" + key
		var obj: Dictionary = source128_contract.objects[key]
		if obj.group != group or obj.owner_key != row.owner_key or str(mesh_node.name) != obj.node_name: return "import_object_owner:" + key
		if not mesh_node.mesh is ArrayMesh or mesh_node.material_override != null or mesh_node.material_overlay != null: return "import_mesh_or_override:" + key
		if mesh_node.mesh.get_surface_count() != obj.surface_roles.size(): return "import_surface_count:" + key
		if mesh_node.visible != bool(obj.visible) or mesh_node.cast_shadow != int(obj.cast_shadow) or mesh_node.layers != int(obj.layers): return "import_visibility:" + key
		for si: int in mesh_node.mesh.get_surface_count():
			if mesh_node.mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES: return "import_primitive:" + key
			var arrays: Array = mesh_node.mesh.surface_get_arrays(si)
			var manifest_mesh: Dictionary = {}
			for item: Dictionary in row.meshes:
				if str(item.object_key) == key: manifest_mesh = item; break
			if manifest_mesh.is_empty(): return "import_manifest_object:" + key
			var expected_surface: Dictionary = manifest_mesh.surfaces[si]
			var actual_hashes: Dictionary = {}
			var fields := {"POSITION": Mesh.ARRAY_VERTEX, "NORMAL": Mesh.ARRAY_NORMAL, "TANGENT": Mesh.ARRAY_TANGENT, "TEXCOORD_0": Mesh.ARRAY_TEX_UV, "TEXCOORD_1": Mesh.ARRAY_TEX_UV2, "INDEX": Mesh.ARRAY_INDEX}
			for field: String in fields:
				var value: Variant = arrays[fields[field]]
				if value != null and (value.size() > 0 or field == "INDEX"): actual_hashes[field] = IDENTITY128.hash_bytes151(value.to_byte_array())
			if actual_hashes != expected_surface.runtime_array_hashes: return "import_array_hash:" + key + ":" + str(si)
			var storage: Dictionary = RenderingServer.mesh_get_surface(mesh_node.mesh.get_rid(), si)
			if IDENTITY128.hash_bytes151(storage.vertex_data) != str(expected_surface.vertex_data_sha256): return "import_vertex_storage_hash:" + key + ":" + str(si)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ntri := indices.size() / 3 if not indices.is_empty() else vertices.size() / 3
			if ntri != int(obj.triangles[si]): return "import_triangle_count:" + key
			triangles += ntri; surface_count += 1
			var role := str(obj.surface_roles[si]); var material := mesh_node.get_active_material(si)
			var error := _materials128.inspect128(material, source128_contract.materials[role].recipe, key + ":" + str(si))
			if not error.is_empty(): return error
			if not bool(obj.authored_tangents[si]) and _uses_tangent_map128(material as StandardMaterial3D): return "no_tangent_recipe:" + key
		count += 1; source128_meshes[key] = mesh_node
	if count != int(source128_contract.groups[group].mesh_count) or surface_count != int(source128_contract.groups[group].surface_count) or triangles != int(row.triangles): return "import_group_counts:" + group
	return ""

static func _uses_tangent_map128(material: StandardMaterial3D) -> bool:
	return (material.normal_enabled and material.normal_texture != null) or (material.detail_enabled and material.detail_normal != null) or (material.heightmap_enabled and material.heightmap_texture != null) or (material.anisotropy_enabled and material.anisotropy_flowmap != null)

func build(profile: Dictionary) -> void:
	if str(profile.get("reference_id", "")) != "uh60m" or str(profile.get("family", "")) != "helicopter": reject128("profile_identity"); return
	if source128_ready or not _prepared128:
		if not _configure151().is_empty(): return
	source128_ready = false; source128_error = ""; _building128 = true
	_near_interior_visible = true; _micro_interior_near = true; _detail_near128 = true; _time = 0.0; _instrument_clock = 0.0
	_witness128 = {"source_sha256": IDENTITY128.SOURCE_SHA256, "source_manifest_sha256": IDENTITY128.EXPORT_MANIFEST_SHA256, "contract_sha256": IDENTITY128.CONTRACT_SHA256, "source_meshes_before_shared_lifecycle": 0, "runtime_quad_creations": 0, "shared_lifecycle_returned": false, "groups_mounted_after_shared_lifecycle": 0, "old_geometry_builder_calls": 0, "scaffold_builder_invocations": 0, "detached_imported_meshes": source128_meshes.size()}
	super.build(profile)
	_witness128.shared_lifecycle_returned = true
	if not source128_error.is_empty(): reject128(source128_error); return
	_root.visible = false
	if _count_meshes(_root) != 6 or _count_triangles(_root) != 12: reject128("shared_lifecycle_geometry_count"); return
	_witness128["mesh_count_before_source_mounts"] = _count_meshes(_root)
	_witness128["triangle_count_before_source_mounts"] = _count_triangles(_root)
	var error := _attach_source128()
	if not error.is_empty(): reject128(error); return
	_building128 = false; _prepared128 = false
	error = verify_constructed128()
	if not error.is_empty(): reject128(error); return
	source128_ready = true; _root.visible = true
	_stats.merge({"source_stage": 178, "integration_stage": 178, "source_sha256": IDENTITY128.SOURCE_SHA256, "source_group_count": 33, "mesh_count": _count_meshes(_root), "triangles": _count_triangles(_root), "runtime_only_geometry": source128_live.keys()}, true)

func _make_materials(_accent: Color) -> void: _materials.clear()
func _build_lights() -> void: pass
func _merge_static_meshes(_node: Node) -> void: pass

func _build_airframe_geometry() -> void:
	_witness128.scaffold_builder_invocations += 1
	_eye = Vector3(.48, .58, -2.15)
	source128_nodes[1] = _root; source128_nodes[2] = _interior; source128_nodes[42] = _glazing; source128_nodes[45] = _details
	for record: Dictionary in source128_contract.nodes:
		var id := int(record.id); var parent_id := int(record.parent_id); var node: Node3D
		if source128_nodes.has(id): node = source128_nodes[id]
		else:
			if not source128_nodes.has(parent_id): source128_error = "owner_scaffold_order:" + str(id); return
			node = Node3D.new(); node.name = str(record.path).get_file(); source128_nodes[parent_id].add_child(node); source128_nodes[id] = node
		node.transform = transform128(record.local_to_parent); node.visible = bool(record.visible)
		node.set_meta("original_node_id", id); node.set_meta("original_node_path", record.path)
		for key: String in record.metadata:
			if key == "closed": node.set_meta(key, _v3128(record.metadata[key]))
			elif record.metadata[key] is bool or record.metadata[key] is String: node.set_meta(key, record.metadata[key])
		for role: String in record.roles:
			if role.begins_with("damage:"): _parts[role.trim_prefix("damage:")] = node
	for owner_key: String in source128_contract.owners:
		var owner_record: Dictionary = source128_contract.owners[owner_key]
		var node: Node3D = source128_nodes.get(int(owner_record.runtime_owner_node_id))
		if node == null or not _root_transform128(node).is_equal_approx(transform128(owner_record.owner_rest_to_aircraft)): source128_error = "owner_rest:" + owner_key; return
		source128_owners[owner_key] = node
	for id: String in ["rotor_main", "rotor_tail"]: _assembly_nodes[id] = source128_owners["dynamic_phase_and_disc_" + id]
	for id: String in ["gear_left", "gear_right", "gear_tail"]: _wheel_steering_nodes[id] = source128_owners["dynamic_wheel_steering_" + id]
	for i: int in 2:
		_crew_controls.append(source128_owners["dynamic_crew_controls_" + str(i)])
		_collective_controls.append(source128_owners["dynamic_collective_controls_" + str(i)])
		_doors.append(source128_owners["dynamic_doors_" + str(i)])
		_micro_interior_nodes.append(_crew_controls[i]); _micro_interior_nodes.append(_collective_controls[i])
	_build_live128()

func _build_live128() -> void:
	_display_viewport = SubViewport.new(); _display_viewport.name = "UH60LiveAvionics128"
	_display_viewport.size = Vector2i(1536, 512); _display_viewport.disable_3d = true; _display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport); _display_canvas = LIVE_CANVAS128.new(); _display_viewport.add_child(_display_canvas)
	for record: Dictionary in source128_contract.live:
		var node := MeshInstance3D.new(); node.name = str(record.name)
		var quad := QuadMesh.new(); quad.size = Vector2(record.size[0], record.size[1]); node.mesh = quad
		node.transform = transform128(record.local_to_parent); node.visible = bool(record.visible); node.cast_shadow = int(record.cast_shadow); node.layers = int(record.layers)
		node.material_override = _materials128.build_live128(record.recipe, _display_viewport.get_texture())
		_interior.add_child(node); source128_live[str(record.name)] = node
		if not _materials128.error128.is_empty(): source128_error = _materials128.error128; return
		if bool(record.micro_interior): _micro_interior_nodes.append(node)
		_witness128.runtime_quad_creations += 1

func _attach_source128() -> String:
	for group: String in source128_contract.groups:
		var owner_key := str(source128_contract.groups[group].owner_key); var owner_node: Node3D = source128_owners[owner_key]
		var mount := Node3D.new(); mount.name = "SourceInverseRest128_" + group
		mount.transform = transform128(source128_contract.owners[owner_key].owner_rest_to_aircraft).affine_inverse()
		mount.set_meta("inverse_rest_application_count", 1); mount.set_meta("source_group", group); mount.set_meta("source_owner_key", owner_key)
		owner_node.add_child(mount); source128_mounts[group] = mount
		if not (_root_transform128(owner_node) * mount.transform).is_equal_approx(Transform3D.IDENTITY): return "mount_rest_cancellation:" + group
		var instance: Node3D = source128_instances[group]; mount.add_child(instance)
		_witness128.groups_mounted_after_shared_lifecycle += 1
	for record: Dictionary in source128_contract.cohorts:
		var cohort_group := ""
		for key: String in source128_contract.objects:
			if int(source128_contract.objects[key].cohort_id) == int(record.id): cohort_group = str(source128_contract.objects[key].group); break
		if cohort_group.is_empty(): return "empty_cohort:" + str(record.id)
		var gate := Node3D.new(); gate.name = str(record.name); gate.visible = bool(record.visible)
		gate.set_meta("original_node_id", int(record.id)); gate.set_meta("original_node_path", record.path)
		source128_mounts[cohort_group].add_child(gate); source128_cohorts[int(record.id)] = gate
	for key: String in source128_meshes:
		var mesh_node: MeshInstance3D = source128_meshes[key]; var obj: Dictionary = source128_contract.objects[key]
		if int(obj.cohort_id) >= 0: mesh_node.reparent(source128_cohorts[int(obj.cohort_id)], false)
		for si: int in obj.surface_roles.size():
			var role := str(obj.surface_roles[si])
			if not source128_materials.has(role): source128_materials[role] = mesh_node.get_active_material(si).duplicate(false)
			mesh_node.set_surface_override_material(si, source128_materials[role])
		if bool(obj.micro_interior): _micro_interior_nodes.append(mesh_node)
	for role: String in source128_materials:
		for palette_key: String in source128_contract.materials[role].recipe.palette_keys: _materials[palette_key] = source128_materials[role]
	set_meta("uh60m_micro_groups", source128_cohorts.values())
	var tailroot: Array = []
	for role: String in source128_contract.tailroot_roles: tailroot.append(source128_materials[role])
	set_meta("uh60_tailroot_materials", tailroot)
	return ""

func _root_transform128(node: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY; var current: Node = node
	while current != null and current != _root:
		if current is Node3D: result = current.transform * result
		current = current.get_parent()
	return result

func geometry_digest128() -> Dictionary:
	var result: Dictionary = {}
	for key: String in source128_meshes:
		var node: MeshInstance3D = source128_meshes[key]
		if not is_instance_valid(node) or not node.mesh is ArrayMesh: result[key] = "invalid"; continue
		var mesh := node.mesh as ArrayMesh; var surfaces: Array = []; var storage: Array = mesh.get("_surfaces")
		for si: int in mesh.get_surface_count():
			var raw: Dictionary = storage[si].duplicate(); raw.erase("material")
			surfaces.append({"arrays": _hash128(mesh.surface_get_arrays(si)), "storage": _hash128(raw)})
		result[key] = surfaces
	return result

func verify_constructed128() -> String:
	if not is_instance_valid(_root): return "missing_root"
	if source128_owners.size() != 31 or source128_mounts.size() != 33 or source128_instances.size() != 33 or source128_meshes.size() != 130: return "construction_counts"
	if source128_live.size() != 6 or source128_cohorts.size() != 10 or _micro_interior_nodes.size() != 10: return "visibility_or_live_counts"
	if _parts.size() != 10 or _assembly_nodes.size() != 2 or _wheel_steering_nodes.size() != 3 or _doors.size() != 2 or not _rotors.is_empty() or not _blades.is_empty() or not _gear.is_empty(): return "mechanism_bindings"
	if not is_instance_valid(_display_viewport) or not is_instance_valid(_display_canvas) or _display_viewport.size != Vector2i(1536, 512) or _display_viewport.get_parent() != _interior or _display_canvas.get_parent() != _display_viewport: return "live_viewport"
	var unique_owners: Dictionary = {}
	for key: String in source128_owners:
		var owner_value: Variant = source128_owners.get(key)
		if not is_instance_valid(owner_value) or not owner_value is Node3D: return "owner_duplicate_or_binding:" + key
		var node: Node3D = owner_value; var row: Dictionary = source128_contract.owners[key]
		if not is_instance_valid(node) or unique_owners.has(node.get_instance_id()) or node != source128_nodes.get(int(row.runtime_owner_node_id)): return "owner_duplicate_or_binding:" + key
		unique_owners[node.get_instance_id()] = true
		if node.get_parent() != source128_nodes.get(int(row.owner_parent_node_id)): return "owner_parent:" + key
	for group: String in source128_mounts:
		var mount_value: Variant = source128_mounts.get(group)
		if not is_instance_valid(mount_value) or not mount_value is Node3D: return "mount_inverse_or_owner:" + group
		var mount: Node3D = mount_value; var key := str(source128_contract.groups[group].owner_key)
		if not is_instance_valid(mount) or mount.get_parent() != source128_owners[key] or mount.transform != transform128(source128_contract.owners[key].owner_rest_to_aircraft).affine_inverse() or int(mount.get_meta("inverse_rest_application_count", -1)) != 1: return "mount_inverse_or_owner:" + group
		var instance_value: Variant = source128_instances.get(group)
		if not is_instance_valid(instance_value) or not instance_value is Node3D: return "source_instance_parent_or_transform:" + group
		if not is_instance_valid(source128_instances[group]) or source128_instances[group].get_parent() != mount or source128_instances[group].transform != Transform3D.IDENTITY: return "source_instance_parent_or_transform:" + group
	var source_surfaces := 0
	for key: String in source128_meshes:
		var mesh_value: Variant = source128_meshes.get(key)
		if not is_instance_valid(mesh_value) or not mesh_value is MeshInstance3D: return "mesh_identity:" + key
		var node: MeshInstance3D = mesh_value; var row: Dictionary = source128_contract.objects[key]
		if not is_instance_valid(node) or not node.mesh is ArrayMesh or node.material_override != null or node.material_overlay != null or node.transform != Transform3D.IDENTITY: return "mesh_identity:" + key
		if node.cast_shadow != int(row.cast_shadow) or node.layers != int(row.layers): return "mesh_shadow_or_layers:" + key
		var expected_visible := _micro_interior_near if bool(row.micro_interior) else bool(row.visible)
		if node.visible != expected_visible: return "mesh_visibility:" + key
		var mount_value: Variant = source128_mounts.get(str(row.group))
		if not is_instance_valid(mount_value) or not mount_value is Node3D: return "mesh_owner:" + key
		var mount: Node3D = mount_value
		if not mount.is_ancestor_of(node): return "mesh_owner:" + key
		if int(row.cohort_id) >= 0 and node.get_parent() != source128_cohorts.get(int(row.cohort_id)): return "mesh_cohort:" + key
		if node.mesh.get_surface_count() != row.surface_roles.size(): return "surface_count:" + key
		for si: int in row.surface_roles.size():
			var role := str(row.surface_roles[si]); var active := node.get_active_material(si)
			if active != source128_materials.get(role): return "active_material_binding:" + key
			var detail_override: Variant = _detail_near128 if role in source128_contract.tailroot_roles else null
			var error := _materials128.inspect128(active, source128_contract.materials[role].recipe, key + ":" + str(si), null, detail_override)
			if not error.is_empty(): return error
			if not bool(row.authored_tangents[si]) and _uses_tangent_map128(active as StandardMaterial3D): return "no_tangent_recipe:" + key
			source_surfaces += 1
	for record: Dictionary in source128_contract.live:
		var live_value: Variant = source128_live.get(str(record.name))
		if not is_instance_valid(live_value) or not live_value is MeshInstance3D: return "live_screen:" + str(record.name)
		var node: MeshInstance3D = live_value
		if not is_instance_valid(node) or node.get_parent() != _interior or not node.mesh is QuadMesh or (node.mesh as QuadMesh).size != Vector2(record.size[0], record.size[1]) or node.transform != transform128(record.local_to_parent): return "live_screen:" + str(record.name)
		if node.cast_shadow != int(record.cast_shadow) or node.layers != int(record.layers) or node.visible != (_micro_interior_near if bool(record.micro_interior) else bool(record.visible)): return "live_visibility:" + str(record.name)
		var error := _materials128.inspect128(node.material_override, record.recipe, str(record.name), _display_viewport.get_texture())
		if not error.is_empty(): return error
	for id: Variant in source128_cohorts:
		var cohort_value: Variant = source128_cohorts.get(id)
		if not is_instance_valid(cohort_value) or not cohort_value is Node3D: return "cohort_identity:" + str(id)
		var gate: Node3D = cohort_value
		if not is_instance_valid(gate) or gate.transform != Transform3D.IDENTITY or gate.visible != _detail_near128 or gate.get_child_count() == 0: return "cohort_identity:" + str(id)
	if source_surfaces != 131 or _count_meshes(_root) != 136 or _count_triangles(_root) != int(source128_contract.counts.source_triangles) + 12: return "final_geometry_counts"
	if geometry_digest128() != _baseline_geometry128: return "source_geometry_mutated"
	return ""

func construction_witness128() -> Dictionary:
	var result := _witness128.duplicate(true)
	result.merge({"ready": source128_ready, "error": source128_error, "groups": source128_instances.size(), "owners": source128_owners.size(), "source_meshes": source128_meshes.size(), "live_meshes": source128_live.size(), "cohorts": source128_cohorts.size(), "material_roles": source128_materials.size(), "actual_meshes": _count_meshes(_root) if is_instance_valid(_root) else 0, "actual_triangles": _count_triangles(_root) if is_instance_valid(_root) else 0, "material_readbacks": _materials128.readbacks128.duplicate(true), "geometry_sha256": _hash128(geometry_digest128())}, true)
	return result

func animate(dt: float, spool: float, _gear_down: bool, _flaps_count: int, _nacelle: float = 0.0) -> void:
	if not source128_ready: return
	_animate_reference(dt, spool); _animate_assemblies(dt, rotor_definitions())
	for door: Node3D in _doors: door.position = door.get_meta("closed") + Vector3(0, 0, _door_fraction * 1.85)
func cabin_bounds() -> AABB: return AABB(Vector3(-.38, .42, -.65), Vector3(.76, .28, 3.05))
func cabin_entry() -> Vector3: return Vector3(0, .55, .1)
func door_exit() -> Vector3: return Vector3(-2.25, .15, .4)
func cargo_loading_point() -> Vector3: return Vector3(-3.4, -CONTRACT128.GEAR_HEIGHT, .45)

func set_view_mode(mode: String) -> void:
	super.set_view_mode(mode)
	if mode != "exterior":
		_micro_interior_near = true
		for node: Node3D in _micro_interior_nodes:
			if is_instance_valid(node): node.visible = true

func set_visual_distance(distance: float) -> void:
	super.set_visual_distance(distance)
	if _mode != "exterior" or _door_fraction > .02: _near_interior_visible = true
	elif distance >= 105.0: _near_interior_visible = false
	elif distance <= 90.0: _near_interior_visible = true
	if is_instance_valid(_interior): _interior.visible = _near_interior_visible
	if _mode != "exterior": _micro_interior_near = true
	elif distance >= 30.0: _micro_interior_near = false
	elif distance <= 24.0: _micro_interior_near = true
	for node: Node3D in _micro_interior_nodes:
		if is_instance_valid(node): node.visible = _micro_interior_near
	_detail_near128 = distance < 18.0
	for gate: Node3D in source128_cohorts.values(): gate.visible = _detail_near128
	for role: String in source128_contract.get("tailroot_roles", []):
		if source128_materials.has(role): source128_materials[role].detail_enabled = _detail_near128

func reject128(error: String) -> String:
	release_candidate128(); source128_error = error
	return error

func release_candidate128() -> void:
	source128_ready = false; _prepared128 = false; _building128 = false
	for node: Variant in source128_live.values():
		if is_instance_valid(node) and node.material_override is StandardMaterial3D: node.material_override.albedo_texture = null
	for node: Variant in source128_instances.values():
		if is_instance_valid(node) and node.get_parent() == null: node.free()
	if is_instance_valid(_root):
		if _root.get_parent() != null: _root.get_parent().remove_child(_root)
		_root.free()
	_root = null; _interior = null; _glazing = null; _details = null; _display_canvas = null; _display_viewport = null
	source128_owners.clear(); source128_mounts.clear(); source128_instances.clear(); source128_meshes.clear(); source128_materials.clear(); source128_live.clear(); source128_nodes.clear(); source128_cohorts.clear()
	_parts.clear(); _materials.clear(); _base_transforms.clear(); _assembly_nodes.clear(); _wheel_steering_nodes.clear(); _crew_controls.clear(); _collective_controls.clear(); _access_nodes.clear(); _doors.clear(); _micro_interior_nodes.clear()
	_rotors.clear(); _blades.clear(); _gear.clear(); _propellers.clear(); _flaps.clear(); _payload.clear(); _passengers.clear(); _instruments.clear(); _telemetry.clear()
	_door = null; _ramp = null; _boom = null; _stick = null; _collective = null
	_files128.clear(); _baseline_geometry128.clear(); _materials128.clear128()
	if has_meta("uh60m_micro_groups"): remove_meta("uh60m_micro_groups")
	if has_meta("uh60_tailroot_materials"): remove_meta("uh60_tailroot_materials")
