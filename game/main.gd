extends Node3D
const DisplayDiagnostics = preload("res://ui/display_diagnostics.gd")
const Model = preload("res://vehicle_facade.gd")
const Catalog = preload("res://aircraft_catalog.gd")
const References = preload("res://aircraft_references.gd")
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const CollisionSystem = preload("res://collision_system.gd")
const SupportOps = preload("res://support_operations.gd")
const Aircraft = preload("res://aircraft.gd")
const World = preload("res://world.gd")
const HUD = preload("res://simulation_hud.gd")
const DisplaySky = preload("res://environment_v05/visible_sky/display_sky_override.gd")
const HorizonHaze = preload("res://environment_v05/horizon/distance_haze.gd")
const GroundOps = preload("res://ground_ops.gd")
const GroundVehicleCollision = preload("res://ground_vehicle_collision.gd")
const Traffic = preload("res://air_traffic.gd")
const MissionDirector = preload("res://mission_director.gd")
const Terrain = preload("res://terrain_specs.gd")
const FLIGHT_SAVE_PATH := "user://flight_resume_v2.json"
const SAVE_PATH := "user://skybound_save.json"
var REGIONS:Array=Terrain.labels()
const MODES := ["自由飞行", "货运", "穿环挑战", "着陆训练", "飞行教学"]
const SKY_TIMES := ["清晨", "黄昏", "夜晚"]
const WEATHER := ["晴朗", "微风", "薄雾"]
var _portable_error152:=""
var _live_cockpit157 := false
var _portable_validation_mode154 := ""
var fleet: Array = []
var selected_aircraft := 0
var selected_region := 0
var selected_mode := 0
var selected_time := 0
var selected_weather := 0
var selected_fuel_fraction:=1.0
# Fresh165 amphibian dispatch uses its existing catalogue default. User/saved values remain explicit.
var dispatch_fuel_explicit165:=false
var selected_destination := 1
var selected_mission_id := ""
var mission_director=MissionDirector.new()
var mission_history:Dictionary={}
var _mission_weather_override:=""
var _mission_last_stage:=-1
var _mission_last_phase:="idle"
var _mission_start_applied:=false
var cargo_kg := 0.0
var quality := 1
var _fighter_exhaust:RefCounted
var sound_enabled := true
var control_sensitivity := 0.8
var flight_assist := true
var records := {"mission_points":0,"missions": 0, "landings": 0, "distance_km": 0.0, "flight_minutes": 0.0, "best_landing": 99.0}
var model = Model.new()
var collisions = CollisionSystem.new()
var support_ops: Node3D
var _mission_events:Array=[]
var _collision_reason:=""
var _debris_nodes:Dictionary={}
var _collision_radii:Dictionary={}
var _expanded_actor_count:=0
var world: Node3D
var aircraft: Node3D
var camera: Camera3D
var sunlight: DirectionalLight3D
var environment: WorldEnvironment
var _procedural_sky_material: ProceduralSkyMaterial
var _pelican_daylight_material: PanoramaSkyMaterial
var hud: Control
var ui_layer: CanvasLayer
var menu: Control
var pause_overlay: Control
var message_overlay: Control
var menu_description: Label
var menu_stats: Label
var flying := false
var paused := false
var cockpit := false
var mission_complete := false
var destination := 1
var rings: Array[Vector3] = []
var ring_nodes: Array[Node3D] = []
var ring_index := 0
var school_stage := 0
var notice := ""
var notice_timer := 0.0
var _menu_clock := 0.0
var _saved_distance := 0.0
var _saved_minutes := 0.0
var _saved_landings := 0
var _auto_save_timer := 0.0
var _engine_audio: AudioStreamPlayer
var _engine_streams:Dictionary={}
var _engine_sound_kind:="propeller"
var _wind_audio: AudioStreamPlayer
var _rattle_audio: AudioStreamPlayer
var _actuator_audio: AudioStreamPlayer
var _impact_audio: AudioStreamPlayer
var _audio_previous_gear := 1.0
var _audio_previous_flaps := 1.0
var _audio_previous_impulse := 0.0
var _feedback_clock := 0.0
var _crash_shown := false
var _restart_action: Callable
var ground_ops: Node3D
var traffic: Node3D
var player_mode := "pilot"
var player_position := Vector3.ZERO
var cabin_position := Vector3.ZERO
var look_yaw := 0.0
var look_pitch := 0.0
var operations_panel: Control
var operations_status: Label
var operation_tab := 0
var _radio_message := ""
var _resume_available := false
var _restoring_flight := false
var _instrument_timer := 0.0
var _cargo_advanced := false
var _context_command := "brakes"
var _person_ground_speed := 0.0
var _operations_was_paused := false
var _camera_offset := Vector3.ZERO
var _camera_motion := Vector3.ZERO
var _cockpit_headlight: SpotLight3D
var _horizon_haze: MeshInstance3D


# Public E175 cabin-only shadow ownership. The normal Catalog route builds the actor.
const E175_CABIN_SPLIT147 := 0.015288138762116432 # FP32 0x3c7a7b1a
var _e175_cabin_ready_actor: Node3D
var _e175_cabin_owned_sun: DirectionalLight3D
var _e175_cabin_original_split := 0.0
var _e175_cabin_yielded := false


func _e175_cabin_eligible() -> bool:
	if not flying or model.crashed or _restoring_flight or player_mode != "cabin" or cockpit:
		return false
	if str(model.profile.get("id", "")) != "aurora_j90" or str(model.profile.get("reference_id", "")) != "e175_original":
		return false
	for node in [world, aircraft, sunlight, camera, _e175_cabin_ready_actor]:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			return false
	if aircraft != _e175_cabin_ready_actor:
		return false
	var actor_script: Script = aircraft.get_script() as Script
	if actor_script == null or actor_script.resource_path != "res://aircraft_visuals/e175_aircraft.gd":
		return false
	var has_ready := false
	var has_mode := false
	for property: Dictionary in aircraft.get_property_list():
		if str(property.name) == "source086_ready" and int(property.type) == TYPE_BOOL:
			has_ready = true
		if str(property.name) == "_mode" and int(property.type) == TYPE_STRING:
			has_mode = true
	if not has_ready or not has_mode:
		return false
	return bool(aircraft.get("source086_ready")) and str(aircraft.get("_mode")) == "cabin" and camera.get_parent() == self and camera.is_inside_tree() and camera.get_viewport().get_camera_3d() == camera

func _e175_cabin_sync() -> void:
	if not _e175_cabin_eligible():
		_e175_cabin_release(not flying or model.crashed or _restoring_flight or player_mode != "cabin" or cockpit)
		return
	if is_instance_valid(_e175_cabin_owned_sun):
		if _e175_cabin_owned_sun != sunlight:
			_e175_cabin_release(false)
		elif PackedFloat32Array([_e175_cabin_owned_sun.directional_shadow_split_1]).to_byte_array().decode_u32(0) != 0x3c7a7b1a:
			_e175_cabin_yielded = true
			_e175_cabin_owned_sun = null
			_e175_cabin_original_split = 0.0
			return
		else:
			return
	if _e175_cabin_yielded:
		return
	_e175_cabin_owned_sun = sunlight
	_e175_cabin_original_split = sunlight.directional_shadow_split_1
	sunlight.directional_shadow_split_1 = E175_CABIN_SPLIT147

func _e175_cabin_release(end_interval: bool = true) -> void:
	if is_instance_valid(_e175_cabin_owned_sun):
		if PackedFloat32Array([_e175_cabin_owned_sun.directional_shadow_split_1]).to_byte_array().decode_u32(0) == 0x3c7a7b1a:
			_e175_cabin_owned_sun.directional_shadow_split_1 = _e175_cabin_original_split
		else:
			_e175_cabin_yielded = true
	_e175_cabin_owned_sun = null
	_e175_cabin_original_split = 0.0
	if end_interval:
		_e175_cabin_yielded = false


func _ready() -> void:
	# Android Back belongs to the topmost game layer, not automatic app exit.
	get_tree().quit_on_go_back = false
	var startup_error:String=Portable152.startup_error()
	if not startup_error.is_empty():
		_fail_portable152(startup_error)
		return
	if not _read_portable_validation154():
		return
	fleet = Catalog.profiles()
	if Portable152.is_candidate_mode():
		if fleet.is_empty():
			_fail_portable152("portable_fleet_empty")
			return
		for profile:Dictionary in fleet:
			var error:String=Catalog.profile_error152(profile)
			if not error.is_empty():
				_fail_portable152(str(profile.get("id",""))+":"+error)
				return
	_load_save()
	_resume_available = FileAccess.file_exists(FLIGHT_SAVE_PATH)
	_build_lighting()
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.35
	camera.far = 20000.0
	add_child(camera)
	camera.current = true
	_horizon_haze=HorizonHaze.new()
	camera.add_child(_horizon_haze)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	hud = HUD.new()
	ui_layer.add_child(hud)
	hud.action.connect(_on_hud_action)
	hud.visible = false
	hud.sensitivity = control_sensitivity
	get_window().size_changed.connect(hud.release_pointers)
	_build_audio()
	_build_world()
	if not _build_aircraft():return
	_build_menu()
	_apply_environment()
	_apply_quality()
	if "--smoke-flight" in OS.get_cmdline_user_args():
		start_flight()
		if not _portable_error152.is_empty():return
	if "--screenshot-menu" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://menu.png")
	call_deferred("_dispatch_portable_validation154")

func _read_portable_validation154() -> bool:
	var seen := false
	for argument: String in OS.get_cmdline_user_args():
		if argument != "--portable-validation154" and not argument.begins_with("--portable-validation154="):
			continue
		if seen:
			_fail_portable152("portable_validation154_duplicate_argument")
			return false
		seen = true
		if argument == "--portable-validation154" or argument == "--portable-validation154=":
			_fail_portable152("portable_validation154_missing_mode")
			return false
		_portable_validation_mode154 = argument.substr("--portable-validation154=".length())
		if not _portable_validation_mode154 in ["features", "build", "save", "resume"]:
			_fail_portable152("portable_validation154_unknown_mode:" + _portable_validation_mode154)
			return false
	return true

func _dispatch_portable_validation154() -> void:
	if not _portable_error152.is_empty():
		return
	if not is_node_ready() or get_tree().current_scene != self:
		_fail_portable152("portable_validation154_main_not_ready_current")
		return
	if _portable_validation_mode154.is_empty():
		print(JSON.stringify({"stage":"normal_main_ready154","main_instance_id":get_instance_id(),"main_ready":is_node_ready(),"current_scene_is_main":get_tree().current_scene == self,"scene_file_path":scene_file_path,"world_present":is_instance_valid(world),"aircraft_present":is_instance_valid(aircraft),"menu_present":is_instance_valid(menu)}))
		return
	var validation_script := load("res://qa/portable_validation154.gd") as GDScript
	if validation_script == null or not validation_script.can_instantiate():
		_fail_portable152("portable_validation154_script_unavailable")
		return
	var validation: Node = validation_script.new() as Node
	if validation == null:
		_fail_portable152("portable_validation154_node_unavailable")
		return
	if not validation.has_method("start"):
		validation.free()
		_fail_portable152("portable_validation154_start_unavailable")
		return
	get_tree().root.add_child(validation)
	validation.call("start", self, _portable_validation_mode154)

func _build_lighting() -> void:
	_e175_cabin_release()
	_e175_cabin_ready_actor = null
	environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	_procedural_sky_material=sm
	sm.sky_top_color = Color("367ba5")
	sm.sky_horizon_color = Color("a8c5da")
	sm.ground_bottom_color = Color("233a44")
	sm.ground_horizon_color = Color("aebbc2")
	sm.sun_angle_max = 8.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d4e8eb")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Native swatch calibration preserves painted white and middle-gray detail.
	# Keep the real sky/sun presets; do not darken aircraft albedo to hide clipping.
	env.tonemap_white = 6.0
	env.tonemap_exposure = 0.75
	env.fog_enabled = true
	env.fog_density = 0.000055
	env.fog_light_color = Color("97bfcb")
	environment.environment = env
	add_child(environment)
	sunlight = DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-35,-32,0)
	sunlight.light_energy = 1.3
	sunlight.directional_shadow_max_distance = 850.0
	add_child(sunlight)

func _apply_environment() -> void:
	if environment == null:
		return
	var env: Environment = environment.environment
	var sky_mat: ProceduralSkyMaterial = _procedural_sky_material
	env.sky.sky_material=sky_mat
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.fog_sky_affect=1.0
	if selected_time == 0:
		sunlight.rotation_degrees = Vector3(-35,-32,0)
		sunlight.light_color = Color("fff0d5")
		sunlight.light_energy = 1.25
		env.ambient_light_energy = 0.38
		sky_mat.sky_top_color = Color("367ba5")
		sky_mat.sky_horizon_color = Color("a8c5da")
	elif selected_time == 1:
		sunlight.rotation_degrees = Vector3(-12,-65,0)
		sunlight.light_color = Color("ffb368")
		sunlight.light_energy = 1.5
		env.ambient_light_energy = 0.52
		sky_mat.sky_top_color = Color("527c98")
		sky_mat.sky_horizon_color = Color("edbb92")
	else:
		sunlight.rotation_degrees = Vector3(-24,-70,0)
		sunlight.light_color = Color("a9c6ff")
		sunlight.light_energy = 0.26
		env.ambient_light_energy = 0.3
		sky_mat.sky_top_color = Color("091828")
		sky_mat.sky_horizon_color = Color("2e4c65")
	env.fog_density = [0.000055,0.0001,0.00046][selected_weather]
	env.fog_light_color = sky_mat.sky_horizon_color
	# Verified CC0 sky-only HDRI: illumination/environment, never a landscape
	# screenshot behind the cockpit. Other regions/times retain procedural sky.
	var hdri_path:="res://assets/cc0/polyhaven/sunflowers_puresky_2k.hdr"
	if selected_time==0 and ResourceLoader.exists(hdri_path):
		if _pelican_daylight_material==null:
			_pelican_daylight_material=PanoramaSkyMaterial.new()
			_pelican_daylight_material.panorama=load(hdri_path)
			_pelican_daylight_material.energy_multiplier=0.8
		env.sky.sky_material=_pelican_daylight_material
		env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy=0.55
		sunlight.light_energy=0.45
		sunlight.light_color=Color("fff4e5")
		env.fog_density=[0.00004,0.00009,0.00046][selected_weather]
		env.fog_sky_affect=[0.08,0.2,0.85][selected_weather]
		env.fog_light_color=Color("b7c8d6")
	model.wind = [Vector3.ZERO,Vector3(3.3,0,1.5),Vector3(1.2,0,-2.0)][selected_weather]
	model.turbulence = [0.0,0.45,0.20][selected_weather]
	if _mission_weather_override=="crosswind":
		model.wind=Vector3(7.0,0,2.0)
		model.turbulence=0.35
		env.fog_density=0.00022
		env.fog_sky_affect=0.55

	if is_instance_valid(world) and world.has_method("set_water_environment"):world.set_water_environment(selected_time)
	DisplaySky.apply_to_environment(env,quality,selected_time,true)
	_update_horizon_haze()

func _apply_quality() -> void:
	get_viewport().scaling_3d_scale = [0.5,0.7,1.0][quality]
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X
	sunlight.shadow_enabled = quality >= 1
	if _fighter_exhaust!=null:_fighter_exhaust.set_quality(quality)
	if is_instance_valid(environment) and environment.environment!=null and environment.environment.sky!=null:
		DisplaySky.apply_to_environment(environment.environment,quality,selected_time,true)
		_update_horizon_haze()

func _update_horizon_haze()->void:
	if is_instance_valid(_horizon_haze) and is_instance_valid(environment):
		_horizon_haze.configure(environment.environment,selected_time,true)

func _build_world() -> void:
	_e175_cabin_release()
	_e175_cabin_ready_actor = null
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = World.new()
	add_child(world)
	world.build(selected_region)
	hud.airports = world.airports

func _fail_portable152(error:String)->void:
	if not _portable_error152.is_empty():return
	_portable_error152=error
	flying=false
	paused=true
	process_mode=Node.PROCESS_MODE_DISABLED
	push_error("Portable startup/construction rejected: "+error)
	get_tree().quit(1)

func _build_aircraft() -> bool:
	if not _portable_error152.is_empty():return false
	_e175_cabin_release()
	_e175_cabin_ready_actor = null
	if _fighter_exhaust!=null:_fighter_exhaust.clear()
	if is_instance_valid(aircraft):
		remove_child(aircraft)
		aircraft.queue_free()
	aircraft = Catalog.create_aircraft(fleet[selected_aircraft])
	if aircraft==null:
		_fail_portable152("aircraft_create_failed:"+str(fleet[selected_aircraft].id))
		return false
	add_child(aircraft)
	aircraft.build(Catalog.visual_profile(fleet[selected_aircraft]))
	var construction_error:String=Catalog.construction_error152(fleet[selected_aircraft],aircraft)
	if not construction_error.is_empty():
		remove_child(aircraft)
		aircraft.free()
		aircraft=null
		_fail_portable152(construction_error)
		return false
	var finish157:Dictionary=preload("res://aircraft_visuals/refinement156/civil_finish156.gd").apply(aircraft,fleet[selected_aircraft])
	if str(finish157.get("status",""))=="error":
		_fail_portable152("civil_finish157:"+str(finish157));return false
	_live_cockpit157 = not aircraft.find_children("*", "SubViewport", true, false).is_empty()
	_fighter_exhaust=preload("res://aircraft_visuals/fighter_exhaust.gd").new()
	_fighter_exhaust.configure(aircraft,Catalog.visual_profile(fleet[selected_aircraft]),quality)
	var spawn: Vector3 = world.initial_spawn()
	spawn.y = world.height_at(spawn.x,spawn.z)+float(fleet[selected_aircraft].gear_height)+0.15
	var spawn_cg:Vector3=fleet[selected_aircraft].get("physics_cg_offset",Vector3.ZERO)
	# gear_height already includes the vertical COM shift; translate only X/Z.
	spawn+=Basis(Vector3.UP,float(world.airports[0].heading))*Vector3(spawn_cg.x,0,spawn_cg.z)
	model.configure(fleet[selected_aircraft],spawn,world.airports[0].heading)
	model.fuel=selected_fuel_fraction
	if model.profile.has("parked_nacelle_blend"):
		model.vtol_blend=clampf(float(model.profile.parked_nacelle_blend),0,1)
		model.nacelle_blend=model.vtol_blend
	_set_powerplant_audio(str(model.profile.get("family","propeller")))
	model.assist = flight_assist
	collisions.configure(fleet[selected_aircraft])
	model.external_collision_detection=true
	_sync_aircraft_pose()
	_saved_distance = 0.0
	_saved_minutes = 0.0
	_saved_landings = 0
	if str(model.profile.get("id", "")) == "aurora_j90" and str(model.profile.get("reference_id", "")) == "e175_original" and is_instance_valid(aircraft) and not aircraft.is_queued_for_deletion():
		var actor_script: Script = aircraft.get_script() as Script
		if actor_script != null and actor_script.resource_path == "res://aircraft_visuals/e175_aircraft.gd":
			var has_ready := false
			var has_mode := false
			for property: Dictionary in aircraft.get_property_list():
				if str(property.name) == "source086_ready" and int(property.type) == TYPE_BOOL:
					has_ready = true
				if str(property.name) == "_mode" and int(property.type) == TYPE_STRING:
					has_mode = true
			if has_ready and has_mode and bool(aircraft.get("source086_ready")):
				_e175_cabin_ready_actor = aircraft
	return true

func _sync_aircraft_pose()->void:
	aircraft.global_transform=Catalog.visual_transform(model)

func _build_menu() -> void:
	if is_instance_valid(menu):
		menu.hide()
		menu.queue_free()
	menu=Control.new()
	menu.theme=_interface_theme157()
	menu.name="Preparation157"
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(menu)
	# The real aircraft and scenery remain the dominant surface, without a dimming card.
	var brand:=_label("云际群岛",24,Color("f4f6f7"))
	brand.name="PrepBrand"
	brand.add_theme_color_override("font_shadow_color",Color(0,0,0,.6))
	brand.add_theme_constant_override("shadow_offset_y",2)
	menu.add_child(brand)
	var information:=VBoxContainer.new()
	information.name="PrepAircraftCaption"
	information.add_theme_constant_override("separation",5)
	menu.add_child(information)
	menu_description=_label("",30,Color("f4f6f7"))
	menu_description.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	menu_description.add_theme_color_override("font_shadow_color",Color(0,0,0,.65))
	menu_description.add_theme_constant_override("shadow_offset_y",2)
	information.add_child(menu_description)
	menu_stats=_label("",15,Color("e0e5e8"))
	menu_stats.add_theme_color_override("font_shadow_color",Color(0,0,0,.65))
	menu_stats.add_theme_constant_override("shadow_offset_y",2)
	information.add_child(menu_stats)
	var navigation:=HBoxContainer.new()
	navigation.name="PrepNavigation"
	navigation.add_theme_constant_override("separation",8)
	menu.add_child(navigation)
	navigation.add_child(_prep157_button("任务与委托",_show_mission_board))
	navigation.add_child(_prep157_button("操纵指南",_show_help))
	navigation.add_child(_prep157_button("设置",func():_prep157_open("settings")))
	var rail:=PanelContainer.new()
	rail.name="PrepRail"
	rail.add_theme_stylebox_override("panel",_prep157_surface(Color(.065,.077,.09,.94),12))
	menu.add_child(rail)
	var outer:=VBoxContainer.new()
	outer.add_theme_constant_override("separation",14)
	rail.add_child(outer)
	outer.add_child(_label("飞行准备",23,Color("f0f3f5")))
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",16)
	scroll.add_child(body)
	for entry:Array in [["机型","PrepAircraft","aircraft"],["地点","PrepLocation","location"],["条件","PrepConditions","conditions"],["飞行方式","PrepMode","flight"]]:
		var section:=VBoxContainer.new()
		section.add_theme_constant_override("separation",5)
		body.add_child(section)
		section.add_child(_label(str(entry[0]),12,Color("9faab5")))
		var page:String=str(entry[2])
		var action:=_prep157_button("",func():_prep157_open(page))
		action.name=str(entry[1])
		action.alignment=HORIZONTAL_ALIGNMENT_LEFT
		action.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		section.add_child(action)
	var warning:=_label("",13,Color("e4bc7a"))
	warning.name="PrepWarning"
	warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(warning)
	var launch:=_prep157_button("开始飞行",_prep157_launch,true)
	launch.name="PrepLaunch"
	launch.custom_minimum_size.y=54
	outer.add_child(launch)
	_resume_available=FileAccess.file_exists(FLIGHT_SAVE_PATH)
	if _resume_available:
		outer.add_child(_prep157_button("继续上次飞行",_resume_flight))
	menu.resized.connect(_prep157_layout)
	_prep157_layout()
	_update_menu_details()

