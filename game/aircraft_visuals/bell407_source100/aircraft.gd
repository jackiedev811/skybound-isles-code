extends "res://family_aircraft.gd"
## Bell saved-source loader. No procedural airframe fallback or shared physics changes.
const CONTRACT100 = preload("res://aircraft_visuals/bell407_source100/contracts.gd")
const IDENTITY100 = preload("res://aircraft_visuals/bell407_source100/identity.gd")
const SOURCE_DIRECTORY100 := "res://assets/original/bell407_master100/"
var source100_ready := false
var source100_error := "not_loaded"
var source100_manifest: Dictionary = {}
var source100_groups: Dictionary = {}
var source100_instances: Dictionary = {}
var source100_materials: Dictionary = {}
var _source100_nodes: Dictionary = {}
var _standby_needles: Array[Node3D] = []
var _door_origin := Vector3(-0.8,-0.17,-0.43)
var _cabin_light100: OmniLight3D

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return CONTRACT100.geometry_contract(profile)

func build(profile: Dictionary) -> void:
	source100_ready = false
	source100_error = _prepare_source100()
	if not source100_error.is_empty():
		_free_unmounted100()
		if is_instance_valid(_root): _root.visible = false
		push_error("Bell100 source rejected: " + source100_error)
		return
	source100_groups.clear(); source100_materials.clear(); _source100_nodes.clear(); _standby_needles.clear()
	_time = 0.0; _instrument_clock = 0.0
	super.build(profile)
	if source100_error.is_empty(): source100_error = verify_constructed100()
	source100_ready = source100_error.is_empty()
	if not source100_ready:
		_root.visible = false
		push_error("Bell100 constructed source rejected: " + source100_error)
	_stats.merge({"source_stage":99,"integration_stage":100,"geometry_authority":"saved Blender source and imported ArrayMesh","source_sha256":source100_manifest.get("source_blend_sha256",""),"source_group_count":source100_groups.size(),"runtime_only_geometry":source100_manifest.get("runtime_only_geometry",[])},true)

func validate_manifest100(manifest: Dictionary) -> String:
	if manifest.get("schema","") != "bell407_partial_master_runtime.v1" or int(manifest.get("stage",-1)) != 99: return "manifest_schema"
	if manifest.get("aircraft_id","") != "bell407gxi": return "reference_identity"
	if manifest.get("source_blend_sha256","") != IDENTITY100.SOURCE_SHA256: return "source_identity"
	if not manifest.get("exports",{}) is Dictionary: return "exports_type"
	var groups: Array = manifest.exports.keys(); groups.sort()
	if groups != IDENTITY100.GROUPS: return "group_set"
	if manifest.get("physical_contract",{}) != IDENTITY100.PHYSICAL: return "physical_contract"
	if manifest.get("hardware_owner_specs",{}) != IDENTITY100.OWNERS: return "owner_contract"
	if manifest.get("live_displays",[]) != IDENTITY100.LIVE: return "live_contract"
	for group: String in groups:
		if not manifest.exports[group] is Dictionary: return "export_entry_type:" + group
		var item: Dictionary = manifest.exports[group]
		if str(item.get("file","")) != IDENTITY100.FILES[group].file: return "export_file:" + group
		if str(item.get("sha256","")) != IDENTITY100.FILES[group].sha256 or int(item.get("triangles",-1)) != int(IDENTITY100.FILES[group].triangles): return "export_identity:" + group
	return ""

func _prepare_source100() -> String:
	_free_unmounted100()
	source100_instances.clear(); source100_manifest.clear()
	var path := SOURCE_DIRECTORY100 + "manifest.json"
	if not FileAccess.file_exists(path): return "missing_manifest"
	if FileAccess.get_sha256(path) != IDENTITY100.MANIFEST_SHA256: return "manifest_hash"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary: return "manifest_parse"
	var error := validate_manifest100(parsed)
	if not error.is_empty(): return error
	for texture: String in parsed.texture_dependencies:
		if FileAccess.get_sha256(texture) != str(parsed.texture_dependencies[texture]): return "texture_hash:" + texture
	for group: String in IDENTITY100.GROUPS:
		var item: Dictionary = parsed.exports[group]
		var asset: String = SOURCE_DIRECTORY100 + str(item.file)
		if FileAccess.get_sha256(asset) != str(item.sha256): return "export_hash:" + group
		var packed := ResourceLoader.load(asset,"PackedScene") as PackedScene
		if packed == null: return "missing_import:" + group
		var node := packed.instantiate() as Node3D
		if node == null: return "invalid_import:" + group
		source100_instances[group] = node
		if _count_triangles(node) != int(item.triangles): return "import_triangle_identity:" + group
	source100_manifest = parsed
	return ""

