extends "res://family_aircraft.gd"
const Gear161 = preload("res://gear_pose161.gd")
const Gear165 = preload("res://gear_pose165.gd")
const ATR166 = preload("res://atr_pose166.gd")
var _wheel_spin161: Dictionary = {}
const OMITTED_GROUPS162 := ["gear_left_compression_lower", "gear_left_compression_upper", "gear_left_rebound", "gear_left_separator", "gear_right_compression_lower", "gear_right_compression_upper", "gear_right_rebound", "gear_right_separator"]
const CIVIL_TOPOLOGY=preload("res://aircraft_visuals/civil_loft_topology.gd")
const CIVIL_FINISH=preload("res://aircraft_visuals/civil_surface_finish.gd")
var _civil_finish:Dictionary={}
## Source082 production candidate. Static public contracts and original mechanical
## laws remain below. Source geometry attaches in Family hooks before batching.
## Legacy authoring helpers are retained unchanged for conservative dependency closure;
## no runtime build path calls them.
## Original reference-derived geometry, not manufacturer CAD. Metres; -Z forward.
## Exact public overall dimensions are separated from authored section stations.
## DHC datum: midpoint of 15.77 m nose-tail envelope, wheel-ground at -1.95 m.
## ATR datum: midpoint of nose-tail envelope; no geometry is stretched from DHC.
const DHC_SOURCE := "https://dehavilland.com/twin-otter/"
const CG_BASIS160 := "Authored nominal 30% of published 1.981 m MAC using drawing-derived leading edge approximately -2.514 m; rounded to centimetres. Not measured aircraft loading or certified weight balance."
const FLOAT_SOURCE := "https://dehavillandfield.com/wp-content/uploads/2022/08/Twin_Otter_FLOAT_Spec_Sheet_web.pdf"
const ATR42_SOURCE := "https://www.atr-aircraft.com/wp-content/uploads/2020/07/Factsheets_-_ATR_42-600.pdf"
const ATR72_SOURCE := "https://www.atr-aircraft.com/regional-mobility/regional-aircraft/atr-72-600f-freighter/"
# PSM 1-64-POH Rev3 pp7-115/116: marked37 is average37.5 actual.
# These are game presets; the real selector can lock between its markings.
const DHC_FLAP_ANGLES_DEG := [0.0,10.0,20.0,37.5]
const DHC_FLAP_MARKINGS_DEG := [0,10,20,37]
const FLOAT_HULL_STATIONS := [[-5.48,0.05,-1.81],[-5.08,0.41,-2.09],[-3.60,0.63,-2.40],[0.35,0.65,-2.41],[0.39,0.62,-2.19],[3.10,0.44,-1.96],[4.40,0.14,-1.69]]
const FLOAT_DECK_Y := -1.27
const FLOAT_CHINE_WIDTH_FRACTION := 0.78
const FLOAT_CHINE_RISE_M := 0.15

const SOURCE_DIRECTORY082 := "res://assets/original/turboprop_master082/"
const SOURCE_MANIFEST082 = preload("res://aircraft_visuals/turboprop_source082/manifest.gd")
const SOURCE_IDENTITY082 = preload("res://aircraft_visuals/turboprop_source082/identity.gd")
var source082_manifest: Dictionary = {}
var source082_groups: Dictionary = {}
var source082_materials: Dictionary = {}
var source082_ready := false
var source082_error := "not_loaded"
var source082_pose_matrices: Dictionary = {}
var _source082_instances: Dictionary = {}
var _source082_rest: Dictionary = {}
var _source082_meshes: Array[Dictionary] = []
var _source082_directory := ""

static func float_hull_geometry() -> Dictionary:
	return {"stations":FLOAT_HULL_STATIONS.duplicate(true),"deck_y":FLOAT_DECK_Y,"count":2,"chine_width_fraction":FLOAT_CHINE_WIDTH_FRACTION,"chine_rise_m":FLOAT_CHINE_RISE_M}

var _reference_id := "dhc6_400_wheels"
var _is_dhc := true
var _is_amphibian := false
var _is_freighter := false
var _sections: Array[Vector4] = []
var _window_centers: Array[float] = []
var _door_nodes: Array[Node3D] = []
var _dual_yokes: Array[Node3D] = []
var _power_handles: Array[Node3D] = []
var _body_floor := -0.65
var _door_center := 2.10
var _door_width := 1.27
var _door_height := 1.42
var _door_top := 0.74
var _pane_count := 0
var _fixed_gear := true
var _model_contract: Dictionary = {}
var _detached_floats: Dictionary = {}

static func profile_overrides(reference_id: String) -> Dictionary:
	if reference_id in ["dhc6_400_amphibian","dhc6_400_amphibian_extended_fuel"]:return _amphibian_profile165(reference_id)
	if reference_id == "dhc6_guardian_400":
		# Exact common163 assembly plus saved Guardian-specific visible installation.
		var guardian := profile_overrides("dhc6_400_wheels")
		guardian.reference_id = "dhc6_guardian_400"
		guardian.length = 16
		guardian.reference_geometry_revision = 164
		guardian.reference_physics_revision = 164
		guardian.exterior_reference_revision = 164
		guardian.cockpit_eye = Vector3(-0.42,0.72,-4.85)
		guardian.cockpit_pitch_rad = -0.12
		guardian.cabin_bounds = AABB(Vector3(-0.57,0.63,-4.35862597101449),Vector3(0.2,0.05,4.99))
		guardian.cabin_entry = Vector3(-0.47,0.655,0.55)
		guardian.door_exit = Vector3(-1.79,-0.3,0.185)
		guardian.cargo_loading_point = Vector3(-3.26,-1.95,0.185)
		guardian.cabin_floor_width_m = 1.32
		guardian.cabin_inner_width = 1.75
		guardian.cabin_length = 5.61
		guardian.cabin_inner_height = 1.5
		guardian.mission_visual_only = true
		guardian.reference_variant = "Legacy manufacturer Guardian landplane baseline with UltraForce350 exterior option"
		guardian.selected_reference_dimensions = {"length_m": 16.0, "physical_wingspan_m": 19.81, "height_m": 5.94, "horizontal_tail_span_m": 6.29, "source": "https://www.vikingair.com/sites/default/files/documents/Guardian%20400%20Brochure%20HiRes.pdf", "note": "Selected legacy16.0m overall drawing; common upper airframe15.77m. Exact difference to2025sheet not established. Fairing and equipment placement approximate."}
		guardian.legacy_visual_fit_game_performance_limit = "Legacy visual/cabin configuration; existing1440kg fuel and other game performance records retained from prior sources, not certified legacy loading or endurance."
		guardian.collision_components.append({"id":"fuselage","group":"fuselage","shape":"capsule","role":"body","radius":0.445,"a":Vector3(0,-0.76,-7.67),"b":Vector3(0,-0.83,-6.78)})
		guardian.collision_components.append({"id":"fuselage","group":"fuselage","shape":"sphere","role":"body","radius":0.175,"center":Vector3(0,-1.2,-6.7)})
		return guardian
	var dhc := reference_id.begins_with("dhc6_")
	var amphib := "amphibian" in reference_id
	var freight := reference_id == "atr72_600f"
	var l := 15.77 if dhc else 27.17 if freight else 22.67
	var s := 19.81 if dhc else 27.05 if freight else 24.57
	var h := 2.91 if amphib else 1.95 if dhc else 2.12
	var r := 1.01 if dhc else 1.435
	# ATR PK/45 section2.3: nose-wheel1.73m aft of nose; wheelbase8.78m.
	# Shared42-500 airframe applicability is explicit for the42-600 fit.
	# ATR72 K/tail use shared212A/600-family applicability for the600F;
	# retain OEM600 wheelbase10.77m despite APM clearance-table rounding10.79.
	var main_z := -1.47 if reference_id == "dhc6_400_wheels" else 0.45 if dhc else -1.085 if freight else -0.825
	var tail_half := 3.145 if dhc else 3.655
	var nose_z := -6.00 if reference_id == "dhc6_400_wheels" else -5.10 if amphib else -5.64 if dhc else main_z-(10.77 if freight else 8.78)
	var track := 1.85 if reference_id == "dhc6_400_wheels" else 1.70 if amphib else 1.65 if dhc else 2.05
	var wing_z := -1.00 if dhc else -1.08 if freight else -1.38
	var wing_y := 1.20 if dhc else 1.24
	var engine_x := 2.86 if dhc else 4.05
	var engine_z := -2.94 if dhc else wing_z-1.80
	var engine_y := 0.90 if dhc else 0.68
	var eye := Vector3(-0.42,0.96,-4.30) if dhc else Vector3(-0.48,1.10,-l*0.5+3.05)
	var pieces: Array[Dictionary] = []
	pieces.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-l*0.24),"b":Vector3(0,0,l*0.23),"radius":r*0.91,"role":"body"})
	pieces.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.10,-l*0.46),"b":Vector3(0,0,-l*0.29),"radius":r*0.36,"role":"body"})
	pieces.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0.20,l*0.28),"b":Vector3(0,0.60,l*0.47),"radius":r*0.28,"role":"body"})
	var fin_top := 3.99 if dhc else 5.53 if freight else 5.47
	var tail_z := 6.00 if dhc else l*0.405
	pieces.append({"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,1.0,tail_z-0.5),"b":Vector3(0,fin_top-0.18,tail_z+0.3),"radius":0.18,"role":"body"})
	pieces.append({"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-tail_half,1.83 if dhc else fin_top-0.25,tail_z),"b":Vector3(tail_half,1.83 if dhc else fin_top-0.25,tail_z),"radius":0.20,"role":"body"})
	for side in [-1.0,1.0]:
		pieces.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*r*0.7,wing_y,wing_z),"b":Vector3(side*(s*0.5-0.2),wing_y+0.17,wing_z+0.35),"radius":0.20,"role":"body"})
		pieces.append({"id":"engine_0" if side<0 else "engine_1","group":"engine","shape":"capsule","a":Vector3(side*engine_x,engine_y,engine_z),"b":Vector3(side*engine_x,engine_y,engine_z+(2.15 if dhc else 2.90)),"radius":0.44 if dhc else 0.56,"role":"body"})
		pieces.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*track,-h+(0.25 if amphib else 0.40),main_z),"radius":0.25 if amphib else 0.40,"role":"wheel"})
		if amphib:
			pieces.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(side*track,-h+0.21,nose_z),"radius":0.21,"role":"wheel"})
			pieces.append({"id":"float_left" if side<0 else "float_right","group":"fuselage","shape":"capsule","a":Vector3(side*track,-2.02,-4.65),"b":Vector3(side*track,-2.02,3.92),"radius":0.37,"role":"float_hull"})
	if not amphib:
		pieces.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-h+0.29,nose_z),"radius":0.29,"role":"wheel"})
	var contract := {"reference_id":reference_id,"length":l,"wingspan":s,"horizontal_tail_span_m":tail_half*2.0,"height":6.90 if amphib else 5.94 if dhc else 7.65 if freight else 7.59,"fuselage_radius":r,"gear_height":h,"gear_track":track,"gear_main_z":main_z,"gear_nose_z":nose_z,"wing_y":wing_y,"wing_z":wing_z,"engine_x":engine_x,"engine_z":engine_z,"engine_y":engine_y,"cockpit_eye":eye,"collision_components":pieces,"fixed_gear":dhc and not amphib,"flap_angle_degrees":DHC_FLAP_ANGLES_DEG.duplicate() if dhc else [],"flap_markings_degrees":DHC_FLAP_MARKINGS_DEG.duplicate() if dhc else [],"propeller_blades":3 if dhc else 6,"propeller_diameter":2.59 if dhc else 3.93,"cabin_inner_width":1.75 if dhc else 2.57,"cabin_inner_height":1.50 if dhc else 1.91,"cabin_length":5.61 if dhc else 17.96 if freight else 13.10,"floatplane":amphib,"float_hull":float_hull_geometry() if amphib else {},"vtol":false,"engine_count":2,"authored_shape_approximation":true,"cargo_access":{"kind":"side_cargo_door" if freight else "cabin_door","side":"left","has_rear_ramp":false,"supports_airdrop":false},"personnel_access":{"kind":"service_door" if freight else "cabin_door","side":"left"}}
	if reference_id == "dhc6_400_wheels":
		# Published stance dimensions; longitudinal station and fixed nominal CG
		# are explicit drawing/game estimates. Existing flight coefficients stay.
		contract.reference_geometry_revision = 163
		contract.reference_physics_revision = 161
		contract.exterior_reference_revision = 163
		contract.nominal_cg = Vector3(0.0, 0.0, -1.92)
		contract.physics_cg_basis = CG_BASIS160
		contract.wheelbase_m = 4.53
		contract.gear_track_full_m = 3.70
		Gear161.configure_contract(contract)
		# Saved-source163 body/access placement; GA/photo-fit uncertainty remains in source ledger.
		contract.cockpit_eye = Vector3(-0.42,0.72,-4.85)
		contract.cockpit_pitch_rad = -0.12
		contract.cabin_bounds = AABB(Vector3(-0.28,0.63,-4.35862597101449),Vector3(0.2,0.05,5.05))
		contract.cabin_entry = Vector3(-0.18,0.655,0.55)
		contract.door_exit = Vector3(-1.79,-0.3,0.185)
		contract.cargo_loading_point = Vector3(-3.26,-1.95,0.185)
		contract.door_bottom163 = -0.64
		contract.finished_floor_top163 = -0.6
		contract.door_center163 = 0.185
		contract.door_width163 = 1.27
		contract.door_height163 = 1.42
		contract.cabin_windows_left163 = [-4.063, -3.529, -2.651, -2.1, -1.653, -1.067, 0.379]
		contract.cabin_windows_right163 = [-4.063, -3.529, -2.651, -2.1, -1.653, -1.067, -0.568, 0.379]
		contract.cockpit_pane_count163 = 6
		assert(str(contract.collision_components[0].id)=="fuselage")
		contract.collision_components[0].a = Vector3(0,-0.02,-4.35)
		contract.collision_components[0].b = Vector3(0,-0.02,1)
		contract.collision_components[0].radius = 0.98
		assert(str(contract.collision_components[1].id)=="fuselage")
		contract.collision_components[1].a = Vector3(0,-0.3,-7.5)
		contract.collision_components[1].b = Vector3(0,-0.05,-4.65)
		contract.collision_components[1].radius = 0.63
		assert(str(contract.collision_components[2].id)=="fuselage")
		contract.collision_components[2].a = Vector3(0,0.02,1.1)
		contract.collision_components[2].b = Vector3(0,0.12,5.8)
		contract.collision_components[2].radius = 0.42
		assert(str(contract.collision_components[3].id)=="tail_vertical")
		contract.collision_components[3].a = Vector3(0,0.75,5)
		contract.collision_components[3].b = Vector3(0,3.75,6.7)
		contract.collision_components[3].radius = 0.18
		assert(str(contract.collision_components[4].id)=="tail_horizontal")
		contract.collision_components[4].a = Vector3(-3.05,1.2,5.98)
		contract.collision_components[4].b = Vector3(3.05,1.2,5.98)
		contract.collision_components[4].radius = 0.2
		# Exact saved-source162 installation anchors; geometric proxies retain their documented approximation.
		contract.wing_z = -1.91975797101
		contract.wing_y = 1.2
		contract.engine_x = 2.86
		contract.engine_y = 0.865
		contract.engine_z = -3.87120506386
		for component: Dictionary in contract.collision_components:
			if str(component.id)=="wing_left":
				component.a=Vector3(-0.707,1.2,-1.91975797101)
				component.b=Vector3(-9.705,1.67156519799,-1.91975797101)
				component.radius=0.2
			if str(component.id)=="engine_0":
				component.a=Vector3(-2.86,0.865,-3.87120506386)
				component.b=Vector3(-2.86,0.865,-1.72120506386)
				component.radius=0.44
			if str(component.id)=="wing_right":
				component.a=Vector3(0.707,1.2,-1.91975797101)
				component.b=Vector3(9.705,1.67156519799,-1.91975797101)
				component.radius=0.2
			if str(component.id)=="engine_1":
				component.a=Vector3(2.86,0.865,-3.87120506386)
				component.b=Vector3(2.86,0.865,-1.72120506386)
				component.radius=0.44
	if reference_id in ["atr42_600","atr72_600f"]:return _atr_profile166(contract,reference_id)
	return contract

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return profile_overrides(str(profile.get("reference_id","dhc6_400_wheels")))

