extends "res://aircraft_visuals/reference_rotorcraft_base.gd"
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Complete saved CH47 source. Shared lifecycle/animation, no procedural airframe.
const CONTRACT108 = preload("res://aircraft_visuals/ch47_source108/contracts.gd")
const IDENTITY108 = preload("res://aircraft_visuals/ch47_source179/identity179.gd")
const SOURCE_DIRECTORY108 := "res://assets/original/ch47_master108/"
const ROOT_PATH108 := "OriginalHelicopter"
const COMPONENTS108 := ["engine_0", "engine_1", "fuselage", "gear_front_left", "gear_front_right", "gear_rear_left", "gear_rear_right", "rotor_front", "rotor_rear"]
const LIVE_NAMES108 := ["LiveMFD0", "LiveMFD1", "LiveMFD2", "LiveMFD3", "LiveMFD4", "LiveCDU0", "LiveCDU1"]
var source108_ready := false
var source108_error := "not_loaded"
var source108_manifest: Dictionary = {}
var source108_groups: Dictionary = {}
var source108_instances: Dictionary = {}
var source108_materials: Dictionary = {}
var _source108_nodes: Dictionary = {}
var _source108_offsets: Dictionary = {}
var _import_proofs108: Dictionary = {}
var _material_proofs108: Dictionary = {}
var _live108: Dictionary = {}
var _rear_ramp: Node3D
var _upper_hatch: Node3D

static func rotor_definitions() -> Array: return CONTRACT108.rotor_definitions()
static func geometry_contract(profile: Dictionary = {}) -> Dictionary: return CONTRACT108.geometry_contract(profile)

func build(profile: Dictionary) -> void:
	source108_ready = false
	source108_error = ""
	if str(profile.get("reference_id", "")) != "ch47f" or str(profile.get("family", "")) != "helicopter":
		_reject108("profile_identity")
		return
	source108_error = _prepare_source108()
	if not source108_error.is_empty():
		_reject108(source108_error)
		return
	source108_groups.clear(); source108_materials.clear(); _source108_nodes.clear(); _source108_offsets.clear()
	_material_proofs108.clear(); _live108.clear()
	_assembly_nodes.clear(); _wheel_steering_nodes.clear(); _crew_controls.clear(); _collective_controls.clear(); _access_nodes.clear()
	_rear_ramp = null; _upper_hatch = null; _time = 0.0; _instrument_clock = 0.0
	super.build(profile)
	if source108_error.is_empty(): source108_error = verify_constructed108()
	if not source108_error.is_empty():
		_reject108(source108_error)
		return
	source108_ready = true
	_stats.merge({"source_stage":179,"integration_stage":179,"geometry_authority":"saved Blender source and verified imported ArrayMesh","source_sha256":IDENTITY108.SOURCE_SHA256,"source_group_count":35,"runtime_only_geometry":LIVE_NAMES108.duplicate()}, true)

func _reject108(error: String) -> void:
	source108_error = error
	source108_ready = false
	_free_unmounted108()
	if is_instance_valid(_root): _root.visible = false
	push_error("CH47 source179 rejected: " + error)

func _free_unmounted108() -> void:
	for node: Node in source108_instances.values():
		if is_instance_valid(node) and node.get_parent() == null: node.free()

func validate_manifest108(manifest: Dictionary) -> String:
	if manifest.get("schema", "") != "ch47f_complete_master_runtime.v1" or int(manifest.get("stage", -1)) != 179: return "manifest_schema"
	if manifest.get("aircraft_id", "") != "ch47f": return "reference_identity"
	if int(manifest.get("integration_stage",-1)) != 179 or manifest.get("complete_runtime_coverage",false) != true: return "complete_runtime_coverage"
	if manifest.get("resource_map",{}) != IDENTITY108.RESOURCE_MAP: return "resource_map_identity"
	if manifest.get("source_blend_sha256", "") != IDENTITY108.SOURCE_SHA256: return "source_identity"
	if not manifest.get("exports", {}) is Dictionary: return "exports_type"
	var groups: Array = manifest.exports.keys(); groups.sort()
	if groups != IDENTITY108.GROUPS or groups.size() != 35: return "group_set"
	if manifest.get("physical_contract", {}) != IDENTITY108.PHYSICAL: return "physical_contract"
	if manifest.get("hardware_owner_specs", {}) != IDENTITY108.OWNERS or IDENTITY108.OWNERS.size() != 28: return "owner_contract"
	if manifest.get("live_displays", []) != IDENTITY108.LIVE: return "live_contract"
	if manifest.get("runtime_only_geometry", []) != LIVE_NAMES108: return "live_exceptions"
	if not manifest.get("materials", {}) is Dictionary or manifest.materials.size() != 19: return "materials_contract"
	if not manifest.get("texture_dependencies", {}) is Dictionary: return "textures_type"
	for group: String in groups:
		if not manifest.exports[group] is Dictionary: return "export_entry_type:" + group
		var item: Dictionary = manifest.exports[group]
		var expected: Dictionary = IDENTITY108.FILES[group]
		for key: String in ["file", "sha256", "triangles"]:
			if item.get(key) != expected.get(key): return "export_identity:" + group + ":" + key
		if str(item.get("file", "")).get_file() != str(item.get("file", "")): return "export_path:" + group
	return ""