func _free_unmounted100() -> void:
	for node: Node in source100_instances.values():
		if is_instance_valid(node) and node.get_parent() == null: node.free()

static func _v3100(v: Array) -> Vector3: return Vector3(float(v[0]),float(v[1]),float(v[2]))
static func _transform100(r: Dictionary) -> Transform3D:
	var c: Array = r.basis_columns
	return Transform3D(Basis(_v3100(c[0]),_v3100(c[1]),_v3100(c[2])),_v3100(r.origin))

func _build_airframe_geometry() -> void:
	_eye = Vector3(0.40,0.30,-1.10)
	_source100_nodes["OriginalHelicopter"] = _root
	_source100_nodes["OriginalHelicopter/OccupiedInterior"] = _interior
	_source100_nodes["OriginalHelicopter/ExteriorGlazing"] = _glazing
	_source100_nodes["OriginalHelicopter/NearDetails"] = _details
	# Sorted parent-depth records reconstruct actual semantic owners, not visual
	# scaffolds. Paths with old autogenerated names are provenance lookup keys.
	for record: Dictionary in IDENTITY100.NODES:
		var node: Node3D
		if not str(record.component).is_empty(): node = _component(str(record.component))
		else:
			node = Node3D.new()
			node.name = str(record.runtime_name)
			_source100_nodes[record.parent_path].add_child(node)
		node.transform = _transform100(record.local_to_parent)
		node.visible = bool(record.visible)
		_source100_nodes[record.path] = node
	for group: String in source100_manifest.exports:
		var record: Dictionary = source100_manifest.exports[group]
		var owner: Node3D
		if source100_manifest.hardware_owner_specs.has(group): owner = _source100_nodes[record.parent]
		else:
			match str(record.parent):
				"fuselage": owner = _parts.fuselage
				"glazing": owner = _glazing
				"interior": owner = _interior
				"PassengerDoor": owner = _source100_nodes["OriginalHelicopter/PassengerDoor"]
				"engine_0": owner = _parts.engine_0
		if owner == null:
			source100_error = "missing_owner:" + group
			return
		source100_groups[group] = owner
		var offset := Node3D.new()
		offset.name = "SavedSourceInverseRest_" + group
		offset.transform = _root_transform100(owner).affine_inverse()
		owner.add_child(offset)
		var instance: Node3D = source100_instances[group]
		instance.name = "BellSource_" + group
		instance.set_meta("source_export_group",group)
		offset.add_child(instance)
		_bind_source_tree100(instance,group)
	_door = source100_groups.door
	_door_origin = _door.position
	_stick = source100_groups.cyclic
	_collective = source100_groups.collective
	_standby_needles.assign([source100_groups.standby_speed,source100_groups.standby_altitude])
	_rotors.assign([source100_groups.main_hub,source100_groups.tail_blades])
	_blades.assign([source100_groups.main_blade_0,source100_groups.main_blade_1,source100_groups.main_blade_2,source100_groups.main_blade_3])
	_build_live_displays100()
	_build_cabin_light100()