func build(profile: Dictionary) -> void:
	source082_ready = false
	_source082_directory = SOURCE_DIRECTORY082 + str(profile.get("reference_id", "dhc6_400_wheels")) + "/"
	source082_error = _prepare_source082(str(profile.get("reference_id", "dhc6_400_wheels")))
	if not source082_error.is_empty():
		if is_instance_valid(_root): _root.visible = false
		_free_prepared082()
		push_error("Turboprop source082 rejected: " + source082_error)
		return
	source082_groups.clear()
	_gear_health166.clear();_gear_state_visible166.clear()
	_gear_visible165.clear()
	source082_materials.clear()
	source082_pose_matrices.clear()
	_source082_rest.clear()
	_source082_meshes.clear()
	_time = 0.0
	_instrument_clock = 0.0
	_reference_id=str(profile.get("reference_id","dhc6_400_wheels"))
	_is_dhc=_reference_id.begins_with("dhc6_")
	_is_amphibian="amphibian" in _reference_id
	_is_freighter=_reference_id=="atr72_600f"
	_fixed_gear=_is_dhc and not _is_amphibian
	_model_contract=profile_overrides(_reference_id)
	var p:=profile.duplicate(true);p.merge(_model_contract,true)
	_detached_floats.clear();_sections.clear();_window_centers.clear();_door_nodes.clear();_dual_yokes.clear();_power_handles.clear();_pane_count=0
	super.build(p)
	_stats.merge({"reference_id":_reference_id,"source_urls":[DHC_SOURCE,FLOAT_SOURCE] if _is_dhc else [ATR42_SOURCE,ATR72_SOURCE],"public_dimensions_m":Vector3(_span,float(_model_contract.height),_length),"propeller_count":2,"blades_per_propeller":3 if _is_dhc else 6,"cabin_windows_per_side":_window_centers.size(),"has_operational_ramp":false,"cargo_door_type":"forward left upper-hinged" if _is_freighter else "left side hinged","cockpit_display_count":4 if _is_dhc else 5,"fixed_gear":_fixed_gear,"passenger_seats":0 if _is_freighter else 48 if not _is_dhc else 3 if _reference_id=="dhc6_guardian_400" else 4,"float_count":2 if _is_amphibian else 0,"wheel_count":6 if _is_amphibian or not _is_dhc else 3,"float_dimensions_m":Vector3(1.30,1.14,9.88) if _is_amphibian else Vector3.ZERO,"same_dhc_airframe_dimensions":_is_dhc and _reference_id!="dhc6_guardian_400","original_geometry":true,"reference_derived_not_cad":true},true)

	source082_error = _verify_imported_identity082() if source082_error.is_empty() else source082_error
	if source082_error.is_empty(): source082_error = _verify_live_displays082()
	if not source082_error.is_empty():
		_root.visible = false
		_free_prepared082()
		push_error("Turboprop source082 build rejected: " + source082_error)
		return
	source082_ready = true
	_stats.merge({"source_stage":int(source082_manifest.get("refinement_stage",82)), "source_manifest":_source082_directory + "manifest.json",
		"source_sha256":source082_manifest.source_blend_sha256,
		"source_acceptance":source082_manifest.acceptance,
		"source_export_group_count":source082_groups.size(), "source_mesh_count":_source082_meshes.size(),
		"review_candidate_only":str(get_script().resource_path).ends_with("/review_candidate.gd"),
		"geometry_authority":"saved Blender source; imported PackedScene and ArrayMesh",
		"runtime_only_geometry":source082_manifest.runtime_only_geometry,
		"source_family_mechanics":true, "imported_mesh_identity_preserved":true}, true)
	if ((_reference_id=="dhc6_400_wheels" and int(_model_contract.get("exterior_reference_revision",0))==163) or ((_reference_id=="dhc6_guardian_400" and int(_model_contract.get("exterior_reference_revision",0))==164) or ("amphibian" in _reference_id and int(_model_contract.get("exterior_reference_revision",0))==165))):
		_stats.erase("cabin_windows_per_side")
		_stats.cabin_windows_left=_model_contract.cabin_windows_left163.size()
		_stats.cabin_windows_right=_model_contract.cabin_windows_right163.size()
		_stats.cockpit_glazing_panes=int(_model_contract.cockpit_pane_count163)
	if Gear165.active(_model_contract):
		_stats.float_dimensions_m=Vector3(1.30,1.14,9.50)
		_stats.float_length_basis="9.50m authored solid hull; marketed9.88m amphibian endpoints unresolved"
	# Original build leaves all mechanics in their unanimated rest state.
	_record_source_poses082()

func _build_airframe_geometry() -> void:
	_body_floor = -0.64 if _is_dhc else -0.88
	_eye = _model_contract.cockpit_eye
	# These two original helpers only set section/window/access metadata.
	if _is_dhc: _real_dhc_sections()
	else: _real_atr_sections()
	if ((_reference_id=="dhc6_400_wheels" and int(_model_contract.get("exterior_reference_revision",0))==163) or ((_reference_id=="dhc6_guardian_400" and int(_model_contract.get("exterior_reference_revision",0))==164) or ("amphibian" in _reference_id and int(_model_contract.get("exterior_reference_revision",0))==165))):
		# Legacy procedural variable is the door lower threshold; finished floor top is separate.
		_body_floor=float(_model_contract.door_bottom163)
		_door_center=float(_model_contract.door_center163)
		_door_width=float(_model_contract.door_width163)
		_door_height=float(_model_contract.door_height163)
		_door_top=_body_floor+_door_height
		_window_centers.assign(_model_contract.cabin_windows_left163)
	for id in ["fuselage", "wing_left", "wing_right", "tail_vertical", "tail_horizontal", "engine_0", "engine_1"]:
		_component(id)
	for id in ["engine_0", "engine_1"]:
		_parts[id].position.y = 0.0 if _is_dhc else -0.22
	if _is_amphibian:
		_component("float_left")
		_component("float_right")
	# Exact original index order drives main/nose retraction and support mappings.
	for id in ["gear_left", "gear_right", "gear_nose"]:
		var gear := _component(id)
		gear.set_meta("gear_origin", Vector3.ZERO)
		_gear.append(gear)
	if _is_amphibian:
		_parts.gear_left.set_meta("float_component", "float_left")
		_parts.gear_right.set_meta("float_component", "float_right")
	source082_error = _attach_source082()
	if not source082_error.is_empty(): return
	for item: Dictionary in source082_manifest.flaps: _flaps.append(source082_groups[str(item.group)])
	for item: Dictionary in source082_manifest.propellers: _propellers.append(source082_groups[str(item.group)])
	for item: Dictionary in source082_manifest.doors:
		var door: Node3D = source082_groups[str(item.group)]
		door.set_meta("closed_position", door.position)
		_door_nodes.append(door)
	for item: Dictionary in source082_manifest.cockpit_controls:
		if str(item.kind) == "yoke": _dual_yokes.append(source082_groups[str(item.group)])
		elif str(item.kind) == "power_lever": _power_handles.append(source082_groups[str(item.group)])
	_build_live_displays082()

const CABIN_LIGHT_LAYER159 := 1 << 18

func _build_lights() -> void:
	# Positions and presentation settings are owned by the saved source manifest.
	# Only cabin meshes receive this local light; scenery/exterior are untouched.
	for item: Dictionary in source082_manifest.get("interior_lighting159", []):
		var lamp := OmniLight3D.new()
		lamp.name = str(item.name)
		lamp.position = _v3082(item.position_game_xyz)
		lamp.light_color = Color(float(item.color_rgb[0]), float(item.color_rgb[1]), float(item.color_rgb[2]))
		lamp.light_energy = float(item.energy)
		lamp.omni_range = float(item.range_m)
		lamp.omni_attenuation = float(item.attenuation)
		lamp.light_specular = float(item.specular)
		lamp.shadow_enabled = false
		lamp.light_cull_mask = _light_mask166(item) if _atr_active166() else CABIN_LIGHT_LAYER159
		lamp.set_meta("saved_source_light159", true)
		_root.add_child(lamp)
	_stats["source_interior_light_count159"] = source082_manifest.get("interior_lighting159", []).size()

static func _validate_cabin_lights159(manifest: Dictionary, reference: String) -> String:
	if reference in ["atr42_600","atr72_600f"] and int(manifest.get("refinement_stage",0))==166:return _validate_cabin_lights166(manifest,reference)
	var rows: Variant = manifest.get("interior_lighting159", [])
	if not rows is Array: return "invalid_cabin_lights159"
	if rows.is_empty(): return ""
	if not ((reference == "dhc6_400_wheels" and int(manifest.get("refinement_stage", 0)) in [159,160,161,162,163]) or ((reference == "dhc6_guardian_400" and int(manifest.get("refinement_stage",0))==164) or ("amphibian" in reference and int(manifest.get("refinement_stage",0))==165))) or rows.size() != 3: return "wrong_cabin_lights159_scope"
	var names: Dictionary = {}
	for row: Variant in rows:
		if not row is Dictionary or not _numbers082(row.get("position_game_xyz"), 3) or not _numbers082(row.get("color_rgb"), 3): return "invalid_cabin_light159_vectors"
		var position: Vector3 = _v3082(row.position_game_xyz)
		if int(manifest.get("refinement_stage",0)) in [163,164,165]:
			var body:Dictionary=manifest.physical_contract.get("body163",{})
			if not _numbers082(body.get("cabin_z_limits_m"),2):return "cabin_light163_missing_liner_bounds"
			var floor_y:float=float(body.get("floor_y_m",-1000.0))
			if absf(position.x)>.01 or position.y<floor_y+1.1 or position.y>floor_y+float(manifest.physical_contract.cabin_inner_height) or position.z<float(body.cabin_z_limits_m[0]) or position.z>float(body.cabin_z_limits_m[1]):return "cabin_light163_outside_liner"
		elif absf(position.x) > .01 or position.y < .6 or position.y > .84 or absf(position.z) > 2.8: return "cabin_light159_outside_liner"
		if row.get("groups") != ["cabin"] or row.get("shadow_enabled") != false: return "cabin_light159_mask_scope"
		for key: String in ["energy", "range_m", "attenuation", "specular"]:
			if not (row.get(key) is float or row.get(key) is int) or not is_finite(float(row[key])): return "invalid_cabin_light159_factor"
		if float(row.energy) < 0.0 or float(row.energy) > 1.0 or float(row.range_m) <= 0.0 or float(row.range_m) > 3.1 or float(row.attenuation) < 0.0 or float(row.attenuation) > 1.0 or float(row.specular) < 0.0 or float(row.specular) > 1.0: return "unbounded_cabin_light159_factor"
		for number in row.color_rgb:
			if float(number) < 0.0 or float(number) > 1.0: return "invalid_cabin_light159_color"
		var name: String = str(row.get("name", ""))
		if not name.begins_with("CabinFixture159_") or names.has(name): return "invalid_cabin_light159_name"
		names[name] = true
	return ""

func _real_dhc_sections() -> void:
	# Independent width/height stations retain the flat-sided utility cabin,
	# long baggage nose, high cockpit and rising rear fuselage of the DHC-6.
	_sections.assign([Vector4(-7.885,0.025,0.025,-0.13),Vector4(-7.84,0.13,0.12,-0.13),Vector4(-7.72,0.28,0.25,-0.10),Vector4(-7.43,0.44,0.36,-0.06),Vector4(-6.75,0.62,0.48,0.02),Vector4(-5.75,0.74,0.66,0.12),Vector4(-5.20,0.82,0.92,0.19),Vector4(-4.46,0.95,1.09,0.09),Vector4(-3.50,1.01,1.12,0.05),Vector4(-2.8,1.01,1.12,0.05),Vector4(2.9,1.01,1.10,0.06),Vector4(3.90,0.80,0.85,0.29),Vector4(5.10,0.57,0.57,0.55),Vector4(6.55,0.27,0.28,0.74),Vector4(7.885,0.025,0.025,0.84)])
	_window_centers.assign([-2.34,-1.38,-0.42,0.54,1.50,2.46])
	_door_center=2.25;_door_width=1.27;_door_height=1.42;_door_top=_body_floor+_door_height

func _real_atr_sections() -> void:
	var n:=-_length*0.5;var t:=_length*0.5
	# Same nose/tail shapes; the 72 adds real parallel cabin length and wing span.
	_sections.assign([Vector4(n,0.025,0.025,-0.27),Vector4(n+0.36,0.47,0.43,-0.15),Vector4(n+1.05,0.88,0.78,-0.02),Vector4(n+1.78,1.15,1.08,0.04),Vector4(n+2.64,1.35,1.34,0.04),Vector4(n+3.55,1.435,1.44,0.04),Vector4(n+4.7,1.435,1.44,0.04),Vector4(t-5.0,1.435,1.44,0.04),Vector4(t-3.55,1.10,1.11,0.27),Vector4(t-2.3,0.68,0.69,0.51),Vector4(t-0.75,0.23,0.26,0.70),Vector4(t,0.025,0.025,0.82)])
	if not _is_freighter:
		# Twelve passenger rows plus the forward service window in ATR's 48-seat view.
		for i in 13:_window_centers.append(n+6.0+float(i)*0.762)
	_door_center=n+4.72 if _is_freighter else t-4.93
	_door_width=2.95 if _is_freighter else 0.76
	_door_height=1.80 if _is_freighter else 1.75
	_door_top=_body_floor+_door_height

func _real_section(z: float) -> Vector3:
	z=clampf(z,_sections[0].x,_sections.back().x)
	for i in _sections.size()-1:
		var a:=_sections[i];var b:=_sections[i+1]
		if z>b.x:continue
		var w:=b.x-a.x;var t:=(z-a.x)/w;var value:=Vector3.ZERO
		for axis in [1,2,3]:
			var slope:float=(b[axis]-a[axis])/w
			var prior:float=slope if i==0 else (a[axis]-_sections[i-1][axis])/(a.x-_sections[i-1].x)
			var following:float=slope if i+2>=_sections.size() else (_sections[i+2][axis]-b[axis])/(_sections[i+2].x-b.x)
			var m0:=0.0 if prior*slope<=0.0 else 2.0*prior*slope/(prior+slope)
			var m1:=0.0 if following*slope<=0.0 else 2.0*following*slope/(following+slope)
			value[axis-1]=(2*t*t*t-3*t*t+1)*a[axis]+(t*t*t-2*t*t+t)*w*m0+(-2*t*t*t+3*t*t)*b[axis]+(t*t*t-t*t)*w*m1
		return value
	return Vector3(_sections.back().y,_sections.back().z,_sections.back().w)

