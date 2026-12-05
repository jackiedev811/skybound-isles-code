extends "res://aircraft_visuals/bell407_source169/aircraft.gd"
## Saved-source170 high-skid installation. Imported rest geometry and shared contact pose.
const EXPECTED170 = preload("res://aircraft_visuals/bell407_source170/identity170.gd")
const MANIFEST170 := "res://assets/original/bell407_master170/manifest170.json"
const PRIOR_MANIFEST170 := "res://assets/original/bell407_master169/manifest169.json"
const CHANGED_GROUPS170 := ["gear_left", "gear_right"]
const Skid170 = preload("res://bell_skid_pose170.gd")
var source170_ready := false
var source170_error := "not_loaded"

func validate_manifest100(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != EXPECTED170.SCHEMA or int(manifest.get("stage", -1)) != 170: return "manifest170_identity"
	if manifest.get("aircraft_id", "") != "bell407gxi": return "aircraft_identity"
	if manifest.get("source_blend_sha256", "") != EXPECTED170.SOURCE_SHA256: return "source_identity"
	for key: String in ["exports", "resource_map", "dependency_sha256", "source_objects", "materials"]:
		if not manifest.get(key) is Dictionary: return "manifest_type:" + key
	var groups: Array = manifest.exports.keys(); groups.sort()
	if groups != IDENTITY100.GROUPS: return "group_set"
	var providers: Array = manifest.resource_map.keys(); providers.sort()
	if providers != groups: return "provider_group_set"
	if manifest.dependency_sha256 != EXPECTED170.DEPENDENCY_SHA256: return "dependency_identity"
	if manifest.source_objects != EXPECTED170.SOURCE_OBJECTS: return "saved_object_identity"
	if manifest.materials != EXPECTED170.MATERIALS: return "saved_material_identity"
	if not FileAccess.file_exists(PRIOR_MANIFEST170): return "missing_prior169_manifest"
	if FileAccess.get_sha256(PRIOR_MANIFEST170) != EXPECTED170.PRIOR_MANIFEST_SHA256: return "prior169_manifest_hash"
	var prior: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRIOR_MANIFEST170))
	if not prior is Dictionary: return "prior169_manifest_parse"
	for key: String in EXPECTED170.PRESERVED_CONTRACT_KEYS:
		if not manifest.has(key) or manifest[key] != prior[key]: return "unchanged_contract:" + key
	for key: String in EXPECTED170.CHANGED_CONTRACT:
		if manifest.get(key) != EXPECTED170.CHANGED_CONTRACT[key]: return "changed_contract_identity:" + key
	for role: String in prior.materials:
		if not manifest.materials.has(role) or manifest.materials[role] != prior.materials[role]: return "old_material_drift:" + role
	if manifest.materials != prior.materials: return "material_scope"
	for object_name: String in prior.source_objects:
		var old_record: Dictionary = prior.source_objects[object_name]
		if str(old_record.get("runtime_export", "")) not in CHANGED_GROUPS170:
			if manifest.source_objects.get(object_name) != old_record: return "unchanged_source_object:" + object_name
	for object_name: String in manifest.source_objects:
		if not prior.source_objects.has(object_name) and str(manifest.source_objects[object_name].get("runtime_export", "")) not in CHANGED_GROUPS170: return "new_object_outside_scope:" + object_name
	for group: String in groups:
		if not manifest.exports[group] is Dictionary or not manifest.resource_map[group] is Dictionary: return "export_or_provider_type:" + group
		if manifest.exports[group] != EXPECTED170.EXPORTS[group]: return "export_identity:" + group
		if manifest.resource_map[group] != EXPECTED170.RESOURCE_MAP[group]: return "provider_identity:" + group
		if group not in CHANGED_GROUPS170:
			if manifest.exports[group] != prior.exports[group] or manifest.resource_map[group] != prior.resource_map[group]: return "old24_group_drift:" + group
		else:
			for key: String in ["parent", "pivot", "coordinate_contract", "owner_local_to_parent", "owner_parent_path", "owner_rest_to_aircraft", "owner_roles"]:
				if manifest.exports[group].get(key) != prior.exports[group].get(key): return "owner_contract:" + group + ":" + key
	if manifest.get("skid_rig170", {}) != EXPECTED170.SKID_RIG: return "skid_rig_identity"
	if manifest.get("physical_contract", {}) != EXPECTED170.PHYSICAL: return "physical_contract_identity"
	return _validate_no_t_recipe135(manifest.materials.get(NO_T_ROLE135, {}))