func _root_transform100(node: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current: Node = node
	while current != _root and current != null:
		if current is Node3D: result = current.transform * result
		current = current.get_parent()
	return result

func _bind_source_tree100(node: Node, group: String) -> void:
	if node is MeshInstance3D:
		if not node.mesh is ArrayMesh:
			source100_error = "non_imported_mesh:" + group
			return
		node.set_meta("source_export_group",group)
		for surface: int in node.mesh.get_surface_count():
			var original: Material = node.mesh.surface_get_material(surface)
			var role: String = original.resource_name
			if not source100_manifest.materials.has(role):
				source100_error = "unknown_material:" + role
				return
			if not source100_materials.has(role): source100_materials[role] = _source_material100(original,source100_manifest.materials[role])
			node.set_surface_override_material(surface,source100_materials[role])
	for child: Node in node.get_children(): _bind_source_tree100(child,group)

func _source_material100(original: Material, recipe: Dictionary) -> StandardMaterial3D:
	var material := original.duplicate() as StandardMaterial3D
	material.clearcoat_enabled = float(recipe.get("clearcoat",0.0)) > 0.0
	material.clearcoat = float(recipe.get("clearcoat",0.0))
	material.clearcoat_roughness = float(recipe.get("clearcoat_roughness",0.0))
	if float(recipe.get("emission_energy",0.0)) > 0.0:
		var e: Array = recipe.emission_rgba
		material.emission_enabled = true
		material.emission = Color(float(e[0]),float(e[1]),float(e[2]),float(e[3])).linear_to_srgb()
		material.emission_energy_multiplier = float(recipe.emission_energy)
	if recipe.has("albedo_texture"): material.albedo_texture = load(str(recipe.albedo_texture))
	if recipe.has("normal_texture"):
		material.normal_enabled = true
		material.normal_texture = load(str(recipe.normal_texture))
		material.normal_scale = float(recipe.normal_scale)
	if recipe.has("orm_texture"):
		var orm := load(str(recipe.orm_texture)) as Texture2D
		material.roughness_texture = orm
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		material.metallic_texture = orm
		material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		material.ao_texture = orm
		material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.ao_enabled = bool(recipe.get("ao_enabled",true))
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.texture_repeat = bool(recipe.get("texture_repeat",true))
	material.uv1_triplanar = false
	return material

func _build_live_displays100() -> void:
	_display_viewport = SubViewport.new()
	_display_viewport.name = "BellLiveAvionics100"
	_display_viewport.size = Vector2i(1536,512)
	_display_viewport.disable_3d = true
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas = preload("res://aircraft_visuals/family_instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	for record: Dictionary in source100_manifest.live_displays:
		var screen := MeshInstance3D.new()
		screen.name = str(record.name)
		var quad := QuadMesh.new(); quad.size = Vector2(0.2112,0.1584)
		screen.mesh = quad; screen.transform = _transform100(record.mesh_to_aircraft)
		var material := StandardMaterial3D.new()
		material.albedo_texture = _display_viewport.get_texture()
		material.uv1_scale = Vector3(1.0/3.0,1,1)
		material.uv1_offset = Vector3(0 if record.name == "LivePrimaryFlightDisplay" else 2.0/3.0,0,0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		screen.material_override = material
		_interior.add_child(screen)

func _build_cabin_light100() -> void:
	var record: Dictionary = source100_manifest.cabin_lights[0]
	_cabin_light100 = OmniLight3D.new()
	_cabin_light100.name = "SourceDomeLight100"
	_cabin_light100.position = _v3100(record.position_game_xyz)
	var c: Array = record.color_linear
	_cabin_light100.light_color = Color(float(c[0]),float(c[1]),float(c[2])).linear_to_srgb()
	_cabin_light100.light_energy = float(record.energy)
	_cabin_light100.omni_range = float(record.range_m)
	_cabin_light100.omni_attenuation = float(record.attenuation)
	_cabin_light100.shadow_enabled = bool(record.shadow_enabled)
	_interior.add_child(_cabin_light100)

func _make_materials(_accent: Color) -> void:
	_materials.clear() # Every rendered material is imported source or a live display.

func _build_lights() -> void: pass # Visible pods/lenses are source meshes.

func verify_constructed100() -> String:
	if source100_groups.size() != 26 or source100_instances.size() != 26: return "constructed_group_set"
	for group: String in IDENTITY100.GROUPS:
		var node: Node3D = source100_instances.get(group)
		if not is_instance_valid(node): return "missing_instance:" + group
		if node.get_parent().get_parent() != source100_groups[group]: return "constructed_owner:" + group
		if _count_triangles(node) != int(source100_manifest.exports[group].triangles): return "constructed_triangles:" + group
	if _blades.size() != 4 or _rotors.size() != 2 or _standby_needles.size() != 2: return "mechanism_count"
	if not is_instance_valid(_display_viewport) or _display_viewport.size != Vector2i(1536,512): return "live_viewport"
	return ""

func animate(dt: float, spool: float, gear_down: bool, flaps: int, nacelle: float = 0.0) -> void:
	if not source100_ready: return
	super.animate(dt,spool,true,0,nacelle)
	_standby_needles[0].rotation.z = -clampf(float(_telemetry.get("speed_knots",0.0))/180.0,0,1)*TAU*0.9
	_standby_needles[1].rotation.z = -fposmod(float(_telemetry.get("altitude_feet",0.0)),1000.0)/1000.0*TAU
	_door.position = _door_origin
	_door.rotation.y = deg_to_rad(-72.0)*_door_fraction

func cockpit_transform() -> Transform3D: return Transform3D(Basis.from_euler(Vector3(-0.20,0,0)),_eye)
func cabin_bounds() -> AABB: return AABB(Vector3(-0.22,0.22,-0.50),Vector3(0.44,0.12,1.15))
func cabin_entry() -> Vector3: return Vector3(0,0.28,0.12)
func door_exit() -> Vector3: return Vector3(-2.15,0.05,0.12)
func cargo_loading_point() -> Vector3: return Vector3(-3.0,-1.60,0.12)
func set_cabin_light100(enabled: bool) -> void: _cabin_light100.visible = enabled
func cabin_light_summary100() -> Dictionary:
	return {"enabled":_cabin_light100.visible,"position":_cabin_light100.position,"energy":_cabin_light100.light_energy,"range":_cabin_light100.omni_range,"shadow_enabled":_cabin_light100.shadow_enabled,"light_count":1}
