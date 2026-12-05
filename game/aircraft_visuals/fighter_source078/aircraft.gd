extends "res://family_aircraft.gd"
## Fighter-local source078 lifecycle. No legacy geometry, admission, Main,
## simulation, save, support-point or collision mutation belongs in this adapter.
const MANIFEST078 = preload("res://aircraft_visuals/fighter_source078/manifest.gd")
const SUSPENSION078 = preload("res://aircraft_visuals/fighter_source078/suspension.gd")
var source078_manifest: Dictionary = {}
var source078_groups: Dictionary = {}
var source078_materials: Dictionary = {}
var source078_ready := false
var source078_error := "not_loaded"
var source078_pose_matrices: Dictionary = {}
var _source078_instances: Dictionary = {}
var _source078_rest: Dictionary = {}
var _source078_meshes: Array[Dictionary] = []
var _source078_config: Dictionary = {}

func source_configuration078() -> Dictionary:
	return {}

func load_review_candidate(profile: Dictionary) -> Dictionary:
	# Identical preflight and build for explicit review and eventual production.
	build(profile)
	return {"ok": source078_ready, "error": source078_error,
		"manifest": str(_source078_config.get("directory", "")) + "manifest.json",
		"source_sha256": source078_manifest.get("source_blend_sha256", ""),
		"review_candidate_only": true, "normal_route_admitted": false}

func build(profile: Dictionary) -> void:
	source078_ready = false
	_source078_config = source_configuration078()
	source078_error = _prepare_source078()
	if not source078_error.is_empty():
		if is_instance_valid(_root): _root.visible = false
		push_error("Fighter source078 rejected: " + source078_error)
		return
	source078_groups.clear()
	source078_materials.clear()
	source078_pose_matrices.clear()
	_source078_rest.clear()
	_source078_meshes.clear()
	_time = 0.0
	_instrument_clock = 0.0
	super.build(profile)
	source078_error = _verify_imported_identity078()
	if not source078_error.is_empty():
		_root.visible = false
		push_error("Fighter source078 imported identity changed: " + source078_error)
		return
	source078_ready = true
	_stats.merge({"source_stage": 78, "source_manifest": _source078_config.directory + "manifest.json",
		"source_sha256": source078_manifest.source_blend_sha256,
		"source_acceptance": source078_manifest.acceptance,
		"source_export_group_count": source078_groups.size(),
		"review_candidate_only": str(get_script().resource_path).ends_with("/review_candidate.gd"),
		"geometry_authority": "saved078 source; imported PackedScene and ArrayMesh",
		"runtime_only_geometry": source078_manifest.runtime_only_geometry,
		"source_span_suspension": true, "imported_mesh_identity_preserved": true}, true)
	animate(0.0, 0.0, true, 0)

func _prepare_source078() -> String:
	for instance: Node in _source078_instances.values():
		if is_instance_valid(instance) and instance.get_parent() == null: instance.free()
	_source078_instances.clear()
	source078_manifest.clear()
	var path := str(_source078_config.get("directory", "")) + "manifest.json"
	if not FileAccess.file_exists(path): return "missing_manifest"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary: return "invalid_manifest_json"
	var manifest: Dictionary = parsed
	var error: String = MANIFEST078.verify_assets(manifest, _source078_config)
	if not error.is_empty(): return error
	for group: String in manifest.exports:
		var item: Dictionary = manifest.exports[group]
		# ResourceLoader consumes the .import PackedScene with generated LOD/shadow
		# derivatives. Runtime GLTFDocument/generate_scene is deliberately absent.
		var scene := ResourceLoader.load(_source078_config.directory + str(item.file), "PackedScene") as PackedScene
		if scene == null: return _reject_prepared078("imported_scene_unavailable:" + group)
		var instance := scene.instantiate() as Node3D
		if instance == null: return _reject_prepared078("invalid_imported_root:" + group)
		_source078_instances[group] = instance
		error = _check_imported078(instance, group, manifest)
		if not error.is_empty(): return _reject_prepared078(error)
	source078_manifest = manifest
	return ""

func _reject_prepared078(error: String) -> String:
	for instance: Node in _source078_instances.values():
		if is_instance_valid(instance): instance.free()
	_source078_instances.clear()
	return error

