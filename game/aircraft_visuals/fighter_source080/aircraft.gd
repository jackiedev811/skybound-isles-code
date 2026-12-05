extends "res://family_aircraft.gd"
## Fighter-local source080 lifecycle. No legacy geometry, admission, Main,
## simulation, save, support-point or collision mutation belongs in this adapter.
const MANIFEST080 = preload("res://aircraft_visuals/fighter_source080/manifest.gd")
var source080_manifest: Dictionary = {}
var source080_groups: Dictionary = {}
var source080_materials: Dictionary = {}
var source080_ready := false
var source080_error := "not_loaded"
var source080_pose_matrices: Dictionary = {}
var _source080_instances: Dictionary = {}
var _source080_rest: Dictionary = {}
var _source080_meshes: Array[Dictionary] = []
var _source080_config: Dictionary = {}

func source_configuration080() -> Dictionary:
	return {}

func load_review_candidate(profile: Dictionary) -> Dictionary:
	# Identical preflight and build for explicit review and eventual production.
	build(profile)
	return {"ok": source080_ready, "error": source080_error,
		"manifest": str(_source080_config.get("directory", "")) + "manifest.json",
		"source_sha256": source080_manifest.get("source_blend_sha256", ""),
		"review_candidate_only": true, "normal_route_admitted": false}

func build(profile: Dictionary) -> void:
	source080_ready = false
	_source080_config = source_configuration080()
	source080_error = _prepare_source080()
	if not source080_error.is_empty():
		if is_instance_valid(_root): _root.visible = false
		push_error("Fighter source080 rejected: " + source080_error)
		return
	source080_groups.clear()
	source080_materials.clear()
	source080_pose_matrices.clear()
	_source080_rest.clear()
	_source080_meshes.clear()
	_time = 0.0
	_instrument_clock = 0.0
	super.build(profile)
	source080_error = _verify_imported_identity080()
	if not source080_error.is_empty():
		_root.visible = false
		push_error("Fighter source080 imported identity changed: " + source080_error)
		return
	source080_ready = true
	_stats.merge({"source_stage": 80, "source_manifest": _source080_config.directory + "manifest.json",
		"source_sha256": source080_manifest.source_blend_sha256,
		"source_acceptance": source080_manifest.acceptance,
		"source_export_group_count": source080_groups.size(),
		"review_candidate_only": str(get_script().resource_path).ends_with("/review_candidate.gd"),
		"geometry_authority": "saved080 source; imported PackedScene and ArrayMesh",
		"runtime_only_geometry": source080_manifest.runtime_only_geometry,
		"source_family_mechanics": true, "imported_mesh_identity_preserved": true}, true)
	animate(0.0, 0.0, true, 0)

func _prepare_source080() -> String:
	for instance: Node in _source080_instances.values():
		if is_instance_valid(instance) and instance.get_parent() == null: instance.free()
	_source080_instances.clear()
	source080_manifest.clear()
	var path := str(_source080_config.get("directory", "")) + "manifest.json"
	if not FileAccess.file_exists(path): return "missing_manifest"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary: return "invalid_manifest_json"
	var manifest: Dictionary = parsed
	var error: String = MANIFEST080.verify_assets(manifest, _source080_config)
	if not error.is_empty(): return error
	for group: String in manifest.exports:
		var item: Dictionary = manifest.exports[group]
		# ResourceLoader consumes the .import PackedScene with generated LOD/shadow
		# derivatives. Runtime GLTFDocument/generate_scene is deliberately absent.
		var scene := ResourceLoader.load(_source080_config.directory + str(item.file), "PackedScene") as PackedScene
		if scene == null: return _reject_prepared080("imported_scene_unavailable:" + group)
		var instance := scene.instantiate() as Node3D
		if instance == null: return _reject_prepared080("invalid_imported_root:" + group)
		_source080_instances[group] = instance
		error = _check_imported080(instance, group, manifest)
		if not error.is_empty(): return _reject_prepared080(error)
	source080_manifest = manifest
	return ""

func _reject_prepared080(error: String) -> String:
	for instance: Node in _source080_instances.values():
		if is_instance_valid(instance): instance.free()
	_source080_instances.clear()
	return error