func _prepare_source108() -> String:
	_free_unmounted108()
	source108_instances.clear(); source108_manifest.clear(); _import_proofs108.clear()
	var path := "res://assets/original/ch47_master179/manifest179.json"
	if not FileAccess.file_exists(path): return "missing_manifest"
	if FileAccess.get_sha256(path) != IDENTITY108.MANIFEST_SHA256: return "manifest_hash"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary: return "manifest_parse"
	var error := validate_manifest108(parsed)
	if not error.is_empty(): return error
	source108_manifest = parsed
	for texture: String in parsed.texture_dependencies:
		error = Portable152.verify_identity(texture, str(parsed.texture_dependencies[texture]))
		if not error.is_empty(): return "texture_hash:" + texture + ":" + error
		if not load(texture) is Texture2D: return "texture_import:" + texture
	var import_groups: Array = IDENTITY108.IMPORTS.keys(); import_groups.sort()
	if import_groups != IDENTITY108.GROUPS: return "import_identity_set"
	for group: String in IDENTITY108.GROUPS:
		var item: Dictionary = parsed.exports[group]
		var asset: String = str(IDENTITY108.RESOURCE_MAP[group])
		error = Portable152.verify_identity(asset, str(item.sha256))
		if not error.is_empty(): return "export_hash:" + group + ":" + error
		var imported: Dictionary = IDENTITY108.IMPORTS[group]
		var remap := ConfigFile.new()
		if Portable152.is_payload_mode():
			# Inspect the certified original descriptor; verify_identity already checks its mapped scene bytes/type.
			var facts152 := Portable152.source_descriptor_text(asset, str(item.sha256))
			if not str(facts152.get("error", "missing_source_facts")).is_empty(): return "missing_import_remap:" + group + ":" + str(facts152.get("error", "missing_source_facts"))
			if remap.parse(str(facts152.get("descriptor_text", ""))) != OK: return "missing_import_remap:" + group
		elif remap.load(asset + ".import") != OK: return "missing_import_remap:" + group
		if str(remap.get_value("remap", "path", "")) != str(imported.path): return "import_remap:" + group
		if str(remap.get_value("deps", "source_file", "")) != asset: return "import_source:" + group
		if FileAccess.get_sha256(str(imported.path)) != str(imported.sha256): return "import_cache_hash:" + group
		var packed := ResourceLoader.load(asset, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if packed == null: return "missing_import:" + group
		var instance := packed.instantiate() as Node3D
		if instance == null: return "invalid_import:" + group
		source108_instances[group] = instance
		var inspected := _inspect_import108(instance, group)
		if not str(inspected.error).is_empty(): return str(inspected.error)
		_import_proofs108[group] = inspected.proof
	return ""

static func _v3108(value: Array) -> Vector3: return Vector3(float(value[0]), float(value[1]), float(value[2]))
static func _transform108(record: Dictionary) -> Transform3D:
	var c: Array = record.basis_columns
	return Transform3D(Basis(_v3108(c[0]), _v3108(c[1]), _v3108(c[2])), _v3108(record.origin))

static func _hash108(value: Variant) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256); ctx.update(var_to_bytes(value))
	return ctx.finish().hex_encode()