func _real_exponent(z:float) -> float:
	if not _is_dhc:return 1.0
	return lerpf(1.0,0.79,smoothstep(-4.6,-3.6,z)*(1.0-smoothstep(2.9,4.1,z)))

func _real_skin(z: float,angle: float) -> Vector3:
	var v:=_real_section(z)
	var sx:=sin(angle);var sy:=cos(angle)
	# Gentle superellipse on the DHC cabin; round ATR pressure vessel.
	var exponent:=_real_exponent(z)
	var point:=Vector3(signf(sx)*pow(absf(sx),exponent)*v.x,signf(sy)*pow(absf(sy),exponent)*v.y+v.z,z)
	if _is_dhc and z> -6.20 and z< -3.47:
		point=_dhc_cockpit_shell(point,v)
	elif not _is_dhc and z> -_length*.5+.70 and z< -_length*.5+4.00:
		point=_atr_cockpit_shell(point,v)
	return point

func _dhc_cockpit_shell(point:Vector3,section:Vector3)->Vector3:
	# Photo-informed angular Series400 cockpit. Two forward planar windscreen
	# faces meet a painted roof and flat sidewalls; no glass wrapped over a loft.
	# Only the upper local shell changes. The datum/eye/contact envelope stays fixed.
	if point.y<=section.z-.16:return point
	var dx:=point.x;var dy:=point.y-section.z;var limit:=100.0
	if dy>.00001:limit=minf(limit,(1.14-section.z)/dy)
	if absf(dx)>.00001:limit=minf(limit,.93/absf(dx))
	var denom:=1.3272727*dy+.6060606*absf(dx)
	if denom>.00001:limit=minf(limit,(maxf(point.z,-5.40)+5.40-1.3272727*(section.z-.68))/denom)
	var fitted:=Vector3(dx*maxf(.01,limit),section.z+dy*maxf(.01,limit),point.z)
	var blend:=smoothstep(-6.20,-5.40,point.z)*(1.0-smoothstep(-3.78,-3.48,point.z))*smoothstep(section.z-.16,section.z,point.y)
	var sill:=lerpf(.69,.49,smoothstep(-4.50,-4.24,point.z))
	blend*=smoothstep(.15,sill-.025,fitted.y)
	return point.lerp(fitted,blend)

func _dhc_forward_pane_point(x:float,y:float)->Vector3:
	return Vector3(x,y,-5.40+1.3272727*(y-.68)+.6060606*absf(x))

func _atr_cockpit_shell(point:Vector3,section:Vector3)->Vector3:
	# OEM -600 exterior and cockpit photographs show two forward trapezoids
	# plus two separate side panes per side, with a substantial opaque header.
	if point.y<=section.z-.16:return point
	var nose:=-_length*.5;var dx:=point.x;var dy:=point.y-section.z;var limit:=100.0
	if dy>.00001:limit=minf(limit,(1.37-section.z)/dy)
	if absf(dx)>.00001:limit=minf(limit,1.22/absf(dx))
	var denom:=dy+.50*absf(dx)
	if denom>.00001:limit=minf(limit,(maxf(point.z,nose+1.45)-(nose+1.45)-(section.z-.75))/denom)
	var fitted:=Vector3(dx*maxf(.01,limit),section.z+dy*maxf(.01,limit),point.z)
	var blend:=smoothstep(nose+.70,nose+1.45,point.z)*(1-smoothstep(nose+3.40,nose+4.00,point.z))*smoothstep(section.z-.16,section.z,point.y)
	var sill:=lerpf(.75,.71,smoothstep(nose+2.30,nose+2.54,point.z))
	# Round only the opaque front/side cheek join. The glazing and its opaque
	# posts keep the exact planes above the sill.
	if absf(dx)>.00001 and denom>.00001 and fitted.y<sill-.02:
		var side_limit:=1.22/absf(dx);var front_limit:=(maxf(point.z,nose+1.45)-(nose+1.45)-(section.z-.75))/denom
		var h:=maxf(.12-absf(side_limit-front_limit),0)/.12;var rounded_limit:=minf(side_limit,front_limit)-h*h*.12*.25
		var rounded:=Vector3(dx*rounded_limit,section.z+dy*rounded_limit,point.z)
		fitted=fitted.lerp(rounded,1-smoothstep(sill-.14,sill-.02,fitted.y))
	blend*=smoothstep(.15,sill-.025,fitted.y)
	return point.lerp(fitted,blend)

func _atr_forward_pane_point(x:float,y:float)->Vector3:
	return Vector3(x,y,-_length*.5+1.45+(y-.75)+.50*absf(x))

func _cockpit_header_z() -> float:
	return -4.65 if _is_dhc else -_length*0.5+2.65

func _cockpit_glazing_top(z:float) -> float:
	if _is_dhc:return 1.105 if z< -4.30 else 1.03
	# Forward windscreen reaches its real transverse roof header. A constant
	# horizontal cutoff on the curved nose made an opaque cap hang ahead of the
	# pilot; retain the same shell, but let glazing meet the header arc.
	if z<=_cockpit_header_z():
		var section:=_real_section(z)
		return section.y+section.z+0.001
	return 1.04 if _is_dhc else 1.20

func _cockpit_glazing_bottom(z:float)->float:
	if _is_dhc:return .69 if z< -4.30 else .49
	var front:=-_length*.5+1.30;var section:=_real_section(front)
	# OEM port-side photograph: shallow six-pane band and sloped forward sill,
	# not a deep rectangular glass apron. Local ordinates are authored fits.
	return lerpf(section.y+section.z-.018,.60,clampf(inverse_lerp(front,_cockpit_header_z(),z),0,1))

func _real_window(z: float, angle: float) -> bool:
	var v:=_real_skin(z,angle)
	var cockpit_min:=-5.60 if _is_dhc else -_length*0.5+1.30
	var cockpit_max:=-3.69 if _is_dhc else -_length*0.5+3.24
	# Glazing belongs to the actual nose shell, not a bubble placed above it.
	if z>cockpit_min and z<cockpit_max:
		if _is_dhc:
			var plane_z:float=-5.40+1.3272727*(v.y-.68)+.6060606*absf(v.x)
			var front:bool=absf(z-plane_z)<.0008 and absf(v.x)>.035 and absf(v.x)<.72 and v.y>.69 and v.y<1.105
			var side:bool=absf(absf(v.x)-.93)<.0008 and z> -4.24 and z< -3.86 and v.y>.49 and v.y<1.03
			if front or side:return true
		else:
			var plane_z:float=-_length*.5+1.45+(v.y-.75)+.50*absf(v.x)
			var front:bool=absf(z-plane_z)<.0008 and absf(v.x)>.045 and absf(v.x)<.90 and v.y>.75 and v.y<1.20
			var local_z:float=z+_length*.5
			var side:bool=absf(absf(v.x)-1.22)<.0008 and ((local_z>2.54 and local_z<2.84) or (local_z>2.89 and local_z<3.23)) and v.y>.71 and v.y<1.19
			if front or side:return true
	if absf(sin(angle))<0.88:return false
	for center in _window_centers:
		if absf(z-center)<(0.245 if _is_dhc else 0.205) and absf(v.y-0.39)<_real_window_halfheight(z,center):return true
	return false

func _real_door_hole(z: float,angle: float) -> bool:
	var p:=_real_skin(z,angle)
	if sin(angle)>= -0.65:return false
	if z>_door_center-_door_width*0.5 and z<_door_center+_door_width*0.5 and p.y>_body_floor and p.y<_door_top:return true
	return _is_freighter and absf(z-(_length*0.5-5.00))<0.42 and p.y>_body_floor and p.y<0.88

func _real_window_halfheight(z:float,center:float) -> float:
	var half_width:=0.245 if _is_dhc else 0.205
	var half_height:=0.26 if _is_dhc else 0.295
	var corner:=0.085
	var x:=absf(z-center)
	if x>half_width+0.0001:return 0.0
	if x<half_width-corner:return half_height
	return half_height-corner+sqrt(maxf(0.0,corner*corner-pow(x-(half_width-corner),2)))

func _real_boundary_y(key:String,z:float,window_center:float,interval_z:float=NAN) -> float:
	var section:=_real_section(z)
	var value:=0.0
	if key.begins_with("base_"):return section.z+section.y*cos(PI*float(key.trim_prefix("base_"))/16.0)
	match key:
		"bottom":return _real_skin(z,PI).y
		"top":return _real_skin(z,0).y
		"stripe_low":value=-0.10
		"stripe_high":value=0.09
		"cockpit_low":value=_cockpit_glazing_bottom(z)
		"cockpit_high":value=_cockpit_glazing_top(z) if _is_dhc else section.y+section.z+.001 if (z if is_nan(interval_z) else interval_z)<=_cockpit_header_z() else 1.20
		"dhc_front_low":value=.69
		"dhc_front_high":value=1.105
		"dhc_front_inner":value=(z+5.40-.6060606*.035)/1.3272727+.68
		"dhc_front_side":value=(z+5.40-.6060606*.93)/1.3272727+.68
		"dhc_front_outer":value=(z+5.40-.6060606*.72)/1.3272727+.68
		"dhc_side_low":value=.49
		"dhc_side_high":value=1.03
		"atr_front_low":value=.75
		"atr_front_high":value=1.20
		"atr_front_inner":value=(z+_length*.5-1.45-.50*.045)+.75
		"atr_front_side":value=(z+_length*.5-1.45-.50*1.22)+.75
		"atr_front_outer":value=(z+_length*.5-1.45-.50*.90)+.75
		"atr_side_low":value=.71
		"atr_side_high":value=1.19
		"window_low":value=0.39-_real_window_halfheight(z,window_center)
		"window_high":value=0.39+_real_window_halfheight(z,window_center)
		"door_low":value=_body_floor
		"door_high":value=_door_top
		"aft_high":value=0.88
	return clampf(value,_real_skin(z,PI).y,_real_skin(z,0).y)

func _real_y_angle(z:float,y:float) -> float:
	if y>=_real_skin(z,0).y-.000001:return 0.0
	if y<=_real_skin(z,PI).y+.000001:return PI
	if (_is_dhc and z> -6.20 and z< -3.47) or (not _is_dhc and z> -_length*.5+.70 and z< -_length*.5+4.00):
		var low:=0.0;var high:=PI
		for i in 24:
			var middle:float=(low+high)*.5
			if _real_skin(z,middle).y>y:low=middle
			else:high=middle
		return (low+high)*.5
	var section:=_real_section(z)
	var exponent:=_real_exponent(z)
	var q:=clampf((y-section.z)/section.y,-1.0,1.0)
	return acos(signf(q)*pow(absf(q),1.0/exponent))

func _civil_planar_normal(points:Array[Vector3],side:float)->Vector3:
	var base:float=-5.40 if _is_dhc else -_length*.5+1.45;var roof:float=1.14 if _is_dhc else 1.37;var ybase:float=.68 if _is_dhc else .75;var ay:float=1.3272727 if _is_dhc else 1;var ax:float=.6060606 if _is_dhc else .5;var sx:float=.93 if _is_dhc else 1.22
	var front:=true;var upper:=true;var lateral:=true
	for p in points:
		if p.z<base or p.z>base+2.15:return Vector3.ZERO
		front=front and absf(p.z-base-ay*(p.y-ybase)-ax*absf(p.x))<.00015
		upper=upper and absf(p.y-roof)<.00015
		lateral=lateral and absf(absf(p.x)-sx)<.00015
	if upper:return Vector3.UP
	if front:return Vector3(ax*side,ay,-1).normalized()
	if lateral:return Vector3(side,0,0)
	return Vector3.ZERO

func _civil_boundary_angle(key:String,z:float,center:float,mid:float=NAN)->float:
	if key in ["roof_front"]:
		var base:float=-5.40 if _is_dhc else -_length*.5+1.45;var roof:float=1.14 if _is_dhc else 1.37;var ybase:float=.68 if _is_dhc else .75;var ay:float=1.3272727 if _is_dhc else 1;var ax:float=.6060606 if _is_dhc else .5;var sx:float=.93 if _is_dhc else 1.22
		var x:float=sx if key=="roof_side" else clampf((z-base-ay*(roof-ybase))/ax,0,sx)
		return _civil_ray_angle(x,roof,z)
	var angle:=_real_y_angle(z,_real_boundary_y(key,z,center,mid))
	var low_z:float=-5.60 if _is_dhc else -_length*.5+1.30;var high_z:float=-3.69 if _is_dhc else -_length*.5+3.24
	if key!="top" and z>=low_z-.00001 and z<=high_z+.00001:angle=maxf(angle,_civil_boundary_angle("roof_front",z,center,mid))
	return angle

func _civil_ray_angle(x:float,y:float,z:float)->float:
	var sec:=_real_section(z);var e:=_real_exponent(z)
	return atan2(pow(absf(x)/maxf(.00001,sec.x),1/e),signf(y-sec.z)*pow(absf(y-sec.z)/maxf(.00001,sec.y),1/e))
func _civil_ring_grid(z:float)->Array[float]:
	var values:Array[float]=[]
	for i in 33:values.append(PI*float(i)/32)
	var keys:Array[String]=["top","bottom","stripe_low","stripe_high"]
	if absf(z-_door_center)<=_door_width*.5+.00001:keys.append_array(["door_low","door_high"])
	if _is_freighter and absf(z-(_length*.5-5.00))<=.42001:keys.append_array(["door_low","aft_high"])
	if (z>=-5.60001 and z<=-3.68999) if _is_dhc else (z>=-_length*.5+1.29999 and z<=-_length*.5+3.24001):keys.append_array(["dhc_front_low","dhc_front_high","dhc_front_inner","dhc_front_outer","dhc_front_side","dhc_side_low","dhc_side_high"] if _is_dhc else ["atr_front_low","atr_front_high","atr_front_inner","atr_front_outer","atr_front_side","atr_side_low","atr_side_high"])
	for key in keys:values.append(_real_y_angle(z,_real_boundary_y(key,z,1000)))
	for w in _window_centers:
		if absf(z-w)<(.245 if _is_dhc else .205)+.00001:
			for key in ["window_low","window_high"]:values.append(_real_y_angle(z,_real_boundary_y(key,z,w)))
	var base:float=-5.40 if _is_dhc else -_length*.5+1.45;var roof:float=1.14 if _is_dhc else 1.37;var ybase:float=.68 if _is_dhc else .75;var ay:float=1.3272727 if _is_dhc else 1;var ax:float=.6060606 if _is_dhc else .5;var sx:float=.93 if _is_dhc else 1.22
	if z>base and z<base+2.5:
		values.append(_civil_ray_angle(sx,roof,z))
		values.append(_civil_ray_angle(clampf((z-base-ay*(roof-ybase))/ax,0,sx),roof,z))
	return CIVIL_TOPOLOGY.sorted_unique(values)

