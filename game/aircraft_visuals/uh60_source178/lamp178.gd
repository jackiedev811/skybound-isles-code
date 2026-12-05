extends "base178.gd"
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Stage178 visible base with unchanged source130 lamp geometry and properties.
const LAMP_CONTRACT130 = preload("lamp_contract130.gd")
const BASE_PATH130 := "res://aircraft_visuals/uh60_source178/base178.gd"
const BASE_SHA130 := "29182fe27c65e4466015d3afb395797e9163d542a83086b0a20b8febce813f40"
var source130_ready := false
var source130_error := "not_configured"
var lamp130_root: Node3D
var lamp130_light: SpotLight3D
var lamp130_meshes: Array = []
var _config130: Dictionary = {}
var _descriptor130: Dictionary = {}
var _geometry130: Dictionary = {}
var _prepared130 := false
var _lamp_contract130 = LAMP_CONTRACT130.new()

func _configure151() -> String:
	var config := IDENTITY128.runtime_config151()
	_config130 = config.duplicate(true)
	source130_error = ""
	var error := super._configure151()
	if not error.is_empty():
		source130_error = "base128:" + error
		return source130_error
	error = Portable152.verify_identity(BASE_PATH130, BASE_SHA130)
	if not error.is_empty(): return _reject130("inherited_script_hash:" + error)
	for kind: String in ["descriptor", "geometry", "scene"]:
		var path := str(config.get("lamp_" + kind + "_path", "")); var pin := str(config.get("lamp_" + kind + "_sha256", ""))
		if pin.length() != 64 or not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != pin: return _reject130("lamp_" + kind + "_hash")
	_descriptor130 = LAMP_CONTRACT130.read130(str(config.lamp_descriptor_path))
	_geometry130 = LAMP_CONTRACT130.read130(str(config.lamp_geometry_path))
	error = _lamp_contract130.validate_sources130(_geometry130, _descriptor130, str(config.lamp_master_path), str(config.lamp_master_sha256))
	if not error.is_empty(): return _reject130(error)
	var scene := ResourceLoader.load(str(config.lamp_scene_path), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if scene == null: return _reject130("lamp_scene_resource")
	var raw: Node = scene.instantiate()
	if not raw is Node3D:
		if is_instance_valid(raw): raw.free()
		return _reject130("lamp_scene_root")
	lamp130_root = raw as Node3D
	error = _inspect130()
	if not error.is_empty(): return _reject130(error)
	lamp130_light = lamp130_root.get_node(NodePath(LAMP_CONTRACT130.LIGHT_NAME130)) as SpotLight3D
	lamp130_meshes.append(lamp130_root.get_node(NodePath(LAMP_CONTRACT130.FIXTURE_NAME130)))
	_prepared130 = true
	return ""

func _inspect130() -> String:
	if not is_instance_valid(lamp130_root): return "lamp_missing_root"
	return _lamp_contract130.inspect130(lamp130_root, _geometry130, _descriptor130, str(_config130.lamp_geometry_sha256), str(_config130.lamp_descriptor_sha256), str(_config130.lamp_master_sha256))

func build(profile: Dictionary) -> void:
	source130_ready = false; source130_error = ""
	super.build(profile)
	if not source128_ready:
		source130_error = "base128:" + source128_error
		return
	if not _prepared130 or not is_instance_valid(lamp130_root):
		_reject130("lamp_not_prepared")
		return
	if lamp130_root.get_parent() != null:
		_reject130("lamp_already_mounted")
		return
	add_child(lamp130_root)
	_prepared130 = false
	var error := verify_light130()
	if not error.is_empty():
		_reject130(error)
		return
	source130_ready = true
	_stats.merge({"integration_stage":130,"base128_mesh_count":136,"base128_triangles":int(source128_contract.counts.source_triangles)+12,"lamp130_mesh_count":1,"lamp130_triangles":20,"mesh_count":_count_meshes(self),"triangles":_count_triangles(self),"source130_master_sha256":str(_config130.lamp_master_sha256)}, true)

func verify_light130() -> String:
	if not source128_ready: return "base128_not_ready"
	var base_error := verify_constructed128()
	if not base_error.is_empty(): return "base128:" + base_error
	if not is_instance_valid(lamp130_root) or lamp130_root.get_parent() != self or lamp130_root == _root or _root.is_ancestor_of(lamp130_root): return "lamp_aircraft_parent"
	if not is_instance_valid(lamp130_light) or lamp130_light.get_parent() != lamp130_root or lamp130_meshes.size() != 1 or not is_instance_valid(lamp130_meshes[0]) or lamp130_meshes[0].get_parent() != lamp130_root: return "lamp_bindings"
	var error := _inspect130()
	if not error.is_empty(): return error
	if _count_meshes(lamp130_root) != 1 or _count_triangles(lamp130_root) != 20: return "lamp_geometry_counts"
	if _count_meshes(self) != 137 or _count_triangles(self) != int(source128_contract.counts.source_triangles) + 32: return "full_aircraft_geometry_counts"
	return ""

func light_readback130() -> Dictionary:
	return LAMP_CONTRACT130.light_readback130(lamp130_light)

func construction_witness130() -> Dictionary:
	# The payload witness names the certified source identity only after validating its mapped script.
	var inherited_sha152 := ""
	if Portable152.is_payload_mode():
		if Portable152.verify_identity(BASE_PATH130, BASE_SHA130).is_empty(): inherited_sha152 = BASE_SHA130
	else:
		inherited_sha152 = FileAccess.get_sha256(BASE_PATH130)
	var result: Dictionary = {"ready":source130_ready,"error":source130_error,"inherited_script_sha256":inherited_sha152,"inherited_script_identity_mode152":"source_certified_packaged" if Portable152.is_payload_mode() else "source_bytes","base128":construction_witness128(),"lamp_parent_is_aircraft":is_instance_valid(lamp130_root) and lamp130_root.get_parent() == self,"lamp_outside_inherited_root":is_instance_valid(lamp130_root) and is_instance_valid(_root) and not _root.is_ancestor_of(lamp130_root),"lamp_meshes":_count_meshes(lamp130_root) if is_instance_valid(lamp130_root) else 0,"lamp_triangles":_count_triangles(lamp130_root) if is_instance_valid(lamp130_root) else 0,"full_aircraft_meshes":_count_meshes(self),"full_aircraft_triangles":_count_triangles(self),"light":light_readback130(),"source_inspection":_lamp_contract130.evidence130.duplicate(true)}
	for kind: String in ["descriptor", "geometry", "scene", "master"]:
		result["lamp_" + kind + "_path"] = _config130.get("lamp_" + kind + "_path", "")
		result["lamp_" + kind + "_sha256"] = _config130.get("lamp_" + kind + "_sha256", "")
	return result

func _reject130(error: String) -> String:
	release_candidate128()
	source130_error = error; source128_error = "lamp130:" + error
	return error

func release_candidate128() -> void:
	source130_ready = false; _prepared130 = false
	if is_instance_valid(lamp130_root):
		if lamp130_root.get_parent() != null: lamp130_root.get_parent().remove_child(lamp130_root)
		lamp130_root.free()
	lamp130_root = null; lamp130_light = null; lamp130_meshes.clear()
	_descriptor130.clear(); _geometry130.clear()
	if _lamp_contract130 != null: _lamp_contract130.evidence130.clear()
	super.release_candidate128()