func _root_transform108(node: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current: Node = node
	while current != _root and current != null:
		if current is Node3D: result = (current as Node3D).transform * result
		current = current.get_parent()
	return result

func _owner108(group: String) -> Node3D:
	if IDENTITY108.OWNERS.has(group): return _source108_nodes.get(str(IDENTITY108.OWNERS[group].parent)) as Node3D
	match str(source108_manifest.exports[group].runtime_owner):
		"fuselage": return _parts.get("fuselage") as Node3D
		"OccupiedInterior": return _interior
		"ExteriorGlazing": return _glazing
	return null

func _owner_rest108(group: String) -> Transform3D:
	if IDENTITY108.OWNERS.has(group): return _transform108(IDENTITY108.OWNERS[group].owner_rest_to_aircraft)
	return Transform3D.IDENTITY

func _build_airframe_geometry() -> void:
	_eye = Vector3(0.57, 0.71, -4.80)
	_source108_nodes[ROOT_PATH108] = _root
	_source108_nodes[ROOT_PATH108 + "/OccupiedInterior"] = _interior
	_source108_nodes[ROOT_PATH108 + "/ExteriorGlazing"] = _glazing
	_source108_nodes[ROOT_PATH108 + "/NearDetails"] = _details
	for record: Dictionary in IDENTITY108.NODES:
		if _source108_nodes.has(record.path) or not _source108_nodes.has(record.parent_path):
			source108_error = "owner_node_order_or_duplicate:" + str(record.path)
			return
		var node: Node3D
		if not str(record.component).is_empty():
			if record.parent_path != ROOT_PATH108 or _parts.has(record.component):
				source108_error = "component_parent_or_duplicate:" + str(record.component)
				return
			node = _component(str(record.component))
		else:
			node = Node3D.new(); node.name = str(record.runtime_name)
			_source108_nodes[record.parent_path].add_child(node)
		node.transform = _transform108(record.local_to_parent)
		node.visible = bool(record.visible)
		_source108_nodes[record.path] = node
	for group: String in IDENTITY108.GROUPS:
		var owner := _owner108(group)
		if owner == null or not _root_transform108(owner).is_equal_approx(_owner_rest108(group)):
			source108_error = "owner_rest:" + group
			return
		var offset := Node3D.new(); offset.name = "SavedSourceInverseRest108_" + group
		offset.transform = _owner_rest108(group).affine_inverse()
		owner.add_child(offset)
		var instance: Node3D = source108_instances[group]
		instance.name = "CH47Source108_" + group
		instance.set_meta("source_export_group", group)
		offset.add_child(instance)
		source108_groups[group] = owner; _source108_offsets[group] = offset
		_bind_source_tree108(instance, group)
		if not source108_error.is_empty(): return
	for id: String in ["rotor_front", "rotor_rear"]:
		_assembly_nodes[id] = source108_groups["hardware_phase_and_disc_" + id]
	for id: String in ["gear_front_left", "gear_front_right", "gear_rear_left", "gear_rear_right"]:
		_wheel_steering_nodes[id] = source108_groups["hardware_wheel_steering_" + id]
	for i: int in 2:
		_crew_controls.append(source108_groups["hardware_cyclic_" + str(i)])
		_collective_controls.append(source108_groups["hardware_collective_" + str(i)])
	_rear_ramp = source108_groups.hardware_rear_ramp
	_upper_hatch = source108_groups.hardware_upper_hatch
	_build_live_displays108()

func _make_materials(_accent: Color) -> void: _materials.clear()

func _bind_source_tree108(node: Node, group: String) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.material_override = null
		mesh_node.set_meta("source_export_group", group)
		for si: int in mesh_node.mesh.get_surface_count():
			var original := mesh_node.mesh.surface_get_material(si) as StandardMaterial3D
			if original == null or not source108_manifest.materials.has(original.resource_name):
				source108_error = "material_role:" + group
				return
			var role: String = original.resource_name
			if not source108_materials.has(role):
				var material := _source_material108(original, source108_manifest.materials[role])
				source108_materials[role] = material
				_material_proofs108[role] = _material_signature108(material)
			mesh_node.set_surface_override_material(si, source108_materials[role])
	for child: Node in node.get_children(): _bind_source_tree108(child, group)

func _source_material108(original: StandardMaterial3D, recipe: Dictionary) -> StandardMaterial3D:
	var material := original.duplicate() as StandardMaterial3D
	var rgba: Array = recipe.color_rgba
	material.albedo_color = Color(float(rgba[0]), float(rgba[1]), float(rgba[2]), float(rgba[3])).linear_to_srgb()
	material.roughness = float(recipe.roughness); material.metallic = float(recipe.metallic)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if bool(recipe.transparent) else BaseMaterial3D.TRANSPARENCY_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED if bool(recipe.double_sided) else BaseMaterial3D.CULL_BACK
	material.clearcoat_enabled = float(recipe.clearcoat) > 0.0
	material.clearcoat = float(recipe.clearcoat); material.clearcoat_roughness = float(recipe.clearcoat_roughness)
	var e: Array = recipe.emission_rgba
	material.emission_enabled = float(recipe.emission_energy) > 0.0
	material.emission = Color(float(e[0]), float(e[1]), float(e[2]), float(e[3])).linear_to_srgb()
	material.emission_energy_multiplier = float(recipe.emission_energy)
	material.albedo_texture = load(str(recipe.albedo_texture)) as Texture2D if recipe.has("albedo_texture") else null
	material.normal_texture = load(str(recipe.normal_texture)) as Texture2D if recipe.has("normal_texture") else null
	material.normal_enabled = bool(recipe.get("normal_enabled", recipe.has("normal_texture")))
	material.normal_scale = float(recipe.normal_scale)
	var orm: Texture2D = load(str(recipe.orm_texture)) as Texture2D if recipe.has("orm_texture") else null
	material.roughness_texture = orm; material.metallic_texture = orm; material.ao_texture = orm
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.ao_enabled = bool(recipe.get("ao_enabled", false))
	material.uv1_scale = _v3108(recipe.get("uv1_scale", [1,1,1]))
	material.uv1_offset = _v3108(recipe.get("uv1_offset", [0,0,0]))
	material.uv1_triplanar = bool(recipe.get("uv1_triplanar", false))
	material.uv1_world_triplanar = bool(recipe.get("uv1_world_triplanar", false))
	material.texture_filter = int(recipe.get("legacy_texture_filter_enum", BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC))
	material.texture_repeat = bool(recipe.get("legacy_texture_repeat", recipe.get("texture_repeat", true)))
	return material

func _material_signature108(material: StandardMaterial3D) -> String:
	var values: Array = []
	for property: String in ["albedo_color", "roughness", "metallic", "transparency", "cull_mode", "clearcoat_enabled", "clearcoat", "clearcoat_roughness", "emission_enabled", "emission", "emission_energy_multiplier", "normal_enabled", "normal_scale", "ao_enabled", "roughness_texture_channel", "metallic_texture_channel", "ao_texture_channel", "uv1_scale", "uv1_offset", "uv1_triplanar", "uv1_world_triplanar", "texture_filter", "texture_repeat", "shading_mode"]:
		values.append(material.get(property))
	for property: String in ["albedo_texture", "normal_texture", "roughness_texture", "metallic_texture", "ao_texture"]:
		var texture := material.get(property) as Texture2D
		values.append(texture.resource_path if texture != null else "")
	return _hash108(values)

func _build_live_displays108() -> void:
	_display_viewport = SubViewport.new(); _display_viewport.name = "CH47LiveAvionics108"
	_display_viewport.size = Vector2i(1536,512); _display_viewport.disable_3d = true
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas = preload("res://aircraft_visuals/family_instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	for record: Dictionary in IDENTITY108.LIVE:
		var name108 := str(record.name)
		var screen := MeshInstance3D.new(); screen.name = name108
		var quad := QuadMesh.new(); quad.size = _screen_size108(name108); screen.mesh = quad
		screen.transform = _transform108(record.mesh_to_aircraft)
		var material := StandardMaterial3D.new()
		material.albedo_texture = _display_viewport.get_texture()
		material.uv1_scale = Vector3(1.0/3.0,1,1); material.uv1_offset = Vector3(_screen_offset108(name108),0,0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		screen.material_override = material
		_interior.add_child(screen); _live108[name108] = screen

static func _screen_size108(name108: String) -> Vector2:
	return Vector2(0.1524,0.2032) if name108.begins_with("LiveMFD") else Vector2(0.15,0.105)
static func _screen_offset108(name108: String) -> float:
	return float(int(name108.trim_prefix("LiveMFD")) % 3) / 3.0 if name108.begins_with("LiveMFD") else 1.0/3.0

static func _exact_zero108(a: Vector3, b: Vector3, c: Vector3) -> bool:
	# Scalar binary64 avoids erasing a finite tiny area with Vector3 float32 cross.
	var abx: float = float(b.x)-float(a.x); var aby: float = float(b.y)-float(a.y); var abz: float = float(b.z)-float(a.z)
	var acx: float = float(c.x)-float(a.x); var acy: float = float(c.y)-float(a.y); var acz: float = float(c.z)-float(a.z)
	return aby*acz-abz*acy == 0.0 and abz*acx-abx*acz == 0.0 and abx*acy-aby*acx == 0.0

func _inspect_import108(instance: Node3D, group: String) -> Dictionary:
	var queue: Array[Node] = [instance]
	var records: Array = []
	var roles: Array[String] = []
	var triangles := 0
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		if node.get_class() not in ["Node3D", "MeshInstance3D"]: return {"error":"unexpected_import_node:" + group}
		for child: Node in node.get_children(): queue.append(child)
		if not node is MeshInstance3D: continue
		var mesh_node := node as MeshInstance3D
		if not mesh_node.mesh is ArrayMesh: return {"error":"non_imported_mesh:" + group}
		var surface_storage: Array = mesh_node.mesh.get("_surfaces")
		if surface_storage.size() != mesh_node.mesh.get_surface_count(): return {"error":"import_surface_storage:" + group}
		var surface_proofs: Array = []
		for si: int in mesh_node.mesh.get_surface_count():
			if mesh_node.mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES: return {"error":"surface_primitive:" + group}
			var original := mesh_node.mesh.surface_get_material(si) as StandardMaterial3D
			if original == null or not source108_manifest.materials.has(original.resource_name): return {"error":"source_material_type_or_role:" + group}
			var role: String = original.resource_name
			if role not in source108_manifest.exports[group].materials: return {"error":"source_material_group:" + group}
			if role not in roles: roles.append(role)
			var arrays: Array = mesh_node.mesh.surface_get_arrays(si)
			for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]:
				if arrays[channel] == null: return {"error":"source_channel_missing:" + group}
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			if vertices.is_empty() or normals.size() != vertices.size() or uv.size() != vertices.size() or tangents.size() != vertices.size()*4: return {"error":"source_channel_size:" + group}
			for i: int in vertices.size():
				var tangent := Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])
				if not vertices[i].is_finite() or not normals[i].is_finite() or not uv[i].is_finite() or not tangent.is_finite() or not is_finite(tangents[i*4+3]): return {"error":"source_nonfinite:" + group}
				if absf(normals[i].length()-1.0) > 0.02 or absf(tangent.length()-1.0) > 0.02 or absf(normals[i].dot(tangent)) > 0.03 or absf(absf(tangents[i*4+3])-1.0) > 0.001: return {"error":"source_tbn:" + group}
			var indices := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] != null: indices = arrays[Mesh.ARRAY_INDEX]
			if indices.is_empty():
				indices.resize(vertices.size())
				for i: int in vertices.size(): indices[i] = i
			if indices.size()%3 != 0: return {"error":"source_index_count:" + group}
			for i: int in range(0,indices.size(),3):
				for j: int in 3:
					if indices[i+j] < 0 or indices[i+j] >= vertices.size(): return {"error":"source_index_range:" + group}
				if _exact_zero108(vertices[indices[i]],vertices[indices[i+1]],vertices[indices[i+2]]): return {"error":"source_exact_zero:" + group}
			triangles += int(indices.size()/3)
			surface_proofs.append([role,_hash108(arrays),_hash108(surface_storage[si].get("lods", []))])
		var relative := Transform3D.IDENTITY
		var current: Node = mesh_node
		while current != instance:
			if current is Node3D: relative = (current as Node3D).transform * relative
			current = current.get_parent()
		relative = instance.transform * relative
		records.append([str(instance.get_path_to(mesh_node)),relative,surface_proofs,mesh_node.mesh.resource_path])
	var expected_roles: Array = source108_manifest.exports[group].materials.duplicate(); expected_roles.sort(); roles.sort()
	if roles != expected_roles: return {"error":"source_material_set:" + group}
	if records.size() != int(source108_manifest.exports[group].export_meshes): return {"error":"source_mesh_count:" + group}
	if triangles != int(source108_manifest.exports[group].triangles): return {"error":"source_triangle_count:" + group}
	return {"error":"","proof":_hash108(records)}