func _real_fuselage() -> void:
	# Build strips whose vertices lie exactly on glazing, door and paint edges.
	# A rectangular classification grid makes visibly jagged windows regardless
	# of overall polygon count, so feature boundaries are part of the topology.
	var shell:=SurfaceTool.new();shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim:=SurfaceTool.new();trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass:=SurfaceTool.new();glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[float]=[]
	var nose:=-_length*0.5
	for i in ceili(_length/0.14)+1:rings.append(minf(_length*0.5,nose+float(i)*0.14))
	for v in _sections:rings.append(v.x)
	if _is_dhc:
		for z in [-6.20,-5.40,-4.30,-4.24,-3.86,-3.78,-3.48]:rings.append(z)
		for x in [.035,.72,.93]:
			for y in [.69,1.105]:rings.append(_dhc_forward_pane_point(x,y).z)
	if not _is_dhc:
		for z in [.70,1.45,2.54,2.84,2.89,3.23,3.24,3.40,4.00]:rings.append(nose+z)
		for x in [.045,.90,1.22]:
			for y in [.75,1.20]:rings.append(_atr_forward_pane_point(x,y).z)
	if _is_dhc:
		for x in [.035,.72,.93]:
			for yy in [-.10,.09,.39,.49,.69,1.03,1.105,_body_floor,_door_top]:
				var zz:=_dhc_forward_pane_point(x,yy).z
				if zz> -5.60 and zz< -3.69:rings.append(zz)
	else:
		for x in [.045,.90,1.22]:
			for yy in [-.10,.09,.39,.71,.75,1.19,1.20,_body_floor,_door_top]:
				var zz:=_atr_forward_pane_point(x,yy).z
				if zz>nose+1.30 and zz<nose+3.24:rings.append(zz)
	for z in [_door_center-_door_width*0.5,_door_center+_door_width*0.5,-5.60 if _is_dhc else nose+1.30,-3.69 if _is_dhc else nose+3.24,_cockpit_header_z(),-4.45,3.8]:
		if z>nose and z< -nose:rings.append(z)
	if _is_freighter:
		rings.append(_length*0.5-5.42);rings.append(_length*0.5-4.58)
	var hw:=0.245 if _is_dhc else 0.205
	for center in _window_centers:
		for x in [-hw,-hw+0.025,-hw+0.06,-hw+0.085,0.0,hw-0.085,hw-0.06,hw-0.025,hw]:rings.append(center+x)
	rings.sort()
	var ring_grids:Dictionary={}
	for z in rings:ring_grids[z]=_civil_ring_grid(z)
	for i in rings.size()-1:
		var za:=rings[i];var zb:=rings[i+1];var zm:=(za+zb)*0.5
		if zb-za<0.00001:continue
		var keys:Array[String]=["bottom","top","stripe_low","stripe_high"]
		# Feature-height strips are subdivided in angle below. Extra base-angle
		# keys can change order across a strip and fold roof triangles inward.
		var center:=1000.0
		for w in _window_centers:
			if absf(zm-w)<hw:center=w;keys.append("window_low");keys.append("window_high");break
		if _is_dhc and zm> -5.60 and zm< -3.69:
			keys.append_array(["dhc_front_low","dhc_front_high","dhc_front_inner","dhc_front_outer","dhc_front_side","roof_front"])
			if zm> -4.24 and zm< -3.86:keys.append_array(["dhc_side_low","dhc_side_high"])
		if not _is_dhc and zm>nose+1.30 and zm<nose+3.24:
			keys.append_array(["atr_front_low","atr_front_high","atr_front_inner","atr_front_outer","atr_front_side","atr_side_low","atr_side_high","roof_front"])
		if absf(zm-_door_center)<_door_width*0.5:keys.append("door_low");keys.append("door_high")
		if _is_freighter and absf(zm-(_length*0.5-5.00))<0.42:keys.append("door_low");keys.append("aft_high")
		keys.sort_custom(func(a:String,b:String)->bool:
			var aa:=_civil_boundary_angle(a,zm,center);var bb:=_civil_boundary_angle(b,zm,center)
			if absf(aa-bb)>.000001:return aa<bb
			return _civil_boundary_angle(a,za,center)+_civil_boundary_angle(a,zb,center)<_civil_boundary_angle(b,za,center)+_civil_boundary_angle(b,zb,center))
		for k in keys.size()-1:
			var aa0:=_civil_boundary_angle(keys[k],za,center,zm);var aa1:=_civil_boundary_angle(keys[k+1],za,center,zm)
			var ab0:=_civil_boundary_angle(keys[k],zb,center,zm);var ab1:=_civil_boundary_angle(keys[k+1],zb,center,zm)
			for side in [1.0,-1.0]:
				for triangle:Array in CIVIL_TOPOLOGY.strip(za,zb,aa0,aa1,ab0,ab1,ring_grids[za],ring_grids[zb]):
					var az:float=(triangle[0].x+triangle[1].x+triangle[2].x)/3;var am:float=(triangle[0].y+triangle[1].y+triangle[2].y)/3*side
					if _real_door_hole(az,am):continue
					var opening:=_real_window(az,am);var p:=_real_skin(az,am)
					var target:=glass if opening else trim if p.y>-.10 and p.y<.09 else shell
					var points:Array[Vector3]=[]
					for pair:Vector2 in triangle:points.append(_real_skin(pair.x,pair.y*side))
					var flat_normal:=_civil_planar_normal(points,side)
					for index in ([0,1,2] if side>0 else [0,2,1]):
						var pair:Vector2=triangle[index];pair.y*=side
						var tangent:=_real_skin(pair.x,pair.y+.002)-_real_skin(pair.x,pair.y-.002)
						var axial:=_real_skin(minf(_length*.5,pair.x+.002),pair.y)-_real_skin(maxf(-_length*.5,pair.x-.002),pair.y)
						target.set_normal(flat_normal if flat_normal!=Vector3.ZERO else axial.cross(tangent).normalized());target.add_vertex(_real_skin(pair.x,pair.y))
	var fuselage:=_component("fuselage")
	_surface(fuselage,shell,"paint");_surface(fuselage,trim,"accent");_surface(_glazing,glass,"glass")
	var windscreen_z:=-5.60 if _is_dhc else -_length*0.5+1.30
	var header_z:=_cockpit_header_z()
	var header_section:=_real_section(header_z)
	# The central post joins the actual sill and transverse roof; parked wipers
	# lie along the lower windscreen rather than floating at pilot eye height.
	if _is_dhc:_strut(_interior,_dhc_forward_pane_point(0,.69),_dhc_forward_pane_point(0,1.105),.010,"civil_seal")
	else:_strut(_interior,_atr_forward_pane_point(0,.75),_atr_forward_pane_point(0,1.20),.014,"civil_seal")
	for side in [-1.0,1.0]:
		if _is_dhc:_strut(_interior,_dhc_forward_pane_point(side*.08,.705),_dhc_forward_pane_point(side*.55,.705),.007,"civil_seal")
		else:_strut(_interior,_atr_forward_pane_point(side*.10,.77),_atr_forward_pane_point(side*.73,.77),.008,"civil_seal")

func _wing(parent:Node3D,side:float,span:float,y:float,root_z:float,chord:float,sweep:float,taper:float,dihedral:float) -> void:
	# Build an actual moving flap section; no fixed trailing-wing slab remains
	# behind the deflected flap and every edge follows the tapered airfoil.
	var g:={"span":span,"y":y,"z":root_z,"chord":chord,"sweep":sweep,"taper":taper,"rise":dihedral}
	var body:=SurfaceTool.new();body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moving:=SurfaceTool.new();moving.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flap:=Node3D.new();flap.name="AirfoilTrailingFlap";flap.position=(_wing_point(g,side,0.16,0.78,0)+_wing_point(g,side,0.60,0.78,0))*0.5;parent.add_child(flap);_flaps.append(flap)
	var ts:Array[float]=[0.0,0.08,0.16,0.28,0.40,0.50,0.60,0.72,0.86,1.0]
	var us:Array[float]=[0.78]
	for j in 29:us.append((1.0-cos(float(j)/28.0*PI))*0.5)
	us.sort()
	for i in ts.size()-1:
		for j in us.size()-1:
			var is_flap:bool=(ts[i]+ts[i+1])*0.5>0.16 and (ts[i]+ts[i+1])*0.5<0.60 and (us[j]+us[j+1])*0.5>0.78
			var target:=moving if is_flap else body
			for upper in [-1.0,1.0]:
				var points:Array[Vector3]=[];var normals:Array[Vector3]=[]
				for pair in [Vector2(ts[i],us[j]),Vector2(ts[i+1],us[j]),Vector2(ts[i+1],us[j+1]),Vector2(ts[i],us[j+1])]:
					var t:float=pair.x;var u:float=pair.y
					points.append(_wing_point(g,side,t,u,upper)-(flap.position if is_flap else Vector3.ZERO))
					var dt:=_wing_point(g,side,minf(1,t+0.001),u,upper)-_wing_point(g,side,maxf(0,t-0.001),u,upper)
					var du:=_wing_point(g,side,t,minf(1,u+0.001),upper)-_wing_point(g,side,t,maxf(0,u-0.001),upper)
					normals.append((du.cross(dt)*side*upper).normalized())
				for index in ([0,1,2,0,2,3] if side*upper>0 else [0,2,1,0,3,2]):target.set_normal(normals[index]);target.add_vertex(points[index])
	# Closed tips, moving-flap end ribs and hinge faces.
	for j in us.size()-1:
		_quad(body,_wing_point(g,side,1,us[j],1),_wing_point(g,side,1,us[j],-1),_wing_point(g,side,1,us[j+1],-1),_wing_point(g,side,1,us[j+1],1))
		if us[j]>=0.78:
			for t in [0.16,0.60]:
				var a:=_wing_point(g,side,t,us[j],1);var b:=_wing_point(g,side,t,us[j],-1);var c:=_wing_point(g,side,t,us[j+1],-1);var d:=_wing_point(g,side,t,us[j+1],1)
				_quad(body,a,b,c,d);_quad(moving,a-flap.position,b-flap.position,c-flap.position,d-flap.position)
	for i in ts.size()-1:
		if ts[i]>=0.16 and ts[i+1]<=0.60:
			var a:=_wing_point(g,side,ts[i],0.78,1);var b:=_wing_point(g,side,ts[i],0.78,-1);var c:=_wing_point(g,side,ts[i+1],0.78,-1);var d:=_wing_point(g,side,ts[i+1],0.78,1)
			_quad(body,a,b,c,d);_quad(moving,a-flap.position,b-flap.position,c-flap.position,d-flap.position)
	_surface(parent,body,"paint");_surface(flap,moving,"paint")
	# Thin boot follows the existing airfoil rather than a rectangular slab.
	var boot:=SurfaceTool.new();boot.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for upper in [-1.0,1.0]:
			var ta:=float(i)/20;var tb:=float(i+1)/20;var us_boot:Array[float]=[.001,.016,.040,.080]
			for j in us_boot.size()-1:
				var a:=_wing_point(g,side,ta,us_boot[j],upper)+Vector3(0,upper*.002,0);var b:=_wing_point(g,side,tb,us_boot[j],upper)+Vector3(0,upper*.002,0)
				var c:=_wing_point(g,side,tb,us_boot[j+1],upper)+Vector3(0,upper*.002,0);var d:=_wing_point(g,side,ta,us_boot[j+1],upper)+Vector3(0,upper*.002,0)
				_quad(boot,a,b,c,d)
	_surface(parent,boot,"civil_boot")
	# Continue the authored root airfoil into the center section. High wings do
	# not carry the former oversized ellipsoid fairing; existing outer wing and
	# flap vertices/hinges are untouched.
	var root_bridge:=SurfaceTool.new();root_bridge.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in us.size()-1:
		for upper in [-1.0,1.0]:
			var a:=_wing_point(g,side,0,us[j],upper);var d:=_wing_point(g,side,0,us[j+1],upper)
			var b:=Vector3(0,a.y,a.z);var c:=Vector3(0,d.y,d.z)
			if side*upper>0:_quad(root_bridge,a,b,c,d)
			else:_quad(root_bridge,a,d,c,b)
	_surface(parent,root_bridge,"civil_fairing")
	for ends in [Vector2(0.16,0.60),Vector2(0.68,0.96)]:
		var u:=0.78 if ends.x<0.2 else 0.82
		_strut(parent,_wing_point(g,side,ends.x,u,1)+Vector3(0,0.007,0),_wing_point(g,side,ends.y,u,1)+Vector3(0,0.007,0),0.006,"dark")

func _real_wings_and_tail() -> void:
	var z:=float(_model_contract.wing_z);var y:=float(_model_contract.wing_y)
	for side in [-1.0,1.0]:
		var wing:=_component("wing_left" if side<0 else "wing_right")
		_wing(wing,side,_span,y,z,2.16 if _is_dhc else 2.95 if _is_freighter else 2.82,0.22 if _is_dhc else 0.56,0.91 if _is_dhc else 0.60,0.17)
		if _is_dhc:
			_strut(wing,Vector3(side*0.90,-0.65,0.06),Vector3(side*4.44,1.17,-1.18),0.068,"paint")
			_strut(wing,Vector3(side*0.91,-0.65,0.15),Vector3(side*4.44,1.17,-0.37),0.047,"paint")
	var fin:=_component("tail_vertical");var tail:=_component("tail_horizontal")
	var tip_y:=3.99 if _is_dhc else 5.53 if _is_freighter else 5.47
	var tz:=6.0 if _is_dhc else _length*0.405
	_panel(fin,[Vector3(0,0.76,tz-1.79),Vector3(0,tip_y,tz+0.05),Vector3(0,tip_y,tz+1.18),Vector3(0,0.87,_length*0.5-0.08)],Vector3(0.14,0,0),"accent")
	var ty:=1.83 if _is_dhc else tip_y-0.25
	var half:=float(_model_contract.horizontal_tail_span_m)*0.5
	for side in [-1.0,1.0]:
		_panel(tail,[Vector3(side*0.10,ty,tz-0.86),Vector3(side*half,ty+0.05,tz-0.24),Vector3(side*half,ty+0.05,tz+0.61),Vector3(side*0.10,ty,tz+1.03)],Vector3(0,0.085,0),"paint")
		_strut(tail,Vector3(side*0.15,ty+0.047,tz+0.60),Vector3(side*(half-0.08),ty+0.10,tz+0.35),0.010,"dark")
		if _is_amphibian:
			# Float installation's finlets are shown in DHC's float reference photograph.
			_panel(tail,[Vector3(side*2.52,ty-0.40,tz-0.18),Vector3(side*2.52,ty+0.46,tz-0.34),Vector3(side*2.52,ty+0.46,tz+0.10),Vector3(side*2.52,ty-0.40,tz+0.25)],Vector3(0.065,0,0),"accent")

func _real_engines() -> void:
	for i in 2:
		var side:=-1.0 if i==0 else 1.0
		var x:=side*float(_model_contract.engine_x);var z:=float(_model_contract.engine_z)
		var part:=_component("engine_%d"%i)
		part.position.y=0.0 if _is_dhc else -0.22
		var length:=2.65 if _is_dhc else 3.50;var diameter:=0.91 if _is_dhc else 1.12
		_sphere(part,Vector3(x,0.87,z+length*0.47),Vector3(diameter,diameter,length),"paint")
		_cylinder(part,Vector3(x,0.87,z+0.24),Vector3(diameter*0.75,0.30,diameter*0.75),"metal",Vector3(PI/2,0,0))
		_sphere(part,Vector3(x,0.56,z+0.05),Vector3(diameter*0.59,diameter*0.40,0.14),"dark")
		_cylinder(part,Vector3(x+side*diameter*0.48,0.80,z+0.82),Vector3(0.25,0.40,0.25),"metal",Vector3(0,0,PI/2))
		_cylinder(part,Vector3(x+side*diameter*0.68,0.80,z+0.82),Vector3(0.19,0.025,0.19),"dark",Vector3(0,0,PI/2))
		var prop:=Node3D.new();prop.name="HartzellThreeBlade" if _is_dhc else "HamiltonSixBlade";prop.position=Vector3(x,0.90,z-0.11);part.add_child(prop);_propellers.append(prop)
		_build_propeller_blades(prop,float(_model_contract.propeller_diameter)*0.5,int(_model_contract.propeller_blades))
		_mesh(prop,CIVIL_FINISH.spinner_mesh(),Vector3(0,0,-.10),Vector3(.38,.38,.64),"civil_chrome")