func _start_quality_flight() -> void:
	selected_aircraft=0
	selected_region=0
	selected_mode=0
	selected_time=0
	selected_weather=0
	selected_destination=1
	selected_mission_id="region_0_circuit"
	selected_fuel_fraction=1.0
	dispatch_fuel_explicit165=false
	_build_world()
	start_flight()
	if not _portable_error152.is_empty():return
	# The focused trial is a circuit back to its departure field.
	destination=0
	ground_ops.destination_index=0

func _show_custom_dispatch() -> void:
	# Legacy mission/reference callbacks still arrive here. Preserve a live preview draft.
	_prep157_open(str(get_meta("prep157_page","flight")))

func _label(text: String, size: int, color: Color=Color("edf4ed")) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",color)
	return node

func _style(color: Color, radius: int=10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	style.border_color = Color(0.5,0.75,0.7,0.22)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _button(text: String, callback: Callable, primary: bool=false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_stylebox_override("normal",_style(Color("62c9e0") if primary else Color("203340")))
	b.add_theme_stylebox_override("hover",_style(Color("98e5f0") if primary else Color("304b5a")))
	b.add_theme_stylebox_override("pressed",_style(Color("4998ad")))
	b.add_theme_stylebox_override("disabled",_style(Color("1a2a35")))
	b.add_theme_color_override("font_disabled_color",Color("829da8"))
	if primary:
		b.add_theme_color_override("font_color",Color("102e30"))
		b.add_theme_color_override("font_hover_color",Color("102e30"))
	b.pressed.connect(callback)
	return b

func _option_row(parent: Node, title: String, choices: Array, initial: int, callback: Callable) -> void:
	var wrap := VBoxContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_theme_constant_override("separation",3)
	parent.add_child(wrap)
	wrap.add_child(_label(title,12,Color("90b8bc")))
	var option := OptionButton.new()
	option.custom_minimum_size.y = 32
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size",16)
	option.add_theme_stylebox_override("normal",_style(Color("163640"),7))
	for choice in choices:
		option.add_item(str(choice))
	option.selected = initial
	option.item_selected.connect(callback)
	wrap.add_child(option)

func _update_menu_details() -> void:
	if not is_instance_valid(menu_description) or not is_instance_valid(menu):return
	var p:Dictionary=fleet[selected_aircraft]
	menu_description.text=str(p.name)
	var families:Dictionary={"helicopter":"直升机","fighter":"喷气战斗机","airliner":"支线客机","tanker":"空中加油机","transport":"运输机","propeller":"螺旋桨飞机"}
	var category:String=str(families.get(str(p.get("family","propeller")),"固定翼飞机"))
	if bool(p.get("vtol",false)):category="倾转旋翼机"
	elif bool(p.get("floatplane",false)):category="水上飞机"
	menu_stats.text=category+" · "+_prep157_region_name(selected_region)
	for entry:Array in [["PrepAircraft",str(p.name)+"  ›"],["PrepLocation",_prep157_region_name(selected_region)+"  ›"],["PrepConditions",SKY_TIMES[selected_time]+" · "+WEATHER[selected_weather]+"  ›"],["PrepMode",(MODES[selected_mode] if selected_mission_id.is_empty() else _selected_mission_title())+"  ›"]]:
		var button:Button=menu.find_child(str(entry[0]),true,false) as Button
		if button!=null:button.text=str(entry[1])
	var warning:Label=menu.find_child("PrepWarning",true,false) as Label
	if warning!=null:
		warning.text=""
		if bool(p.get("integration_pending",false)):
			warning.text="该机型仍在验证，暂未开放驾驶。"
		elif float(p.get("minimum_runway_m",0))>float(world.airports[0].length):
			warning.text="当前跑道偏短，请检查地点与载重。"
		elif float(p.mass)>=30000:
			warning.text="重型机起飞前请检查燃油与跑道余量。"
		warning.visible=not warning.text.is_empty()
	var launch:Button=menu.find_child("PrepLaunch",true,false) as Button
	if launch!=null:
		launch.disabled=bool(p.get("integration_pending",false))
		launch.text="尚未开放驾驶" if launch.disabled else "开始飞行"

func start_flight() -> void:
	if bool(fleet[selected_aircraft].get("integration_pending",false)):
		_show_aircraft_reference()
		return
	if str(fleet[selected_aircraft].get("family","propeller"))=="helicopter" and selected_mode in [2,3,4]:selected_mode=0
	_cargo_advanced=false
	_mission_weather_override=""
	_mission_last_stage=-1
	_mission_last_phase="idle"
	_mission_start_applied=false
	if not selected_mission_id.is_empty(): selected_mode=1 if selected_mission_id.ends_with("supply") or selected_mission_id.ends_with("airdrop") else 0
	_clear_rings()
	_close_operations()
	if not _build_aircraft():return
	_build_simulation_systems()
	menu.visible = false
	flying = true
	paused = false
	_crash_shown = false
	mission_complete = false
	cockpit = true
	aircraft.set_view_mode("cockpit")
	_camera_offset=Vector3.ZERO
	_camera_motion=Vector3.ZERO
	ring_index = 0
	school_stage = 0
	destination = selected_destination
	cargo_kg = 0.0
	model.payload_fraction = 0.0
	model.brakes = true
	if bool(model.profile.get("floatplane",false)) and str(model.profile.get("reference_id","")).begins_with("dhc6_"):
		model.flaps=2;model.flap_extension=2
	ground_ops.destination_index = destination
	player_mode = "pilot"
	look_yaw = 0.0
	look_pitch = 0.0
	hud.movement_mode = "pilot"
	hud.visible = true
	hud.active = true
	hud.reset_controls()
	hud.sensitivity = control_sensitivity
	_remove_overlay()
	if is_instance_valid(pause_overlay):
		pause_overlay.queue_free()
	if selected_mode == 2:
		_build_circuit()
	elif selected_mode == 3:
		destination = 0
		var runway: Dictionary = world.airports[destination]
		var runway_basis:=Basis(Vector3.UP,float(runway.heading))
		model.brakes = false
		model.position = Vector3(runway.position)+runway_basis*Vector3(0,float(model.profile.gear_height)+100,float(runway.length)*.5+1500)
		model.heading = float(runway.heading)
		model.grounded = false
		model.vtol_blend=0.0
		model.nacelle_blend=0.0
		model.has_flown = true
		model.flaps = 2
		model.flap_extension = 2.0
		model.gear_extension = 1.0
		model.speed = model.stall_speed_current()*float(model.profile.get("game_approach_speed_ratio",1.35))
		model.velocity=runway_basis*Vector3(0,-model.speed*.0524,-model.speed)
		model.vertical_speed=model.velocity.y
		model.throttle = 0.4
		model.engine_spool = 0.65
		model.engine_spools.fill(0.65)
		model.trim = model.trim_for_speed(model.speed)
		model.pitch = model.trim_angle(model.speed)-.0524
		model.orientation=Quaternion(runway_basis*Basis(Vector3.RIGHT,model.pitch))
		model.indicated_airspeed=model.speed*sqrt(model.density_at(model.position.y)/Model.RHO0)
		hud.throttle = model.throttle
	_apply_environment()
	_sync_aircraft_pose()
	_update_camera(1.0,true)
	set_notice("当前游戏失速估计 %d 节；起飞须留足速度与跑道余量" % int(model.stall_speed_current()*sqrt(model.density_at(model.position.y)/Model.RHO0)*1.94384) if bool(model.profile.get("uncalibrated_rotation_guidance",false)) else "松刹车，全油门，约 %d 节轻拉起飞" % int(_game_rotation_ias_knots()),7.0)
	if bool(model.profile.get("vtol",false)) and model.nacelle_blend>.5:set_notice("发动机舱已竖起：渐加油门悬停，获得离地间距后再转换前飞",10)
	if _family()=="helicopter": set_notice("左侧总距保持 0，等待旋翼转速建立；逐步提高总距，右杆控制倾斜，脚蹬控制航向",10)
	if selected_mode == 3:
		set_notice("跑道正前方，调整油门、拉平并刹车",7.0)
	if selected_mode == 1:
		set_notice("货运：打开系统→地勤，先用卡车从仓库装货",9.0)
	_configure_missions()
	if not selected_mission_id.is_empty():
		if mission_director.start(selected_mission_id):
			_initialize_mission_start(mission_director.mission)
			support_ops.start_for_mission(selected_mission_id,_mission_initial_site())
			if selected_mission_id.ends_with("airdrop"):ground_ops.set_mission_drop_site(_mission_initial_site())
			destination=0 if selected_mission_id.ends_with("circuit") else 1
			ground_ops.destination_index=destination
			set_notice("空中起始训练：已开启高度和航向保持，可手动接管" if _mission_start_applied else str(mission_director.status().objective),8)
		else:
			selected_mission_id=""
			set_notice("当前机型或场地不支持所选任务，已进入自由飞行",8)
	else:
		mission_director.mission={}
		mission_director.phase="idle"

func _build_circuit() -> void:
	var a: Vector3 = world.airports[0].position
	var b: Vector3 = world.airports[1].position
	var c: Vector3 = world.airports[2].position
	var waypoints := [a+Vector3(0,0,-1100),a.lerp(b,0.5),b+Vector3(300,0,0),b.lerp(c,0.5),c+Vector3(0,0,250),c.lerp(a,0.5)]
	for p in waypoints:
		p.y = world.height_at(p.x,p.z)+240.0
		rings.append(p)
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 83.0
		mesh.outer_radius = 88.0
		mesh.rings = 24
		mesh.ring_segments = 8
		ring.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("eac36d")
		mat.emission_enabled = true
		mat.emission = Color("9a7a31")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = mat
		add_child(ring)
		ring.position = p
		ring.rotation.x = PI/2
		ring_nodes.append(ring)
	_update_ring_visibility()

func _clear_rings() -> void:
	for ring in ring_nodes:
		if is_instance_valid(ring):
			ring.queue_free()
	rings.clear()
	ring_nodes.clear()

func _update_ring_visibility() -> void:
	for i in range(ring_nodes.size()):
		ring_nodes[i].visible = i >= ring_index and i <= ring_index+1

func _physics_process(delta: float) -> void:
	if not flying or paused:
		return
	if model.crashed:
		if not _crash_shown:
			_crash_shown = true
			_step_missions(delta)
			_show_crash()
		return
	var controls := Vector3(hud.stick.x,hud.stick.y,hud.get_rudder())
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): controls.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): controls.x += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): controls.y += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): controls.y -= 1.0
	if Input.is_physical_key_pressed(KEY_Q): controls.z -= 1.0
	if Input.is_physical_key_pressed(KEY_E): controls.z += 1.0
	controls = controls.clamp(Vector3(-1,-1,-1),Vector3(1,1,1))
	if Input.is_physical_key_pressed(KEY_SHIFT): hud.throttle = minf(1.0,hud.throttle+delta*0.3)
	if Input.is_physical_key_pressed(KEY_CTRL): hud.throttle = maxf(0.0,hud.throttle-delta*0.3)
	if player_mode == "pilot":
		var pilot_look:Vector2=hud.consume_look()
		if cockpit:
			look_yaw=clampf(look_yaw-pilot_look.x*.003,-1.2,1.2)
			look_pitch=clampf(look_pitch-pilot_look.y*.003,-.65,.55)
		if Input.is_physical_key_pressed(KEY_BRACKETRIGHT): model.trim=clampf(model.trim+delta*0.12,-1,1)
		if Input.is_physical_key_pressed(KEY_BRACKETLEFT): model.trim=clampf(model.trim-delta*0.12,-1,1)
		model.throttle = hud.throttle
	var flight_controls: Vector3 = controls if player_mode=="pilot" else Vector3.ZERO
	if is_instance_valid(ground_ops):
		ground_ops.non_cargo_payload_kg=float(support_ops.status().get("rescue_payload_kg",0))
		cargo_kg = ground_ops.aircraft_cargo_kg
		model.payload_fraction = cargo_kg/maxf(float(model.profile.cargo),1.0)
		model.payload_mass_kg = cargo_kg+float(support_ops.status().get("rescue_payload_kg",0))
		model.cargo_door_open = ground_ops.ramp_open
	var vehicle_input:Dictionary={"driving":player_mode=="vehicle","controls":Vector2(clampf(controls.x+controls.z,-1,1),controls.y),"throttle":-controls.y*maxf(0.25,hud.throttle) if player_mode=="vehicle" else 0.0}
	if not _advance_checked_flight(delta,flight_controls,0,0.0,vehicle_input):
		_toggle_pause()
		set_notice("碰撞检查超出本帧安全预算，已暂停并回滚全部飞行状态："+_collision_reason,20)
		return
	if player_mode!="pilot":_update_person(delta,controls)
	if is_instance_valid(ground_ops):ground_ops.finish_accepted_step(delta)
	if is_instance_valid(ground_ops):_mission_events.append_array(ground_ops.drain_drop_receipts())
	if is_instance_valid(support_ops):
		model.payload_mass_kg=cargo_kg+float(support_ops.status().get("rescue_payload_kg",0))
		_mission_events.append_array(support_ops.drain_events())
	_sync_aircraft_pose()
	if model.autopilot_enabled and model.nacelle_blend>0.85 and player_mode=="pilot": hud.throttle=model.throttle
	aircraft.animate(delta,model.engine_spool,model.gear_down,model.flaps,model.nacelle_blend)
	if is_instance_valid(ground_ops):
		aircraft.set_ramp_open(ground_ops.ramp_open)
		aircraft.set_cargo_load(cargo_kg)
	aircraft.update_damage(model.component_health)
	if aircraft.has_method("update_component_damage"):aircraft.update_component_damage(collisions.damage.visual_states())
	_update_debris_visuals()
	_instrument_timer += delta
	if _instrument_timer>0.075:
		_instrument_timer = 0.0
		aircraft.update_instruments(_instrument_data())
		_update_operations_status()
	if is_instance_valid(traffic): traffic.update(delta,model,true)
	_step_missions(delta)
	_check_mission()
	_auto_save_timer += delta
	if _auto_save_timer > 25.0:
		_auto_save_timer = 0.0
		_commit_stats()
		_save()
		_save_flight()

func _instrument_data() -> Dictionary:
	var data: Dictionary = model.telemetry()
	var navigation:Dictionary=_navigation_target()
	var destination_point:Vector3=navigation.position
	var displacement:Vector3=destination_point-model.position
	data["target_bearing"]=fposmod(rad_to_deg(atan2(displacement.x,-displacement.z)),360.0)
	data["target_distance"]=Vector2(displacement.x,displacement.z).length()
	data["destination_code"]=str(navigation.code)
	data["flap_degrees"]=_flap_angle()
	data["flap_marking"]=_flap_marking()
	data.merge({"speed_knots":model.indicated_airspeed*1.94384,"altitude_feet":model.position.y*3.28084,"heading":fposmod(-rad_to_deg(model.heading),360),"pitch":model.pitch,"bank":model.bank,"throttle":model.throttle,"fuel":model.fuel,"gear":model.gear_down,"flaps":model.flaps,"engine_spool":_display_engine_speed_fraction(),"engine_on":model.engines_running,"vertical_speed":model.vertical_speed,"autopilot":model.autopilot_enabled,"target_altitude":model.target_altitude,"target_heading":model.target_heading},true)
	return data

func _update_person(delta: float, controls: Vector3) -> void:
	var look: Vector2 = hud.consume_look()
	look_yaw -= look.x*0.004+controls.z*delta*1.55
	look_pitch = clampf(look_pitch-look.y*0.003,-1.1,1.1)
	if player_mode == "vehicle": return
	var prior_position:Vector3=cabin_position if player_mode=="cabin" else player_position
	var movement := Basis(Vector3.UP,look_yaw)*Vector3(controls.x,0,controls.y)*delta*(2.1 if player_mode=="cabin" else 4.0)
	if player_mode == "cabin":
		cabin_position += movement
		var bounds: AABB = aircraft.cabin_bounds()
		cabin_position = cabin_position.clamp(bounds.position,bounds.end)
	else:
		var target: Vector3 = player_position+movement
		var ground: float = world.height_at(target.x,target.z)
		if not world.water_at(target) and absf(ground-(player_position.y-1.7))<0.8 and world.in_bounds(target,10):
			player_position = Vector3(target.x,ground+1.7,target.z)
	var current_position:Vector3=cabin_position if player_mode=="cabin" else player_position
	_person_ground_speed=current_position.distance_to(prior_position)/maxf(delta,0.0001)

func _process(delta: float) -> void:
	if not _e175_cabin_eligible():
		_e175_cabin_release(not flying or model.crashed or _restoring_flight or player_mode != "cabin" or cockpit)
	if world == null or aircraft == null:
		return
	if not flying:
		_prep157_camera(delta)
	else:
		_update_camera(delta)
		_update_hud()
		if notice_timer > 0.0 and not paused:
			notice_timer -= delta
			if notice_timer <= 0:
				notice = ""
	if flying and paused and hud.systems_open and is_instance_valid(ground_ops):
		if ground_ops.advance_transfer_ui(delta) and operation_tab==1:
			_refresh_cargo_drawer()
	if is_instance_valid(operations_panel):
		_system157_layout()
	_update_fighter_exhaust(0.0 if paused or not flying else delta)
	_update_audio(delta)

func _update_camera(delta: float, snap: bool=false) -> void:
	if not _e175_cabin_eligible():
		_e175_cabin_release(not flying or model.crashed or _restoring_flight or player_mode != "cabin" or cockpit)
	var length: float = model.profile.length
	var framing:float=_camera_framing_extent()
	var basis_heading := Basis(Vector3.UP,model.heading)
	camera.near = 0.06 if cockpit or player_mode=="cabin" else 0.25
	if player_mode == "cabin":
		camera.global_transform = aircraft.global_transform*Transform3D(Basis.from_euler(Vector3(look_pitch,look_yaw,0)),cabin_position)
	elif player_mode == "walk":
		camera.position = player_position
		camera.rotation = Vector3(look_pitch,look_yaw,0)
	elif player_mode == "vehicle":
		var vehicle: Transform3D = ground_ops.get_vehicle_transform()
		var target: Vector3 = vehicle.origin+vehicle.basis*Vector3(0,5.0,10.0)
		camera.position = target if snap else camera.position.lerp(target,1.0-exp(-delta*7))
		camera.look_at(vehicle.origin+Vector3(0,1.8,0))
	elif cockpit:
		var local_pose:Transform3D=aircraft.cockpit_transform()
		if not paused:
			_feedback_clock+=delta
			var force:Vector3=model.specific_force
			var rate:Vector3=model.angular_velocity
			var buffeting:float=model.separation*clampf(model.speed/40.0,0.0,1.0)*0.007 if not model.grounded else 0.0
			var runway_vibration:float=clampf(model.ground_speed()/60.0,0.0,1.0)*model.ground_contact_strength*0.002
			var target_motion:=Vector3(-rate.z*0.025,clampf(-(force.y-9.80665)*0.0015,-0.025,0.025),clampf(force.z*0.002,-0.025,0.025))
			target_motion.y+=(sin(_feedback_clock*63.0)+sin(_feedback_clock*43.0)*0.5)*(buffeting+runway_vibration)
			_camera_offset=target_motion if snap else _camera_offset.lerp(target_motion,1.0-exp(-delta*9.0))
		local_pose.origin+=_camera_offset
		local_pose.basis=local_pose.basis*Basis.from_euler(Vector3(look_pitch,look_yaw,0))
		camera.global_transform=aircraft.global_transform*local_pose
	else:
		var offset := basis_heading*Vector3(0,maxf(5.0,framing*.35),maxf(20.0,framing*1.7))
		var target: Vector3 = model.position+offset
		target.y = maxf(target.y,world.height_at(target.x,target.z)+3.5)
		camera.position = target if snap else camera.position.lerp(target,1.0-exp(-delta*5))
		camera.look_at(model.position+basis_heading*Vector3(0,2,-length*.4),Vector3.UP)
	aircraft.set_visual_distance(camera.position.distance_to(aircraft.position))
	_e175_cabin_sync()