func verify_constructed108() -> String:
	if source108_groups.size() != 35 or source108_instances.size() != 35 or _source108_offsets.size() != 35: return "constructed_group_count"
	var ids: Array = _parts.keys(); ids.sort()
	if ids != COMPONENTS108: return "constructed_component_set"
	for record: Dictionary in IDENTITY108.NODES:
		var node: Node3D = _source108_nodes.get(record.path)
		if not is_instance_valid(node) or node.get_parent() != _source108_nodes[record.parent_path] or not node.transform.is_equal_approx(_transform108(record.local_to_parent)): return "constructed_owner_node:" + str(record.path)
	for group: String in IDENTITY108.GROUPS:
		var instance: Node3D = source108_instances.get(group)
		var offset: Node3D = _source108_offsets.get(group)
		var expected_owner := _owner108(group)
		if not is_instance_valid(instance) or not is_instance_valid(offset) or expected_owner == null: return "constructed_missing_instance:" + group
		if source108_groups[group] != expected_owner or instance.get_parent() != offset or offset.get_parent() != expected_owner or offset.get_child_count() != 1: return "constructed_owner:" + group
		if not _root_transform108(expected_owner).is_equal_approx(_owner_rest108(group)) or not offset.transform.is_equal_approx(_owner_rest108(group).affine_inverse()): return "constructed_inverse_rest:" + group
		var inspected := _inspect_import108(instance, group)
		if not str(inspected.error).is_empty(): return "constructed_" + str(inspected.error)
		if inspected.proof != _import_proofs108[group]: return "constructed_import_mutated:" + group
	var owner_error := _verify_mechanisms108()
	if not owner_error.is_empty(): return owner_error
	var live_error := _verify_live108()
	if not live_error.is_empty(): return live_error
	var queue: Array[Node] = [_root]
	var source_meshes := 0
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		for child: Node in node.get_children(): queue.append(child)
		if not node is MeshInstance3D: continue
		var mesh_node := node as MeshInstance3D
		if mesh_node in _live108.values(): continue
		var group := str(mesh_node.get_meta("source_export_group", ""))
		if not source108_instances.has(group) or not source108_instances[group].is_ancestor_of(mesh_node): return "non_source_static_mesh:" + str(mesh_node.name)
		if not mesh_node.mesh is ArrayMesh or mesh_node.material_override != null: return "source_mesh_or_override:" + group
		source_meshes += 1
		for si: int in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.mesh.surface_get_material(si)
			var actual := mesh_node.get_active_material(si) as StandardMaterial3D
			if actual == null or actual != source108_materials.get(original.resource_name): return "constructed_material_binding:" + group
			if _material_signature108(actual) != _material_proofs108[original.resource_name]: return "constructed_material_mutated:" + group
	if source_meshes != 68 or _count_triangles(_root) != 78956: return "constructed_geometry_totals"
	return ""