func _prepare_source100() -> String:
	_free_unmounted100()
	source100_instances.clear(); source100_manifest.clear(); source135_resources.clear()
	if not FileAccess.file_exists(MANIFEST170): return "missing_manifest170"
	if FileAccess.get_sha256(MANIFEST170) != EXPECTED170.MANIFEST_SHA256: return "manifest170_hash"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST170))
	if not parsed is Dictionary: return "manifest170_parse"
	var error := validate_manifest100(parsed)
	if not error.is_empty(): return error
	for path: String in EXPECTED170.DEPENDENCY_SHA256:
		error = _validate_dependency135(path, str(EXPECTED170.DEPENDENCY_SHA256[path]))
		if not error.is_empty(): return error
	for group: String in IDENTITY100.GROUPS:
		var provider: Dictionary = EXPECTED170.RESOURCE_MAP[group]
		var packed := ResourceLoader.load(str(provider.resource_path), "PackedScene") as PackedScene
		if packed == null: return "missing_import:" + group
		var node := packed.instantiate() as Node3D
		if node == null: return "invalid_import:" + group
		source100_instances[group] = node
		if _count_triangles(node) != int(parsed.exports[group].triangles): return "import_triangle_identity:" + group
		error = _validate_import_tree170(node, group)
		if not error.is_empty(): return error
		source135_resources[group] = {"resource_path":provider.resource_path, "packed_path":packed.resource_path, "scene_file_path":node.scene_file_path, "kind":provider.kind, "triangles":provider.triangles, "raw":provider.raw, "descriptor":provider.descriptor, "scene":provider.scene, "md5":provider.md5, "importer":provider.importer}
	source100_manifest = parsed
	return ""

func _validate_import_tree170(node: Node, group: String) -> String:
	if node is MeshInstance3D:
		if not node.mesh is ArrayMesh: return "non_imported_mesh:" + group
		for surface: int in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(surface)
			if material == null: return "missing_material:" + group
			if not material.resource_name in EXPECTED170.EXPORTS[group].materials: return "import_material:" + group
			if material.resource_name == NO_T_ROLE135 and group in ["shell", "interior"]:
				var error := _validate_no_t_material135(material)
				if not error.is_empty(): return error
	for child: Node in node.get_children():
		var error := _validate_import_tree170(child, group)
		if not error.is_empty(): return error
	return ""

func build(profile: Dictionary) -> void:
	source170_ready = false
	super.build(profile)
	source170_error = source100_error
	source170_ready = source100_ready and source170_error.is_empty()
	if source170_ready:
		source170_error = _bind_skid170()
		source170_ready = source170_error.is_empty()
		if not source170_ready:
			_root.visible = false
			source100_ready = false; source100_error = source170_error
			source135_ready = false; source135_error = source170_error
			source169_ready = false; source169_error = source170_error
	if source170_ready:
		_stats.merge({"source_stage":170, "integration_stage":170, "source_sha256":EXPECTED170.SOURCE_SHA256, "source_manifest_sha256":EXPECTED170.SOURCE_MANIFEST_SHA256, "integration_manifest_sha256":EXPECTED170.MANIFEST_SHA256, "geometry_authority":"saved Blender source170, two named-part ArrayMesh groups, shared rigid-rail and weighted-bow deformation;24 verified source169 groups retained", "source_group_count":26, "source_only":true}, true)

var _skid170_parts: Array[Dictionary] = []
var _skid170_last_poses: Dictionary = {}
var skid170_pose: Dictionary = {}
var skid170_update_count := 0

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return Skid170.configure_contract(CONTRACT100.geometry_contract(profile))

func _find_skid_meshes170(node: Node, found: Dictionary) -> String:
	if node is MeshInstance3D:
		if found.has(str(node.name)): return "duplicate_skid_mesh_name:" + str(node.name)
		found[str(node.name)] = node
	for child: Node in node.get_children():
		var error := _find_skid_meshes170(child, found)
		if not error.is_empty(): return error
	return ""