func _real_landing_gear() -> void:
	var h:=float(_model_contract.gear_height)
	for i in 3:
		var side:=-1.0 if i==0 else 1.0 if i==1 else 0.0
		var gear:=_component("gear_left" if i==0 else "gear_right" if i==1 else "gear_nose")
		gear.set_meta("gear_origin",Vector3.ZERO);_gear.append(gear)
		var z:=float(_model_contract.gear_nose_z) if i==2 else float(_model_contract.gear_main_z)
		var xs:Array=[-float(_model_contract.gear_track),float(_model_contract.gear_track)] if _is_amphibian and i==2 else [side*float(_model_contract.gear_track)]
		var wr:=0.21 if _is_amphibian and i==2 else 0.25 if _is_amphibian else 0.29 if i==2 else 0.40
		for x in xs:
			var assembly:=gear
			if _is_amphibian and i==2:
				assembly=Node3D.new();assembly.name="FloatNoseLeft" if x<0 else "FloatNoseRight";assembly.set_meta("float_component","float_left" if x<0 else "float_right");gear.add_child(assembly)
			elif _is_amphibian:gear.set_meta("float_component","float_left" if side<0 else "float_right")
			var axle:=Vector3(x,-h+wr,z)
			var attach:=Vector3(x*0.50,-0.56,z-0.15) if _is_dhc and not _is_amphibian else Vector3(x,-1.72 if _is_amphibian else -0.66,z)
			_strut(assembly,attach,axle,0.075,"metal")
			if _is_dhc and i<2 and not _is_amphibian:_strut(gear,Vector3(side*0.64,-0.62,z+0.70),axle,0.062,"paint")
			var offsets:Array=[-0.145,0.145] if _is_amphibian and i<2 else [0.0] if _is_dhc else [-0.18,0.18]
			for offset in offsets:
				var tyre:=Node3D.new();tyre.name="WheelTyre_%d"%assembly.get_child_count();tyre.position=axle+Vector3(offset,0,0);assembly.add_child(tyre)
				_cylinder(tyre,Vector3.ZERO,Vector3(wr*2,0.22,wr*2),"rubber",Vector3(0,0,PI/2))
				for face in [-1.0,1.0]:_cylinder(tyre,Vector3(face*0.119,0,0),Vector3(wr*1.13,0.026,wr*1.13),"metal",Vector3(0,0,PI/2))
		if not _is_dhc and i<2:
			var fairing:=Node3D.new();fairing.name="MainWheelFairingLeft" if side<0 else "MainWheelFairingRight";_parts.fuselage.add_child(fairing)
			_sphere(fairing,Vector3(side*1.31,-1.30,z-0.50),Vector3(1.35,0.82,4.10),"paint")
			_box(gear,Vector3(side*1.64,-1.14,z),Vector3(0.06,0.76,1.13),"paint")

func _real_floats() -> void:
	for side in [-1.0,1.0]:
		var x:float=side*float(_model_contract.gear_track)
		var float_part:=_component("float_left" if side<0 else "float_right")
		var hull:=Node3D.new();hull.name="FloatHullLeft" if side<0 else "FloatHullRight";float_part.add_child(hull)
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# V-bottom with a physical step; same pontoons on both range configurations.
		var stations:Array[Vector3]=[]
		for station in FLOAT_HULL_STATIONS:stations.append(Vector3(float(station[0]),float(station[1]),float(station[2])))
		for i in stations.size()-1:
			var a:=stations[i];var b:=stations[i+1]
			var va:Array[Vector3]=[Vector3(x-a.y,FLOAT_DECK_Y,a.x),Vector3(x+a.y,FLOAT_DECK_Y,a.x),Vector3(x+a.y*FLOAT_CHINE_WIDTH_FRACTION,a.z+FLOAT_CHINE_RISE_M,a.x),Vector3(x,a.z,a.x),Vector3(x-a.y*FLOAT_CHINE_WIDTH_FRACTION,a.z+FLOAT_CHINE_RISE_M,a.x)]
			var vb:Array[Vector3]=[Vector3(x-b.y,FLOAT_DECK_Y,b.x),Vector3(x+b.y,FLOAT_DECK_Y,b.x),Vector3(x+b.y*FLOAT_CHINE_WIDTH_FRACTION,b.z+FLOAT_CHINE_RISE_M,b.x),Vector3(x,b.z,b.x),Vector3(x-b.y*FLOAT_CHINE_WIDTH_FRACTION,b.z+FLOAT_CHINE_RISE_M,b.x)]
			for j in 5:_quad(st,va[j],va[(j+1)%5],vb[(j+1)%5],vb[j])
		_surface(hull,st,"paint")
		for z in [-1.48,1.49]:
			_strut(float_part,Vector3(side*0.73,-0.63,z),Vector3(x,FLOAT_DECK_Y,z),0.073,"metal")
			_strut(float_part,Vector3(side*0.75,-0.63,z+0.4),Vector3(x,FLOAT_DECK_Y,z-0.6),0.046,"metal")
		for step in 3:_box(float_part,Vector3(x*0.79,-0.85-float(step)*0.21,2.35),Vector3(0.40,0.035,0.24),"metal")
		_panel(float_part,[Vector3(x,-1.65,4.14),Vector3(x,-2.07,4.23),Vector3(x,-2.09,4.51),Vector3(x,-1.65,4.43)],Vector3(0.055,0,0),"metal")

func _real_side_x(y:float,z:float) -> float:
	if (_is_dhc and z> -6.20 and z< -3.47) or (not _is_dhc and z> -_length*.5+.70 and z< -_length*.5+4.00):return -absf(_real_skin(z,_real_y_angle(z,y)).x)
	var section:=_real_section(z)
	var exponent:=_real_exponent(z)
	var normalized:=clampf(absf((y-section.z)/section.y),0.0,1.0)
	return -section.x*pow(maxf(0.0,1.0-pow(normalized,2.0/exponent)),exponent*0.5)

func _real_doors() -> void:
	var door:=Node3D.new();door.name="ForwardCargoDoor" if _is_freighter else "CabinDoor"
	var hinge:=Vector3(_real_side_x(_door_top,_door_center),_door_top,_door_center) if _is_freighter else Vector3(-_radius,_body_floor,_door_center-_door_width*0.5)
	door.position=hinge;door.set_meta("closed_position",hinge);_root.add_child(door);_door_nodes.append(door)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides:=24
	for i in sides:
		var ya:=lerpf(_body_floor,_door_top,float(i)/sides);var yb:=lerpf(_body_floor,_door_top,float(i+1)/sides)
		for j in 12:
			var za:=_door_center-_door_width*0.5+_door_width*float(j)/12;var zb:=_door_center-_door_width*0.5+_door_width*float(j+1)/12
			var xx:=_real_side_x(ya,za)
			var xx2:=_real_side_x(yb,za)
			_quad(st,Vector3(xx,ya,za)-hinge,Vector3(xx2,yb,za)-hinge,Vector3(_real_side_x(yb,zb),yb,zb)-hinge,Vector3(_real_side_x(ya,zb),ya,zb)-hinge)
	_surface(door,st,"paint")
	_box(door,Vector3(-_radius-0.025,_body_floor+0.62,_door_center+_door_width*0.34)-hinge,Vector3(0.025,0.055,0.19),"metal")
	if _is_dhc:_box(door,Vector3(-_radius-0.014,0.39,_door_center+0.21)-hinge,Vector3(0.012,0.42,0.39),"glass")
	# Door seams remain geometric, not unexplained black rectangular slabs.
	for z in [_door_center-_door_width*0.5,_door_center+_door_width*0.5]:_strut(_parts.fuselage,Vector3(-_radius*0.90,_body_floor,z),Vector3(-_radius*0.87,_door_top,z),0.012,"dark")
	if _is_freighter:
		# The aft upper-hinged service door is separate from the 2.95 m forward door.
		var rear:=Node3D.new();rear.name="AftUpperHingedServiceDoor";rear.position=Vector3(_real_side_x(0.88,_length*0.5-5.00),0.88,_length*0.5-5.00);_root.add_child(rear);_door_nodes.append(rear)
		var aft:=SurfaceTool.new();aft.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 20:
			var ya:=lerpf(_body_floor,0.88,float(i)/20);var yb:=lerpf(_body_floor,0.88,float(i+1)/20)
			var za:=rear.position.z-0.42;var zb:=rear.position.z+0.42
			_quad(aft,Vector3(_real_side_x(ya,za),ya,za)-rear.position,Vector3(_real_side_x(yb,za),yb,za)-rear.position,Vector3(_real_side_x(yb,zb),yb,zb)-rear.position,Vector3(_real_side_x(ya,zb),ya,zb)-rear.position)
		_surface(rear,aft,"paint")
		for z in [-0.44,0.44]:_strut(rear,Vector3(-0.022,0,z),Vector3(-0.022,-1.72,z),0.012,"dark")

	if _is_dhc:
		_real_door_outline(1.0,2.29,0.76,-0.59,0.57)
		for side in [-1.0,1.0]:_real_door_outline(side,-3.88,0.79,-0.61,1.05)
	elif not _is_freighter:
		_real_door_outline(-1.0,-_length*0.5+4.25,1.30,-0.85,0.72)

func _real_door_outline(side:float,z:float,width:float,bottom:float,top:float) -> void:
	for edge in [-1.0,1.0]:
		var zz:float=z+edge*width*0.5
		for i in 12:
			var ya:=lerpf(bottom,top,float(i)/12);var yb:=lerpf(bottom,top,float(i+1)/12)
			_strut(_parts.fuselage,Vector3(-side*_real_side_x(ya,zz)+side*0.008,ya,zz),Vector3(-side*_real_side_x(yb,zz)+side*0.008,yb,zz),0.008,"dark")
	for yy in [bottom,top]:
		_strut(_parts.fuselage,Vector3(-side*_real_side_x(yy,z-width*0.5)+side*0.008,yy,z-width*0.5),Vector3(-side*_real_side_x(yy,z+width*0.5)+side*0.008,yy,z+width*0.5),0.008,"dark")

func _real_cockpit() -> void:
	# Panel datum is independent of the adjustable pilot eye. Keep the sourced
	# four/five-screen arrangement; do not drag the coaming up with the seat.
	var panel_z:=-4.92 if _is_dhc else -_length*0.5+2.10
	var panel_y:=0.47 if _is_dhc else 0.49
	var half:=0.86 if _is_dhc else 1.08
	var panel_outline:Array[Vector3]=[Vector3(-half,panel_y-0.33,panel_z),Vector3(half,panel_y-0.33,panel_z),Vector3(half,panel_y+0.20,panel_z),Vector3(half*0.76,panel_y+0.33,panel_z),Vector3(-half*0.76,panel_y+0.33,panel_z),Vector3(-half,panel_y+0.20,panel_z)]
	for i in panel_outline.size():
		var limit:=minf(absf(_real_side_x(panel_outline[i].y,panel_z-.045)),absf(_real_side_x(panel_outline[i].y,panel_z+.045)))*.94;panel_outline[i].x=clampf(panel_outline[i].x,-limit,limit)
	_panel(_interior,panel_outline,Vector3(0,0,0.09),"panel")
	_civil_cowl_closeout(panel_z,panel_y+.28,half*1.77)
	_display_viewport=SubViewport.new();_display_viewport.name="RealTurbopropLiveAvionics";_display_viewport.size=Vector2i(1536,512);_display_viewport.disable_3d=true;_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_display_viewport)
	_display_canvas=preload("res://aircraft_visuals/family_instrument_display.gd").new();_display_viewport.add_child(_display_canvas)
	var screens:Array=[Vector3(-0.55,0.04,0),Vector3(0.55,0.04,0),Vector3(0,0.12,1),Vector3(0,-0.18,2)] if _is_dhc else [Vector3(-0.80,0.01,0),Vector3(-0.40,0.01,1),Vector3(0,0.01,2),Vector3(0.40,0.01,1),Vector3(0.80,0.01,0)]
	for i in screens.size():
		var pos:Vector3=screens[i];var size:=Vector2(0.33,0.27) if _is_dhc and i>1 else Vector2(0.36,0.35)
		_box(_interior,Vector3(pos.x,panel_y+pos.y,panel_z+0.055),Vector3(size.x+0.045,size.y+0.045,0.024),"dark")
		var screen:=MeshInstance3D.new();screen.name="LiveReferenceDisplay%d"%i
		var quad:=QuadMesh.new();quad.size=size;screen.mesh=quad;screen.position=Vector3(pos.x,panel_y+pos.y,panel_z+0.071)
		var m:=StandardMaterial3D.new();m.albedo_texture=_display_viewport.get_texture();m.uv1_scale=Vector3(1.0/3,1,1);m.uv1_offset=Vector3(pos.z/3.0,0,0);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;screen.material_override=m;_interior.add_child(screen)
		for side in [-1.0,1.0]:_cylinder(_interior,Vector3(pos.x+side*(size.x*0.5+0.014),panel_y+pos.y-size.y*0.45,panel_z+0.087),Vector3(0.027,0.025,0.027),"metal",Vector3(PI/2,0,0))
	for side in [-1.0,1.0]:
		var x:float=side*(0.45 if _is_dhc else 0.52)
		_real_seat(_interior,Vector3(x,_body_floor+0.34,_eye.z+0.25),0.46)
		var yoke:=Node3D.new();yoke.position=Vector3(x,panel_y-0.20,_eye.z-0.39);_interior.add_child(yoke);_dual_yokes.append(yoke)
		_strut(yoke,Vector3(0,-0.37,0.09),Vector3(0,0,0),0.030,"metal")
		for hand in [-1.0,1.0]:
			_strut(yoke,Vector3.ZERO,Vector3(hand*0.17,0.02,0.01),0.024,"dark")
			_strut(yoke,Vector3(hand*0.17,0.02,0.01),Vector3(hand*0.18,0.15,0.03),0.029,"dark")
	_box(_interior,Vector3(0,-0.22,_eye.z-0.12),Vector3(0.25,0.56,0.84),"panel")
	var overhead:=Vector3(0,1.08 if _is_dhc else 1.31,_eye.z+0.24)
	_box(_interior,overhead,Vector3(0.38,0.045,0.60),"panel")
	for row in 4:
		for col in 4:_box(_interior,overhead+Vector3((col-1.5)*0.075,-0.027,(row-1.5)*0.13),Vector3(0.031,0.014,0.034),"metal")
	for i in (6 if _is_dhc else 4):
		var lever:=Node3D.new();lever.position=overhead+Vector3((i-2.5)*0.056,-0.025,0.10) if _is_dhc else Vector3((i-1.5)*0.068,0.17,_eye.z-0.06);_interior.add_child(lever);_power_handles.append(lever)
		_strut(lever,Vector3.ZERO,Vector3(0,-0.12 if _is_dhc else 0.13,0),0.011,"metal")
		_sphere(lever,Vector3(0,-0.13 if _is_dhc else 0.14,0),Vector3(0.052,0.043,0.052),"dark")