func _verify_mechanisms108() -> String:
	if _assembly_nodes.size() != 2 or _wheel_steering_nodes.size() != 4 or _crew_controls.size() != 2 or _collective_controls.size() != 2: return "constructed_mechanism_count"
	if not _rotors.is_empty() or not _blades.is_empty() or not _gear.is_empty() or _door != null or _ramp != null or _stick != null or _collective != null: return "generic_mechanism_leak"
	for id: String in ["rotor_front", "rotor_rear"]:
		var hub: Node3D = _assembly_nodes[id]
		if hub != _owner108("hardware_phase_and_disc_" + id) or hub.get_parent() != _parts[id] or str(hub.name) != "PhaseAndDisc": return "constructed_phase_owner:" + id
		var blade_count := 0
		for child: Node in hub.get_children():
			if str(child.name).begins_with("Blade"): blade_count += 1
		if blade_count != 3: return "constructed_blade_count:" + id
		for i: int in 3:
			if hub.get_node_or_null("Blade%d" % i) != _owner108("hardware_blade_feather_" + id + "_blade" + str(i)): return "constructed_blade_owner:" + id
	for id: String in _wheel_steering_nodes:
		var steer: Node3D = _wheel_steering_nodes[id]
		if steer != _owner108("hardware_wheel_steering_" + id) or steer.get_parent() != _parts[id]: return "constructed_steering_owner:" + id
	for i: int in 2:
		if _crew_controls[i] != _owner108("hardware_cyclic_" + str(i)) or _collective_controls[i] != _owner108("hardware_collective_" + str(i)): return "constructed_control_owner"
	if _rear_ramp != _owner108("hardware_rear_ramp") or _upper_hatch != _owner108("hardware_upper_hatch"): return "constructed_access_owner"
	if not _eye.is_equal_approx(Vector3(0.57,0.71,-4.8)): return "constructed_cockpit_eye"
	return ""