func _check_imported080(root_node: Node, group: String, manifest: Dictionary) -> String:
	var stack: Array[Node] = [root_node]
	var mesh_count := 0
	var triangles := 0
	var roles: Dictionary = {}
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children(): stack.append(child)
		if not node is MeshInstance3D: continue
		if not node.mesh is ArrayMesh: return "non_imported_array_mesh:" + group
		if node.material_override != null: return "unexpected_material_override:" + group
		mesh_count += 1
		for surface in node.mesh.get_surface_count():
			if node.get_surface_override_material(surface) != null: return "unexpected_surface_override:" + group
			var material: Material = node.mesh.surface_get_material(surface)
			if material == null or material.resource_name not in manifest.exports[group].materials: return "unknown_imported_material:" + group
			roles[material.resource_name] = true
			if node.mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES: return "non_triangle_surface:" + group
			var arrays: Array = node.mesh.surface_get_arrays(surface)
			var count: int = arrays[Mesh.ARRAY_VERTEX].size()
			if count == 0 or arrays[Mesh.ARRAY_NORMAL] == null or arrays[Mesh.ARRAY_NORMAL].size() != count: return "missing_source_normals:" + group
			if arrays[Mesh.ARRAY_TEX_UV] == null or arrays[Mesh.ARRAY_TEX_UV].size() != count: return "missing_source_uvs:" + group
			if arrays[Mesh.ARRAY_TANGENT] == null or arrays[Mesh.ARRAY_TANGENT].size() != count * 4: return "missing_source_tangents:" + group
			var index_count: int = arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else count
			if index_count % 3 != 0: return "invalid_triangle_indices:" + group
			triangles += index_count / 3
	if mesh_count != int(manifest.exports[group].export_meshes): return "imported_mesh_count_mismatch:" + group
	if triangles != int(manifest.exports[group].triangles): return "imported_triangle_count_mismatch:" + group
	if roles.size() != manifest.exports[group].materials.size(): return "imported_material_set_mismatch:" + group
	return ""

func _build_lights() -> void:
	pass # Exact existing navigation lights are authored in the saved080 masters.

func _make_materials(_accent: Color) -> void:
	_materials.clear()
	# Existing Family navigation-light recipe only. Static source surface
	# materials stay on their imported meshes, so batching cannot rebuild them.
	for entry in [["white", Color("e1e4dc"), 0.66, 0.025], ["red", Color("ee493b"), 0.5, 0.0], ["green", Color("5dd3a4"), 0.5, 0.0]]:
		var material := StandardMaterial3D.new()
		material.albedo_color = entry[1]
		material.roughness = entry[2]
		material.metallic = entry[3]
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if entry[0] in ["red", "green"]:
			material.emission_enabled = true
			material.emission = entry[1] * 0.3
			material.emission_energy_multiplier = 0.6
		_materials[entry[0]] = material
	for role: String in source080_manifest.materials:
		var recipe: Dictionary = source080_manifest.materials[role]
		if not recipe.has("runtime_shader"): continue
		var optical := ShaderMaterial.new()
		optical.resource_name = role
		optical.shader = load(MANIFEST080.OPTICAL_SHADER)
		for parameter: String in recipe.runtime_shader_parameters:
			var value: Variant = recipe.runtime_shader_parameters[parameter]
			if parameter == "glass_tint": value = Color(float(value[0]), float(value[1]), float(value[2]), float(value[3]))
			optical.set_shader_parameter(parameter, value)
		optical.set_meta("source_material_role", role)
		optical.set_meta("source_material_recipe", recipe)
		source080_materials[role] = optical

func _build_airframe_geometry() -> void:
	_eye = _source080_config.contract.cockpit_eye
	for component: String in _source080_config.components: _component(component)
	_interior.reparent(_parts.fuselage)
	_glazing.reparent(_parts.fuselage)
	for gear: Dictionary in source080_manifest.gear:
		var leg: Node3D = _parts[MANIFEST080.gear_id(gear)]
		leg.position = MANIFEST080.gear_origin(gear)
		leg.set_meta("gear_origin", leg.position)
		_gear.append(leg)
	for group: String in source080_manifest.exports:
		var item: Dictionary = source080_manifest.exports[group]
		var parent: Node3D
		match str(item.runtime_parent):
			"glazing", "ExteriorGlazing": parent = _glazing
			"interior", "OccupiedInterior": parent = _interior
			_: parent = _parts[str(item.runtime_parent)]
		var owner := Node3D.new()
		owner.name = str(item.get("runtime_node", "Source_" + group))
		# Source vertices are full-game xyz. P + (R * -P) supplies the source
		# pivot while subtracting the stationary component/gear parent once.
		owner.position = MANIFEST080.v3(item.pivot_game_xyz) - parent.position
		owner.set_meta("source_export_group", group)
		owner.set_meta("damage_component", "fuselage" if item.runtime_parent in ["interior", "glazing", "OccupiedInterior", "ExteriorGlazing"] else item.runtime_parent)
		owner.set_meta("source_pivot_game_xyz", MANIFEST080.v3(item.pivot_game_xyz))
		parent.add_child(owner)
		var offset := Node3D.new()
		offset.name = "SavedSourceInversePivot"
		offset.position = MANIFEST080.v3(item.attach_offset_game_xyz)
		owner.add_child(offset)
		var instance: Node3D = _source080_instances[group]
		offset.add_child(instance)
		source080_groups[group] = owner
		_source080_rest[group] = owner.transform
		_bind_imported080(instance, group)
	_source080_instances.clear()
	_stick = source080_groups.get("sidestick", source080_groups.get("stick"))
	_collective = source080_groups.get("throttle")
	_build_displays080()
	_after_build_source080()