func _real_seat(parent:Node3D,pos:Vector3,width:float) -> void:
	_box(parent,pos,Vector3(width,0.15,0.47),"seat")
	_box(parent,pos+Vector3(0,0.35,0.23),Vector3(width,0.65,0.10),"seat",Vector3(-0.08,0,0))
	_box(parent,pos+Vector3(0,0.69,0.25),Vector3(width*0.72,0.15,0.12),"dark")
	for side in [-1.0,1.0]:_box(parent,pos+Vector3(side*width*0.53,0.20,0),Vector3(0.036,0.045,0.36),"dark")

func _real_cabin() -> void:
	var cabin_z0:=-2.805 if _is_dhc else -_length*0.5+5.30
	var cabin_z1:=2.805 if _is_dhc else _length*0.5-4.70
	var width:=1.75 if _is_dhc else 2.263
	_box(_interior,Vector3(0,_body_floor,(cabin_z0+cabin_z1)*0.5),Vector3(width,0.08,cabin_z1-cabin_z0),"floor")
	# Forward cockpit floor joins the cabin without a head-height shelf.
	_box(_interior,Vector3(0,_body_floor,(_eye.z+cabin_z0)*0.5),Vector3(width*0.82,0.07,cabin_z0-_eye.z+0.5),"floor")
	if _is_freighter:
		for row in 7:
			var box:=Node3D.new();box.name="LD3CargoUnit%d"%row;box.position=Vector3(0,_body_floor+0.80,cabin_z0+1.0+float(row)*2.02);_interior.add_child(box);_payload.append(box)
			_box(box,Vector3.ZERO,Vector3(1.55,1.55,1.70),"cargo")
			for x in [-0.68,0.68]:_box(box,Vector3(x,0,0),Vector3(0.034,1.57,1.72),"metal")
		for row in 18:_box(_interior,Vector3(0,_body_floor+0.052,cabin_z0+0.35+row*0.83),Vector3(width*0.94,0.024,0.055),"metal")
	elif _is_dhc:
		# Utility combi fit: two forward seat rows and a clear cargo bay.
		for row in 2:
			if row==1 and _reference_id=="dhc6_guardian_400":continue
			for side in [-1.0,1.0]:_real_seat(_interior,Vector3(side*0.53,_body_floor+0.34,-2.30+row*0.80),0.43)
		if _reference_id=="dhc6_guardian_400":
			var operator_seat:=Node3D.new();operator_seat.position=Vector3(-0.43,_body_floor+0.34,-1.24);operator_seat.rotation.y=-PI*0.5;_interior.add_child(operator_seat);_real_seat(operator_seat,Vector3.ZERO,0.43)
		for row in 3:
			var crate:=Node3D.new();crate.position=Vector3(0,_body_floor+0.34,0.0+row*0.70);_interior.add_child(crate);_payload.append(crate);_box(crate,Vector3.ZERO,Vector3(0.89,0.62,0.58),"cargo")
	else:
		for row in 12:
			for x in [-0.90,-0.43,0.43,0.90]:_real_seat(_interior,Vector3(x,_body_floor+0.34,cabin_z0+0.95+row*0.762),0.44)
	for z in [cabin_z0,cabin_z1]:
		for side in [-1.0,1.0]:_box(_interior,Vector3(side*width*0.40,_body_floor+0.66,z),Vector3(width*0.17,1.30,0.065),"white")

func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,nacelle:float=0.0) -> void:
	if not source082_ready: return
	if _fixed_gear:_telemetry["gear_extension"]=1.0
	super.animate(dt,engine_spool,true if _fixed_gear else gear_down,flaps,nacelle)
	if _is_dhc:
		var extension:=clampf(float(_telemetry.get("flap_extension",float(flaps))),0.0,3.0)
		var low:=mini(floori(extension),2)
		var angle:=lerpf(DHC_FLAP_ANGLES_DEG[low],DHC_FLAP_ANGLES_DEG[low+1],extension-float(low))
		if (_reference_id=="dhc6_400_wheels" and int(source082_manifest.get("refinement_stage",0)) in [162,163]) or ((_reference_id=="dhc6_guardian_400" and int(source082_manifest.get("refinement_stage",0))==164) or ("amphibian" in _reference_id and int(source082_manifest.get("refinement_stage",0))==165)):
			for item: Dictionary in source082_manifest.flaps:
				var group := str(item.group)
				var rest: Transform3D = _source082_rest[group]
				source082_groups[group].basis = rest.basis * Basis(_axis082(item),deg_to_rad(angle))
		else:
			for flap in _flaps:flap.rotation.x=deg_to_rad(angle)
	if not _fixed_gear:
		for i in _gear.size():
			var retract:=1.0-_gear_fraction
			var side:=-1.0 if i==0 else 1.0 if i==1 else 0.0
			_gear[i].position=Vector3(0,(1.05 if i==2 else 0.56)*retract,0) if _is_amphibian else Vector3(-side*0.60*retract,(0.65 if i==2 else 0.42)*retract,0)

	if not _atr_active166():
		for door in _door_nodes:
			if _is_freighter:door.rotation.z=-_door_fraction*1.76
			else:door.rotation.y=-_door_fraction*1.75
	var controls:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO)
	for yoke in _dual_yokes:yoke.rotation=Vector3(controls.y*0.16,0,-controls.x*0.36)
	for lever in _power_handles:lever.rotation.x=lerpf(-0.28,0.28,engine_spool)
	if not bool(_telemetry.get("engine_on",true)):
		for prop in _propellers:prop.rotation.z-=dt*8.0

	_apply_float_visibility()

	_animate_primary_controls082()
	_animate_gear161(dt)
	_animate_gear165(dt)
	_animate_assemblies166()
	_record_source_poses082()

func _apply_float_visibility() -> void:
	if not _is_amphibian:return
	if Gear165.active(_model_contract) and source082_groups.has("float_rigging"):
		source082_groups.float_rigging.visible=not bool(_detached_floats.get("float_left",false)) and not bool(_detached_floats.get("float_right",false))
	for part in _gear:
		if part.has_meta("float_component") and bool(_detached_floats.get(part.get_meta("float_component"),false)):part.visible=false
		for child in part.get_children():
			if child is Node3D and child.has_meta("float_component"):child.visible=not bool(_detached_floats.get(child.get_meta("float_component"),false))

func update_component_damage(states:Dictionary) -> void:
	if _atr_active166():
		for id:String in source082_manifest.gear_visual166.stowed_visible_components:
			if states.has(id):_gear_state_visible166[id]=not bool(states[id].get("detached",false)) and float(states[id].get("health",1.0))>0.0
	if Gear165.active(_model_contract):
		for id:String in ["gear_left","gear_right","gear_nose"]:
			if states.has(id):_gear_visible165[id]=not bool(states[id].get("detached",false)) and float(states[id].get("health",1.0))>0.0
	for key in ["float_left","float_right"]:
		if states.has(key):_detached_floats[key]=bool(states[key].get("detached",false)) or float(states[key].get("health",1.0))<=0.0
	super.update_component_damage(states)
	_restore_gear_visibility165()
	_restore_atr_gear_visibility166()
	_apply_float_visibility()

func cockpit_transform() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(float(_model_contract.get("cockpit_pitch_rad",-.15)),0,0)),_eye)

func cabin_bounds() -> AABB:
	if (_is_dhc or _atr_active166()) and _model_contract.has("cabin_bounds"):return _model_contract.cabin_bounds
	return AABB(Vector3(-0.15,_body_floor+1.27,-2.65),Vector3(0.30,0.05,5.15)) if _is_dhc else AABB(Vector3(-0.15,_body_floor+1.60,-_length*0.5+5.7),Vector3(0.30,0.08,_length-10.70))

func cabin_entry() -> Vector3:
	if (_is_dhc or _atr_active166()) and _model_contract.has("cabin_entry"):return _model_contract.cabin_entry
	return cabin_bounds().get_center()

func _access_ground_y161() -> float:
	if Gear165.active(_model_contract):return float(_model_contract.amphibian_rig165.nominal_ground_y_m)
	# Source access anchors retain the authored nominal standing reference.
	# Unloaded wheel support height belongs to physics, not door/cargo geometry.
	if _reference_id in ["dhc6_400_wheels","dhc6_guardian_400"] and _model_contract.has("wheel_rig161"):
		return float(_model_contract.wheel_rig161.nominal_ground_y_m)
	return -float(_model_contract.gear_height)

func door_exit() -> Vector3:
	if (_is_dhc or _atr_active166()) and _model_contract.has("door_exit"):return _model_contract.door_exit
	return Vector3(-_radius-0.78,_access_ground_y161()+1.65,_length*0.5-5.00 if _is_freighter else _door_center)

func cargo_loading_point() -> Vector3:
	if (_is_dhc or _atr_active166()) and _model_contract.has("cargo_loading_point"):return _model_contract.cargo_loading_point
	# Ground station, separate from the crew exit and clear of float hulls.
	var z:=_door_center
	return Vector3(-4.45 if _is_amphibian else -_radius-2.25,_access_ground_y161(),z)

func get_geometry_stats() -> Dictionary:
	var stats:=super.get_geometry_stats();stats["cargo_door_open_fraction"]=_door_fraction;stats["collision_contract"]=_model_contract.collision_components
	return stats

func _make_materials(_accent: Color) -> void:
	_materials.clear()
	_civil_finish.clear()
	# Source materials stay on ArrayMesh surfaces. Whole-node overrides remain
	# null, so the unchanged Family batching/tangent hooks preserve their identity.

func _mesh(parent:Node3D,mesh:Mesh,pos:Vector3,scale3:Vector3,material:String,rot:=Vector3.ZERO)->MeshInstance3D:
	var node:=super._mesh(parent,mesh,pos,scale3,material,rot)
	CIVIL_FINISH.bind(node,_root,material,_civil_finish,_sections,_length,_span,_radius)
	return node
func _cylinder(parent:Node3D,pos:Vector3,size:Vector3,mat:String,rot:=Vector3.ZERO)->MeshInstance3D:
	if mat=="rubber":return _mesh(parent,CIVIL_FINISH.tire_mesh(),pos,size,mat,rot)
	return super._cylinder(parent,pos,size,mat,rot)
func _sphere(parent:Node3D,pos:Vector3,size:Vector3,mat:String)->MeshInstance3D:
	var mesh:=SphereMesh.new();mesh.radius=.5;mesh.height=1;mesh.radial_segments=32 if maxf(size.x,maxf(size.y,size.z))>.25 else 16;mesh.rings=18 if maxf(size.x,maxf(size.y,size.z))>.25 else 8
	return _mesh(parent,mesh,pos,size,mat)


# Source-photo-informed close detail. All local offsets below are authored fits;
# no published envelope, system datum, collider or pilot-eye value is changed.
func _civil_surface_point(y:float,z:float,side:float)->Vector3:
	return Vector3(side*(absf(_real_side_x(y,z))+.010),y,z)
func _civil_side_rail(z:float,y0:float,y1:float,side:float,radius:float,material:String)->void:
	for i in 10:
		var ya:=lerpf(y0,y1,float(i)/10);var yb:=lerpf(y0,y1,float(i+1)/10)
		_strut(_parts.fuselage,_civil_surface_point(ya,z,side),_civil_surface_point(yb,z,side),radius,material)
func _civil_add_details()->void:
	var nose:=-_length*.5;var front:=-5.60 if _is_dhc else nose+1.30;var back:=-3.69 if _is_dhc else nose+3.24
	# Separate windshield/side panes with painted posts over narrow rubber seals.
	for side in [-1.0,1.0]:
		# Window surrounds use the same rounded-rectangle boundary as the openings.
		for center in _window_centers:
			var hw:=.245 if _is_dhc else .205
			for upper in [-1.0,1.0]:
				for j in 18:
					var za:=center-hw+2*hw*float(j)/18;var zb:=center-hw+2*hw*float(j+1)/18
					var ya:float=.39+upper*_real_window_halfheight(za,center);var yb:float=.39+upper*_real_window_halfheight(zb,center)
					_strut(_parts.fuselage,_civil_surface_point(ya,za,side),_civil_surface_point(yb,zb,side),.009,"civil_seal")
	if _is_dhc:
		for side in [-1.0,1.0]:
			var pane:Array[Vector3]=[_dhc_forward_pane_point(side*.035,.69),_dhc_forward_pane_point(side*.72,.69),_dhc_forward_pane_point(side*.72,1.105),_dhc_forward_pane_point(side*.035,1.105)]
			var side_pane:Array[Vector3]=[Vector3(side*.934,.49,-4.24),Vector3(side*.934,.49,-3.86),Vector3(side*.934,1.03,-3.86),Vector3(side*.934,1.03,-4.24)]
			for loop:Array in [pane,side_pane]:
				for i in loop.size():_strut(_parts.fuselage,loop[i],loop[(i+1)%loop.size()],.008,"civil_seal")
	else:
		for side in [-1.0,1.0]:
			var pane:Array[Vector3]=[_atr_forward_pane_point(side*.045,.75),_atr_forward_pane_point(side*.90,.75),_atr_forward_pane_point(side*.90,1.20),_atr_forward_pane_point(side*.045,1.20)]
			for i in pane.size():_strut(_parts.fuselage,pane[i],pane[(i+1)%pane.size()],.009,"civil_seal")
			for extent in [Vector2(2.54,2.84),Vector2(2.89,3.23)]:
				var side_pane:Array[Vector3]=[Vector3(side*1.224,.71,nose+extent.x),Vector3(side*1.224,.71,nose+extent.y),Vector3(side*1.224,1.19,nose+extent.y),Vector3(side*1.224,1.19,nose+extent.x)]
				for i in side_pane.size():_strut(_parts.fuselage,side_pane[i],side_pane[(i+1)%side_pane.size()],.009,"civil_seal")
	# Long-nose baggage/radome maintenance split. The exact seam station is an
	# authored photo fit, not a new dimensional claim.
	var split:=nose+(1.35 if _is_dhc else .94)
	for j in 48:
		var aa:=TAU*float(j)/48;var ab:=TAU*float(j+1)/48
		_strut(_parts.fuselage,_real_skin(split,aa)*Vector3(1.006,1.006,1),_real_skin(split,ab)*Vector3(1.006,1.006,1),.0025,"civil_seal")
	# Engine inlet lips and fine cowl locking strips stay on each damage component.
	for i in 2:
		var part:Node3D=_parts["engine_%d"%i];var side:=-1.0 if i==0 else 1.0
		var x:=side*float(_model_contract.engine_x);var z:=float(_model_contract.engine_z);var dia:=.91 if _is_dhc else 1.12
		for j in 36:
			var aa:=TAU*float(j)/36;var ab:=TAU*float(j+1)/36
			var a:=Vector3(x+sin(aa)*dia*.292,.56+cos(aa)*dia*.195,z-.023);var b:=Vector3(x+sin(ab)*dia*.292,.56+cos(ab)*dia*.195,z-.023)
			_strut(part,a,b,.009,"civil_chrome")
		for zz in [z+.54,z+1.70]:
			for j in 30:
				var aa:=TAU*float(j)/30;var ab:=TAU*float(j+1)/30
				var scale_z:float=(zz-(z+(2.65 if _is_dhc else 3.50)*.47))/(1.325 if _is_dhc else 1.75);var rr:=sqrt(maxf(0,1-scale_z*scale_z))*dia*.502
				_strut(part,Vector3(x+sin(aa)*rr,.87+cos(aa)*rr,zz),Vector3(x+sin(ab)*rr,.87+cos(ab)*rr,zz),.002,"civil_seal")
	if _is_amphibian:
		for side in [-1.0,1.0]:
			var parent:Node3D=_parts["float_left" if side<0 else "float_right"];var x:float=side*_model_contract.gear_track
			for z in [-3.30,-1.95,-.65,1.30,2.70]:
				_box(parent,Vector3(x,FLOAT_DECK_Y+.011,z),Vector3(.34,.012,.56),"civil_grip")
			for z in [-2.70,.02,2.30]:
				_cylinder(parent,Vector3(x+.18,FLOAT_DECK_Y+.010,z),Vector3(.18,.012,.18),"civil_chrome")