func _bind_skid170() -> String:
	_skid170_parts.clear(); _skid170_last_poses.clear(); skid170_pose.clear()
	if not Skid170.active(_profile): return "skid_profile_missing"
	if _profile.get("skid_rig170", {}) != source100_manifest.skid_rig170: return "skid_profile_source_drift"
	var found: Dictionary = {}
	for group: String in CHANGED_GROUPS170:
		var error := _find_skid_meshes170(source100_instances[group], found)
		if not error.is_empty(): return error
	var rows: Array = source100_manifest.skid_rig170.parts
	if found.size() != rows.size(): return "skid_part_count"
	var seen: Dictionary = {}
	for record: Dictionary in rows:
		var name170 := str(record.name)
		if seen.has(name170) or not found.has(name170): return "skid_part_identity:" + name170
		seen[name170] = true
		var node: MeshInstance3D = found[name170]
		if _root_transform100(node) != Transform3D.IDENTITY: return "skid_rest_transform:" + name170
		if not node.mesh is ArrayMesh: return "skid_mesh_type:" + name170
		var row := {"node":node,"name":name170,"side":str(record.side),"motion":str(record.motion),"rest_mesh":node.mesh,"surfaces":[]}
		if row.motion == "bow":
			var dynamic: ArrayMesh = node.mesh.duplicate(true)
			if dynamic.get_rid() == node.mesh.get_rid(): return "skid_shared_dynamic_rid:" + name170
			for surface: int in dynamic.get_surface_count():
				var arrays := node.mesh.surface_get_arrays(surface)
				var count: int = arrays[Mesh.ARRAY_VERTEX].size()
				var format := dynamic.surface_get_format(surface)
				if (format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES) != 0: return "skid_compressed_position:" + name170
				if arrays[Mesh.ARRAY_NORMAL].size() != count or arrays[Mesh.ARRAY_TANGENT].size() != count*4: return "skid_missing_pnt:" + name170
				var ps := RenderingServer.mesh_surface_get_format_vertex_stride(format,count)
				var ns := RenderingServer.mesh_surface_get_format_normal_tangent_stride(format,count)
				var no := RenderingServer.mesh_surface_get_format_offset(format,count,Mesh.ARRAY_NORMAL)
				var to := RenderingServer.mesh_surface_get_format_offset(format,count,Mesh.ARRAY_TANGENT)
				if ps != 12 or ns != 8 or no != count*12 or to != no+4: return "skid_dynamic_layout:" + name170
				var bytes := PackedByteArray(); bytes.resize(count*(ps+ns))
				row.surfaces.append({"rest":arrays,"format":format,"position_stride":ps,"normal_stride":ns,"normal_offset":no,"tangent_offset":to,"bytes":bytes})
			node.mesh = dynamic
		elif row.motion not in ["fixed","rigid"]: return "skid_motion_role:" + name170
		_skid170_parts.append(row)
	return ""

# Godot4.6 RenderingServer stores uncompressed positions followed by packed
# UNORM16 octahedral normal/tangent pairs. This matches the official engine path:
# servers/rendering/rendering_server.cpp and core/math/vector3.cpp (4.6-stable).
func _pack_oct170(bytes: PackedByteArray, offset: int, vector: Vector3, tangent_sign: float = 0.0) -> void:
	var encoded: Vector2 = vector.octahedron_encode()
	if tangent_sign != 0.0:
		encoded.y = maxf(encoded.y, 1.0 / 32767.0)
		encoded.y = encoded.y * 0.5 + 0.5
		if tangent_sign < 0.0: encoded.y = 1.0 - encoded.y
	var scaled: Vector2 = encoded * 65535.0
	var x := clampi(int(scaled.x),0,65535)
	var y := clampi(int(scaled.y),0,65535)
	if tangent_sign != 0.0 and x == 0 and y == 65535: x = 65535
	bytes.encode_u16(offset,x); bytes.encode_u16(offset+2,y)

func _update_bow170(row: Dictionary, transform: Transform3D) -> void:
	var node: MeshInstance3D = row.node
	var mesh: ArrayMesh = node.mesh
	var box := AABB(); var have_box := false
	for surface: int in row.surfaces.size():
		var saved: Dictionary = row.surfaces[surface]
		var arrays: Array = saved.rest
		var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var bytes: PackedByteArray = saved.bytes
		for i: int in positions.size():
			var p: Vector3 = positions[i]
			var q: Vector3 = Skid170.deform_point(source100_manifest.skid_rig170,p,transform)
			var jacobian: Basis = Skid170.deform_jacobian(source100_manifest.skid_rig170,p,transform)
			var n: Vector3 = (jacobian.inverse().transposed()*normals[i]).normalized()
			var t: Vector3 = jacobian*Vector3(tangents[4*i],tangents[4*i+1],tangents[4*i+2])
			t = (t-n*n.dot(t)).normalized()
			bytes.encode_float(12*i,q.x); bytes.encode_float(12*i+4,q.y); bytes.encode_float(12*i+8,q.z)
			_pack_oct170(bytes,int(saved.normal_offset)+8*i,n)
			_pack_oct170(bytes,int(saved.tangent_offset)+8*i,t,float(tangents[4*i+3]))
			if not have_box: box=AABB(q,Vector3.ZERO); have_box=true
			else: box=box.expand(q)
		mesh.surface_update_vertex_region(surface,0,bytes)
	mesh.custom_aabb=box

func animate(dt: float, spool: float, gear_down: bool, flaps: int, nacelle: float = 0.0) -> void:
	super.animate(dt,spool,gear_down,flaps,nacelle)
	if not source170_ready: return
	var snapshot: Dictionary = _telemetry.get("skid_poses170",{})
	if snapshot.is_empty(): return
	skid170_pose = snapshot.duplicate(true)
	for side: String in ["left","right"]:
		var transform: Transform3D = snapshot.sides[side].rigid_transform
		if _skid170_last_poses.has(side) and _skid170_last_poses[side] == transform: continue
		for row: Dictionary in _skid170_parts:
			if row.side != side: continue
			if row.motion == "rigid": row.node.transform = transform
			elif row.motion == "bow": _update_bow170(row,transform)
		_skid170_last_poses[side]=transform
		skid170_update_count+=1