func _verify_live108() -> String:
	if _live108.size() != 7 or not is_instance_valid(_display_viewport) or not is_instance_valid(_display_canvas): return "live_objects"
	if _display_viewport.get_parent() != _interior or _display_canvas.get_parent() != _display_viewport or _display_viewport.size != Vector2i(1536,512) or not _display_viewport.disable_3d: return "live_viewport"
	for record: Dictionary in IDENTITY108.LIVE:
		var name108 := str(record.name)
		var screen := _live108.get(name108) as MeshInstance3D
		if screen == null or name108 not in LIVE_NAMES108 or screen.get_parent() != _interior or str(screen.name) != name108: return "live_owner:" + name108
		if not screen.mesh is QuadMesh or not (screen.mesh as QuadMesh).size.is_equal_approx(_screen_size108(name108)) or not screen.transform.is_equal_approx(_transform108(record.mesh_to_aircraft)): return "live_geometry:" + name108
		var material := screen.material_override as StandardMaterial3D
		if material == null or not material.albedo_texture is ViewportTexture or material.albedo_texture != _display_viewport.get_texture(): return "live_texture_route:" + name108
		if material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED or not material.uv1_scale.is_equal_approx(Vector3(1.0/3.0,1,1)) or not material.uv1_offset.is_equal_approx(Vector3(_screen_offset108(name108),0,0)): return "live_uv_route:" + name108
		var matched := false
		for saved: Dictionary in IDENTITY108.RUNTIME_LIVE:
			if str(saved.live_identifier) != name108: continue
			matched = true
			var expected: Dictionary = saved.materials[0]
			for property: String in ["shading_mode", "cull_mode", "texture_filter", "texture_repeat", "normal_enabled", "ao_enabled", "roughness", "metallic", "no_depth_test"]:
				if material.get(property) != expected[property]: return "live_material_contract:" + name108 + ":" + property
			if material.transparency != int(expected.transparency_mode) or not material.uv1_scale.is_equal_approx(_v3108(expected.uv1_scale)) or not material.uv1_offset.is_equal_approx(_v3108(expected.uv1_offset)): return "live_saved_material:" + name108
		if not matched: return "live_saved_contract:" + name108
	return ""