func _bind_imported080(root_node: Node, group: String) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children(): stack.append(child)
		if not node is MeshInstance3D: continue
		var materials: Array[Material] = []
		for surface in node.mesh.get_surface_count():
			var original: Material = node.mesh.surface_get_material(surface)
			var role := original.resource_name
			materials.append(original)
			var recipe: Dictionary = source080_manifest.materials[role]
			if recipe.has("runtime_shader"):
				node.set_surface_override_material(surface, source080_materials[role])
			elif recipe.has("albedo_texture") or recipe.has("normal_texture") or recipe.has("orm_texture"):
				# Source exporter externalizes shared texture dependencies. Bind only
				# when needed; preserve all imported factors and mesh derivatives.
				if not source080_materials.has(role): source080_materials[role] = _bind_source_textures080(original, recipe)
				node.set_surface_override_material(surface, source080_materials[role])
			else:
				source080_materials[role] = original
			node.set_meta("source_export_group", group)
			node.set_meta("source_attributes_preserved", true)
		_source080_meshes.append({"node": node, "mesh": node.mesh, "shadow": node.mesh.shadow_mesh, "materials": materials, "group": group})

func _bind_source_textures080(original: Material, recipe: Dictionary) -> Material:
	var material := original.duplicate() as StandardMaterial3D
	assert(material != null, "Source PBR texture material must be StandardMaterial3D")
	if recipe.has("albedo_texture"): material.albedo_texture = load(str(recipe.albedo_texture))
	if recipe.has("normal_texture"):
		material.normal_texture = load(str(recipe.normal_texture))
		material.normal_enabled = true
		material.normal_scale = float(recipe.normal_scale)
	if recipe.has("orm_texture"):
		var orm := load(str(recipe.orm_texture)) as Texture2D
		material.roughness_texture = orm
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		material.metallic_texture = orm
		material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		material.ao_texture = orm
		material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.ao_enabled = true
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.texture_repeat = bool(recipe.texture_repeat)
	material.uv1_triplanar = false
	return material

func _build_displays080() -> void:
	pass # Family adapter creates only its unchanged live instrument planes.

func _after_build_source080() -> void:
	pass

func _animate_source080(_dt: float, _spool: float, _gear_down: bool, _flaps: int, _nacelle: float) -> void:
	pass

func animate(dt: float, spool: float, gear_down: bool, flaps: int, nacelle: float = 0.0) -> void:
	if not source080_ready: return
	# Family owns its original instrument cadence and gear visibility. Each
	# family then restores its exact source-authored mechanism transforms.
	super.animate(dt, spool, gear_down, flaps, nacelle)
	for group: String in source080_groups:
		if not str(source080_manifest.exports[group].runtime_parent).begins_with("gear_"):
			source080_groups[group].transform = _source080_rest[group]
	_animate_source080(dt, spool, gear_down, flaps, nacelle)
	for group: String in source080_groups: source080_pose_matrices[group] = source080_groups[group].transform

func _verify_imported_identity080() -> String:
	for record: Dictionary in _source080_meshes:
		if not is_instance_valid(record.node): return "source_node_replaced:" + str(record.group)
		var node: MeshInstance3D = record.node
		if node.mesh != record.mesh or node.mesh.shadow_mesh != record.shadow: return "source_mesh_replaced:" + str(record.group)
		if node.material_override != null: return "source_whole_material_override:" + str(record.group)
		for surface in node.mesh.get_surface_count():
			if node.mesh.surface_get_material(surface) != record.materials[surface]: return "source_surface_material_replaced:" + str(record.group)
	return ""

func source_diagnostics080() -> Dictionary:
	return {"ok": source080_ready, "error": source080_error,
		"imported_identity_error": _verify_imported_identity080(),
		"source_sha256": source080_manifest.get("source_blend_sha256", ""),
		"group_count": source080_groups.size(), "mesh_count": _source080_meshes.size(),
		"gear_components": _gear.size(), "display_count": source080_manifest.get("live_displays", []).size(),
		"viewport_size": _display_viewport.size if is_instance_valid(_display_viewport) else Vector2i.ZERO}