func _update_hud() -> void:
	hud.pilot_look_enabled=cockpit and player_mode=="pilot"
	var target:Vector3=_navigation_target().position
	var nav_position: Vector3 = model.position
	var ground_target_label := ""
	if player_mode=="vehicle":
		nav_position=ground_ops.vehicle_position
		if ground_ops.vehicle_cargo_kg>0 and nav_position.distance_to(world.airports[destination].position)<1000:
			target=ground_ops.dropzone_position
			ground_target_label="货物交付区"
		elif ground_ops.vehicle_cargo_kg>0 or ground_ops.aircraft_cargo_kg>0:
			target=model.position
			ground_target_label="飞机货舱"
		else:
			target=ground_ops.depot_position
			ground_target_label="货运仓库"
	elif player_mode=="walk":
		nav_position=player_position
		target=ground_ops.vehicle_position
		ground_target_label="地勤卡车"
		var door_position:Vector3=aircraft.global_transform*aircraft.door_exit()
		if ground_ops.ramp_open and player_position.distance_to(door_position)<7.0:
			target=door_position
			ground_target_label="机舱门"
	elif player_mode=="cabin":
		nav_position=aircraft.global_transform*cabin_position
		target=aircraft.global_transform*(aircraft.door_exit() if ground_ops.ramp_open else aircraft.cockpit_transform().origin)
		ground_target_label="机舱门" if ground_ops.ramp_open else "驾驶位"
	var dist: float = Vector2(target.x-nav_position.x,target.z-nav_position.z).length()
	var bearing := fposmod(rad_to_deg(atan2(target.x-nav_position.x,-(target.z-nav_position.z))),360)
	var display_speed: float = model.indicated_airspeed*1.94384
	var display_heading: float = fposmod(-rad_to_deg(model.heading),360)
	if player_mode=="vehicle":
		display_speed=ground_ops.vehicle_ground_speed()*3.6
		display_heading=fposmod(-rad_to_deg(ground_ops.vehicle_heading),360)
	elif player_mode=="walk":
		display_speed=_person_ground_speed*3.6
		display_heading=fposmod(-rad_to_deg(look_yaw),360)
	elif player_mode=="cabin":
		display_speed=_person_ground_speed*3.6
		display_heading=fposmod(-rad_to_deg(model.heading+look_yaw),360)
	var title: String = MODES[selected_mode].to_upper()
	var objective := "机场 %d · %.1f km · 航向 %03d°" % [destination+1,dist/1000.0,int(bearing)]
	if selected_mode == 1:
		title = "货运 · 机载 %d kg · 已交付 %d kg" % [int(cargo_kg),int(ground_ops.delivered_kg)]
		objective = "送往 %s · %.1f km / %03d° · 系统→地勤" % [world.airports[destination].name,dist/1000,int(bearing)]
	elif selected_mode == 2:
		title = "穿环挑战 · %d / %d" % [ring_index,rings.size()]
		objective = "穿过金色圆环 · %.1f km / %03d°" % [dist/1000,int(bearing)]
	elif selected_mode == 3:
		objective = "在 %s 安全着陆，并在跑道停稳" % world.airports[0].name
	elif selected_mode == 4:
		var lessons := ["全油门、襟翼1，约 %d 节后轻拉起飞" % int(_game_rotation_ias_knots()),("爬升至 100 米以上，固定起落架保持原位" if bool(model.profile.get("fixed_gear",false)) else "爬升至 100 米以上，并收起落架"), "爬升至 250 米以上，用坡度转弯", "返回机场1，安全着陆并停稳"]
		objective = lessons[mini(school_stage,3)]
	if not ground_target_label.is_empty():
		objective="%s · %.0f m / %03d° · 系统→人员／地勤" % [ground_target_label,dist,int(bearing)]
	if mission_complete:
		title = "任务完成 · 飞行记录已保存"
		objective = "可继续探索，或暂停选择新飞行"
	var alert := notice
	if not world.in_bounds(model.position,800.0):
		alert = "地图边缘：请转向机场区域"
	if float(model.profile.get("mtow_kg",0))>0 and model.current_mass()>float(model.profile.mtow_kg)+0.5:
		alert="超过最大起飞质量：请减载，不能按正常性能起飞"
	if model.cargo_door_warning():
		alert = "货舱门开启：请减速或关闭货舱门"
	if model.stall_warning():
		alert = "旋翼转速不足：减小总距，恢复转速" if _family()=="helicopter" else "失速警告：降低迎角并增加推力"
	elif _family()=="helicopter" and float(model.telemetry().get("vortex_ring",0))>0.45:
		alert="涡环风险：减小下降率，向前移出下洗气流"
	elif model.fuel < 0.12:
		alert = "燃油不足：选择机场着陆补给"
	elif _gear_landing_warning():
		alert = "着陆警告：起落架尚未完全放下"
	var context_action:=""
	var context_enabled:=true
	_context_command="brakes"
	if player_mode=="pilot" and model.grounded:
		context_action="松开刹车" if model.brakes else "施加刹车"
	elif player_mode=="cabin":
		context_action="回驾驶位"
		_context_command="pilot"
	elif player_mode=="vehicle":
		context_action="下车" if ground_ops.vehicle_is_stopped(.5) else "停稳后才能下车"
		context_enabled=ground_ops.vehicle_is_stopped(.5)
		_context_command="vehicle"
	elif player_mode=="walk":
		if ground_target_label=="机舱门":
			context_action="登机"
			_context_command="pilot"
		elif player_position.distance_to(ground_ops.vehicle_position+Vector3(0,1.2,0))<7.0 and ground_ops.vehicle_is_stopped(.7):
			context_action="上车"
			_context_command="vehicle"
	hud.metrics = {"live_cockpit_instruments":_live_cockpit157,"look_displaced":absf(look_yaw)+absf(look_pitch)>.012,"local_target":ground_target_label,"local_distance":dist,"context_enabled":context_enabled,"speed":display_speed,"alt":model.position.y*3.28084,"vs":model.vertical_speed*196.8504,"fuel":model.fuel,"heading":display_heading,"pitch":model.pitch,"bank":model.bank,"title":title,"objective":objective,"notice":alert,"position":nav_position,"nav_target":target,"destination":destination,"plane":model.profile.name,"gear":model.gear_down,"gear_position":model.gear_extension,"flaps":model.flaps,"flap_label":_flap_marking(),"flap_degrees":_flap_angle(),"flap_position":model.flap_extension,"brakes":model.brakes,"assist":model.assist,"cockpit":cockpit,"is_vtol":model.profile.vtol,"vtol":model.nacelle_blend,"mode":player_mode,"mission_status":mission_director.status(),"autopilot":model.autopilot_enabled,"context_action":context_action,"traffic_contacts":traffic.contacts(),"systems":"发动机 %d%% · 迎角 %.1f° · 配平 %+0.2f · AP %s" % [int(_display_engine_speed_fraction()*100),float(model.telemetry().get("aoa_deg",0)),model.trim,"开" if model.autopilot_enabled else "关"]}

	hud.metrics.merge({"family":_family(),"has_flaps":_control_schema().get("has_flaps",true),"retractable_gear":_control_schema().get("retractable_gear",true),"power_label":"总距" if _family()=="helicopter" else "油门","afterburner":float(model.telemetry().get("afterburner",0)),"rotor_rpm":float(model.telemetry().get("rotor_rpm_actual",0))},true)

	hud.metrics.merge({"engine_spool":_display_engine_speed_fraction(),"engine_running":model.engines_running,"trim":model.trim,"aoa":float(model.telemetry().get("aoa_deg",0)),"grounded":model.grounded,"engine_enabled":model.engine_enabled.duplicate(),"engine_spools":model.engine_spools.duplicate(),"flap_detent_count":int(model.profile.get("flap_preset_count",model.profile.get("flap_detent_count",3)))},true)

func _gear_landing_warning()->bool:
	# Retraction during a normal positive climb is not a landing warning.
	if model.grounded or model.profile.floatplane or model.gear_extension>=0.97: return false
	var agl:float=model.altitude_agl(world)
	if agl>=80.0: return false
	var landing_flaps:bool=model.flap_extension>=1.5
	var low_power:bool=model.throttle<0.45
	var descending_approach:bool=model.vertical_speed < -0.5 and (landing_flaps or low_power or agl<25.0)
	var landing_flare:bool=landing_flaps and model.throttle<0.6 and model.vertical_speed<=0.25
	return descending_approach or landing_flare

func _check_mission() -> void:
	if model.crashed or mission_complete:
		return
	if model.touchdown_count > _saved_landings:
		set_notice("接地下降率 %.1f m/s · 请刹车停稳" % absf(model.last_touchdown_rate),5.0)
		_commit_stats()
		_save()
	if not selected_mission_id.is_empty(): return
	var on_destination: bool = world.runway_at(model.position) == destination
	if selected_mode == 1 and ground_ops.delivered_kg >= ground_ops.cargo_start_kg-0.1:
		_complete_mission()
	elif selected_mode == 3 and model.has_flown and model.grounded and model.ground_speed() < 3.0 and on_destination:
		_complete_mission()
	elif selected_mode == 2 and ring_index < rings.size():
		if model.position.distance_to(rings[ring_index]) < 87.0:
			ring_index += 1
			_update_ring_visibility()
			set_notice("通过检查点 %d / %d" % [ring_index,rings.size()],3.0)
			if ring_index == rings.size():
				_complete_mission()
	elif selected_mode == 4:
		if school_stage == 0 and model.has_flown:
			school_stage = 1
			set_notice("已起飞！继续爬升，固定起落架保持原位" if bool(model.profile.get("fixed_gear",false)) else "已起飞！继续爬升并收起落架",4.0)
		elif school_stage == 1 and model.altitude_agl(world)>100 and (bool(model.profile.get("fixed_gear",false)) or not model.gear_down):
			school_stage = 2
		elif school_stage == 2 and model.altitude_agl(world)>250 and absf(model.bank)>0.28:
			school_stage = 3
			destination = 0
		elif school_stage == 3 and model.grounded and model.ground_speed()<3 and world.runway_at(model.position)==0:
			_complete_mission()

func _complete_mission() -> void:
	mission_complete = true
	if selected_mode == 1:
		set_notice("货物已送达，地勤任务完成",8.0)
	records.missions += 1
	_commit_stats()
	_save()
	set_notice("任务完成，已记录本次飞行",8.0)

func set_notice(message: String, seconds: float=4.0) -> void:
	notice = message
	notice_timer = seconds

func _on_hud_action(command: String) -> void:
	if (command=="gear" and not _control_schema().get("retractable_gear",true)) or (command=="flaps" and not _control_schema().get("has_flaps",true)):
		set_notice("该机型采用固定起落架，不能收放" if command=="gear" else "该机型没有可操作襟翼")
		return
	if player_mode!="pilot" and command in ["gear","flaps","assist","vtol"]:
		set_notice("请返回驾驶位操作飞行控制")
		return
	if command.begins_with("op_"):
		_operation_action(command.trim_prefix("op_"))
		return
	match command:
		"instruments": hud.auxiliary_instruments = not hud.auxiliary_instruments
		"look_center":
			look_yaw=0;look_pitch=0;hud.consume_look();_update_camera(1,true)
		"pause": _toggle_pause()
		"context":
			if _context_command=="brakes": _on_hud_action("brakes")
			else: _operation_action(_context_command)
		"camera":
			if player_mode != "pilot":
				_enter_pilot()
			else:
				cockpit = not cockpit
				aircraft.set_view_mode("cockpit" if cockpit else "exterior")
			_update_camera(1.0,true)
		"operations": _show_operations()
		"walk": _toggle_walk()
		"gear":
			if not model.grounded:
				model.gear_down = not model.gear_down
			else:
				set_notice("起飞后才能收起落架")
		"flaps": model.flaps = (model.flaps+1)%clampi(int(model.profile.get("flap_preset_count",model.profile.get("flap_detent_count",3))),1,4)
		"brakes": model.brakes = not model.brakes
		"assist":
			model.assist = not model.assist
			flight_assist = model.assist
			_save()
		"vtol":
			if model.profile.vtol:
				if model.grounded and float(model.profile.get("parked_nacelle_blend",0))>.5 and model.vtol_blend>.5:
					set_notice("地面保持发动机舱竖起；离地后再转换，避免旋翼触地")
					return
				model.vtol_blend = 1.0-model.vtol_blend
				set_notice("悬停平衡油门约 %d%%" % int(model.hover_throttle()*100) if model.vtol_blend>0.5 else "正在转换巡航，保持足够空速")
		"service":
			if model.grounded and model.ground_speed() < 1.0 and world.runway_at(model.position)>=0:
				set_notice(_refuel_with_mass_limit())
			else:
				set_notice("请在机场跑道停稳后加油")

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE:
		if _handle_back191():get_viewport().set_input_as_handled()
		return
	if not flying or paused:
		return
	match event.physical_keycode:
		KEY_HOME: _on_hud_action("look_center")
		KEY_C: _on_hud_action("camera")
		KEY_G: _on_hud_action("gear")
		KEY_F: _on_hud_action("flaps")
		KEY_B, KEY_SPACE: _on_hud_action("brakes")
		KEY_H: _on_hud_action("assist")
		KEY_V: _on_hud_action("vtol")
		KEY_R: _on_hud_action("service")
		KEY_TAB: _on_hud_action("operations")
		KEY_X: _on_hud_action("walk")
		KEY_P: _operation_action("autopilot")
		KEY_T: _operation_action("atc")

func _toggle_pause() -> void:
	if model.crashed:
		return
	_close_operations()
	paused = not paused
	hud.active = not paused
	hud.release_pointers()
	if not paused:
		if is_instance_valid(pause_overlay):
			pause_overlay.queue_free()
		return
	_commit_stats()
	_save()
	_save_flight()
	pause_overlay = _modal_base("飞行已暂停","飞行已暂停，当前进度已保存")
	var box: VBoxContainer = pause_overlay.get_meta("box")
	box.add_child(_button("继续飞行",_toggle_pause,true))
	var slider_label := _label("操纵灵敏度",16,Color("a9c7c5"))
	box.add_child(slider_label)
	var slider := HSlider.new()
	slider.min_value = 0.4
	slider.max_value = 1.4
	slider.step = 0.05
	slider.value = control_sensitivity
	slider.custom_minimum_size.y = 40
	slider.value_changed.connect(func(v): control_sensitivity=v; hud.sensitivity=v; _save())
	box.add_child(slider)
	box.add_child(_button("操纵指南",func(): _show_help()))
	box.add_child(_button("重新开始",start_flight))
	box.add_child(_button("返回飞行准备",_return_menu))

func _modal_base(title: String, subtitle: String) -> Control:
	var overlay := Control.new()
	overlay.theme=_interface_theme157()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.01,0.03,0.05,0.80)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 650
	panel.add_theme_stylebox_override("panel",_style(Color("102e39"),18))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,24)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	margin.add_child(box)
	box.add_child(_label(title,30,Color("83ddba")))
	var sub := _label(subtitle,18,Color("c8dbd6"))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size.x = 580
	box.add_child(sub)
	overlay.set_meta("box",box)
	return overlay

func _help_profiles192(ids:Array)->Dictionary:
	# Reuse initialized fleet; missing IDs share one request-local catalog build.
	var result:Dictionary={}
	var missing:Array[String]=[]
	for id:String in ids:
		if result.has(id):continue
		result[id]={}
		for profile:Dictionary in fleet:
			if profile.id==id:
				result[id]=profile
				break
		if result[id].is_empty():missing.append(id)
	if not missing.is_empty():
		var fallback:Array=Catalog.profiles()
		for id:String in missing:
			for profile:Dictionary in fallback:
				if profile.id==id:
					result[id]=profile
					break
	return result