func _civil_cowl_closeout(panel_z:float,rear_y:float,width:float)->void:
	var front_z:=-5.42 if _is_dhc else -_length*.5+1.43;var back_z:=panel_z+.04
	var section:=_real_section(front_z);var half:=minf(width*.5,absf(_real_side_x(rear_y,back_z))*.94)
	var deck:=SurfaceTool.new();deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 12:
		var za:=lerpf(front_z,back_z,float(row)/12);var zb:=lerpf(front_z,back_z,float(row+1)/12)
		for i in 32:
			var xa:=lerpf(-half,half,float(i)/32);var xb:=lerpf(-half,half,float(i+1)/32)
			var points:Array[Vector3]=[]
			for xz in [Vector2(xa,za),Vector2(xb,za),Vector2(xb,zb),Vector2(xa,zb)]:
				var t:=inverse_lerp(front_z,back_z,xz.y);var forward_y:=_civil_upper_skin_y(front_z,xz.x)-.024
				var y:=minf(lerpf(forward_y,rear_y,t),_civil_upper_skin_y(xz.y,xz.x)-.024)
				points.append(Vector3(xz.x,y,xz.y))
			_quad(deck,points[3],points[2],points[1],points[0])
	_surface(_interior,deck,"civil_boot")

func _civil_upper_skin_y(z:float,x:float)->float:
	var low:=0.0;var high:=PI*.5
	for i in 24:
		var middle:float=(low+high)*.5
		if _real_skin(z,middle).x<absf(x):low=middle
		else:high=middle
	return _real_skin(z,(low+high)*.5).y

func _strut(parent:Node3D,a:Vector3,b:Vector3,radius:float,mat:String)->void:
	if a.distance_squared_to(b)<.00000001:return
	var mesh:=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius;mesh.height=a.distance_to(b);mesh.radial_segments=6 if radius<.03 else 12;mesh.rings=1
	var y:=(b-a).normalized();var x:=Vector3.RIGHT
	if absf(y.dot(x))>.9:x=Vector3.FORWARD
	x=x.cross(y).normalized()
	# Freeze projection after the support's complete rest orientation is known.
	_mesh(parent,mesh,(a+b)*.5,Vector3.ONE,mat,Basis(x,y,x.cross(y).normalized()).get_euler())

func _surface(parent:Node3D,st:SurfaceTool,mat:String)->MeshInstance3D:
	var node:=super._surface(parent,st,mat)
	if mat in ["paint","accent"] and str(node.get_meta("civil_surface_role",""))=="body" and (parent==_parts.get("fuselage") or "door" in str(parent.name).to_lower()):
		CIVIL_FINISH.inner_liner(node,_root,_sections,_civil_finish.liner)
	return node

func load_review_candidate(profile: Dictionary) -> Dictionary:
	build(profile)
	return source_diagnostics082()

func _prepare_source082(reference: String) -> String:
	_free_prepared082()
	source082_manifest.clear()
	if reference not in SOURCE_MANIFEST082.REFERENCES: return "unknown_reference"
	var path := _source082_directory + "manifest.json"
	if not FileAccess.file_exists(path): return "missing_manifest"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary: return "invalid_manifest"
	var manifest: Dictionary = parsed
	var error: String = SOURCE_MANIFEST082.verify_assets(manifest, reference, _source082_directory, SOURCE_IDENTITY082.DATA.get(reference, {}))
	if not error.is_empty(): return error
	error = _validate_cabin_lights159(manifest, reference)
	if not error.is_empty(): return error
	for group: String in manifest.exports:
		var item: Dictionary = manifest.exports[group]
		if bool(item.get("assembly_only", false)): continue
		var scene := ResourceLoader.load(_source082_directory + str(item.file), "PackedScene") as PackedScene
		if scene == null: return "imported_scene_unavailable:" + group
		var instance := scene.instantiate() as Node3D
		if instance == null: return "invalid_imported_root:" + group
		_source082_instances[group] = instance
		error = _check_imported082(instance, item, group)
		if not error.is_empty(): return error
	source082_manifest = manifest
	return ""

func _free_prepared082() -> void:
	for node: Node in _source082_instances.values():
		if is_instance_valid(node) and node.get_parent() == null: node.free()
	_source082_instances.clear()

static func _numbers082(value: Variant, count: int) -> bool:
	if not value is Array or value.size() != count: return false
	for number in value:
		if not (number is float or number is int) or not is_finite(float(number)): return false
	return true

static func _v3082(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))

static func _axis082(item: Dictionary) -> Vector3:
	if item.has("axis_game_xyz"): return _v3082(item.axis_game_xyz).normalized()
	match str(item.get("axis", "x")):
		"y": return Vector3.UP
		"z": return Vector3.BACK
	return Vector3.RIGHT

func _check_imported082(root_node: Node, item: Dictionary, group: String) -> String:
	var stack: Array[Node] = [root_node]
	var mesh_count := 0
	var triangles := 0
	var roles: Dictionary = {}
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children(): stack.append(child)
		if not node is MeshInstance3D: continue
		if not node.mesh is ArrayMesh: return "non_imported_array_mesh:" + group
		if node.material_override != null: return "whole_material_override:" + group
		mesh_count += 1
		for surface in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(surface)
			if material == null or material.resource_name not in item.materials: return "unknown_material:" + group
			if node.get_surface_override_material(surface) != null: return "surface_override:" + group
			roles[material.resource_name] = true
			if node.mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES: return "non_triangle_surface:" + group
			var arrays: Array = node.mesh.surface_get_arrays(surface)
			var count: int = arrays[Mesh.ARRAY_VERTEX].size()
			if count == 0 or arrays[Mesh.ARRAY_NORMAL] == null or arrays[Mesh.ARRAY_NORMAL].size() != count: return "missing_normals:" + group
			if arrays[Mesh.ARRAY_TEX_UV] == null or arrays[Mesh.ARRAY_TEX_UV].size() != count: return "missing_uvs:" + group
			if arrays[Mesh.ARRAY_TANGENT] == null or arrays[Mesh.ARRAY_TANGENT].size() != count * 4: return "missing_tangents:" + group
			var indices: int = arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else count
			if indices % 3 != 0: return "invalid_triangles:" + group
			triangles += indices / 3
	if mesh_count != int(item.export_meshes) or triangles != int(item.triangles): return "imported_topology_mismatch:" + group
	if roles.size() != item.materials.size(): return "imported_material_set_mismatch:" + group
	return ""

func _verify_live_displays082() -> String:
	for item: Dictionary in source082_manifest.live_displays:
		var node := _interior.get_node_or_null(NodePath(str(item.name))) as MeshInstance3D
		if node == null: return "missing_live_display:" + str(item.name)
		if not node.position.is_equal_approx(_v3082(item.position_game_xyz)): return "changed_live_display_position:" + str(item.name)
		if not node.mesh is QuadMesh or not node.mesh.size.is_equal_approx(Vector2(float(item.size_m[0]), float(item.size_m[1]))): return "changed_live_display_size:" + str(item.name)
	return ""