func _check_imported078(root_node: Node, group: String, manifest: Dictionary) -> String:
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
	for role: String in source078_manifest.materials:
		var recipe: Dictionary = source078_manifest.materials[role]
		if not recipe.has("runtime_shader"): continue
		var optical := ShaderMaterial.new()
		optical.resource_name = role
		optical.shader = load(MANIFEST078.OPTICAL_SHADER)
		for parameter: String in recipe.runtime_shader_parameters:
			var value: Variant = recipe.runtime_shader_parameters[parameter]
			if parameter == "glass_tint": value = Color(float(value[0]), float(value[1]), float(value[2]), float(value[3]))
			optical.set_shader_parameter(parameter, value)
		optical.set_meta("source_material_role", role)
		optical.set_meta("source_material_recipe", recipe)
		source078_materials[role] = optical

func _build_airframe_geometry() -> void:
	_eye = _source078_config.contract.cockpit_eye
	for component: String in MANIFEST078.COMPONENTS: _component(component)
	_interior.reparent(_parts.fuselage)
	_glazing.reparent(_parts.fuselage)
	for gear: Dictionary in source078_manifest.gear:
		var leg: Node3D = _parts[MANIFEST078.gear_id(gear)]
		leg.position = MANIFEST078.gear_origin(gear)
		leg.set_meta("gear_origin", leg.position)
		_gear.append(leg)
	for group: String in source078_manifest.exports:
		var item: Dictionary = source078_manifest.exports[group]
		var parent: Node3D
		match str(item.runtime_parent):
			"glazing": parent = _glazing
			"interior": parent = _interior
			_: parent = _parts[str(item.runtime_parent)]
		var owner := Node3D.new()
		owner.name = "Source_" + group
		# Source vertices are full-game xyz. P + (R * -P) supplies the source
		# pivot while subtracting the stationary component/gear parent once.
		owner.position = MANIFEST078.v3(item.pivot_game_xyz) - parent.position
		owner.set_meta("source_export_group", group)
		owner.set_meta("damage_component", "fuselage" if item.runtime_parent in ["interior", "glazing"] else item.runtime_parent)
		owner.set_meta("source_pivot_game_xyz", MANIFEST078.v3(item.pivot_game_xyz))
		parent.add_child(owner)
		var offset := Node3D.new()
		offset.name = "SavedSourceInversePivot"
		offset.position = MANIFEST078.v3(item.attach_offset_game_xyz)
		owner.add_child(offset)
		var instance: Node3D = _source078_instances[group]
		offset.add_child(instance)
		source078_groups[group] = owner
		_source078_rest[group] = owner.transform
		_bind_imported078(instance, group)
	_source078_instances.clear()
	_stick = source078_groups.get("sidestick")
	_collective = source078_groups.get("throttle")
	_build_displays078()

func _bind_imported078(root_node: Node, group: String) -> void:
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
			var recipe: Dictionary = source078_manifest.materials[role]
			if recipe.has("runtime_shader"):
				node.set_surface_override_material(surface, source078_materials[role])
			elif recipe.has("albedo_texture") or recipe.has("normal_texture") or recipe.has("orm_texture"):
				# Source exporter externalizes shared texture dependencies. Bind only
				# when needed; preserve all imported factors and mesh derivatives.
				if not source078_materials.has(role): source078_materials[role] = _bind_source_textures078(original, recipe)
				node.set_surface_override_material(surface, source078_materials[role])
			else:
				source078_materials[role] = original
			node.set_meta("source_export_group", group)
			node.set_meta("source_attributes_preserved", true)
		_source078_meshes.append({"node": node, "mesh": node.mesh, "shadow": node.mesh.shadow_mesh, "materials": materials, "group": group})

func _bind_source_textures078(original: Material, recipe: Dictionary) -> Material:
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