func animate(dt: float, spool: float, _gear_down: bool, _flaps: int, _nacelle: float = 0.0) -> void:
	if not source108_ready: return
	_animate_reference(dt, spool)
	if _telemetry.has("rotor_azimuths"):
		var phases: Array = _telemetry.rotor_azimuths
		if phases.size() >= 2: _telemetry.rotor_front_azimuth = phases[0]; _telemetry.rotor_rear_azimuth = phases[1]
	elif _telemetry.has("rotor_azimuth"):
		_telemetry.rotor_front_azimuth = float(_telemetry.rotor_azimuth); _telemetry.rotor_rear_azimuth = PI/3 - float(_telemetry.rotor_azimuth)
	_animate_assemblies(dt, rotor_definitions())
	_rear_ramp.rotation.x = lerpf(-PI/3,0.347,_door_fraction); _upper_hatch.rotation.x = lerpf(0.0,1.32,_door_fraction)

func cabin_bounds() -> AABB: return AABB(Vector3(-0.55,0.46,-3.9),Vector3(1.10,0.25,9.6))
func cabin_entry() -> Vector3: return Vector3(0,0.57,-3.5)
func door_exit() -> Vector3: return Vector3(0,-0.32,8.1)
func cargo_loading_point() -> Vector3: return Vector3(0,-1.50,10.6)

func source_summary108() -> Dictionary:
	return {"source_ready":source108_ready,"construction_error":source108_error,"source_stage":179,"integration_stage":179,"source_sha256":IDENTITY108.SOURCE_SHA256,"manifest_sha256":IDENTITY108.MANIFEST_SHA256,"source_groups":source108_groups.keys(),"runtime_live_planes":_live108.keys(),"tandem_rotor_ids":_assembly_nodes.keys(),"source_only":source108_ready}