func _root_transform082(node: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var cursor: Node = node
	while cursor != _root:
		if cursor is Node3D: result = cursor.transform * result
		cursor = cursor.get_parent()
		assert(cursor != null, "Source parent must descend from the aircraft root")
	return result

func _attach_source082() -> String:
	var pending: Array = source082_manifest.exports.keys()
	while not pending.is_empty():
		var before := pending.size()
		for group: String in pending.duplicate():
			var item: Dictionary = source082_manifest.exports[group]
			var parent: Node3D
			var parent_group := str(item.get("parent_group", ""))
			if not parent_group.is_empty():
				if not source082_groups.has(parent_group): continue
				parent = source082_groups[parent_group]
			else:
				match str(item.runtime_parent):
					"interior", "OccupiedInterior": parent = _interior
					"glazing", "ExteriorGlazing": parent = _glazing
					_: parent = _parts.get(str(item.runtime_parent))
			if parent == null: return "missing_component:" + group
			# The two nose-wheel halves must be DIRECT children of gear_nose:
			# the original float-damage law walks precisely that existing level.
			if bool(item.get("assembly_only", false)) and group not in OMITTED_GROUPS162 and not (int(source082_manifest.get("refinement_stage",0))==165 and group.begins_with("amph_")):
				source082_groups[group] = parent
				_source082_rest[group] = parent.transform
				pending.erase(group)
				continue
			# Original access doors are owned directly by the aircraft root.
			# Their semantic damage component remains the source fuselage record.
			if group in ["cabin_door", "aft_service_door"]: parent = _root
			var owner := Node3D.new()
			owner.name = str(item.get("runtime_node", "Source_" + group))
			# Full-game source vertices cancel the COMPLETE stationary parent chain,
			# including ATR engine y=-0.22; retraction applies only on Family parents.
			owner.transform = _root_transform082(parent).affine_inverse() * Transform3D(Basis.IDENTITY, _v3082(item.pivot_game_xyz))
			owner.set_meta("source_export_group", group)
			owner.set_meta("source_pivot_game_xyz", _v3082(item.pivot_game_xyz))
			owner.set_meta("damage_component", str(item.runtime_parent))
			if not str(item.get("float_component", "")).is_empty(): owner.set_meta("float_component", str(item.float_component))
			parent.add_child(owner)
			var offset := Node3D.new()
			offset.name = "SavedSourceInversePivot"
			offset.position = _v3082(item.attach_offset_game_xyz)
			owner.add_child(offset)
			# Retired unsupported source solids retain independent empty animation owners.
			# Aliasing these eight to a shared parent would move visible geometry.
			if not bool(item.get("assembly_only", false)):
				var instance: Node3D = _source082_instances[group]
				offset.add_child(instance)
				_bind_imported082(instance, group)
			source082_groups[group] = owner
			_source082_rest[group] = owner.transform
			pending.erase(group)
		if pending.size() == before: return "cyclic_or_missing_parent_group:" + str(pending)
	_source082_instances.clear()
	for item: Dictionary in source082_manifest.cargo: _payload.append(source082_groups[str(item.group)])
	return ""

func _bind_imported082(root_node: Node, group: String) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children(): stack.append(child)
		if not node is MeshInstance3D: continue
		if _atr_active166():
			for lamp:Dictionary in source082_manifest.interior_lighting159:
				if group in lamp.groups:node.layers |= _light_mask166(lamp)
		elif group == "cabin" and not source082_manifest.get("interior_lighting159", []).is_empty():
			node.layers |= CABIN_LIGHT_LAYER159
		var materials: Array[Material] = []
		for surface in node.mesh.get_surface_count():
			var original: Material = node.mesh.surface_get_material(surface)
			var role := original.resource_name
			materials.append(original)
			var recipe: Dictionary = source082_manifest.materials[role]
			if recipe.has("albedo_texture") or recipe.has("normal_texture") or recipe.has("orm_texture") or float(recipe.get("clearcoat", 0.0)) > 0.0:
				if not source082_materials.has(role): source082_materials[role] = _bind_textures082(original, recipe)
				node.set_surface_override_material(surface, source082_materials[role])
			else: source082_materials[role] = original
			node.set_meta("source_export_group", group)
			node.set_meta("source_attributes_preserved", true)
		var overrides: Array[Material] = []
		for surface in node.mesh.get_surface_count(): overrides.append(node.get_surface_override_material(surface))
		_source082_meshes.append({"node": node, "mesh": node.mesh, "shadow": node.mesh.shadow_mesh, "materials": materials, "overrides": overrides, "group": group})

func _bind_textures082(original: Material, recipe: Dictionary) -> Material:
	var material := original.duplicate() as StandardMaterial3D
	assert(material != null, "Source PBR material must be StandardMaterial3D")
	# Godot ordinary import drops KHR_materials_clearcoat on these glass
	# surfaces. Restore only the saved source recipe on a surface override;
	# keep the imported ArrayMesh, original materials, LODs and shadow intact.
	material.clearcoat_enabled = float(recipe.get("clearcoat", 0.0)) > 0.0
	material.clearcoat = float(recipe.get("clearcoat", 0.0))
	material.clearcoat_roughness = float(recipe.get("clearcoat_roughness", 0.0))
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

func _verify_imported_identity082() -> String:
	for record: Dictionary in _source082_meshes:
		if not is_instance_valid(record.node): return "source_node_replaced:" + str(record.group)
		var node: MeshInstance3D = record.node
		if node.mesh != record.mesh or node.mesh.shadow_mesh != record.shadow: return "source_mesh_replaced:" + str(record.group)
		if node.material_override != null: return "source_whole_material_override:" + str(record.group)
		for surface in node.mesh.get_surface_count():
			if node.get_surface_override_material(surface) != record.overrides[surface]: return "source_surface_override_replaced:" + str(record.group)
			if node.mesh.surface_get_material(surface) != record.materials[surface]: return "source_surface_material_replaced:" + str(record.group)
	return ""

func _build_live_displays082() -> void:
	# Exact former _real_cockpit viewport/planes; every surrounding bezel,
	# switch, panel, coaming, seat and cockpit control comes from saved source.
	var panel_z := -4.92 if _is_dhc else -_length * 0.5 + 2.10
	var panel_y := 0.47 if _is_dhc else 0.49
	_display_viewport = SubViewport.new()
	_display_viewport.name = "RealTurbopropLiveAvionics"
	_display_viewport.size = Vector2i(1536, 512)
	_display_viewport.disable_3d = true
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas = preload("res://aircraft_visuals/family_instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	var screens: Array = [Vector3(-0.55,0.04,0),Vector3(0.55,0.04,0),Vector3(0,0.12,1),Vector3(0,-0.18,2)] if _is_dhc else [Vector3(-0.80,0.01,0),Vector3(-0.40,0.01,1),Vector3(0,0.01,2),Vector3(0.40,0.01,1),Vector3(0.80,0.01,0)]
	for i in screens.size():
		var pos: Vector3 = screens[i]
		var size := Vector2(0.33,0.27) if _is_dhc and i > 1 else Vector2(0.36,0.35)
		var screen := MeshInstance3D.new()
		screen.name = "LiveReferenceDisplay%d" % i
		var quad := QuadMesh.new()
		quad.size = size
		screen.mesh = quad
		screen.position = Vector3(pos.x,panel_y+pos.y,panel_z+0.071)
		if (_reference_id=="dhc6_400_wheels" and int(source082_manifest.get("refinement_stage",0))==163) or ((_reference_id=="dhc6_guardian_400" and int(source082_manifest.get("refinement_stage",0))==164) or ("amphibian" in _reference_id and int(source082_manifest.get("refinement_stage",0))==165)):
			screen.position=_v3082(source082_manifest.live_displays[i].position_game_xyz)
		if _atr_active166():
			var item:Dictionary=source082_manifest.live_displays[i]
			screen.position=_v3082(item.position_game_xyz)
			quad.size=Vector2(float(item.size_m[0]),float(item.size_m[1]))
		var material := StandardMaterial3D.new()
		material.albedo_texture = _display_viewport.get_texture()
		material.uv1_scale = Vector3(1.0/3,1,1)
		material.uv1_offset = Vector3(pos.z/3.0,0,0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		screen.material_override = material
		_interior.add_child(screen)

func _animate_primary_controls082() -> void:
	# New separated primary-control source leaves only. Original Family and
	# turboprop laws above own propellers, flaps, doors, yokes and power handles.
	var controls: Vector3 = _telemetry.get("control_surfaces", Vector3.ZERO)
	if not controls.is_finite(): controls = Vector3.ZERO
	for item: Dictionary in source082_manifest.primary_controls:
		var group := str(item.group)
		var angle := controls.x * float(item.get("roll_gain",0.0)) + controls.y * float(item.get("pitch_gain",0.0)) + controls.z * float(item.get("yaw_gain",0.0))
		var rest: Transform3D = _source082_rest[group]
		source082_groups[group].basis = rest.basis * Basis(_axis082(item), angle)

func _record_source_poses082() -> void:
	for group: String in source082_groups: source082_pose_matrices[group] = source082_groups[group].transform

func source_diagnostics082() -> Dictionary:
	return {"ok":source082_ready, "error":source082_error,
		"source_sha256":source082_manifest.get("source_blend_sha256", ""),
		"manifest":_source082_directory + "manifest.json",
		"review_candidate_only":str(get_script().resource_path).ends_with("/review_candidate.gd"),
		"imported_identity_error":_verify_imported_identity082(),
		"group_count":source082_groups.size(), "mesh_count":_source082_meshes.size(),
		"gear_components":_gear.size(), "display_count":source082_manifest.get("live_displays", []).size(),
		"viewport_size":_display_viewport.size if is_instance_valid(_display_viewport) else Vector2i.ZERO}

func _animate_gear161(dt: float) -> void:
	if _reference_id not in ["dhc6_400_wheels","dhc6_guardian_400"] or not _model_contract.has("wheel_rig161"): return
	var poses: Dictionary = _telemetry.get("wheel_poses161",{})
	if poses.is_empty():
		poses=Gear161.snapshot(_model_contract,_telemetry.get("wheel_compressions_by_id",{}),_telemetry.get("wheel_steering_by_id",{}),Basis.IDENTITY)
	var data: Dictionary = _model_contract.wheel_rig161
	for gear: Dictionary in data.gears:
		var id := str(gear.id)
		var pose: Dictionary = poses[id]
		var load: float = float(Dictionary(_telemetry.get("wheel_loads_by_id",{})).get(id,0.0))
		var spin: float = float(_wheel_spin161.get(id,0.0))
		if load>0.1: spin=wrapf(spin+dt*float(_telemetry.get("groundspeed_mps",0.0))/float(gear.wheel_radius_m),-PI,PI)
		_wheel_spin161[id]=spin
		for group: String in pose.parts:
			if not source082_groups.has(group): continue
			var transform: Transform3D = pose.parts[group]
			if group==str(gear.parts.wheel): transform=pose.wheel_transform*Gear161.around(Gear161.v(gear.wheel_center_game_xyz),Gear161.v(gear.wheel_spin_axis_game_xyz),spin)
			source082_groups[group].transform=transform*_source082_rest[group]

static var _amphibian_saved165: Dictionary = {}
static func _amphibian_profile165(reference_id: String) -> Dictionary:
	if _amphibian_saved165.is_empty():
		var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/original/turboprop_master082/dhc6_400_amphibian/manifest.json"))
		assert(parsed is Dictionary and int(parsed.get("refinement_stage",0))==165)
		_amphibian_saved165=parsed.physical_contract
	var saved:Dictionary=_amphibian_saved165
	var contract:=profile_overrides("dhc6_400_wheels")
	contract.erase("wheel_rig161")
	contract.reference_id=reference_id
	contract.reference_geometry_revision=165;contract.reference_physics_revision=165;contract.exterior_reference_revision=165
	for field:String in ["length","wingspan","height","horizontal_tail_span_m","fixed_gear","floatplane","passenger_seats","wheel_count","cabin_inner_width","cabin_inner_height","cabin_length","cockpit_pitch_rad","physics_cg_basis","authored_shape_approximation"]:
		contract[field]=saved[field]
	for field:String in ["cockpit_eye","cabin_entry","door_exit","cargo_loading_point"]:contract[field]=_v3082(saved[field])
	var bounds:Dictionary=saved.cabin_bounds
	contract.cabin_bounds=AABB(_v3082(bounds.position),_v3082(bounds.size))
	contract.float_hull=saved.float_hull.duplicate(true)
	contract.amphibian165=saved.amphibian165.duplicate(true)
	contract.amphibian_rig165=Gear165.rig()
	contract.reference_variant="Production Series400 with Wipline13000 amphibian installation; C-FMJO/MSN944 visible reference"
	contract.selected_reference_dimensions={"length_m":15.77,"physical_wingspan_m":19.81,"height_m":6.90,"horizontal_tail_span_m":6.29,"source":"https://dehavillandfield.com/wp-content/uploads/2022/08/Twin_Otter_FLOAT_Spec_Sheet_web.pdf","note":"Published aircraft envelope; float installation stations, tire outside diameter and linkage anchors are declared fits with separate provenance."}
	var pieces:Array=[]
	for component:Dictionary in contract.collision_components:
		if str(component.role)!="wheel":pieces.append(component)
	for raw:Dictionary in saved.amphibian165.collision_components165:
		var component:=raw.duplicate(true)
		for field:String in ["center","a","b"]:
			if component.has(field+"_game_xyz"):component[field]=_v3082(component[field+"_game_xyz"]);component.erase(field+"_game_xyz")
		if component.has("radius_m"):component.radius=float(component.radius_m);component.erase("radius_m")
		pieces.append(component)
	contract.collision_components=pieces
	Gear165.configure_contract(contract)
	contract.float_support_main_z=float(saved.gear_main_z)
	contract.float_support_nose_z=float(saved.gear_nose_z)
	return contract

var _gear_visible165:Dictionary={}
func _restore_gear_visibility165() -> void:
	if not Gear165.active(_model_contract):return
	for id:String in ["gear_left","gear_right","gear_nose"]:
		_parts[id].visible=bool(_gear_visible165.get(id,true))
		_parts[id].position=Vector3.ZERO

func _animate_gear165(dt:float) -> void:
	if not Gear165.active(_model_contract):return
	_restore_gear_visibility165()
	var data:Dictionary=_model_contract.amphibian_rig165
	var poses:Dictionary=_telemetry.get("wheel_poses165",{})
	if poses.is_empty():poses=Gear165.snapshot(_model_contract,_telemetry.get("wheel_compressions_by_id",{}),_telemetry.get("wheel_steering_by_id",{}),Basis.IDENTITY,_gear_fraction)
	for installation:Dictionary in data.installations:
		var id:=str(installation.id)
		var support_id:=str(installation.support_id)
		var pose:Dictionary=poses[id]
		var spin:float=float(_wheel_spin161.get(id,0.0))
		if float(Dictionary(_telemetry.get("wheel_loads_by_id",{})).get(support_id,0.0))>0.1 and _gear_fraction>.95:
			spin=wrapf(spin+dt*float(_telemetry.get("groundspeed_mps",0.0))/float(installation.wheel_radius_m),-PI,PI)
		_wheel_spin161[id]=spin
		for group:String in pose.parts:
			assert(source082_groups.has(group))
			var transform:Transform3D=pose.parts[group]
			if pose.tires.has(group):
				var tire:Dictionary=pose.tires[group]
				transform=transform*Gear161.around(Gear165.v(tire.rest_center_game_xyz),Vector3.RIGHT,spin)
			source082_groups[group].transform=transform*_source082_rest[group]
	_apply_float_visibility()

func update_damage(health:Dictionary) -> void:
	super.update_damage(health)
	if Gear165.active(_model_contract):
		for id:String in ["gear_left","gear_right","gear_nose"]:_gear_visible165[id]=float(health.get(id,health.get("gear",1.0)))>.02
		_restore_gear_visibility165();_apply_float_visibility()
	if _atr_active166():
		for id:String in source082_manifest.gear_visual166.stowed_visible_components:
			_gear_health166[id]=float(health.get(id,health.get("gear",1.0)))>.02
		_restore_atr_gear_visibility166()


# Source166 ATR presentation adapters. Existing force/contact contracts stay exact.
var _gear_health166:Dictionary={}
var _gear_state_visible166:Dictionary={}
static var _atr_saved166:Dictionary={}
static func _atr_profile166(contract:Dictionary,reference_id:String)->Dictionary:
	if not _atr_saved166.has(reference_id):
		var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(SOURCE_DIRECTORY082+reference_id+"/manifest.json"))
		assert(raw is Dictionary and int(raw.get("refinement_stage",0))==166)
		_atr_saved166[reference_id]=raw.physical_contract
	var saved:Dictionary=_atr_saved166[reference_id]
	contract.reference_geometry_revision=166
	contract.exterior_reference_revision=166
	for field:String in ["cockpit_eye","cabin_entry","door_exit","cargo_loading_point"]:
		contract[field]=_v3082(saved[field])
	contract.cockpit_pitch_rad=float(saved.cockpit_pitch_rad)
	var bounds:Dictionary=saved.cabin_bounds
	contract.cabin_bounds=AABB(_v3082(bounds.position),_v3082(bounds.size))
	return contract

func _atr_active166()->bool:
	return _reference_id in ["atr42_600","atr72_600f"] and int(source082_manifest.get("refinement_stage",0))==166

func _animate_assemblies166()->void:
	if not _atr_active166():return
	var physical:Dictionary=source082_manifest.physical_contract
	if physical.has("airstair166"):
		var poses:Dictionary=ATR166.airstair(physical.airstair166,_door_fraction)
		# These are absolute source-space deltas; parented rails receive main motion once.
		var order:Array=[str(physical.airstair166.main_group)]
		for group:String in poses:
			if group not in order:order.append(group)
		for group:String in order:
			var node:Node3D=source082_groups[group]
			var pivot:=_v3082(source082_manifest.exports[group].pivot_game_xyz)
			var parent:Node3D=node.get_parent()
			node.transform=_root_transform082(parent).affine_inverse()*poses[group]*Transform3D(Basis.IDENTITY,pivot)
	else:
		for item:Dictionary in source082_manifest.doors:
			var group:=str(item.group)
			var rest:Transform3D=_source082_rest[group]
			source082_groups[group].transform=rest*Transform3D(Basis(_axis082(item),float(item.gain_radians)*_door_fraction),Vector3.ZERO)
	var rig:Dictionary=source082_manifest.gear_visual166
	var retract:=ATR166.retraction(rig,_gear_fraction)
	# Source root matrices replace the old translation exactly once, ATR only.
	for id:String in retract.root_transforms:_parts[id].transform=retract.root_transforms[id]
	for group:String in retract.cover_transforms:
		var node:Node3D=source082_groups[group]
		var pivot:=_v3082(source082_manifest.exports[group].pivot_game_xyz)
		node.transform=_root_transform082(node.get_parent()).affine_inverse()*retract.cover_transforms[group]*Transform3D(Basis.IDENTITY,pivot)
	var compressions:Dictionary=_telemetry.get("wheel_compressions_by_id",{})
	var steering:Dictionary=_telemetry.get("wheel_steering_by_id",{})
	var overtravel:Array=[]
	var cover_angles:Dictionary={}
	for installation:Dictionary in rig.installations:
		var id:=str(installation.support_id)
		var requested_steering:=float(steering.get(id,0.0))
		var visible_steering:float=requested_steering*(float(retract.steering_gain) if id=="gear_nose" else 1.0)
		var pose:=ATR166.gear(installation,float(compressions.get(id,0.0)),visible_steering,_gear_fraction)
		if id=="gear_nose":_stats["visual_nose_steering166"]={"requested_rad":requested_steering,"applied_rad":pose.steering_applied_rad,"gain":retract.steering_gain}
		if installation.has("cover_fold166"):cover_angles[id]=pose.cover_fold_angle_rad
		if bool(pose.out_of_range):overtravel.append(id)
		for group:String in pose.parts:
			if group==str(installation.parts.fixed):continue
			# Compression/steering stays under the source-owned live retraction parent.
			source082_groups[group].transform=pose.parts[group]*_source082_rest[group]
	_restore_atr_gear_visibility166()
	_stats["visual_gear_overtravel166"]=overtravel
	_stats["source_retraction166"]={"extension":retract.extension,"main_angles_rad":retract.main_angles_rad,"nose_translation":retract.nose_pose.nose_root_translation_game_xyz,"covers_open_fraction":retract.nose_pose.covers_open_fraction,"main_cover_fold_angles_rad":cover_angles}

static func _light_mask166(item:Dictionary)->int:
	return (1<<19) if str(item.get("name","")).begins_with("ATR166_Cockpit") else CABIN_LIGHT_LAYER159

static func _validate_cabin_lights166(manifest:Dictionary,reference:String)->String:
	if reference not in ["atr42_600","atr72_600f"] or int(manifest.get("refinement_stage",0))!=166:return "wrong_atr166_light_scope"
	var rows:Variant=manifest.get("interior_lighting159")
	if not rows is Array or rows.size()!=(6 if reference=="atr42_600" else 8):return "wrong_atr166_light_count"
	var bounds:Dictionary=manifest.physical_contract.get("interior_bounds166",{})
	var names:Dictionary={}
	for row:Variant in rows:
		if not row is Dictionary or not _numbers082(row.get("position_game_xyz"),3) or not _numbers082(row.get("color_rgb"),3):return "invalid_atr166_light_vectors"
		var name:=str(row.get("name",""))
		if not name.begins_with("ATR166_") or names.has(name):return "invalid_atr166_light_name"
		names[name]=true
		var cockpit:=name=="ATR166_CockpitFill"
		var prefix:="cockpit" if cockpit else "cabin"
		if not _numbers082(bounds.get(prefix+"_min"),3) or not _numbers082(bounds.get(prefix+"_max"),3):return "missing_atr166_light_bounds"
		var position:=_v3082(row.position_game_xyz)
		var low:=_v3082(bounds[prefix+"_min"])
		var high:=_v3082(bounds[prefix+"_max"])
		for i in 3:
			if position[i]<low[i] or position[i]>high[i]:return "atr166_light_outside_source_bounds"
		var expected:Array=["cockpit","yoke_left","yoke_right","power_lever_0","power_lever_1","power_lever_2","power_lever_3"] if cockpit else ["cabin"]
		if not cockpit and reference=="atr72_600f":
			for i in 7:expected.append("cargo_"+str(i))
		if row.get("groups")!=expected or row.get("shadow_enabled")!=false:return "wrong_atr166_light_mask"
		for key:String in ["energy","range_m","attenuation","specular"]:
			if not (row.get(key) is float or row.get(key) is int) or not is_finite(float(row[key])):return "invalid_atr166_light_factor"
		if float(row.energy)<0.0 or float(row.energy)>.5 or float(row.range_m)<=0.0 or float(row.range_m)>3.1 or float(row.attenuation)<0.0 or float(row.attenuation)>1.0 or float(row.specular)<0.0 or float(row.specular)>1.0:return "unbounded_atr166_light_factor"
		for value in row.color_rgb:
			if float(value)<0.0 or float(value)>1.0:return "invalid_atr166_light_color"
	return ""

func _restore_atr_gear_visibility166()->void:
	if not source082_ready or not _atr_active166():return
	# Production photographs retain exposed main tyres/recesses when stowed.
	# Existing source retraction supplies the pose; both damage channels still apply.
	for id:String in source082_manifest.gear_visual166.stowed_visible_components:
		_parts[id].visible=bool(_gear_health166.get(id,true)) and bool(_gear_state_visible166.get(id,true))