func _build_displays078() -> void:
	_display_viewport = SubViewport.new()
	_display_viewport.name = "FighterLiveAvionics"
	_display_viewport.size = Vector2i(1536, 512)
	_display_viewport.disable_3d = true
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas = preload("res://aircraft_visuals/family_instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	for index in source078_manifest.live_displays.size():
		var record: Dictionary = source078_manifest.live_displays[index]
		var screen := MeshInstance3D.new()
		screen.name = str(record.name)
		var quad := QuadMesh.new()
		quad.size = Vector2(float(record.size_m[0]), float(record.size_m[1]))
		screen.mesh = quad
		screen.position = MANIFEST078.v3(record.position_game_xyz)
		var material := StandardMaterial3D.new()
		material.albedo_texture = _display_viewport.get_texture()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if _source078_config.aircraft_id == "f16c":
			material.uv1_scale = Vector3(1.0 / 3.0, 1, 1)
			material.uv1_offset = Vector3(0 if index == 0 else 2.0 / 3.0, 0, 0)
		screen.material_override = material
		screen.set_meta("runtime_only_geometry", "live_display")
		_interior.add_child(screen)

func animate(dt: float, spool: float, gear_down: bool, flaps: int, nacelle: float = 0.0) -> void:
	if not source078_ready: return
	# Family retains its exact gear visibility/translation and live-instrument
	# lifecycle. Explicit source pose below owns every source control transform.
	super.animate(dt, spool, gear_down, flaps, nacelle)
	var controls: Vector3 = _telemetry.get("control_surfaces", Vector3.ZERO)
	if not controls.is_finite(): controls = Vector3.ZERO
	var extension := float(_telemetry.get("flap_extension", float(flaps)))
	if not is_finite(extension): extension = 0.0
	for group: String in source078_groups:
		if not str(source078_manifest.exports[group].runtime_parent).begins_with("gear_"):
			source078_groups[group].transform = _source078_rest[group]
	for control: Dictionary in source078_manifest.primary_controls:
		var group: String = MANIFEST078.control_group(control)
		var kind := str(control.get("kind", control.get("type", "")))
		var angle := 0.0
		match kind:
			"flaperon", "f16_flaperon":
				angle = extension * float(control.get("flap_gain", control.get("flap_gain_radians", 0))) + controls.x * float(control.get("roll_gain", control.get("roll_gain_radians", 0)))
			"tailplane", "f16_tailplane":
				angle = controls.y * float(control.get("pitch_gain", control.get("pitch_gain_radians", 0))) + controls.x * float(control.get("roll_gain", control.get("roll_gain_radians", 0)))
			"rudder": angle = controls.z * float(control.get("gain", control.get("yaw_gain_radians", 0)))
			_: continue
		var axis := MANIFEST078.v3(control.get("axis_game_xyz", control.get("hinge_axis_game_xyz", []))).normalized()
		source078_groups[group].basis = Basis(axis, angle)
	if is_instance_valid(_stick): _stick.rotation = Vector3(controls.y * 0.22, 0, -controls.x * 0.25)
	if is_instance_valid(_collective):
		_collective.rotation.x = -float(_telemetry.get("collective", 0.0)) * 0.50
		var throttle := float(_telemetry.get("throttle", spool))
		_collective.position.z = -3.60 + throttle * 0.36 if _source078_config.aircraft_id == "f16c" else -4.45 + throttle * 0.28
	var compressions: Dictionary = _telemetry.get("wheel_compressions_by_id", {})
	for gear: Dictionary in source078_manifest.gear:
		var origin: Vector3 = MANIFEST078.gear_origin(gear)
		var poses: Dictionary = SUSPENSION078.evaluate(gear.suspension, float(compressions.get(MANIFEST078.gear_id(gear), 0.0)), _gear_fraction)
		for group: String in poses:
			var pivot := MANIFEST078.v3(source078_manifest.exports[group].pivot_game_xyz)
			source078_groups[group].transform = Transform3D(Basis.IDENTITY, -origin) * poses[group] * Transform3D(Basis.IDENTITY, pivot)
	for group: String in source078_groups: source078_pose_matrices[group] = source078_groups[group].transform

func _verify_imported_identity078() -> String:
	for record: Dictionary in _source078_meshes:
		if not is_instance_valid(record.node): return "source_node_replaced:" + str(record.group)
		var node: MeshInstance3D = record.node
		if node.mesh != record.mesh or node.mesh.shadow_mesh != record.shadow: return "source_mesh_replaced:" + str(record.group)
		if node.material_override != null: return "source_whole_material_override:" + str(record.group)
		for surface in node.mesh.get_surface_count():
			if node.mesh.surface_get_material(surface) != record.materials[surface]: return "source_surface_material_replaced:" + str(record.group)
	return ""

func source_diagnostics078() -> Dictionary:
	return {"ok": source078_ready, "error": source078_error,
		"imported_identity_error": _verify_imported_identity078(),
		"source_sha256": source078_manifest.get("source_blend_sha256", ""),
		"group_count": source078_groups.size(), "mesh_count": _source078_meshes.size(),
		"gear_components": _gear.size(), "display_count": source078_manifest.get("live_displays", []).size(),
		"viewport_size": _display_viewport.size if is_instance_valid(_display_viewport) else Vector2i.ZERO}