func _show_help() -> void:
	_remove_overlay()
	message_overlay = _modal_base("操纵指南","外形参考真实机型；飞行系数是游戏估算，不用于真实飞行训练。")
	var box: VBoxContainer = message_overlay.get_meta("box")
	var manual := "Kestrel 试飞建议\n先松停车刹车，轻加油门滑行；需要中止时收油门并刹车。\n全油门达到当前界面提示的游戏抬头速度后轻拉，避免持续大迎角。\n按机型收襟翼和可收放起落架，调节油门稳定巡航并逐步配平。\n进近放轮、襟翼 2，按当前重量和配置保持失速余量；近地轻拉减小下降率。\n先主轮接地，再柔和放下前轮，最后刹车滑跑。\n这些是游戏调校目标；重量、风和高度会改变实际表现。\n\n机型设备与任务\nOsprey 直升机：左侧总距从 0 开始，等待旋翼约 390 RPM，再缓慢增加。右杆是周期变距，下方是抗扭脚蹬。低转速时减小总距，不要猛加。\nTempest 喷气机：油门超过 88% 进入加力区，燃油消耗显著增加；先选择足够长的跑道。\nAurora 客机：在机场停稳并开舱，系统→机型设备登机；乘客重量与舒适度参与模拟。\nAster 加油机：设备页收放杆、连接与断开，只有真实兼容接头和稳定编队才输油。\n救援任务先到搜索区定位人员；低速、低倾角悬停，放下吊钩，挂接后收起并返场。绞车面板打开时暂停，关闭才继续。\n任务板按当前机型和场地显示可执行任务；任务指定的航路、目标和阶段会自动导航。\n\n固定翼驾驶与气动\n左侧油门、右侧俯仰横滚、滑动方向舵条偏航。上推低头，下拉抬头。\n空速、迎角、升阻力、重量和密度影响飞行；不可持续大迎角拉升。\n发动机有启动转速延迟；可单独关闭发动机练习非对称推力。\n起飞前襟翼 1、松刹车、渐加全油门，达到提示速度后轻柔抬头。\n重载重型机需要更长跑道，短跑道应减载并预留余量。\n固定翼着陆时设置襟翼；可收放起落架须放轮，控制迎角与下降率，接地后刹车。\n\n驾驶舱与自动驾驶\n驾驶舱中央空白处拖动可环顾仪表，右上“归中”或 Home 键回正；摇杆仍单独控制飞机。\n视角按钮切换外部与真实建模驾驶舱；系统侧栏操作发动机、配平和灯，打开时暂停飞行。\n起飞后可捕获当前高度和航向；自动驾驶页可调整目标高度与航向。\n自动驾驶不自动起降，失速或较大手动操纵会断开。\n倾转旋翼机的发动机舱转换有延迟；悬停油门随重量、高度和损伤改变。\n\n机舱、地面与车辆\n在系统→人员中离座。空中需自动驾驶接通且离地超过 100 米。\n摇杆在机舱走动；空白处拖动环顾，方向舵条也能转头。\n地面停稳后打开舱门，系统→人员→下机。靠近卡车后上车。\n车辆上推前进、下拉倒车、左右转向；油门滑杆限制速度。\n停稳下车，走近机舱门再登机。\n\n真实货物流程\n货运从空舱开始。系统→地勤：仓库装车，靠近停稳飞机并开舱转运。\n每次转运一托盘，短暂确认期间不可重复点击；货物质量影响飞机气动。\n抵达目的地后呼叫当地地勤车，卸机、驾驶到标记交付区，完成全部货物。\n也可在目标投放区上空开舱空投；货盘有重力、风和降落伞，投偏会丢失。\n\n交通、损伤与保存\n空域中有实际移动的交通飞机。无线电申请起飞或着陆，跑道忙时必须等待。\n简化塔台仅供游戏导航，不代表真实管制规范。\n超载、重着陆或故障会损伤部件；在机场停稳可维修。\n每 25 秒和暂停时保存飞行、车辆、货物、交通与视角，可从主菜单继续。\n\n键盘：W/S 俯仰 · A/D 横滚 · Q/E 舵 · Shift/Ctrl 油门\nG 起落架 · F 襟翼 · B 刹车 · C 视角 · V 悬停 · X 舱内\n[ / ] 配平 · Tab 系统 · P 自动驾驶 · T 无线电 · Esc 暂停\n\n原创游戏模拟，尚未按真实机型试飞数据校准，不用于真实飞行训练。"
	manual=manual.replace("试飞建议","入门试飞建议（游戏估算，不是真机程序）")
	if bool(fleet[0].get("fixed_gear",false)):
		manual=manual.replace("进近放轮、襟翼 2","固定起落架不可收放；进近襟翼 2")
	var help_profiles:Dictionary=_help_profiles192(["osprey_h6","tempest_f7","aurora_j90","aster_k80"])
	manual=manual.replace("Kestrel",str(fleet[0].name)).replace("Osprey",str(help_profiles["osprey_h6"].name)).replace("Tempest",str(help_profiles["tempest_f7"].name)).replace("Aurora",str(help_profiles["aurora_j90"].name)).replace("Aster",str(help_profiles["aster_k80"].name))
	manual=manual.replace("390 RPM","%.0f RPM" % float(help_profiles["osprey_h6"].get("rotor_rpm_design",390)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(580,340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var label := _label(manual,16,Color("e0e9df"))
	label.custom_minimum_size.x = 562
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(label)
	box.add_child(_button("关于与版权",_show_credits))
	box.add_child(_button("知道了",_remove_overlay,true))

func _show_credits() -> void:
	_remove_overlay()
	message_overlay = _modal_base("SKYBOUND ISLES / 关于", "Original aircraft/scenery geometry and synthesized sound. CC0 environment textures. Godot 4.6.3.")
	var box: VBoxContainer = message_overlay.get_meta("box")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(580,390)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var text := "Skybound Isles · 体验重制\n原创离线飞行体验测试版。\n\nUI font: Skybound UI, a subset of Noto Sans CJK SC.\nCopyright Adobe / Google. SIL Open Font License 1.1.\nFull font notice is bundled with the source.\n\nENVIRONMENT TEXTURES / HDR SKY\nPoly Haven (CC0): https://polyhaven.com/license\nAsset sources and hashes: assets/cc0/polyhaven/SOURCE_MANIFEST.json\n\nGODOT ENGINE (MIT)\nhttps://godotengine.org/license/\n\n" + Engine.get_license_text()
	var label := _label(text,16,Color("e0e9df"))
	label.custom_minimum_size.x = 562
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(label)
	box.add_child(_button("知道了",_remove_overlay,true))

func _remove_overlay() -> void:
	if is_instance_valid(message_overlay):
		message_overlay.hide()
		message_overlay.queue_free()
	message_overlay = null

func _show_crash() -> void:
	_e175_cabin_release()
	hud.active = false
	hud.reset_controls()
	_commit_stats()
	_save()
	_remove_overlay()
	message_overlay = _modal_base("飞行结束",_localized_crash_reason(model.crash_reason))
	var box: VBoxContainer = message_overlay.get_meta("box")
	box.add_child(_label("飞行 %.1f km · 空中 %.1f 分钟" % [model.distance_flown/1000,model.flight_seconds/60],19,Color("bfd2ca")))
	box.add_child(_button("重新开始",start_flight,true))
	box.add_child(_button("返回飞行准备",_return_menu))

func _return_menu() -> void:
	_e175_cabin_release()
	_save_flight()
	_close_operations()
	_commit_stats()
	_save()
	flying = false
	paused = false
	hud.active = false
	hud.visible = false
	hud.reset_controls()
	cockpit = false
	aircraft.set_cockpit(false)
	_clear_rings()
	_remove_overlay()
	if is_instance_valid(pause_overlay):
		pause_overlay.queue_free()
	if not _build_aircraft():return
	if is_instance_valid(ground_ops): ground_ops.visible=false
	if is_instance_valid(traffic): traffic.visible=false
	_build_menu()
	menu.visible = true
	_update_menu_details()

func _commit_stats() -> void:
	if not flying:
		return
	records.distance_km += maxf(0,model.distance_flown-_saved_distance)/1000
	records.flight_minutes += maxf(0,model.flight_seconds/60-_saved_minutes)
	if model.touchdown_count > _saved_landings:
		records.landings += model.touchdown_count-_saved_landings
		records.best_landing = minf(records.best_landing,absf(model.last_touchdown_rate))
	_saved_distance = model.distance_flown
	_saved_minutes = model.flight_seconds/60
	_saved_landings = model.touchdown_count

func _save() -> void:
	# Live preview globals are not committed until the preparation drawer confirms.
	# Background saves still persist current records/history without leaking a draft.
	var settings:Dictionary=get_meta("prep157_original") if has_meta("prep157_original") else _prep157_snapshot()
	var data := {"version":2,"aircraft":settings.aircraft,"aircraft_id":str(fleet[int(settings.aircraft)].id),"region":settings.region,"region_id":str(Terrain.region(int(settings.region)).id),"mode":settings.mode,"time":settings.time,"weather":settings.weather,"dispatch_fuel_fraction":settings.fuel,"destination":settings.destination,"quality":settings.quality,"sound":settings.sound,"sensitivity":settings.sensitivity,"assist":settings.assist,"records":records,"selected_mission_id":settings.mission,"mission_history":mission_history}
	var file := FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH,FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or int(data.get("version",0)) not in [1,2]:
		return
	selected_mission_id=str(data.get("selected_mission_id",""))
	mission_history=data.get("mission_history",{}).duplicate(true) if data.get("mission_history",{}) is Dictionary else {}
	selected_aircraft = _saved_aircraft_index(data)
	selected_region = _saved_region_index(data)
	selected_mode = clampi(int(data.get("mode",0)),0,4)
	selected_time = clampi(int(data.get("time",0)),0,2)
	selected_weather = clampi(int(data.get("weather",0)),0,2)
	selected_fuel_fraction=clampf(float(data.get("dispatch_fuel_fraction",_dispatch_default_fuel165())),.1,1.0)
	dispatch_fuel_explicit165=data.has("dispatch_fuel_fraction")
	selected_destination = clampi(int(data.get("destination",1)),1,2)
	quality = clampi(int(data.get("quality",1)),0,2)
	sound_enabled = bool(data.get("sound",true))
	control_sensitivity = clampf(float(data.get("sensitivity",0.8)),0.4,1.4)
	flight_assist = bool(data.get("assist",true))
	var saved_records = data.get("records",{})
	if saved_records is Dictionary:
		for key in records:
			records[key] = maxf(0.0,float(saved_records.get(key,records[key])))

func _notification(what: int) -> void:
	if not _portable_error152.is_empty():return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_instance_valid(hud): hud.release_pointers()
		if flying and not paused and not model.crashed:
			_toggle_pause()
		# A systems drawer is already paused, but its edits still need persistence.
		_save_flight()
		_save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# At the bare preparation page, retain the platform Back-to-exit behavior.
		if not _handle_back191():get_tree().quit()

func _handle_back191() -> bool:
	# Keep the recovery choices available after a crash.
	if flying and model.crashed:return true
	if is_instance_valid(message_overlay) and not message_overlay.is_queued_for_deletion() and message_overlay.visible:
		if message_overlay.has_meta("prep157_drawer"):
			_prep157_finish(false)
		elif not flying and has_meta("prep157_original"):
			# A reference page replaced the drawer; return without committing its draft.
			_prep157_open(str(get_meta("prep157_page","aircraft")),false)
		else:
			_remove_overlay()
		return true
	if is_instance_valid(operations_panel) and not operations_panel.is_queued_for_deletion():
		_close_operations()
		return true
	if flying:
		_toggle_pause()
		return true
	return false

func _build_audio() -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var data := PackedByteArray()
	data.resize(22050*2)
	for i in range(22050):
		var t := float(i)/22050.0
		var sample := sin(t*TAU*68)*0.35+sin(t*TAU*136)*0.2+sin(t*TAU*204)*0.10+sin(t*TAU*272)*0.04
		data.encode_s16(i*2,int(sample*17000))
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = 22050
	_engine_audio = AudioStreamPlayer.new()
	_engine_audio.stream = stream
	_engine_streams["propeller"]=stream
	_engine_audio.volume_db = -80
	add_child(_engine_audio)
	_engine_audio.play()
	var wind_stream := AudioStreamWAV.new()
	wind_stream.format = AudioStreamWAV.FORMAT_16_BITS
	wind_stream.mix_rate = 22050
	var noise := PackedByteArray()
	noise.resize(22050*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var n := 0.0
	for i in range(22050):
		n = lerpf(n,rng.randf_range(-1,1),0.12)
		noise.encode_s16(i*2,int(n*14000))
	wind_stream.data = noise
	wind_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind_stream.loop_begin = 0
	wind_stream.loop_end = 22050
	_wind_audio = AudioStreamPlayer.new()
	_wind_audio.stream = wind_stream
	_wind_audio.volume_db = -80
	add_child(_wind_audio)
	_wind_audio.play()

	_rattle_audio=_make_feedback_sound("contact",true)
	_actuator_audio=_make_feedback_sound("actuator",true)
	_impact_audio=_make_feedback_sound("impact",false)

func _make_feedback_sound(kind:String,looped:bool)->AudioStreamPlayer:
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	var count:=22050 if looped else 6615
	var data:=PackedByteArray()
	data.resize(count*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=71 if kind=="contact" else 89
	var filtered:=0.0
	for i in range(count):
		var t:float=float(i)/22050.0
		filtered=lerpf(filtered,rng.randf_range(-1,1),0.075)
		var sample:float=filtered*0.7+sin(t*TAU*43)*0.08
		if kind=="actuator": sample=sin(t*TAU*144)*0.13+sin(t*TAU*287)*0.06+filtered*0.25
		if kind=="impact": sample=(filtered*2.1+sin(t*TAU*55)*0.5)*exp(-t*17.0)
		data.encode_s16(i*2,int(clampf(sample,-.95,.95)*26000))
	stream.data=data
	if looped:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=count
	var player:=AudioStreamPlayer.new()
	player.stream=stream
	player.volume_db=-80
	add_child(player)
	if looped: player.play()
	return player

func _update_audio(_delta:float=1.0/60.0) -> void:
	if not is_instance_valid(_engine_audio): return
	var audible:bool=sound_enabled and flying and not paused and not model.crashed
	var closed_cabin:bool=cockpit or player_mode=="cabin"
	var engine_volume:float=lerpf(-38,-13,model.engine_spool)-(5.0 if closed_cabin else 0.0)
	_engine_audio.volume_db=engine_volume if audible and model.engine_spool>0.02 else -80
	_engine_audio.pitch_scale=0.57+model.engine_spool*0.72
	if _family()=="helicopter":
		var rpm:float=float(model.telemetry().get("rotor_rpm",0))
		_engine_audio.pitch_scale=maxf(.1,rpm)
		_engine_audio.volume_db=lerpf(-39,-14,clampf(rpm,0,1))-(5.0 if closed_cabin else 0.0) if audible and rpm>.02 else -80
	elif _family() in ["fighter","tanker","airliner"]:
		_engine_audio.pitch_scale=.55+model.engine_spool*1.05
	_wind_audio.volume_db=lerpf(-48,-21,clampf(model.speed/100,0,1))-(4.0 if closed_cabin else 0.0) if audible else -80
	var contact_noise:float=clampf(model.ground_speed()/45.0,0,1)*model.ground_contact_strength
	var buffet_noise:float=model.separation*clampf(model.speed/35.0,0,1) if not model.grounded else 0.0
	_rattle_audio.volume_db=lerpf(-48,-20,maxf(contact_noise,buffet_noise)) if audible and maxf(contact_noise,buffet_noise)>.02 else -80
	_rattle_audio.pitch_scale=0.8+clampf(model.ground_speed()/60.0,0,1)*0.5
	var moving:bool=absf(model.gear_extension-_audio_previous_gear)>0.0001 or absf(model.flap_extension-_audio_previous_flaps)>0.0001
	_actuator_audio.volume_db=-29 if audible and moving else -80
	_audio_previous_gear=model.gear_extension
	_audio_previous_flaps=model.flap_extension
	if audible and model.has_flown and model.touchdown_impulse>_audio_previous_impulse+0.1:
		_impact_audio.volume_db=clampf(-26.0+model.touchdown_impulse*4.0,-26,-12)
		_impact_audio.play()
	_audio_previous_impulse=model.touchdown_impulse

func _build_simulation_systems() -> void:
	for debris_node in _debris_nodes.values():
		if is_instance_valid(debris_node):debris_node.queue_free()
	_debris_nodes.clear()
	_mission_events.clear()
	if is_instance_valid(support_ops):
		remove_child(support_ops)
		support_ops.queue_free()
	support_ops=SupportOps.new()
	add_child(support_ops)
	support_ops.configure(world,model,fleet,true)
	if is_instance_valid(ground_ops):
		remove_child(ground_ops)
		ground_ops.queue_free()
	if is_instance_valid(traffic):
		remove_child(traffic)
		traffic.queue_free()
	ground_ops = GroundOps.new()
	add_child(ground_ops)
	ground_ops.setup(world,aircraft,model,model.profile)
	ground_ops.destination_index = selected_destination
	traffic = Traffic.new()
	add_child(traffic)
	traffic.build(world,fleet,true)
	if traffic.has_signal("radio_message"):
		traffic.radio_message.connect(func(message): _radio_message=str(message); set_notice(str(message),8.0))

func _toggle_walk() -> void:
	if not _control_schema().get("has_cabin",true):
		set_notice("单座驾驶舱没有可行走客舱")
		return
	if player_mode == "pilot":
		if not model.grounded and (not model.autopilot_enabled or model.altitude_agl(world)<100):
			set_notice("空中离座前，先开启自动驾驶并爬升到 100 米以上")
			return
		if model.grounded and model.ground_speed()>0.5:
			set_notice("请先停稳飞机再离座")
			return
		if model.grounded:
			model.throttle = 0.0
			model.brakes = true
		cabin_position = aircraft.cabin_entry()
		player_mode = "cabin"
		look_yaw = 0.0
		look_pitch = 0.0
		cockpit = false
		aircraft.set_view_mode("cabin")
		hud.reset_controls()
		hud.movement_mode = "cabin"
		set_notice("已进入机舱：摇杆行走，空白处滑动环顾，系统里可出舱")
	else:
		_enter_pilot()
	_update_camera(1.0,true)

func _enter_pilot() -> void:
	if player_mode == "vehicle":
		set_notice("请先停稳并下车，再从机舱门登机")
		return
	if player_mode == "walk":
		var door: Vector3 = aircraft.global_transform*aircraft.door_exit()
		if player_position.distance_to(door)>7.0:
			set_notice("请走近机舱门再登机")
			return
	player_mode = "pilot"
	hud.movement_mode = "pilot"
	hud.reset_controls()
	hud.throttle = model.throttle
	cockpit = true
	aircraft.set_view_mode("cockpit")
	look_yaw = 0
	look_pitch = 0
	set_notice("已回到驾驶位")
	_update_camera(1.0,true)

func _exit_aircraft() -> void:
	if not _control_schema().get("has_cabin",true):
		set_notice("该单座机尚未实现座舱盖与地面登机通道，暂不支持下机")
		return
	if player_mode != "cabin":
		set_notice("先进入机舱，才能从舱门下机")
		return
	if not model.grounded or model.ground_speed()>0.4:
		set_notice("只有飞机在地面停稳后才能下机")
		return
	if not ground_ops.ramp_open:
		set_notice(ground_ops.access_text("请先打开货舱门／坡道"))
		return
	player_position = aircraft.global_transform*aircraft.door_exit()
	player_position.y = world.height_at(player_position.x,player_position.z)+1.7
	player_mode = "walk"
	hud.movement_mode = "walk"
	look_yaw = model.heading-PI*0.5
	look_pitch = 0
	aircraft.set_view_mode("exterior")
	hud.reset_controls()
	set_notice("已下机，走近地勤卡车后可上车；靠近舱门可登机")
	_update_camera(1.0,true)

func _vehicle_action() -> void:
	if player_mode == "vehicle":
		if not ground_ops.vehicle_is_stopped(.5):
			set_notice("先松开摇杆，待车辆停稳再下车")
			return
		player_position = ground_ops.exit_vehicle()
		player_position.y = world.height_at(player_position.x,player_position.z)+1.7
		player_mode = "walk"
		hud.movement_mode = "walk"
		hud.reset_controls()
		look_yaw = ground_ops.vehicle_heading
		set_notice("已下车")
	elif player_mode=="walk":
		if ground_ops.enter_vehicle(player_position):
			player_mode = "vehicle"
			hud.movement_mode = "vehicle"
			hud.reset_controls()
			hud.throttle = 0.65
			set_notice("卡车：上推摇杆前进，下拉倒车，左右转向；油门限制速度")
		else:
			set_notice("请先走近卡车驾驶室")
	else:
		set_notice("请先从飞机下到地面，再靠近卡车上车")
	_update_camera(1.0,true)

func _system157_style(color:Color,border:Color=Color("344047"),radius:int=5)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.border_color=border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=6
	style.content_margin_bottom=6
	return style

func _system157_layout()->void:
	if not is_instance_valid(operations_panel):return
	var margin:float=16.0
	var width:float=minf(640.0,hud.size.x-margin*2.0)
	var top:float=76.0 if hud.size.y>=680.0 else 24.0
	operations_panel.position=Vector2(hud.size.x-width-margin,top)
	operations_panel.size=Vector2(width,minf(724.0,hud.size.y-top-margin))
	hud.blocked_rect=operations_panel.get_global_rect()

func _system157_button(title:String,command:String)->Button:
	var button:=Button.new()
	button.text=title
	button.custom_minimum_size.y=46
	button.focus_mode=Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size",16)
	button.add_theme_color_override("font_color",Color("e5e9eb"))
	button.add_theme_color_override("font_hover_color",Color("ffffff"))
	button.add_theme_color_override("font_disabled_color",Color("758086"))
	button.add_theme_stylebox_override("normal",_system157_style(Color("20272c")))
	button.add_theme_stylebox_override("hover",_system157_style(Color("2b353b"),Color("60717b")))
	button.add_theme_stylebox_override("pressed",_system157_style(Color("243e47"),Color("63bacb")))
	button.add_theme_stylebox_override("disabled",_system157_style(Color("191e22"),Color("293238")))
	button.add_theme_stylebox_override("focus",_system157_style(Color(0,0,0,0),Color("63bacb")))
	button.pressed.connect(func():_operation_action(command))
	hud.register_action_button("op_"+command,button)
	return button

func _system157_section(parent:Node,title:String)->void:
	var label:=_label(title,13,Color("93a2aa"))
	label.custom_minimum_size.y=24
	label.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)

func _system157_switch_draw(indicator:Control)->void:
	var enabled:bool=bool(indicator.get_meta("enabled",false))
	var track:=_system157_style(Color("355f69") if enabled else Color("353e44"),Color("65bfd0") if enabled else Color("66747c"),10)
	indicator.draw_style_box(track,Rect2(1,5,40,22))
	indicator.draw_circle(Vector2(30 if enabled else 12,16),7,Color("e8f4f6") if enabled else Color("b1bcc1"))

func _system157_row(parent:Node,command:String,title:String,is_switch:bool=false)->Button:
	var button:=_system157_button("",command)
	button.custom_minimum_size.y=54
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.tooltip_text=title
	parent.add_child(button)
	var padding:=MarginContainer.new()
	padding.mouse_filter=Control.MOUSE_FILTER_IGNORE
	padding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right"]:padding.add_theme_constant_override("margin_"+edge,12)
	for edge in ["top","bottom"]:padding.add_theme_constant_override("margin_"+edge,8)
	button.add_child(padding)
	var row:=HBoxContainer.new()
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",10)
	padding.add_child(row)
	var title_label:=_label(ground_ops.access_text(title),16,Color("e4e9eb"))
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(title_label)
	var state:=_label("",14,Color("a9b8c0"))
	state.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	state.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(state)
	button.set_meta("system157_title",title_label)
	button.set_meta("system157_state",state)
	if is_switch:
		var indicator:=Control.new()
		indicator.custom_minimum_size=Vector2(42,32)
		indicator.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		indicator.mouse_filter=Control.MOUSE_FILTER_IGNORE
		indicator.draw.connect(func():_system157_switch_draw(indicator))
		row.add_child(indicator)
		button.set_meta("system157_switch",indicator)
	else:
		var arrow:=_label("›",22,Color("81949e"))
		arrow.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(arrow)
	return button

func _system157_set_row(command:String,state_text:String,enabled:bool=false)->void:
	var key:="op_"+command
	if not hud._buttons.has(key):return
	var button:Button=hud._buttons[key]
	if not is_instance_valid(button):return
	var state:Label=button.get_meta("system157_state") if button.has_meta("system157_state") else null
	if is_instance_valid(state):state.text=state_text
	var indicator:Control=button.get_meta("system157_switch") if button.has_meta("system157_switch") else null
	if is_instance_valid(indicator):
		indicator.set_meta("enabled",enabled)
		indicator.queue_redraw()
	for child in button.get_children():
		if child is CanvasItem:child.modulate=Color(1,1,1,.42 if button.disabled else 1.0)

func _system157_stepper(parent:Node,key:String,title:String,minus_command:String,plus_command:String,minus_text:String,plus_text:String,reset_command:String="")->void:
	_system157_section(parent,title)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	parent.add_child(row)
	var minus:=_system157_button(minus_text,minus_command)
	minus.custom_minimum_size.x=64 if key=="trim" else 86
	row.add_child(minus)
	var value:=_label("",19,Color("edf1f3"))
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	value.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(value)
	operations_panel.set_meta("value_"+key,value)
	var plus:=_system157_button(plus_text,plus_command)
	plus.custom_minimum_size.x=64 if key=="trim" else 86
	row.add_child(plus)
	if not reset_command.is_empty():
		var reset:=_system157_button("归零",reset_command)
		reset.custom_minimum_size.x=62
		reset.add_theme_font_size_override("font_size",14)
		row.add_child(reset)

func _system157_value(key:String,value:String)->void:
	if not is_instance_valid(operations_panel) or not operations_panel.has_meta("value_"+key):return
	var label:Label=operations_panel.get_meta("value_"+key)
	if is_instance_valid(label):label.text=value

func _show_operations() -> void:
	if is_instance_valid(operations_panel):
		_close_operations()
		return
	_operations_was_paused=paused
	paused=true
	hud.release_pointers()
	hud.systems_open=true
	hud.active=true
	operations_panel=PanelContainer.new()
	operations_panel.theme=_interface_theme157()
	operations_panel.name="Systems157"
	operations_panel.add_theme_stylebox_override("panel",_system157_style(Color(.065,.081,.092,.97),Color("48545c"),8))
	ui_layer.add_child(operations_panel)
	var padding:=MarginContainer.new()
	for edge in ["left","right","top","bottom"]:padding.add_theme_constant_override("margin_"+edge,12)
	operations_panel.add_child(padding)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	padding.add_child(column)
	var header:=HBoxContainer.new()
	header.add_theme_constant_override("separation",12)
	column.add_child(header)
	var title:=_label("系统",22,Color("eef1f2"))
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var pause_note:=_label("飞行已暂停",13,Color("a8b6be"))
	header.add_child(pause_note)
	var close:=_system157_button("关闭", "close")
	close.custom_minimum_size=Vector2(72,44)
	close.tooltip_text="关闭后保持原先的暂停状态" if _operations_was_paused else "关闭后继续飞行"
	header.add_child(close)
	var body:=HBoxContainer.new()
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",16)
	column.add_child(body)
	var rail:=VBoxContainer.new()
	rail.custom_minimum_size.x=98
	rail.add_theme_constant_override("separation",3)
	body.add_child(rail)
	var titles:=["驾驶","地勤","人员","无线电","状态","自动驾驶","任务","设备"]
	for i in range(titles.size()):
		var tab:=_system157_button(titles[i],"tab_%d"%i)
		tab.custom_minimum_size=Vector2(98,42)
		tab.add_theme_font_size_override("font_size",15)
		var selected:bool=i==operation_tab
		tab.add_theme_stylebox_override("normal",_system157_style(Color("233840") if selected else Color("151c21"),Color("61bdce") if selected else Color("151c21")))
		tab.add_theme_color_override("font_color",Color("c7edf3") if selected else Color("acb8bf"))
		tab.set_meta("system157_selected",selected)
		rail.add_child(tab)
	var scroll:=ScrollContainer.new()
	scroll.name="CategoryScroll157"
	scroll.follow_focus=true
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	hud.scroll_container=scroll
	var contents:=VBoxContainer.new()
	contents.name="Category157"
	contents.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	contents.add_theme_constant_override("separation",6)
	scroll.add_child(contents)
	var headings:=["驾驶舱控制","地勤与货运","人员与出入","无线电通信","机体状态","自动驾驶","当前任务","机型设备"]
	contents.add_child(_label(headings[operation_tab],20,Color("e8edf0")))
	operations_status=_label("",14,Color("9facb4"))
	operations_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	operations_status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	operations_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
	contents.add_child(operations_status)
	match operation_tab:
		0:
			_system157_section(contents,"动力")
			_system157_row(contents,"engine","发动机总控",true)
			for engine_index in range(model.engine_enabled.size()):
				_system157_row(contents,"engine_%d"%engine_index,"发动机 %d"%(engine_index+1),true)
			_system157_section(contents,"飞行控制")
			_system157_row(contents,"autopilot","悬停高度保持" if _family()=="helicopter" else "自动驾驶保持",true)
			if _family()!="helicopter":
				_system157_stepper(contents,"trim","俯仰配平","trim_down","trim_up","−","+","trim_reset")
			if model.profile.vtol:_system157_row(contents,"vtol","短舱模式",true)
			_system157_section(contents,"驾驶设置")
			_system157_row(contents,"lights","着陆灯",true)
			_system157_row(contents,"assist","协调辅助",true)
			_system157_row(contents,"cockpit","回到驾驶舱")
		1:
			var progress:=ProgressBar.new()
			progress.name="CargoProgress157"
			progress.custom_minimum_size.y=5
			progress.show_percentage=false
			progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
			progress.add_theme_stylebox_override("background",_system157_style(Color("303a40"),Color(0,0,0,0),2))
			progress.add_theme_stylebox_override("fill",_system157_style(Color("65b7c8"),Color(0,0,0,0),2))
			contents.add_child(progress)
			operations_panel.set_meta("cargo_progress",progress)
			var guidance:Dictionary=_cargo_guidance()
			_system157_section(contents,ground_ops.access_text(str(guidance.stage)))
			var detail:=_label(ground_ops.access_text(str(guidance.detail)),15,Color("d0d8dd"))
			detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			contents.add_child(detail)
			if (not str(guidance.command).is_empty() or bool(guidance.get("busy",false))) and not _cargo_advanced:
				var next_button:=_system157_row(contents,"cargo_next",ground_ops.access_text(str(guidance.title)))
				next_button.disabled=bool(guidance.get("busy",false))
				next_button.tooltip_text=ground_ops.access_text(str(guidance.detail))
				if not next_button.disabled:next_button.add_theme_stylebox_override("normal",_system157_style(Color("263e47"),Color("477c88")))
			_system157_row(contents,"cargo_advanced","收起其他操作" if _cargo_advanced else "其他操作")
			if _cargo_advanced:
				_system157_section(contents,"货运操作")
				var actions:=[["ramp","舱门／坡道"],["call_truck","呼叫地勤车"],["load_truck","仓库 → 卡车"],["load_aircraft","卡车 → 飞机"],["unload_aircraft","飞机 → 卡车"],["deliver_truck","卡车 → 交付点"],["airdrop","空投下一托盘"]]
				for entry in actions:_system157_row(contents,str(entry[0]),str(entry[1]),entry[0]=="ramp")
		2:
			_system157_section(contents,"移动与出入")
			for entry in [["walk","驾驶位 ↔ 机舱"],["exit","从舱门下机"],["pilot","登机／回驾驶位"],["vehicle","上车／下车"],["ramp","舱门／坡道"],["save","保存进度"]]:
				_system157_row(contents,str(entry[0]),str(entry[1]),entry[0]=="ramp")
		3:
			_system157_section(contents,"通信请求")
			for entry in [["atc","申请起飞／着陆"],["traffic","报告附近交通"],["emergency","宣布紧急情况"]]:_system157_row(contents,str(entry[0]),str(entry[1]))
		4:
			_system157_section(contents,"维护与记录")
			for entry in [["save","保存进度"],["service","加油与维修"],["fault","训练发动机故障"]]:_system157_row(contents,str(entry[0]),str(entry[1]))
		5:
			_system157_section(contents,"保持模式")
			_system157_row(contents,"autopilot","悬停高度保持" if _family()=="helicopter" else "高度／航向保持",true)
			_system157_row(contents,"ap_capture","捕获当前状态")
			_system157_stepper(contents,"ap_alt","目标高度","ap_alt_down","ap_alt_up","−100 m","+100 m")
			_system157_stepper(contents,"ap_hdg","目标航向","ap_hdg_left","ap_hdg_right","−15°","+15°")
		6:
			if not selected_mission_id.is_empty():
				_system157_section(contents,"航程操作")
				_system157_row(contents,"mission_retry","重新开始航程")
				_system157_row(contents,"mission_abort","中止任务")
		7:
			match _family():
				"airliner":
					_system157_section(contents,"客舱服务")
					_system157_row(contents,"ramp","客舱门",true)
					_system157_row(contents,"board_passengers","旅客登机")
					_system157_row(contents,"unload_passengers","旅客下机")
				"tanker":
					_system157_section(contents,"空中加油")
					_system157_row(contents,"transfer_boom","加油杆",true)
					_system157_row(contents,"refuel_connect","接通输油")
					_system157_row(contents,"refuel_disconnect","断开输油")
				"helicopter":
					_system157_section(contents,"悬停与救援")
					_system157_row(contents,"autopilot","悬停高度保持",true)
					for entry in [["hoist_lower","放下吊钩"],["hoist_raise","收起吊钩"],["hoist_stop","停止绞车"]]:_system157_row(contents,str(entry[0]),str(entry[1]))
	_system157_layout()
	_update_operations_status()

func _close_operations() -> void:
	var was_open:bool=is_instance_valid(operations_panel)
	if hud != null:
		hud.systems_open=false
		hud.scroll_container=null
		hud.release_pointers()
		hud.clear_action_buttons("op_")
		hud.blocked_rect=Rect2()
	if is_instance_valid(operations_panel):operations_panel.queue_free()
	operations_panel=null
	operations_status=null
	if was_open:
		paused=_operations_was_paused
		hud.active=flying and not paused and not model.crashed

func _operation_action(command: String) -> void:
	if is_instance_valid(ground_ops) and is_instance_valid(support_ops):ground_ops.non_cargo_payload_kg=float(support_ops.status().get("rescue_payload_kg",0))
	if command=="cargo_next":
		var next:Dictionary=_cargo_guidance()
		if not str(next.command).is_empty(): _operation_action(str(next.command))
		else: set_notice(str(next.detail)); _refresh_cargo_drawer()
		return
	if command=="cargo_advanced":
		_cargo_advanced=not _cargo_advanced
		_refresh_cargo_drawer()
		return
	if command.begins_with("tab_"):
		operation_tab = clampi(int(command.trim_prefix("tab_")),0,7)
		_close_operations()
		_show_operations()
		return
	if command.begins_with("engine_"):
		var engine_index := int(command.trim_prefix("engine_"))
		if engine_index>=0 and engine_index<model.engine_enabled.size():
			model.set_engine_enabled(engine_index,not model.engine_enabled[engine_index])
			set_notice("发动机 %d 已%s" % [engine_index+1,"启用" if model.engine_enabled[engine_index] else "关闭"])
		_update_operations_status()
		return
	match command:
		"close": _close_operations()
		"mission_retry": start_flight()
		"mission_abort": mission_director.abort(); set_notice("任务已中止，可继续自由飞行或重开航程")
		"engine":
			model.engines_running = not model.engines_running
			set_notice("发动机启动，转速逐渐建立" if model.engines_running else "发动机已关闭，飞行中请注意能量管理")
		"autopilot":
			if model.grounded:
				set_notice("自动驾驶需在起飞后开启")
			else:
				model.set_autopilot(not model.autopilot_enabled)
				set_notice("保持当前高度与航向；手动大幅操纵会断开" if model.autopilot_enabled else "自动驾驶已断开")
		"ap_capture": model.set_autopilot(true)
		"ap_alt_up": model.target_altitude=minf(model.target_altitude+100,6000)
		"ap_alt_down": model.target_altitude=maxf(model.target_altitude-100,world.height_at(model.position.x,model.position.z)+100)
		"ap_hdg_left": model.target_heading=wrapf(model.target_heading+deg_to_rad(15),-PI,PI)
		"ap_hdg_right": model.target_heading=wrapf(model.target_heading-deg_to_rad(15),-PI,PI)
		"trim_up": model.trim=clampf(model.trim+0.05,-1,1)
		"trim_down": model.trim=clampf(model.trim-0.05,-1,1)
		"trim_reset": model.trim=0.0
		"cockpit": _enter_pilot()
		"gear", "flaps", "assist", "vtol": _on_hud_action(command)
		"lights": _toggle_landing_light()
		"walk": _toggle_walk()
		"exit": _exit_aircraft()
		"pilot": _enter_pilot()
		"vehicle": _vehicle_action()
		"ramp":
			set_notice(ground_ops.interact("toggle_ramp"))
			model.cargo_door_open=ground_ops.ramp_open
			aircraft.set_ramp_open(ground_ops.ramp_open)
		"board_passengers","unload_passengers":
			if _family()!="airliner" or not model.grounded or model.ground_speed()>0.35 or ground_ops.airport_surface_at(model.position)<0 or not ground_ops.ramp_open:
				set_notice("旅客上下机需在机场道面停稳，并打开客舱门")
			else:
				model.cargo_door_open=ground_ops.ramp_open
				var count:int=_boarding_limit()
				if command=="board_passengers" and count<=int(model.telemetry().get("passenger_count",0)):set_notice("当前质量限制下无法增加旅客，请卸载货物或减少燃油")
				elif model.set_role_command(command,count): set_notice("旅客登机完成：共 %d 人，按实际质量限制装载" % count if command=="board_passengers" else "旅客已全部下机")
				aircraft.update_instruments(_instrument_data())
		"transfer_boom","refuel_connect","refuel_disconnect":
			var value:bool=float(model.telemetry().get("boom_extension",0))<0.5 if command=="transfer_boom" else true
			set_notice("设备指令已下达，关闭面板后继续动作" if model.set_role_command(command,value) else "当前条件不允许此操作")
		"hoist_lower","hoist_raise","hoist_stop":
			if is_instance_valid(support_ops):
				set_notice("绞车指令已下达，关闭面板后动作" if support_ops.command(command) else "当前没有可执行的吊运任务")
		"load_truck","load_aircraft","unload_aircraft","deliver_truck","call_truck","airdrop":
			var message: String = ground_ops.interact(command)
			if command=="load_aircraft" and float(model.profile.mass)>=30000 and ground_ops.aircraft_cargo_kg>model.profile.cargo*0.5:
				message += " · 重载短跑道风险高，请确认可用距离"
			cargo_kg=ground_ops.aircraft_cargo_kg
			model.payload_mass_kg=cargo_kg+ground_ops.non_cargo_payload_kg
			model.payload_fraction=cargo_kg/maxf(float(model.profile.cargo),1.0)
			set_notice(message,6.0)
		"atc":
			var reply: Dictionary = traffic.request_clearance(model,destination if not model.grounded else -1)
			_radio_message = str(reply.get("message",""))
			set_notice(_radio_message,10.0)
		"emergency":
			var reply: Dictionary = traffic.request_emergency(model)
			_radio_message = str(reply.get("message","紧急声明已发送"))
			set_notice(_radio_message,10.0)
		"traffic":
			var status: Dictionary = traffic.traffic_report(model)
			_radio_message = str(status.get("message","附近交通状态已更新"))
			set_notice(_radio_message,10.0)
		"service":
			if model.grounded and model.ground_speed()<0.5 and ground_ops.airport_surface_at(model.position)>=0:
				var fuel_notice:String=_refuel_with_mass_limit()
				collisions.damage.repair_all(model)
				collisions.damage.apply_to_backend(model)
				for component in model.component_health: model.component_health[component]=1.0
				set_notice(fuel_notice+"；部件维修完成")
			else: set_notice("请在机场附近停稳再呼叫地勤维修")
		"save": set_notice("完整飞行进度已保存，可从主菜单继续" if _save_flight() else "保存未完成，原有存档未覆盖")
		"fault":
			collisions.damage.inject_failure("engine",0.65,model)
			set_notice("训练故障已注入：发动机受损。可关闭重启或降落后维修")
	_update_operations_status()
	if operation_tab==1 and command in ["ramp","call_truck","load_truck","load_aircraft","unload_aircraft","deliver_truck","airdrop"]:
		_refresh_cargo_drawer()

func _cargo_guidance()->Dictionary:
	if not selected_mission_id.is_empty() and mission_director.phase=="completed":
		return {"command":"","title":"委托已完成","detail":"任务要求已达成，剩余仓库货物仍可用于自由运输。","stage":"任务完成"}
	var state:Dictionary=ground_ops.cargo_status()
	var result:={"command":"","title":"","detail":"","stage":"准备货运"}
	if float(state.delivered)>=float(state.total)-0.1:
		return {"command":"","title":"清单已完成","detail":"全部任务货物已交付。","stage":"交付完成"}
	if float(state.cooldown)>0:
		return {"command":"","title":"处理中…","detail":"正在确认本次货盘，稍候即可继续。飞机、车辆和空中货盘仍暂停。","stage":"确认转运","busy":true}
	if bool(state.dispatching):
		return {"command":"close","title":"继续等待地勤车","detail":"卡车将实际驶到飞机旁。关闭面板后车辆才会继续行驶。","stage":"地勤车在途"}
	if not model.grounded:
		return {"command":"close","title":"继续飞往交付机场","detail":"目的地：%s。着陆停稳后，再打开地勤面板。" % world.airports[destination].code,"stage":"空中运输"}
	if not bool(state.at_destination) and int(state.airport)!=0 and float(state.plane)>0:
		return {"command":"close","title":"继续前往指定机场","detail":"当前不是交付机场。目的地为 %s；在这里卸货不会算作交付。" % world.airports[destination].code,"stage":"尚未抵达目的地"}
	var candidate:=""
	var title:=""
	if bool(state.at_destination) and float(state.truck)>0 and bool(state.truck_at_destination):
		candidate="deliver_truck";title="交付下一托盘";result.stage="目的地交付"
	elif bool(state.at_destination) and float(state.plane)>0:
		result.stage="抵达卸货"
		if float(state.truck)>0 and float(state.truck)>=ground_ops.truck_capacity_kg-ground_ops.pallet_mass_kg+0.01:
			result.detail="卡车空间不足。先将车内货物送到绿色交付区，再回来卸机。"
		elif not bool(state.truck_near_plane):
			candidate="call_truck";title="呼叫本地地勤车"
		elif not ground_ops.ramp_open:
			candidate="toggle_ramp";title="打开货舱门"
		else:
			candidate="unload_aircraft";title="卸下一托盘到卡车"
	elif float(state.truck)>0:
		result.stage="装机准备" if not bool(state.at_destination) else "交付途中"
		if bool(state.at_destination):
			result.detail="将卡车开到绿色交付区并停稳。交付区距离 %.0f 米。" % ground_ops.vehicle_position.distance_to(ground_ops.dropzone_position)
		elif not ground_ops.ramp_open:
			candidate="toggle_ramp";title="打开货舱门"
		elif not bool(state.truck_near_plane):
			result.detail="将装货卡车开到飞机旁。不要把货留在远处再换车。"
		else:
			candidate="load_aircraft";title="装下一托盘进飞机"
	elif _mission_cargo_target()>0 and float(state.plane)>=_mission_cargo_target():
		if ground_ops.ramp_open: candidate="toggle_ramp";title="关闭货舱门"
		else: return {"command":"close","title":"开始任务航程","detail":"已满足本次至少 %.0f kg 的运输要求。" % _mission_cargo_target(),"stage":"准备出发"}
	elif float(state.depot)>0:
		result.stage="仓库装车"
		candidate="load_truck";title="从仓库装下一托盘"
	elif float(state.plane)>0:
		result.stage="装载完成"
		if ground_ops.ramp_open:
			candidate="toggle_ramp";title="关闭货舱门"
		else:
			return {"command":"close","title":"继续前往交付机场","detail":"机载 %.0f kg，目的地 %s。" % [float(state.plane),world.airports[destination].code],"stage":"准备出发"}
	elif float(state.falling)>0:
		return {"command":"close","title":"继续观察空投","detail":"货盘正在下降，落入交付区后才会计入完成数量。","stage":"货盘下降中"}
	elif float(state.other_trucks)>0:
		result.detail="货物还在其他机场的卡车上。需要前往该车继续运输。"
	else:
		result.detail="有货物丢失，当前清单未完成。可重新开始货运任务。"
	if not candidate.is_empty():
		var readiness:Dictionary=ground_ops.action_readiness(candidate)
		if readiness.available:
			result.command="ramp" if candidate=="toggle_ramp" else candidate
			result.title=title
			result.detail="本次转运 %.0f kg。" % float(readiness.kg) if float(readiness.kg)>0 else "飞机和车辆保持停稳后操作。"
		else:
			result.title="等待条件满足"
			result.detail=str(readiness.reason)
	return result

func _refresh_cargo_drawer()->void:
	if not is_instance_valid(operations_panel) or operation_tab!=1: return
	_close_operations()
	_show_operations()

func _update_operations_status() -> void:
	if not is_instance_valid(operations_status) or not is_instance_valid(operations_panel) or ground_ops==null:return
	hud.blocked_rect=operations_panel.get_global_rect()
	var health:Dictionary=model.component_health
	_system157_set_row("engine","总控开" if model.engines_running else "总控关",model.engines_running)
	for i in range(model.engine_enabled.size()):
		_system157_set_row("engine_%d"%i,"转速 %d%%"%int(model.engine_spools[i]*100),bool(model.engine_enabled[i]))
		var key:="op_engine_%d"%i
		if hud._buttons.has(key):hud._buttons[key].tooltip_text="发动机 %d：%s；实际转速 %d%%"%[i+1,"已启用" if model.engine_enabled[i] else "已关闭",int(model.engine_spools[i]*100)]
	_system157_set_row("autopilot","已接通" if model.autopilot_enabled else "未接通",model.autopilot_enabled)
	_system157_set_row("assist","开" if model.assist else "关",model.assist)
	var lights_on:bool=is_instance_valid(_cockpit_headlight) and _cockpit_headlight.visible
	_system157_set_row("lights","开" if lights_on else "关",lights_on)
	_system157_set_row("ramp","开启" if ground_ops.ramp_open else "关闭",ground_ops.ramp_open)
	_system157_set_row("vtol","悬停" if model.vtol_blend>.5 else "巡航",model.vtol_blend>.5)
	_system157_value("trim","%+.2f"%model.trim)
	_system157_value("ap_alt","%.0f m"%model.target_altitude)
	_system157_value("ap_hdg","%03d°"%int(fposmod(-rad_to_deg(model.target_heading),360)))
	if operation_tab==1 and _cargo_advanced:
		for command in ["ramp","call_truck","load_truck","load_aircraft","unload_aircraft","deliver_truck","airdrop"]:
			var key:String="op_"+str(command)
			if not hud._buttons.has(key):continue
			var readiness:Dictionary=ground_ops.action_readiness("toggle_ramp" if command=="ramp" else command)
			var button:Button=hud._buttons[key]
			button.disabled=not bool(readiness.available)
			button.tooltip_text=ground_ops.access_text(str(readiness.reason))
			if command=="ramp":
				_system157_set_row(command,"开启" if ground_ops.ramp_open else "关闭",ground_ops.ramp_open)
			else:
				_system157_set_row(command,"未就绪" if button.disabled else "%.0f kg"%float(readiness.kg) if float(readiness.kg)>0 else "就绪")
	if operation_tab==2:
		for command in ["walk","exit","ramp"]:
			var key:String="op_"+str(command)
			if not hud._buttons.has(key):continue
			var button:Button=hud._buttons[key]
			if not _control_schema().get("has_cabin",true):
				button.disabled=true
				button.tooltip_text="该单座机尚未实现座舱盖与地面登机通道"
				_system157_set_row(command,"未实现")
	if hud._buttons.has("op_board_passengers"):
		_system157_set_row("board_passengers","至 %d 人"%_boarding_limit())
		hud._buttons.op_board_passengers.tooltip_text="登机人数受实际质量限制；须在机场道面停稳并打开客舱门"
	if operation_tab==7:
		for command in ["hoist_lower","hoist_raise","hoist_stop"]:
			var key:String="op_"+str(command)
			if not hud._buttons.has(key):continue
			var support_state:Dictionary=support_ops.status()
			var button:Button=hud._buttons[key]
			button.disabled=str(support_state.get("operation","idle"))!="rescue" or not bool(support_state.get("survivor_located",false)) or int(support_state.get("survivors_onboard",0))>0
			button.tooltip_text="需救援任务中定位遇险人员，且尚未完成登机" if button.disabled else "关闭面板后绞车继续动作"
			_system157_set_row(command,"未就绪" if button.disabled else "")
	match operation_tab:
		0:
			operations_status.text="燃油 %d%% · 载荷 %.0f kg"%[int(model.fuel*100),cargo_kg]
			if _family()!="helicopter":operations_status.text+=" · 失速 %.0f kt"%(model.stall_speed_current()*1.94384)
			operations_status.text+="\n总控与各发动机开关为指令，转速为当前状态。"
		1:
			var cargo:Dictionary=ground_ops.cargo_status()
			operations_status.text="仓库 %.0f kg · 卡车 %.0f kg\n机载 %.0f / %.0f kg\n已交付 %.0f / %.0f kg"%[cargo.depot,cargo.truck,cargo.plane,float(model.profile.cargo),cargo.delivered,cargo.total]
			if float(cargo.lost)>0 or float(cargo.other_trucks)>0:operations_status.text+="\n丢失 %.0f kg · 其他卡车 %.0f kg"%[cargo.lost,cargo.other_trucks]
			var progress:ProgressBar=operations_panel.get_meta("cargo_progress") if operations_panel.has_meta("cargo_progress") else null
			if is_instance_valid(progress):progress.value=100.0*float(cargo.delivered)/maxf(float(cargo.total),1.0)
		2:
			operations_status.text="当前位置：%s\n空中离座需自动驾驶；出舱需地面停稳、开门。\n靠近舱门登机，靠近卡车上车，停稳后下车。"%{"pilot":"驾驶位","cabin":"机舱","walk":"地面","vehicle":"地勤卡车"}.get(player_mode,player_mode)
		3:
			var info:Dictionary=traffic.status(model)
			operations_status.text="许可："+str(info.get("clearance","未申请"))+"\n"+str(info.get("message",_radio_message))+"\n简化塔台与移动交通，仅供游戏导航。"
		4:
			operations_status.text="发动机 %d%% · 机翼 %d%%\n起落架 %d%% · 操纵 %d%%\n部件损伤会降低性能；机场停稳后可维修。\n每 25 秒及暂停时自动保存。"%[int(health.get("engine",1)*100),int(health.get("wing",1)*100),int(health.get("gear",1)*100),int(health.get("control",1)*100)]
		5:
			operations_status.text="手动大幅操纵、失速或控制效能过低会断开。\n没有自动起降；悬停时调节油门保持高度。"
		6:
			var mission_info:Dictionary=mission_director.status()
			operations_status.text="自由飞行\n回到飞行准备可选择多阶段任务。" if str(mission_info.phase)=="idle" else "%s · 阶段 %d/%d\n%s\n已用时 %.0f 秒 · 舒适度扣分 %.0f"%[mission_info.title,mini(int(mission_info.stage)+1,int(mission_info.stage_count)),mission_info.stage_count,mission_info.objective,mission_info.elapsed_s,mission_info.comfort_penalty]
		7:
			var role:Dictionary=model.telemetry()
			match _family():
				"helicopter":operations_status.text="总距 %d%% · 旋翼 %.0f RPM\n低转速时避免猛增总距。\n%s"%[int(model.throttle*100),float(role.get("rotor_rpm_actual",0)),_support_status_text()]
				"fighter":operations_status.text="加力 %.0f%% · 马赫 %.2f · 燃油 %.0f%%\n油门超过 88%% 进入加力区。\n识别任务需接近并保持目视；没有武器系统。"%[float(role.get("afterburner",0))*100,float(role.get("mach",0)),model.fuel*100]
				"airliner":operations_status.text="旅客 %d / %d 人 · 舒适度 %.0f%%\n上下客须在机场停稳并打开客舱门。\n旅客按每人 90 kg 计入质量。"%[int(role.get("passenger_count",0)),int(model.profile.get("passenger_capacity",0)),float(role.get("comfort",100))]
				"tanker":
					operations_status.text="可转移 %.0f kg · 已转移 %.0f kg\n相对距离 %.1f m\n输油需兼容受油机接触并稳定编队。"%[float(role.get("transfer_fuel_kg",0)),float(role.get("transferred_total_kg",0)),float(role.get("receiver_distance_m",0))]
					_system157_set_row("transfer_boom","展开 %.0f%%"%(float(role.get("boom_extension",0))*100),float(role.get("boom_extension",0))>.5)
				_:operations_status.text="舱门、载重与空投见地勤页。\n实际载荷会影响飞机性能。"
	operations_status.text=ground_ops.access_text(operations_status.text)
	if operation_tab==7 and _family()=="fighter":
		var fighter_state:Dictionary=model.telemetry()
		if bool(fighter_state.get("thrust_vectoring",false)):operations_status.text+="\n矢量喷口 %.1f° · 俯仰联动（游戏限幅估计）"%rad_to_deg(float(fighter_state.get("nozzle_pitch_rad",0)))
		if not model.profile.get("pitch_control_components",[]).is_empty():operations_status.text+="\n鸭翼控制效能 %.0f%%"%(float(fighter_state.get("pitch_control_health",1))*100)
	if float(model.profile.get("mtow_kg",0))>0 and operation_tab in [0,1,4,7]:operations_status.text+="\n总质量 %.0f / 最大起飞 %.0f kg"%[model.current_mass(),float(model.profile.mtow_kg)]

func _near_airport(position: Vector3, radius: float) -> bool:
	for airport in world.airports:
		if Vector2(position.x-airport.position.x,position.z-airport.position.z).length()<float(airport.length)*0.5+radius: return true
	return false

func _toggle_landing_light() -> void:
	if not is_instance_valid(_cockpit_headlight):
		_cockpit_headlight = SpotLight3D.new()
		_cockpit_headlight.name = "Pilot landing light"
		_cockpit_headlight.position = Vector3(0,-0.3,-float(model.profile.length)*0.25)
		_cockpit_headlight.spot_range = 450
		_cockpit_headlight.spot_angle = 24
		_cockpit_headlight.light_energy = 2.2
		aircraft.add_child(_cockpit_headlight)
	else:
		_cockpit_headlight.visible = not _cockpit_headlight.visible
	set_notice("着陆灯打开" if _cockpit_headlight.visible else "着陆灯关闭")

func _save_flight() -> bool:
	if not flying or model.crashed or not is_instance_valid(ground_ops) or _restoring_flight: return false
	if not _preserve_changed_geometry_save():
		set_notice("无法备份旧机型航程，本次未覆盖原存档",12)
		return false
	_commit_stats()
	_save()
	var data := {"version":2,"aircraft":selected_aircraft,"aircraft_id":str(fleet[selected_aircraft].id),"region":selected_region,"region_id":str(Terrain.region(selected_region).id),"mode":selected_mode,"time":selected_time,"weather":selected_weather,"dispatch_fuel_fraction":selected_fuel_fraction,"destination":destination,"mission_complete":mission_complete,"ring_index":ring_index,"school_stage":school_stage,"mission":mission_director.serialize(),"selected_mission_id":selected_mission_id,"mission_weather":_mission_weather_override,"reference_id":str(model.profile.get("reference_id","")),"reference_geometry_revision":int(model.profile.get("reference_geometry_revision",0)),"reference_physics_revision":int(model.profile.get("reference_physics_revision",0)),"model":model.serialize_state(),"ground":ground_ops.serialize_state(),"traffic":traffic.save_state(),"collision":collisions.serialize_state(),"support":support_ops.serialize(),"mission_events":_mission_events.duplicate(true),"player_mode":player_mode,"player_position":[player_position.x,player_position.y,player_position.z],"cabin_position":[cabin_position.x,cabin_position.y,cabin_position.z],"look_yaw":look_yaw,"look_pitch":look_pitch,"cockpit":cockpit,"saved_distance":_saved_distance,"saved_minutes":_saved_minutes,"saved_landings":_saved_landings}
	var tmp := FileAccess.open(FLIGHT_SAVE_PATH+".tmp",FileAccess.WRITE)
	if tmp:
		tmp.store_string(JSON.stringify(data))
		tmp.close()
		if DirAccess.rename_absolute(FLIGHT_SAVE_PATH+".tmp",FLIGHT_SAVE_PATH)==OK:
			_resume_available = true
			return true
	return false

func _resume_flight() -> void:
	if not FileAccess.file_exists(FLIGHT_SAVE_PATH): return
	var parser := JSON.new()
	var result := parser.parse(FileAccess.get_file_as_string(FLIGHT_SAVE_PATH))
	if result!=OK or not parser.data is Dictionary:
		set_notice("保存文件不可读取，请开始新飞行")
		return
	var data: Dictionary = parser.data
	if not _valid_flight_snapshot(data):
		set_notice("保存文件校验失败，请开始新飞行")
		return
	if int(data.get("version",0))!=2: return
	if not _saved_geometry_matches(data):
		_preserve_changed_geometry_save()
		_remove_overlay()
		message_overlay=_modal_base("机型模型已更新","旧航程使用不同的机体尺寸、碰撞包络或飞行参数，不能直接套用。原存档已保留，请开始新航程。")
		message_overlay.get_meta("box").add_child(_button("返回飞行准备",_remove_overlay,true))
		return
	selected_mission_id=str(data.get("selected_mission_id",""))
	selected_aircraft=_saved_aircraft_index(data)
	selected_region=_saved_region_index(data)
	selected_mode=clampi(int(data.get("mode",0)),0,MODES.size()-1)
	selected_time=clampi(int(data.get("time",0)),0,2)
	selected_weather=clampi(int(data.get("weather",0)),0,2)
	selected_fuel_fraction=clampf(float(data.get("dispatch_fuel_fraction",_dispatch_default_fuel165())),.1,1.0)
	dispatch_fuel_explicit165=data.has("dispatch_fuel_fraction")
	selected_destination=clampi(int(data.get("destination",1)),1,2)
	_restoring_flight=true
	_build_world()
	start_flight()
	if not _portable_error152.is_empty():return
	if not model.restore_state(data.get("model",{})):
		_restoring_flight=false
		set_notice("飞行状态校验失败，已安全重置")
		return
	if not ground_ops.restore_state(data.get("ground",{})):
		_restoring_flight=false
		start_flight()
		if not _portable_error152.is_empty():return
		set_notice("货物状态校验失败，已安全重置飞行")
		return
	traffic.load_state(data.get("traffic",{}))
	if data.has("collision") and not collisions.restore_state(data.collision):
		_restoring_flight=false
		start_flight()
		if not _portable_error152.is_empty():return
		set_notice("损伤存档校验失败，已安全重开航程")
		return
	model.external_collision_detection=true
	if not data.has("collision"):
		for group in model.component_health:collisions.damage.inject_failure(str(group),1.0-float(model.component_health[group]))
	collisions.damage.apply_to_backend(model)
	if data.has("support") and not support_ops.restore(data.support):
		_restoring_flight=false
		start_flight()
		if not _portable_error152.is_empty():return
		set_notice("任务设备存档校验失败，已安全重开航程")
		return
	_mission_events=data.get("mission_events",[]).duplicate(true) if data.get("mission_events",[]) is Array else []
	destination=clampi(int(data.get("destination",1)),0,2)
	ground_ops.destination_index=destination
	mission_complete=bool(data.get("mission_complete",false))
	_mission_weather_override=str(data.get("mission_weather",""))
	if not selected_mission_id.is_empty() and data.get("mission",{}) is Dictionary:
		if not mission_director.restore(data.mission):
			mission_director.abort()
			set_notice("任务进度校验失败，飞行状态已恢复但任务已中止",8)
		mission_director.completed.merge(mission_history,true)
	if not _mission_weather_override.is_empty(): _apply_environment()
	ring_index=clampi(int(data.get("ring_index",0)),0,rings.size())
	school_stage=clampi(int(data.get("school_stage",0)),0,3)
	_update_ring_visibility()
	player_mode=str(data.get("player_mode","pilot"))
	if player_mode=="vehicle" and not ground_ops.vehicle_occupied:
		ground_ops.enter_vehicle(ground_ops.vehicle_position+Vector3(0,1.2,0))
	if player_mode not in ["pilot","cabin","walk","vehicle"]: player_mode="pilot"
	player_position=_decode_vector(data.get("player_position",[0,0,0]))
	cabin_position=_decode_vector(data.get("cabin_position",[0,0,0]))
	look_yaw=float(data.get("look_yaw",0))
	look_pitch=clampf(float(data.get("look_pitch",0)),-1.1,1.1)
	cockpit=bool(data.get("cockpit",false))
	hud.movement_mode=player_mode
	hud.throttle=model.throttle if player_mode=="pilot" else 0.65
	_saved_distance=float(data.get("saved_distance",model.distance_flown))
	_saved_minutes=float(data.get("saved_minutes",model.flight_seconds/60))
	_saved_landings=int(data.get("saved_landings",model.touchdown_count))
	_sync_aircraft_pose()
	aircraft.set_view_mode("cabin" if player_mode=="cabin" else "cockpit" if cockpit and player_mode=="pilot" else "exterior")
	var restored_pose:Dictionary=collisions.capture(model)
	var clearance:Dictionary=collisions.query_motion(restored_pose,restored_pose,world,[],1.0/120.0)
	var penetrating:bool=bool(clearance.get("requires_subdivision",false))
	for contact:Dictionary in clearance.get("contacts",[]):
		if not bool(contact.get("support",false)) and float(contact.get("penetration",0))>0.08:penetrating=true
	if penetrating:
		_restoring_flight=false
		start_flight()
		if not _portable_error152.is_empty():return
		set_notice("地形或障碍物已更新，旧位置不安全；已返回起点，请重新装载任务物资",12)
		return
	_restoring_flight=false
	_update_camera(1,true)
	set_notice("已恢复飞行、货物与视角；塔台许可需重新申请",8.0)

func _decode_vector(value) -> Vector3:
	if value is Array and value.size()==3:
		return Vector3(float(value[0]),float(value[1]),float(value[2]))
	return Vector3.ZERO

func _valid_flight_snapshot(data: Dictionary) -> bool:
	for key in ["version","aircraft","region","mode","time","weather","destination","ring_index","school_stage","look_yaw","look_pitch","saved_distance","saved_minutes","saved_landings"]:
		var value = data.get(key,0)
		if not (value is int or value is float) or not is_finite(float(value)): return false
	for key in ["model","ground","traffic"]:
		if not data.get(key) is Dictionary: return false
	if data.has("reference_id") and not data.reference_id is String:return false
	if data.has("reference_geometry_revision"):
		if not (data.reference_geometry_revision is int or data.reference_geometry_revision is float) or not is_finite(float(data.reference_geometry_revision)) or float(data.reference_geometry_revision)<0:return false
	if data.has("reference_physics_revision"):
		if not (data.reference_physics_revision is int or data.reference_physics_revision is float) or not is_finite(float(data.reference_physics_revision)) or float(data.reference_physics_revision)<0:return false
	for key in ["collision","support","mission"]:
		if data.has(key) and not data[key] is Dictionary:return false
	if data.has("mission_events"):
		if not data.mission_events is Array or data.mission_events.size()>128:return false
		for event in data.mission_events:
			if not event is Dictionary or not event.get("id") is String or not event.get("type") is String:return false
			var amount:Variant=event.get("amount",0.0)
			if not (amount is int or amount is float) or not is_finite(float(amount)) or float(amount)<0:return false
	for key in ["player_position","cabin_position"]:
		var value=data.get(key)
		if not value is Array or value.size()!=3: return false
		for number in value:
			if not (number is int or number is float) or not is_finite(float(number)) or absf(float(number))>20000: return false
	if not data.get("player_mode","") is String: return false
	if not data.get("cockpit",false) is bool or not data.get("mission_complete",false) is bool:return false
	return true

func _localized_crash_reason(reason: String) -> String:
	if reason=="Airframe destroyed by collision":return "机体在碰撞中严重损毁。留意实际机翼、旋翼和尾部与地形、建筑及其他飞机的间距。"
	if reason.begins_with("Terrain strike"): return "触地或撞上地形。请保持安全高度，留意山地与进近路径。"
	if reason.begins_with("Water impact"): return "撞击水面。该机型不具备水面起降能力，请选择跑道。"
	if reason.begins_with("Gear-up"): return "起落架未放下。陆地着陆前必须放轮。"
	if reason.begins_with("Retract"): return "水面着陆时起落架未收起。两栖机水面起降应收轮。"
	if reason.begins_with("Hard landing"): return "接地过重。进近时减小下降率，轻柔拉平后接地。"
	if reason.begins_with("Wing strike"): return "机翼触地。接地前请保持机翼水平。"
	if reason.begins_with("Airframe strike"): return "机身触地。接地时俯仰角过大。"
	if reason.begins_with("Landing gear collapse"): return "起落架损坏。请维修后再飞行。"
	return reason

func _mission_capabilities()->Array:
	# These gates reflect integrated systems, not a marketing role label.
	var supported:Array=[]
	var p:Dictionary=fleet[selected_aircraft]
	var family:String=str(p.get("family","propeller"))
	if family!="helicopter": supported.append("fixed_wing")
	var declared:Array=p.get("capabilities",[])
	var legacy_cargo:bool=not p.has("capabilities") and float(p.get("cargo",0))>=300
	if float(p.get("cargo",0))>=300 and (legacy_cargo or declared.has("cargo") or declared.has("cargo_delivery")):
		supported.append("cargo_delivery")
		if p.has("cargo_access"):
			if bool(p.cargo_access.get("supports_airdrop",false)):supported.append("targeted_airdrop")
		elif declared.has("airdrop") or declared.has("ramp"):supported.append("targeted_airdrop")
	if declared.has("passengers") and family=="airliner":supported.append("passenger_operations")
	if family=="helicopter": supported.append_array(["helicopter","hoist","search_detection"])
	if family=="fighter":supported.append_array(["fighter","target_identification"])
	# Only the source-locked Meridian airborne-training route has completed
	# real transfer, collision-safe return/landing and reward/save acceptance.
	if family=="tanker":
		supported.append("tanker")
		if selected_region==3 and str(p.get("reference_id",""))=="kc46a" and str(p.get("fuel_reservoir_mode",""))=="shared":
			for receiver_profile:Dictionary in fleet:
				if str(receiver_profile.get("reference_id",""))=="f16c" and receiver_profile.has("refuel_receiver"):
					supported.append("air_refueling");break
	# Actual wind/turbulence/fog and navigation effects are applied below.
	supported.append("weather_effects")
	return supported

func _configure_missions()->void:
	var sites:Variant=world.get("mission_sites") if is_instance_valid(world) else null
	mission_director.configure(world.airports,selected_region,_mission_capabilities(),sites if sites is Array else [])
	mission_director.completed.merge(mission_history,true)

func _selected_mission_title()->String:
	if selected_mission_id.is_empty():return "自由飞行"
	_configure_missions()
	for entry in mission_director.available_missions():
		if entry.id==selected_mission_id:return str(entry.title)
	return "任务需要重新选择"

func _friendly_mission_lock(reason:String)->String:
	var terms:Dictionary={"cargo_delivery":"地勤货运","fixed_wing":"固定翼飞机","passenger_operations":"客运登机","weather_effects":"航路天气","targeted_airdrop":"空投落点系统","helicopter":"直升机","hoist":"吊运设备","search_detection":"搜索定位","tanker":"加油机","air_refueling":"空中加油设备","fighter":"战斗机","target_identification":"目标识别"}
	for key in terms: reason=reason.replace(key,terms[key])
	return reason

func _show_mission_board()->void:
	if flying:return
	_configure_missions()
	_remove_overlay()
	message_overlay=_modal_base("任务与委托","任务会按真实状态逐阶段推进；未接入的设备和场地会明确锁定")
	var box:VBoxContainer=message_overlay.get_meta("box")
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(580,350)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",14)
	scroll.add_child(list)
	for entry in mission_director.available_missions():
		var entry_id:String=entry.id
		var card:=VBoxContainer.new()
		card.custom_minimum_size.x=562
		card.add_theme_constant_override("separation",4)
		list.add_child(card)
		var select:=_button(str(entry.title)+"  ·  %d 阶段" % entry.stages.size(),func(): selected_mission_id=entry_id; _save(); _show_custom_dispatch(),str(entry.locked_reason).is_empty())
		select.disabled=not str(entry.locked_reason).is_empty()
		card.add_child(select)
		var description:=_label(str(entry.description),15,Color("b4c9d0"))
		description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size.x=548
		card.add_child(description)
		if not str(entry.locked_reason).is_empty():
			var locked:=_label(_friendly_mission_lock(str(entry.locked_reason)),14,Color("d9b57a"))
			locked.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			locked.custom_minimum_size.x=548
			card.add_child(locked)
	box.add_child(_button("不接任务，自由飞行",func(): selected_mission_id="";selected_mode=0;_save();_show_custom_dispatch()))
	box.add_child(_button("返回",_remove_overlay))

func _mission_cargo_target()->float:
	if selected_mission_id.is_empty() or mission_director.mission.is_empty():return 0.0
	for stage in mission_director.mission.get("stages",[]):
		for condition in stage.get("conditions",[]):
			if condition.get("key","")=="cargo_loaded_kg" and condition.get("op","")=="ge": return float(condition.value)
	return 0.0

func _mission_snapshot()->Dictionary:
	var data:Dictionary=model.telemetry()
	var damage:=0.0
	for health in model.component_health.values():damage=maxf(damage,1.0-float(health))
	var airport:int=ground_ops.airport_surface_at(model.position) if is_instance_valid(ground_ops) else world.runway_at(model.position)
	var snapshot:Dictionary={"grounded":model.grounded,"ground_speed_mps":model.ground_speed(),"altitude_agl_m":model.altitude_agl(world),"airspeed_mps":model.speed,"vertical_speed_mps":model.vertical_speed,"crashed":model.crashed,"airport_index":airport,"cargo_loaded_kg":ground_ops.aircraft_cargo_kg,"cargo_delivered_kg":ground_ops.delivered_kg,"cargo_door_open":ground_ops.ramp_open,"fuel_kg":float(data.get("fuel_kg",0)),"damage_fraction":damage,"bank_rad":model.bank,"g_load":model.load_factor,"refuel_formation_stable":bool(data.get("refuel_formation_stable",false)),"refuel_connected":bool(data.get("refuel_connected",false)),"receiver_distance_m":float(support_ops.status().get("receiver_distance_m",0)) if is_instance_valid(support_ops) else 0.0,"passengers_onboard":int(data.get("passenger_count",0)),"survivors_onboard":int(support_ops.status().get("survivors_onboard",0)) if is_instance_valid(support_ops) else 0}

	snapshot["transferred_total_kg"]=float(data.get("transferred_total_kg",0))
	if is_instance_valid(support_ops):snapshot.merge(support_ops.status(),true)
	return snapshot

func _step_missions(delta:float)->void:
	if selected_mission_id.is_empty():return
	mission_director.step(delta,_mission_snapshot(),_mission_events,paused)
	if not paused:_mission_events.clear()
	if paused:return
	_apply_mission_effects()
	var current:Dictionary=mission_director.status()
	if current.phase!=_mission_last_phase or int(current.stage)!=_mission_last_stage:
		_mission_last_phase=str(current.phase)
		_mission_last_stage=int(current.stage)
		set_notice(str(current.objective),7)
	if current.phase=="completed":mission_complete=true

func _apply_mission_effects()->void:
	for effect in mission_director.drain_effects():
		match str(effect.get("type","")):
			"reward":
				var id:String=str(effect.get("mission_id",""))
				if not id.is_empty() and not mission_history.has(id):
					mission_history[id]=true
					mission_complete=true
					records.missions+=1
					records.mission_points=int(records.get("mission_points",0))+int(effect.get("points",0))
					_save_flight()
			"weather_changed":
				if str(effect.get("preset",""))=="crosswind":
					_mission_weather_override="crosswind"
					_apply_environment()
					set_notice(str(effect.get("notice","侧风增强，能见度下降")),10)
			"destination_changed":
				destination=clampi(int(effect.get("airport_index",0)),0,world.airports.size()-1)
				ground_ops.destination_index=destination
				aircraft.update_instruments(_instrument_data())
			"mission_site_changed":
				if selected_mission_id.ends_with("airdrop"):ground_ops.set_mission_drop_site(str(effect.get("site_id","")))
				if is_instance_valid(support_ops):support_ops.start_for_mission(selected_mission_id,str(effect.get("site_id",""))) if str(support_ops.site_id)!=str(effect.get("site_id","")) else false
			"engine_failure":
				collisions.damage.inject_failure("engine",clampf(float(effect.get("severity",0.4)),0.0,1.0),model)

func _saved_region_index(data:Dictionary)->int:
	var id:Variant=data.get("region_id","")
	if id is String and Terrain.IDS.has(id):return Terrain.index_for_id(id)
	return clampi(int(data.get("region",0)),0,Terrain.regions().size()-1)

func _change_region(index:int)->void:
	selected_region=clampi(index,0,Terrain.regions().size()-1)
	selected_mission_id=""
	_build_world()
	if not _build_aircraft():return
	_apply_environment();_update_menu_details();_save()
	if is_instance_valid(message_overlay) and message_overlay.has_meta("box"):
		var column:VBoxContainer=message_overlay.get_meta("box")
		if column.get_child_count()>1 and column.get_child(1) is Label:
			column.get_child(1).text="地区已更改：请按新场地选择多阶段任务"

func _family()->String:
	return str(model.profile.get("family","propeller"))

func _flap_marking()->String:
	var marks:Variant=model.profile.get("flap_markings_degrees",[])
	if marks is Array and not marks.is_empty():return ("%.1f"%float(marks[clampi(model.flaps,0,marks.size()-1)])).trim_suffix(".0")+"°"
	return str(model.flaps)

func _flap_angle()->float:
	var angles:Variant=model.profile.get("flap_angle_degrees",[])
	if not angles is Array or angles.is_empty():return -1.0
	var level:float=clampf(model.flap_extension,0,angles.size()-1)
	var lower:int=floori(level)
	return lerpf(float(angles[lower]),float(angles[mini(lower+1,angles.size()-1)]),level-lower)

func _control_schema()->Dictionary:
	var schema:Dictionary=model.profile.get("control_schema",{}).duplicate() if model.profile.get("control_schema",{}) is Dictionary else {}
	if model.profile.has("fixed_gear"):schema["retractable_gear"]=not bool(model.profile.fixed_gear)
	return schema

func _saved_aircraft_index(data:Dictionary)->int:
	var id:String=str(data.get("aircraft_id",""))
	for i in fleet.size():
		if str(fleet[i].id)==id:return i
	return clampi(int(data.get("aircraft",0)),0,fleet.size()-1)

func _advance_checked_flight(dt:float,controls:Vector3,depth:int=0,offset:float=0.0,vehicle_input:Dictionary={})->bool:
	# This owns the entire backend/damage transaction. Logistics, traffic and
	# mission clocks advance only after all coherent substeps are accepted.
	if depth==0:_pending_impacts.clear()
	var pending_count:int=_pending_impacts.size()
	var previous:Dictionary=collisions.capture(model)
	var support_before:Dictionary=support_ops.capture_transaction() if is_instance_valid(support_ops) else {}
	var ground_before:Dictionary=ground_ops.capture_transaction() if is_instance_valid(ground_ops) else {}
	var receiver_previous:Dictionary={}
	if is_instance_valid(support_ops) and is_instance_valid(support_ops.receiver):receiver_previous=collisions.capture(support_ops.receiver,false)
	model.step(dt,controls,world)
	if is_instance_valid(support_ops):support_ops.step(dt,false,false)
	if is_instance_valid(ground_ops):ground_ops.step_vehicle_motion(dt,bool(vehicle_input.get("driving",false)),vehicle_input.get("controls",Vector2.ZERO),float(vehicle_input.get("throttle",0.0)))
	_update_connector_permissions()
	var result:Dictionary=collisions.step(dt,previous,model,world,_collision_actor_records(dt,offset,receiver_previous,previous,ground_before))
	if bool(result.get("requires_subdivision",false)):
		_collision_reason=str(result.get("reason","未知原因"))
		if not support_before.is_empty():support_ops.restore_transaction(support_before)
		if not ground_before.is_empty():ground_ops.restore_transaction(ground_before)
		if depth<4 and dt>1.0/1920.0 and _collision_reason not in ["component_budget","obstacle_budget"]:
			if _advance_checked_flight(dt*0.5,controls,depth+1,offset,vehicle_input) and _advance_checked_flight(dt*0.5,controls,depth+1,offset+dt*0.5,vehicle_input):
				if depth==0:
					for impact in _pending_impacts:_apply_actor_impact(impact)
					_pending_impacts.clear()
					if is_instance_valid(support_ops):support_ops.finalize_transfer(dt)
				return true
		# A later half-step can reject; roll the earlier accepted half back too.
		collisions.rollback_capture(model,previous)
		if not support_before.is_empty():support_ops.restore_transaction(support_before)
		if not ground_before.is_empty():ground_ops.restore_transaction(ground_before)
		_pending_impacts.resize(pending_count)
		return false
	if is_instance_valid(ground_ops):ground_ops.accept_vehicle_contacts(ground_before,result)
	for impact:Dictionary in result.get("target_impulses",[]):
		if is_instance_valid(ground_ops) and GroundVehicleCollision.actor_index(str(impact.get("target_actor_id","")))>=0:
			# A retried second half must observe the first half's supported impulse.
			# The outer vehicle checkpoint still rolls this back if a later half fails.
			ground_ops.apply_collision_impact(impact)
		else:_pending_impacts.append(impact)
	if depth==0:
		for impact in _pending_impacts:_apply_actor_impact(impact)
		_pending_impacts.clear()
		if is_instance_valid(support_ops):support_ops.finalize_transfer(dt)
	return true

var _pending_impacts:Array=[]
func _collision_actor_records(dt:float,offset:float=0.0,receiver_previous:Dictionary={},player_previous:Dictionary={},ground_previous:Dictionary={})->Array:
	var records_out:Array=[]
	_expanded_actor_count=0
	var player_start:Vector3=Transform3D(player_previous.get("pose",Transform3D(Basis(model.orientation),model.position))).origin
	var player_bounds:AABB=_swept_body_bounds(model.profile,player_start,model.position)
	if is_instance_valid(traffic):
		for i in traffic.actors.size():
			var actor:Dictionary=traffic.actors[i]
			if bool(actor.get("collision_disabled",false)):continue
			var orientation:Basis=Basis.from_euler(Vector3(float(actor.pitch),float(actor.heading),float(actor.bank)))
			var velocity:Vector3=orientation*Vector3(0,0,-float(actor.speed))
			var actor_start:Vector3=actor.position+velocity*offset
			if not player_bounds.intersects(_swept_body_bounds(actor.profile,actor_start,actor_start+velocity*dt)):continue
			_expanded_actor_count+=1
			_add_actor_collision_shapes(records_out,"traffic_%d"%i,actor.profile,Transform3D(orientation,actor_start),velocity,dt)
	if is_instance_valid(support_ops) and is_instance_valid(support_ops.receiver):
		var receiver=support_ops.receiver
		var current:Dictionary=collisions.capture(receiver,false)
		current["component_damage"]=support_ops.receiver_damage.visual_states()
		var prior:Dictionary=receiver_previous if not receiver_previous.is_empty() else current
		if player_bounds.intersects(_swept_body_bounds(receiver.profile,Transform3D(prior.pose).origin,receiver.position)):
			_expanded_actor_count+=1
			records_out.append_array(collisions.aircraft_obstacles(receiver.profile,prior,current,"support_receiver"))
	if is_instance_valid(ground_ops):
		var ground_records:Array=ground_ops.collision_actor_records(ground_previous,dt,player_bounds)
		var ground_ids:Dictionary={}
		for record:Dictionary in ground_records:ground_ids[str(record.actor_id)]=true
		_expanded_actor_count+=ground_ids.size()
		records_out.append_array(ground_records)
	return records_out

func _add_actor_collision_shapes(output:Array,id:String,profile:Dictionary,pose:Transform3D,velocity:Vector3,dt:float)->void:
	for part:Dictionary in profile.get("collision_components",[]):
		if str(part.get("role","body"))=="wheel" or str(part.id).begins_with("gear_"):continue
		var next_pose:Transform3D=pose;next_pose.origin+=velocity*dt
		var record:Dictionary=part.duplicate(true)
		record.merge({"id":id+"/"+str(part.id),"actor_id":id,"component":str(part.id),"kind":"aircraft","transform":next_pose,"previous_transform":pose,"velocity":velocity,"material":"airframe","mass":float(profile.get("mass",5000))},true)
		output.append(record)

func _apply_actor_impact(impact:Dictionary)->void:
	var actor_id:String=str(impact.get("target_actor_id",""))
	if GroundVehicleCollision.actor_index(actor_id)>=0 and is_instance_valid(ground_ops):
		ground_ops.apply_collision_impact(impact)
	elif actor_id=="support_receiver" and is_instance_valid(support_ops.receiver):
		support_ops.apply_collision_impact(impact)
	elif actor_id.begins_with("traffic_") and is_instance_valid(traffic):
		var index:int=actor_id.trim_prefix("traffic_").to_int()
		if index>=0 and index<traffic.actors.size():
			var actor:Dictionary=traffic.actors[index]
			actor.collision_disabled=true
			actor.speed=0.0
			actor.bank=0.55
			actor.node.rotation.z=0.55
			traffic._release(actor)

func _update_debris_visuals()->void:
	var alive:Dictionary={}
	for fragment:Dictionary in collisions.damage.debris:
		var id:int=int(fragment.id);alive[id]=true
		if not _debris_nodes.has(id):
			var node:=MeshInstance3D.new()
			var mesh:=BoxMesh.new()
			mesh.size=Vector3(0.7,0.08,1.1) if str(fragment.component).contains("wing") else Vector3(0.3,0.25,0.5)
			node.mesh=mesh
			var material:=StandardMaterial3D.new();material.albedo_color=Color("4b4742");material.roughness=.9
			node.material_override=material;add_child(node);_debris_nodes[id]=node
		var node:MeshInstance3D=_debris_nodes[id]
		node.position=fragment.position;node.rotation=fragment.spin
	for id in _debris_nodes.keys():
		if not alive.has(id):_debris_nodes[id].queue_free();_debris_nodes.erase(id)

func _mission_initial_site()->String:
	for stage:Dictionary in mission_director.mission.get("stages",[]):
		if not str(stage.get("site_id","")).is_empty():return str(stage.site_id)
	return ""

func _update_connector_permissions()->void:
	var permissions:Array=[]
	if _family()=="tanker" and is_instance_valid(support_ops) and is_instance_valid(support_ops.receiver):
		var receiver=support_ops.receiver
		var connector:Dictionary=receiver.profile.get("refuel_receiver",{})
		if str(connector.get("connector",""))=="boom":
			permissions.append({"kind":"refuel_connector","compatible":true,"target_actor_id":"support_receiver","source_tip":model.refuel_contact_point(),"point":receiver.position+Basis(receiver.orientation)*Vector3(connector.position),"radius":float(connector.get("capture_radius_m",0.65))})
	collisions.set_contact_permissions(permissions)

func _navigation_target()->Dictionary:
	var info:Dictionary=mission_director.status()
	var stage_airport:int=int(info.get("airport_index",-1)) if str(info.get("phase","idle"))=="active" else -1
	if stage_airport>=0 and stage_airport<world.airports.size():return {"position":world.airports[stage_airport].position,"code":str(world.airports[stage_airport].code)}
	if str(info.get("phase","idle"))=="active":
		if is_instance_valid(support_ops) and str(support_ops.status().get("operation","idle"))!="idle":return {"position":support_ops.status().target_position,"code":"SAR" if _family()=="helicopter" else "TGT"}
		if is_instance_valid(ground_ops) and not ground_ops.mission_drop_site_id.is_empty():return {"position":world.get_mission_site(ground_ops.mission_drop_site_id).position,"code":"DROP"}
	if selected_mode==2 and ring_index<rings.size():return {"position":rings[ring_index],"code":"GATE"}
	return {"position":world.airports[destination].position,"code":str(world.airports[destination].code)}

func _set_powerplant_audio(family:String)->void:
	if not is_instance_valid(_engine_audio):return
	var kind:String="helicopter" if family=="helicopter" else "jet" if family in ["fighter","tanker","airliner"] else "propeller"
	if kind==_engine_sound_kind:return
	_engine_sound_kind=kind
	if not _engine_streams.has(kind):
		var stream:=AudioStreamWAV.new();stream.format=AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate=22050
		var samples:=PackedByteArray();samples.resize(44100)
		var rng:=RandomNumberGenerator.new();rng.seed=841 if kind=="helicopter" else 217
		var noise:=0.0
		for i in 22050:
			var t:float=float(i)/22050.0
			noise=lerpf(noise,rng.randf_range(-1,1),.42 if kind=="jet" else .1)
			var sample:float=noise*.30+sin(TAU*210*t)*.05+sin(TAU*630*t)*.02
			if kind=="helicopter":sample=(pow(maxf(0,sin(TAU*26*t)),4)*.65-.1)+sin(TAU*52*t)*.12+noise*.15
			samples.encode_s16(i*2,int(clampf(sample,-.95,.95)*23000))
		stream.data=samples;stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=22050;_engine_streams[kind]=stream
	_engine_audio.stream=_engine_streams[kind];_engine_audio.play()

func _refresh_dispatch_warning()->void:
	if not is_instance_valid(message_overlay) or not message_overlay.has_meta("box"):return
	var label:Label=message_overlay.get_meta("box").find_child("RunwayWarning",true,false)
	if label==null:return
	var p:Dictionary=fleet[selected_aircraft]
	var minimum:float=float(p.get("minimum_runway_m",0))
	var length:float=float(world.airports[0].length)
	label.text=("轮式直升机：总距／周期变距／脚蹬；停车时使用刹车。" if str(p.get("landing_gear_mode","skids"))=="wheels" else "固定滑橇直升机：左侧总距，右侧周期变距，下方脚蹬。") if str(p.get("family",""))=="helicopter" else "建议跑道 %.0f m · 起点 %.0f m；风、载重和操纵会改变实际距离。" % [minimum,length]
	var fuel_kg:float=selected_fuel_fraction*float(model.profile.get("fuel_capacity_kg",0))
	label.text+="\n初始燃油 %.0f kg · 无载总质量 %.0f kg" % [fuel_kg,model.current_mass()]
	if float(p.get("mtow_kg",0))>0:label.text+=" · 起飞余量 %.0f kg" % [float(p.mtow_kg)-model.current_mass()]
	if float(p.get("max_zero_fuel_mass_kg",0))>0:label.text+="\n零燃油质量余量 %.0f kg；旅客和货物共用此余量。" % [float(p.max_zero_fuel_mass_kg)-(model.current_mass()-fuel_kg)]
	if str(p.get("reference_id","")) in ["kc46a","e175_original"]:label.text+="\n起降性能仍是游戏估算；低于最大起飞质量也不保证跑道足够。"
	if str(p.get("reference_id",""))=="kc46a":label.text+="\n已测 85% 燃油、无货物离地至 10 米需约 3546 米，超过都市 3200 米跑道；请减少燃油并留意天气。"
	if str(p.get("reference_id",""))=="e175_original":label.text+="\n已测 65% 燃油、80 名旅客加 1800 kg 货物需约 3019 米；都市跑道余量很小，建议减载。"
	var runway:Dictionary=world.airports[0]
	var spawn_local:Vector3=Basis(Vector3.UP,float(runway.heading)).inverse()*(world.initial_spawn()-Vector3(runway.position))
	label.text+="\n当前排队点到跑道远端约 %.0f 米，不等于机型性能保证。" % (float(runway.length)*.5+spawn_local.z)
	if minimum>length:label.text+="\n此起点偏短，建议改选都市长跑道或短距机型。"

func _support_status_text()->String:
	if not is_instance_valid(support_ops):return ""
	var state:Dictionary=support_ops.status()
	if str(state.get("operation","idle"))!="rescue":return "搜索救援任务中可使用绞车"
	return "%s · 吊缆 %.1f m\n%s · 机上 %d 人" % ["已定位人员" if bool(state.get("survivor_located",false)) else "搜索中：接近标记并保持目视",float(state.get("cable_length_m",0)),"人员已挂接" if bool(state.get("hoist_attached",false)) else {"stopped":"绞车停止","lowering":"正在放钩","raising":"正在收钩"}.get(str(state.get("hoist_mode","stopped")),"绞车停止"),int(state.get("survivors_onboard",0))]

func _swept_body_bounds(profile:Dictionary,from:Vector3,to:Vector3)->AABB:
	# Full-orientation conservative sphere around every authored component.
	# |a|+|b| bounds pivoted rotor/boom sweeps as well as static endpoint extent.
	# Union of endpoint spheres also contains every linear relative crossing.
	var key:String=str(profile.id)
	if not _collision_radii.has(key):
		var radius:float=0.0
		for part:Dictionary in profile.get("collision_components",[]):
			var a:Vector3=part.get("a",part.get("center",Vector3.ZERO))
			var b:Vector3=part.get("b",a)
			radius=maxf(radius,a.length()+b.length()+float(part.get("radius",0)))
		_collision_radii[key]=maxf(radius,maxf(float(profile.get("length",1)),float(profile.get("wingspan",1)))*.5)+.05
	return AABB(from,Vector3.ZERO).expand(to).grow(float(_collision_radii[key]))

func _initialize_mission_start(definition:Dictionary)->void:
	# One-time, explicitly declared training setup. Ordinary free flights and
	# saved flights do not use this to relocate an already running aircraft.
	if _restoring_flight or _mission_start_applied or str(definition.get("start_mode","runway"))!="airborne_rendezvous":return
	if _family()!="tanker":return
	var point:=Vector3(0,900,1700)
	var specified:Variant=definition.get("initial_position_m",[])
	if definition.has("initial_position_m") and not (specified is Array and specified.size()==3):
		set_notice("任务起点数据无效，未启动空中训练");return
	if specified is Array and specified.size()==3:
		for coordinate:Variant in specified:
			if not (coordinate is float or coordinate is int) or not is_finite(float(coordinate)):
				set_notice("任务起点数据无效，未启动空中训练");return
		point=Vector3(float(specified[0]),float(specified[1]),float(specified[2]))
	if not world.in_bounds(point,0):set_notice("任务起点超出当前地图，未启动空中训练");return
	var heading_degrees:float=float(definition.get("initial_heading_deg",0.0))
	if not is_finite(heading_degrees):set_notice("任务航向数据无效，未启动空中训练");return
	var heading:float=-deg_to_rad(fposmod(heading_degrees,360))
	var minimum_agl:float=maxf(300.0,float(definition.get("minimum_agl_m",600.0)))
	point.y=maxf(point.y,world.height_at(point.x,point.z)+minimum_agl)
	var speed:float=clampf(float(definition.get("initial_speed_mps",120)),85,150)
	var preset:float=float(definition.get("initial_fuel_fraction",model.fuel))
	if not is_finite(preset) or preset<.1 or preset>1.0:set_notice("任务燃油预设无效，未启动空中训练");return
	_mission_start_applied=true
	model.fuel=preset
	model.position=point;model.heading=heading;model.bank=0.0
	model.speed=speed;model.velocity=Basis(Vector3.UP,heading)*Vector3(0,0,-speed)+model.wind;model.vertical_speed=model.velocity.y
	model.grounded=false;model.has_flown=true;model.brakes=false
	model.gear_down=false;model.gear_extension=0.0;model.flaps=0;model.flap_extension=0.0
	model.trim=model.trim_for_speed(speed);model.pitch=model.trim_angle(speed)
	model.orientation=Quaternion(Basis.from_euler(Vector3(model.pitch,heading,0)));model.angular_velocity=Vector3.ZERO
	model.indicated_airspeed=model.speed*sqrt(model.density_at(model.position.y)/Model.RHO0)
	model.throttle=.55;model.engine_spool=.8;model.engine_spools.fill(.8)
	model.set_autopilot(bool(definition.get("initial_autopilot",true)),point.y,heading)
	hud.throttle=model.throttle
	_sync_aircraft_pose()
	aircraft.update_instruments(_instrument_data());aircraft.animate(1,model.engine_spool,false,0,0)
	_update_camera(1,true)

func _display_engine_speed_fraction()->float:
	# Jet backend engine_spool is normalized useful thrust, while jet_n1/raw
	# engine_spools preserve actual spool state (including running idle).
	if _family() in ["fighter","airliner","tanker"] and not model.engine_spools.is_empty():
		var total:=0.0
		for spool:float in model.engine_spools:total+=spool
		return total/float(model.engine_spools.size())
	return float(model.engine_spool)

func _game_rotation_ias_knots()->float:
	var ratio:float=float(model.profile.get("game_rotation_speed_ratio",1.28 if str(model.profile.id)=="kestrel" else 1.15))
	return model.stall_speed_current()*sqrt(model.density_at(model.position.y)/Model.RHO0)*ratio*1.94384

func _saved_geometry_matches(data:Dictionary)->bool:
	var profile:Dictionary=fleet[_saved_aircraft_index(data)]
	return str(data.get("reference_id",""))==str(profile.get("reference_id","")) and int(data.get("reference_geometry_revision",0))==int(profile.get("reference_geometry_revision",0)) and int(data.get("reference_physics_revision",0))==int(profile.get("reference_physics_revision",0))

func _preserve_changed_geometry_save()->bool:
	if not FileAccess.file_exists(FLIGHT_SAVE_PATH):return true
	var text:String=FileAccess.get_file_as_string(FLIGHT_SAVE_PATH)
	var saved:Variant=JSON.parse_string(text)
	if not saved is Dictionary or _saved_geometry_matches(saved):return true
	var directory:="user://flight_archives"
	var path:String=directory+"/geometry_"+text.sha256_text().left(16)+".json"
	if FileAccess.file_exists(path):return FileAccess.get_file_as_string(path)==text
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return false
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:return false
	file.store_string(text);file.close()
	return FileAccess.get_file_as_string(path)==text

func _show_aircraft_reference()->void:
	var profile:Dictionary=fleet[selected_aircraft]
	var reference:Dictionary=References.for_slot(str(profile.id))
	var status:String=str(profile.get("geometry_status","not_activated"))
	var status_text:String={"not_activated":"尚未替换：当前仍是旧原创近似模型","review_pending":"开发验证版：外形及已拍摄活动姿态通过；驾驶舱细节、碰撞与完整飞行仍在复核","reference_modeled":"已接入体验测试版：参考外形、尺寸与已验证运行路径通过复核；驾驶舱细节和完整飞行视线仍有限制"}.get(status,"模型状态："+status)
	if status=="review_pending" and (str(reference.get("exterior_review_status","pending"))!="pass" or bool(profile.get("integration_pending",false))):
		status_text="机体候选：正在按真实照片核对外形、细节与运行状态，尚未完成验证，暂未开放驾驶。"
	_remove_overlay()
	message_overlay=_modal_base("机型参考与审核状态","当前显示模型："+str(profile.name))
	var column:VBoxContainer=message_overlay.get_meta("box")
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size=Vector2(580,345);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;column.add_child(scroll)
	var body:=VBoxContainer.new();body.custom_minimum_size.x=556;body.add_theme_constant_override("separation",14);scroll.add_child(body)
	var text:String="参考机型：%s\n具体版本：%s\n\n%s\n\n气动、发动机与操纵表现仍是游戏估算，未按厂商试飞数据校准。外形参考不代表型号性能认证。" % [str(reference.get("label",profile.get("reference_variant","待确定"))),str(reference.get("variant",profile.get("reference_variant","待确定"))),status_text]
	if str(profile.get("wing_area_basis",""))=="reverse_derived_from_legacy_stall_target":text+="\n当前有效翼面积仍由旧游戏失速目标反推，真实机型的升阻力和起降性能尚未标定。"
	var dimensions:Dictionary=profile.get("reference_dimensions",reference.get("dimensions",{}))
	var labels:Dictionary={"wingspan_m":"公开翼展","operating_overall_length_m":"旋翼运转总长","main_rotor_diameter_m":"主旋翼直径","length_m":"公开长度（口径见来源）","fuselage_length_m":"机身长度","overall_length_m":"总长度","physical_wingspan_m":"实体机翼翼展","rotor_axis_span_m":"旋翼轴间距","rotor_span_m":"旋翼包络宽度","rotor_envelope_m":"旋翼包络宽度","rotor_diameter_m":"旋翼直径","height_m":"高度"}
	for key in labels:
		if dimensions.has(key):text+="\n%s：%.2f m%s" % [labels[key],float(dimensions[key]),"（作者估算）" if key=="physical_wingspan_m" and str(dimensions.get("physical_wingspan_status","")).begins_with("authored_estimate") else ""]
	var urls:Array=profile.get("reference_source_urls",[]).duplicate()
	if urls.is_empty() and dimensions.has("source"):urls.append(dimensions.source)
	if not urls.is_empty():text+="\n\n公开参考来源：\n"+"\n".join(urls)
	var detail:=_label(text,16,Color("dce5e9"));detail.custom_minimum_size.x=552;detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(detail)
	column.add_child(_button("返回机型选择",_show_custom_dispatch,true))

func _boarding_limit()->int:
	var capacity:int=int(model.profile.get("passenger_capacity",0))
	var count:int=int(model.telemetry().get("passenger_count",0))
	var person_mass:float=maxf(1.0,float(model.profile.get("passenger_mass_kg",90)))
	var without_passengers:float=model.current_mass()-count*person_mass
	var mtow:float=float(model.profile.get("mtow_kg",0))
	if mtow>0:capacity=mini(capacity,floori(maxf(0,mtow-without_passengers)/person_mass))
	var mzfw:float=float(model.profile.get("max_zero_fuel_mass_kg",0))
	if mzfw>0:
		var fuel_mass:float=model.fuel*float(model.profile.get("fuel_capacity_kg",0))
		capacity=mini(capacity,floori(maxf(0,mzfw-(without_passengers-fuel_mass))/person_mass))
	return maxi(0,capacity)

func _refuel_with_mass_limit()->String:
	var capacity:float=float(model.profile.get("fuel_capacity_kg",0))
	var mtow:float=float(model.profile.get("mtow_kg",0))
	var target:=1.0
	if capacity>0 and mtow>0:
		target=clampf((mtow-(model.current_mass()-model.fuel*capacity))/capacity,0,1)
		if target<model.fuel-.001:return "当前质量已超过起飞限制，请减载后再加油"
	model.fuel=target
	return "燃油已补至 %d%%（受最大起飞质量限制）" % roundi(target*100) if target<.999 else "燃油已补满"

func _camera_framing_extent()->float:
	# Body stations stay in fuselage metres. Camera framing may include a boom
	# or rotor envelope that must not be substituted for physical wing span.
	var body:float=float(model.profile.length)
	var overall:float=float(model.profile.get("overall_length",model.profile.get("overall_length_m",body)))
	var rotor:float=float(model.profile.get("rotor_span",model.profile.get("rotor_envelope_m",model.profile.get("overall_rotor_span",0))))
	return maxf(body,maxf(overall,rotor*.72))

func _update_fighter_exhaust(delta:float)->void:
	if _fighter_exhaust!=null:_fighter_exhaust.update(delta,model.backend)

func _exit_tree() -> void:
	_e175_cabin_release()
	_e175_cabin_ready_actor = null

func _prep157_surface(color:Color,radius:int=8)->StyleBoxFlat:
	var panel:=StyleBoxFlat.new()
	panel.bg_color=color
	panel.set_corner_radius_all(radius)
	panel.content_margin_left=18
	panel.content_margin_right=18
	panel.content_margin_top=16
	panel.content_margin_bottom=16
	return panel

func _prep157_button(text:String,callback:Callable,primary:bool=false)->Button:
	var button:=Button.new()
	button.text=text
	button.custom_minimum_size.y=46
	button.focus_mode=Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size",16)
	button.add_theme_color_override("font_color",Color("122128") if primary else Color("e7ebef"))
	button.add_theme_color_override("font_hover_color",Color("122128") if primary else Color.WHITE)
	button.add_theme_color_override("font_pressed_color",Color("122128") if primary else Color.WHITE)
	button.add_theme_color_override("font_disabled_color",Color("7f8a94"))
	for state:String in ["normal","hover","pressed","disabled"]:
		var fill:Color=Color("273039")
		if state=="hover":fill=Color("37414b")
		elif state=="pressed":fill=Color("404b55")
		elif state=="disabled":fill=Color("20262d")
		if primary and state!="disabled":fill=Color("8ac5d6") if state=="normal" else Color("b0dce7")
		var surface:=_prep157_surface(fill,6)
		surface.content_margin_top=9
		surface.content_margin_bottom=9
		surface.content_margin_left=13
		surface.content_margin_right=13
		button.add_theme_stylebox_override(state,surface)
	button.pressed.connect(callback)
	return button

func _prep157_layout()->void:
	if not is_instance_valid(menu):return
	var viewport_size:Vector2=menu.size
	if viewport_size.x<1:viewport_size=get_viewport().get_visible_rect().size
	var margin:float=24.0 if viewport_size.y>=640 else 18.0
	var width:float=clampf(viewport_size.x*.265,294.0,366.0)
	var rail:Control=menu.find_child("PrepRail",true,false) as Control
	if rail!=null:
		rail.position=Vector2(viewport_size.x-width-margin,margin)
		rail.size=Vector2(width,maxf(300,viewport_size.y-margin*2))
	menu.set_meta("prep157_rail_width",width+margin*2)
	var brand:Control=menu.find_child("PrepBrand",true,false) as Control
	if brand!=null:brand.position=Vector2(margin+8,margin+3)
	var caption:Control=menu.find_child("PrepAircraftCaption",true,false) as Control
	if caption!=null:
		caption.position=Vector2(margin+8,viewport_size.y-margin-136)
		caption.size=Vector2(maxf(220,viewport_size.x-width-margin*3-20),76)
	var nav:Control=menu.find_child("PrepNavigation",true,false) as Control
	if nav!=null:nav.position=Vector2(margin+8,viewport_size.y-margin-46)
	if is_instance_valid(message_overlay) and message_overlay.has_meta("prep157_drawer"):
		_prep157_layout_drawer()

func _prep157_region_name(index:int)->String:
	return str(REGIONS[clampi(index,0,REGIONS.size()-1)]).split("/")[0].strip_edges().trim_prefix("0%d"%(index+1)).strip_edges()

func _prep157_airport_name(index:int)->String:
	var names:Dictionary={"plb":"鹈鹕湾","crp":"珊瑚角","nhv":"北港","ast":"雪峰谷","glg":"冰川口","cdr":"雪松岭","saf":"藏红机场","rdm":"红台地","mir":"蜃景站","met":"都市国际机场","rvr":"河畔机场","dck":"西港机场","evg":"常青机场","lkh":"湖湾","pnr":"松林机场"}
	var airport:Dictionary=world.airports[clampi(index,0,world.airports.size()-1)]
	return str(names.get(str(airport.get("id","")),"机场 %d"%(index+1)))

func _prep157_snapshot()->Dictionary:
	return {"aircraft":selected_aircraft,"region":selected_region,"mode":selected_mode,"time":selected_time,"weather":selected_weather,"fuel":selected_fuel_fraction,"fuel_explicit165":dispatch_fuel_explicit165,"destination":selected_destination,"mission":selected_mission_id,"quality":quality,"sound":sound_enabled,"assist":flight_assist,"sensitivity":control_sensitivity}

func _prep157_open(page:String,remember:bool=true)->void:
	if flying:return
	if remember and not has_meta("prep157_original"):set_meta("prep157_original",_prep157_snapshot())
	set_meta("prep157_page",page)
	if is_instance_valid(message_overlay):message_overlay.hide()
	_remove_overlay()
	message_overlay=Control.new()
	message_overlay.theme=_interface_theme157()
	message_overlay.name="PreparationDrawer157"
	message_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message_overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	message_overlay.focus_mode=Control.FOCUS_ALL
	ui_layer.add_child(message_overlay)
	message_overlay.set_meta("prep157_drawer",true)
	message_overlay.gui_input.connect(func(event:InputEvent):
		if event.is_action_pressed("ui_cancel"):
			_prep157_finish(false)
			get_viewport().set_input_as_handled())
	message_overlay.call_deferred("grab_focus")
	var rail:Control=menu.find_child("PrepRail",true,false) as Control
	if rail!=null:rail.hide()
	var panel:=PanelContainer.new()
	panel.name="PrepDrawerPanel"
	panel.add_theme_stylebox_override("panel",_prep157_surface(Color(.065,.077,.09,.97),12))
	message_overlay.add_child(panel)
	var outer:=VBoxContainer.new()
	outer.add_theme_constant_override("separation",14)
	panel.add_child(outer)
	var header:=HBoxContainer.new()
	header.add_theme_constant_override("separation",12)
	outer.add_child(header)
	var back:=_prep157_button("‹",func():_prep157_finish(false))
	back.custom_minimum_size=Vector2(46,44)
	header.add_child(back)
	var titles:Dictionary={"aircraft":"选择机型","location":"选择地点","conditions":"飞行条件","flight":"飞行方式","settings":"设置"}
	var heading:=_label(str(titles.get(page,"飞行准备")),22,Color("f0f3f5"))
	heading.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	header.add_child(heading)
	var scroll:=ScrollContainer.new()
	scroll.name="PrepDrawerScroll"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",10)
	scroll.add_child(body)
	message_overlay.set_meta("box",body)
	match page:
		"aircraft":
			_prep157_note(body,"点选查看机体，确认后用于下一次飞行。")
			for index:int in fleet.size():
				_prep157_choice(body,str(fleet[index].name),"aircraft",index)
			var warning:=_prep157_note(body,"")
			warning.name="RunwayWarning"
			warning.add_theme_color_override("font_color",Color("d6b57c"))
			body.add_child(_prep157_button("机型参考与审核",_show_aircraft_reference))
		"location":
			_prep157_note(body,"更换地区会清除当前任务。")
			for index:int in REGIONS.size():_prep157_choice(body,_prep157_region_name(index),"region",index)
			var airport:=_prep157_note(body,"")
			airport.name="PrepDeparture"
			var warning:=_prep157_note(body,"")
			warning.name="RunwayWarning"
			warning.add_theme_color_override("font_color",Color("d6b57c"))
		"conditions":
			body.add_child(_label("时段",13,Color("a8b2bc")))
			for index:int in SKY_TIMES.size():_prep157_choice(body,SKY_TIMES[index],"time",index)
			body.add_child(_label("天气",13,Color("a8b2bc")))
			for index:int in WEATHER.size():_prep157_choice(body,WEATHER[index],"weather",index)
			var fuel_values:Array[float]=[]
			for percent:int in range(10,101,10):fuel_values.append(float(percent)*0.01)
			if _amphibian_dispatch165() or is_equal_approx(selected_fuel_fraction,0.55):fuel_values.insert(5,0.55)
			var fuel_choices:Array[String]=[]
			var fuel_index:=0
			for index:int in fuel_values.size():
				fuel_choices.append("%d%%"%roundi(fuel_values[index]*100))
				if absf(fuel_values[index]-selected_fuel_fraction)<absf(fuel_values[fuel_index]-selected_fuel_fraction):fuel_index=index
			_prep157_picker(body,"初始燃油",fuel_choices,fuel_index,func(index:int):_prep157_select("fuel",fuel_values[index])).name="PrepFuel165"
			var warning:=_prep157_note(body,"")
			warning.name="RunwayWarning"
			warning.add_theme_color_override("font_color",Color("d6b57c"))
		"flight":
			if not selected_mission_id.is_empty():_prep157_note(body,"当前任务："+_selected_mission_title()+"\n选择下列方式将取消该任务。")
			for index:int in MODES.size():_prep157_choice(body,MODES[index],"mode",index)
			var destinations:Array[String]=[]
			for index:int in range(1,world.airports.size()):destinations.append(_prep157_airport_name(index))
			var target:=_prep157_picker(body,"目的地",destinations,clampi(selected_destination-1,0,destinations.size()-1),func(index:int):_prep157_select("destination",index+1))
			target.name="PrepDestination"
			_prep157_note(body,"多阶段任务的航路由任务指定。任务与委托可从主菜单选择。")
		"settings":
			body.add_child(_label("画质",13,Color("a8b2bc")))
			for index:int in 3:_prep157_choice(body,["流畅","均衡","高清"][index],"quality",index)
			_prep157_toggle(body,"声音",sound_enabled,func(value:bool):_prep157_select("sound",value))
			_prep157_toggle(body,"飞行辅助",flight_assist,func(value:bool):_prep157_select("assist",value))
			body.add_child(_label("操纵灵敏度",13,Color("a8b2bc")))
			var slider:=HSlider.new()
			slider.focus_mode=Control.FOCUS_NONE
			slider.min_value=.4
			slider.max_value=1.4
			slider.step=.05
			slider.value=control_sensitivity
			slider.custom_minimum_size.y=46
			slider.value_changed.connect(func(value:float):_prep157_select("sensitivity",value))
			body.add_child(slider)
			var value_label:=_prep157_note(body,"")
			value_label.name="PrepSensitivity"
			_prep157_display_info(body)
	var footer:=HBoxContainer.new()
	footer.add_theme_constant_override("separation",10)
	outer.add_child(footer)
	var cancel:=_prep157_button("取消",func():_prep157_finish(false))
	cancel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	footer.add_child(cancel)
	var apply:=_prep157_button("确认",func():_prep157_finish(true),true)
	apply.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	footer.add_child(apply)
	message_overlay.resized.connect(_prep157_layout_drawer)
	_prep157_layout_drawer()
	_prep157_refresh_drawer()

func _prep157_layout_drawer()->void:
	if not is_instance_valid(message_overlay) or not message_overlay.has_meta("prep157_drawer"):return
	var view:Vector2=get_viewport().get_visible_rect().size
	var width:float=clampf(view.x*.30,330,410)
	var margin:float=24 if view.y>=640 else 18
	var panel:Control=message_overlay.find_child("PrepDrawerPanel",true,false) as Control
	if panel!=null:
		panel.position=Vector2(view.x-width-margin,margin)
		panel.size=Vector2(width,maxf(300,view.y-margin*2))
	message_overlay.set_meta("prep157_rail_width",width+margin*2)

func _prep157_note(parent:Node,text:String)->Label:
	var label:=_label(text,14,Color("adb7c0"))
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _prep157_choice(parent:Node,text:String,key:String,value:int)->void:
	var button:=_prep157_button(text,func():_prep157_select(key,value))
	button.alignment=HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	button.set_meta("prep157_choice",key)
	button.set_meta("prep157_value",value)
	button.set_meta("prep157_text",text)
	parent.add_child(button)

func _prep157_picker(parent:Node,title:String,choices:Array,initial:int,callback:Callable)->OptionButton:
	parent.add_child(_label(title,13,Color("a8b2bc")))
	var option:=OptionButton.new()
	option.focus_mode=Control.FOCUS_NONE
	option.custom_minimum_size.y=46
	option.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size",16)
	option.add_theme_stylebox_override("normal",_prep157_surface(Color("273039"),6))
	for choice in choices:option.add_item(str(choice))
	option.selected=initial
	option.item_selected.connect(callback)
	parent.add_child(option)
	return option

func _prep157_toggle(parent:Node,title:String,value:bool,callback:Callable)->void:
	var toggle:=CheckButton.new()
	toggle.focus_mode=Control.FOCUS_NONE
	toggle.text=title
	toggle.button_pressed=value
	toggle.custom_minimum_size.y=48
	toggle.add_theme_font_size_override("font_size",16)
	toggle.toggled.connect(callback)
	parent.add_child(toggle)

func _amphibian_dispatch165()->bool:
	return str(fleet[selected_aircraft].get("reference_id","")) in ["dhc6_400_amphibian","dhc6_400_amphibian_extended_fuel"]

func _dispatch_default_fuel165()->float:
	return clampf(float(fleet[selected_aircraft].get("initial_fuel_fraction",0.55)),0.1,1.0) if _amphibian_dispatch165() else 1.0

func _prep157_select(key:String,value:Variant)->void:
	match key:
		"aircraft":
			if selected_aircraft==int(value):return
			selected_aircraft=int(value)
			if not dispatch_fuel_explicit165:selected_fuel_fraction=_dispatch_default_fuel165()
			if not _build_aircraft():return
		"region":
			if selected_region==int(value):return
			selected_region=int(value)
			selected_mission_id=""
			_build_world()
			if not _build_aircraft():return
			_apply_environment()
		"time":selected_time=int(value);_apply_environment()
		"weather":selected_weather=int(value);_apply_environment()
		"fuel":selected_fuel_fraction=float(value);dispatch_fuel_explicit165=true;model.fuel=selected_fuel_fraction
		"mode":selected_mode=int(value);selected_mission_id=""
		"destination":selected_destination=int(value)
		"quality":quality=int(value);_apply_quality()
		"sound":sound_enabled=bool(value)
		"assist":flight_assist=bool(value);model.assist=flight_assist
		"sensitivity":control_sensitivity=float(value);hud.sensitivity=control_sensitivity
	_update_menu_details()
	_prep157_refresh_drawer()

func _prep157_refresh_drawer()->void:
	if not is_instance_valid(message_overlay) or not message_overlay.has_meta("prep157_drawer"):return
	var values:Dictionary=_prep157_snapshot()
	for child:Node in message_overlay.find_children("*","Button",true,false):
		if not child.has_meta("prep157_choice"):continue
		var key:String=str(child.get_meta("prep157_choice"))
		var active:bool=int(values.get(key,-1))==int(child.get_meta("prep157_value"))
		if key=="mode" and not selected_mission_id.is_empty():active=false
		var button:Button=child as Button
		button.text=("✓  " if active else "     ")+str(button.get_meta("prep157_text"))
		var style:=_prep157_surface(Color("263a44") if active else Color("273039"),6)
		style.content_margin_top=9
		style.content_margin_bottom=9
		style.content_margin_left=13
		style.content_margin_right=13
		style.set_border_width_all(1 if active else 0)
		style.border_color=Color("8ac5d6")
		button.add_theme_stylebox_override("normal",style)
		button.add_theme_color_override("font_color",Color("a6d8e5") if active else Color("e7ebef"))
	var departure:Label=message_overlay.find_child("PrepDeparture",true,false) as Label
	if departure!=null:departure.text="起点："+_prep157_airport_name(0)+"\n跑道 %.0f m"%float(world.airports[0].length)
	var sensitivity:Label=message_overlay.find_child("PrepSensitivity",true,false) as Label
	if sensitivity!=null:sensitivity.text="当前 %.2f"%control_sensitivity
	var target:OptionButton=message_overlay.find_child("PrepDestination",true,false) as OptionButton
	if target!=null:target.disabled=not selected_mission_id.is_empty()
	_refresh_dispatch_warning()

func _prep157_finish(apply:bool)->void:
	if not apply and has_meta("prep157_original"):
		var original:Dictionary=get_meta("prep157_original")
		var rebuild_world:bool=selected_region!=int(original.region)
		var rebuild_aircraft:bool=rebuild_world or selected_aircraft!=int(original.aircraft)
		selected_aircraft=int(original.aircraft)
		selected_region=int(original.region)
		selected_mode=int(original.mode)
		selected_time=int(original.time)
		selected_weather=int(original.weather)
		selected_fuel_fraction=float(original.fuel)
		dispatch_fuel_explicit165=bool(original.get("fuel_explicit165",true))
		selected_destination=int(original.destination)
		selected_mission_id=str(original.mission)
		quality=int(original.quality)
		sound_enabled=bool(original.sound)
		flight_assist=bool(original.assist)
		control_sensitivity=float(original.sensitivity)
		if rebuild_world:_build_world()
		if rebuild_aircraft and not _build_aircraft():return
		model.fuel=selected_fuel_fraction
		model.assist=flight_assist
		hud.sensitivity=control_sensitivity
		_apply_environment()
		_apply_quality()
	remove_meta("prep157_original")
	if apply:_save()
	remove_meta("prep157_page")
	if is_instance_valid(message_overlay):message_overlay.hide()
	_remove_overlay()
	_build_menu()

func _prep157_launch()->void:
	_save()
	start_flight()

func _prep157_camera(delta:float)->void:
	_menu_clock+=delta
	var extent:float=maxf(_camera_framing_extent(),float(model.profile.get("wingspan",0))*.83)
	var base:Vector3=aircraft.position
	var heading:=Basis(Vector3.UP,model.heading)
	# A slow, bounded three-quarter view cannot rotate the fuselage behind the rail.
	var angle:float=-.66+sin(_menu_clock*.065)*.055
	var offset:Vector3=heading*Vector3(sin(angle)*extent*1.36,extent*.46,-cos(angle)*extent*1.36)
	var right:Vector3=Vector3.UP.cross(offset).normalized()
	var view:Vector2=get_viewport().get_visible_rect().size
	var rail:float=float(menu.get_meta("prep157_rail_width",360.0)) if is_instance_valid(menu) else 360.0
	if is_instance_valid(message_overlay) and message_overlay.has_meta("prep157_drawer"):
		rail=float(message_overlay.get_meta("prep157_rail_width",rail))
	var shift:float=offset.length()*tan(deg_to_rad(camera.fov*.5))*rail/maxf(view.y,1.0)
	var target:Vector3=base+Vector3(0,extent*.055,0)+right*shift
	camera.position=base+offset+right*shift
	camera.look_at(target)
	aircraft.animate(delta,.12,true,1,model.nacelle_blend)
	aircraft.set_visual_distance(camera.position.distance_to(aircraft.position))

func _interface_theme157()->Theme:
	var result:=Theme.new()
	result.default_font=load("res://fonts/SkyboundUI157.otf")
	return result

func _prep157_display_info(body: VBoxContainer) -> void:
	var toggle: Button = _prep157_button("显示信息", func(): pass)
	toggle.name = "DisplayDiagnosticsToggle"
	toggle.toggle_mode = true
	body.add_child(toggle)
	var details: VBoxContainer = VBoxContainer.new()
	details.name = "DisplayDiagnosticsDetails"
	details.visible = false
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(details)
	var summary: Label = _prep157_note(details, "")
	summary.name = "DisplayDiagnosticsSummary"
	var refresh: Button = _prep157_button("刷新显示信息", func():
		summary.text = DisplayDiagnostics.describe(DisplayDiagnostics.snapshot(get_window(), hud, quality)))
	details.add_child(refresh)
	toggle.toggled.connect(func(expanded: bool):
		details.visible = expanded
		if expanded:
			summary.text = DisplayDiagnostics.describe(DisplayDiagnostics.snapshot(get_window(), hud, quality)))
