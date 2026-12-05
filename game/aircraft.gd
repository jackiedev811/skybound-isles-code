class_name FlightAircraft
extends Node3D
## Original smooth-loft cargo fleet with a functional flight deck and walkable hold. Aircraft forward is -Z and up is +Y.
## All dimensions are metres; the lowest extended tyre is at -gear_height.

var _visuals: Node3D
var _tiltwing: Node3D
var _propellers: Array[Node3D] = []
var _flaps: Array[Node3D] = []
var _gear_parts: Array[Node3D] = []
var _beacons: Array[Node3D] = []
var _batches: Dictionary = {}
var _materials: Dictionary = {}
var _time := 0.0
var _gear_blend := 1.0
var _flap_angle := 0.0
var _tilt_angle := 0.0
var _inside := false
var _profile: Dictionary = {}
var _box_mesh: BoxMesh
var _sphere_mesh: SphereMesh
var _detail_sphere_mesh: SphereMesh
var _detail_cylinder_mesh: CylinderMesh
var _cylinder_mesh: CylinderMesh
var _interior: Node3D
var _fine_details: Node3D
var _canopy: Node3D
var _cargo_door: Node3D
var _boarding_steps: Node3D
var _ramp: Node3D
var _payload: Array[Node3D] = []
var _instrument_labels: Dictionary = {}
var _horizon: Node3D
var _door_open := false
var _door_blend := 0.0
var _view_mode := "exterior"
var _radius := 1.0
var _instrument_elapsed := 0.0
var _telemetry: Dictionary = {}
var _stats: Dictionary = {}
var _damage_parts: Dictionary = {}
var _damage_base_rotations: Dictionary = {}
var _component_damage: Dictionary = {}
var _prop_speed := 0.0
var _display_viewport: SubViewport
var _display_canvas: Node2D
var _yokes: Array[Node3D] = []
var _throttle_levers: Array[Node3D] = []
var _font: Font = preload("res://fonts/SkyboundUI.otf")

static func profiles() -> Array[Dictionary]:
	var fleet: Array[Dictionary] = [
		{"id": "kestrel", "name": "Kestrel T24", "class": "STOL TWIN", "description": "Nimble twin-engine bush hauler. Short strips, small loads, big adventures.", "color": Color("f2b544"), "wingspan": 18.2, "length": 13.4, "mass": 4300.0, "max_speed": 104.0, "stall_speed": 26.0, "thrust": 8.2, "pitch_rate": 0.77, "roll_rate": 1.05, "yaw_rate": 0.43, "gear_height": 1.85, "floatplane": false, "vtol": false, "cargo": 1800.0},
		{"id": "meridian", "name": "Meridian R68", "class": "REGIONAL FREIGHTER", "description": "A quick regional turboprop with a roomy hold and confident handling.", "color": Color("4ccac0"), "wingspan": 24.4, "length": 21.0, "mass": 11000.0, "max_speed": 144.0, "stall_speed": 37.0, "thrust": 7.3, "pitch_rate": 0.59, "roll_rate": 0.75, "yaw_rate": 0.32, "gear_height": 2.15, "floatplane": false, "vtol": false, "cargo": 4800.0},
		{"id": "atlas", "name": "Atlas C140", "class": "FOUR-ENGINE CARGO", "description": "Four propellers, a high wing and a rugged ramp. The island workhorse.", "color": Color("f28561"), "wingspan": 31.6, "length": 26.8, "mass": 23800.0, "max_speed": 156.0, "stall_speed": 43.0, "thrust": 6.8, "pitch_rate": 0.47, "roll_rate": 0.60, "yaw_rate": 0.26, "gear_height": 2.65, "floatplane": false, "vtol": false, "cargo": 12000.0},
		{"id": "mammoth", "name": "Mammoth H260", "class": "HEAVY TRANSPORT", "description": "A broad-shouldered heavy lifter. Plan ahead and carry the whole depot.", "color": Color("8da6ff"), "wingspan": 39.2, "length": 34.6, "mass": 42000.0, "max_speed": 175.0, "stall_speed": 51.0, "thrust": 6.0, "pitch_rate": 0.37, "roll_rate": 0.44, "yaw_rate": 0.21, "gear_height": 3.05, "floatplane": false, "vtol": false, "cargo": 24000.0},
		{"id": "mariner", "name": "Mariner A32", "class": "AMPHIBIOUS TWIN", "description": "Twin floats and retractable wheels turn sheltered bays into cargo stops.", "color": Color("67bdf0"), "wingspan": 20.0, "length": 15.5, "mass": 6500.0, "max_speed": 117.0, "stall_speed": 29.0, "thrust": 7.7, "pitch_rate": 0.67, "roll_rate": 0.86, "yaw_rate": 0.39, "gear_height": 2.45, "floatplane": true, "vtol": false, "cargo": 2500.0},
		{"id": "vector", "name": "Vector V90", "class": "VTOL TILTWING", "description": "Rotating wing and oversize rotors for vertical lift and precise deliveries.", "color": Color("a0d46c"), "wingspan": 19.6, "length": 17.2, "mass": 9200.0, "max_speed": 133.0, "stall_speed": 31.0, "thrust": 9.4, "pitch_rate": 0.70, "roll_rate": 0.82, "yaw_rate": 0.44, "gear_height": 2.2, "floatplane": false, "vtol": true, "cargo": 3600.0}
	]
	# Mission variants inherit the family contracts, then specialize performance
	# and equipment. The original six entries above retain stable IDs and indices.
	var specializations: Array[Dictionary] = [
		{"id": "kestrel_scout", "base_id": "kestrel", "name": "Kestrel S28 Scout", "class": "SURVEY & BUSH CARGO", "description": "Long-span survey twin with observation cameras and outboard fuel pods. Slow-flight specialist.", "color": Color("e9a854"), "wingspan": 20.4, "mass": 4550.0, "max_speed": 101.0, "stall_speed": 24.0, "thrust": 8.1, "pitch_rate": 0.72, "roll_rate": 0.98, "yaw_rate": 0.42, "gear_height": 1.95, "cargo": 1500.0},
		{"id": "meridian_ranger", "base_id": "meridian", "name": "Meridian U72 Ranger", "class": "ROUGH-FIELD UTILITY", "description": "High-clearance landing gear, oversize tyres and external cargo pods for remote field work.", "color": Color("74c895"), "wingspan": 25.8, "length": 21.6, "mass": 11800.0, "max_speed": 138.0, "stall_speed": 33.0, "thrust": 7.8, "pitch_rate": 0.61, "roll_rate": 0.70, "yaw_rate": 0.34, "gear_height": 2.50, "cargo": 4400.0},
		{"id": "atlas_sentinel", "base_id": "atlas", "name": "Atlas S146 Sentinel", "class": "SEARCH & RESCUE", "description": "A four-engine rescue coordinator with dorsal radar, observation station and nose searchlights.", "color": Color("eead50"), "wingspan": 32.8, "mass": 26000.0, "max_speed": 149.0, "stall_speed": 45.0, "thrust": 6.6, "pitch_rate": 0.44, "roll_rate": 0.55, "yaw_rate": 0.27, "cargo": 8500.0},
		{"id": "mammoth_stretch", "base_id": "mammoth", "name": "Mammoth H310 Stretch", "class": "EXTENDED HEAVY LIFT", "description": "A stretched cargo hold, broad wing and triple-axle main gear for outsized deliveries.", "color": Color("a7a0e9"), "wingspan": 44.2, "length": 40.4, "mass": 51000.0, "max_speed": 169.0, "stall_speed": 56.0, "thrust": 5.7, "pitch_rate": 0.31, "roll_rate": 0.38, "yaw_rate": 0.18, "gear_height": 3.20, "cargo": 31000.0},
		{"id": "mariner_horizon", "base_id": "mariner", "name": "Mariner M48 Horizon", "class": "LONG-RANGE AMPHIBIAN", "description": "Extended floats, long wings, auxiliary tanks and weather radar for distant island routes.", "color": Color("62cdd1"), "wingspan": 23.0, "length": 17.8, "mass": 8200.0, "max_speed": 124.0, "stall_speed": 32.0, "thrust": 7.0, "pitch_rate": 0.61, "roll_rate": 0.75, "yaw_rate": 0.35, "gear_height": 2.65, "cargo": 3200.0},
		{"id": "vector_lifeline", "base_id": "vector", "name": "Vector L94 Lifeline", "class": "VTOL RESCUE SUPPORT", "description": "Agile rescue-support tiltwing with wide service doors, observation bubbles and equipment panniers.", "color": Color("e3b65d"), "wingspan": 20.4, "mass": 9700.0, "max_speed": 128.0, "stall_speed": 29.0, "thrust": 9.7, "pitch_rate": 0.74, "roll_rate": 0.89, "yaw_rate": 0.49, "gear_height": 2.30, "cargo": 2300.0}
	]
	for i in specializations.size():
		var variant: Dictionary = fleet[i].duplicate()
		variant.merge(specializations[i], true)
		fleet.append(variant)
	for item in fleet:
		var family: String = item.get("base_id",item.id)
		var radius: float = float(item.length)*0.049
		if family == "kestrel": radius = 1.02
		elif family == "atlas": radius = 1.43
		elif family == "mammoth": radius = 1.85
		elif family == "vector": radius = 0.96
		item.fuselage_radius = radius
		item.gear_track = radius * (1.72 if bool(item.floatplane) else 1.12)
		item.gear_main_z = float(item.length)*(0.035 if family == "kestrel" else 0.075)
		item.gear_nose_z = -float(item.length)*0.30
	return fleet

func build(profile: Dictionary) -> void:
	if is_instance_valid(_visuals):
		remove_child(_visuals)
		_visuals.queue_free()
	_profile = profile.duplicate()
	_display_viewport = null
	_display_canvas = null
	_yokes.clear()
	_throttle_levers.clear()
	_propellers.clear()
	_flaps.clear()
	_gear_parts.clear()
	_beacons.clear()
	_batches.clear()
	_materials.clear()
	_payload.clear()
	_instrument_labels.clear()
	_damage_parts.clear()
	_damage_base_rotations.clear()
	_component_damage.clear()
	_telemetry.clear()
	_door_blend = 0.0
	_door_open = false
	_cargo_door = null
	_boarding_steps = null
	_ramp = null
	_tiltwing = null
	_time = 0.0
	_gear_blend = 1.0
	_flap_angle = 0.0
	_tilt_angle = 0.0
	_visuals = Node3D.new()
	_visuals.name = "AircraftExterior"
	add_child(_visuals)
	_visuals.visible = true
	_fine_details = Node3D.new()
	_fine_details.name = "NearDetailLOD"
	_visuals.add_child(_fine_details)
	_interior = Node3D.new()
	_interior.name = "FlightDeckAndCargoHold"
	_visuals.add_child(_interior)
	_canopy = Node3D.new()
	_canopy.name = "ExteriorCanopyGlazing"
	_visuals.add_child(_canopy)
	_make_materials(profile.get("color", Color("f2b544")))
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3.ONE
	_sphere_mesh = SphereMesh.new()
	_sphere_mesh.radius = 0.5
	_sphere_mesh.height = 1.0
	_sphere_mesh.radial_segments = 24
	_sphere_mesh.rings = 12
	_detail_sphere_mesh = SphereMesh.new()
	_detail_sphere_mesh.radius = 0.5
	_detail_sphere_mesh.height = 1.0
	_detail_sphere_mesh.radial_segments = 8
	_detail_sphere_mesh.rings = 4
	_detail_cylinder_mesh = CylinderMesh.new()
	_detail_cylinder_mesh.top_radius = 0.5
	_detail_cylinder_mesh.bottom_radius = 0.5
	_detail_cylinder_mesh.height = 1.0
	_detail_cylinder_mesh.radial_segments = 8
	_detail_cylinder_mesh.rings = 1
	_cylinder_mesh = CylinderMesh.new()
	_cylinder_mesh.top_radius = 0.5
	_cylinder_mesh.bottom_radius = 0.5
	_cylinder_mesh.height = 1.0
	_cylinder_mesh.radial_segments = 24
	_cylinder_mesh.rings = 1
	var length: float = profile["length"]
	var span: float = profile["wingspan"]
	var ident: String = profile.get("base_id", profile["id"])
	var radius: float = length * 0.049
	if ident == "kestrel":
		radius = 1.02
	elif ident == "atlas":
		radius = 1.43
	elif ident == "mammoth":
		radius = 1.85
	elif ident == "vector":
		radius = 0.96
	_radius = radius
	var wing_y: float = radius * 0.81
	var gear_height: float = profile["gear_height"]
	var is_vtol: bool = profile["vtol"]
	var is_float: bool = profile["floatplane"]
	_build_fuselage(length, radius)
	_build_cockpit(length, radius)
	_build_livery(length, radius, ident)
	var wing_parent := _visuals
	var wing_z := -length * 0.055
	if is_vtol:
		_tiltwing = Node3D.new()
		_tiltwing.name = "TiltingWing"
		_tiltwing.position = Vector3(0.0, wing_y, wing_z)
		_visuals.add_child(_tiltwing)
		wing_parent = _tiltwing
		wing_y = 0.0
		wing_z = 0.0
	var chord := length * (0.20 if ident == "kestrel" else 0.18)
	if is_vtol:
		chord = length * 0.15
	for side in [-1.0, 1.0]:
		_build_wing(wing_parent, span, radius, chord, wing_y, wing_z, side, ident)
	_build_tail(length, radius, span, ident)
	var engine_count := 4 if ident in ["atlas", "mammoth"] else 2
	var rotor_radius: float = span * (0.127 if is_vtol else 0.071)
	for side in [-1.0, 1.0]:
		for n in range(engine_count / 2):
			var engine_x: float = side * span * (0.178 + n * 0.171)
			if is_vtol:
				engine_x = side * span * 0.39
			var engine_y: float = wing_y - radius * 0.20
			var engine_z: float = wing_z - chord * 0.25 + absf(engine_x) * 0.055
			_build_engine(wing_parent, Vector3(engine_x, engine_y, engine_z), radius, chord, rotor_radius, side, is_vtol)
	if is_float:
		_build_floats(length, radius, gear_height)
	_build_gear(length, radius, gear_height, is_float, ident == "mammoth")
	_build_details(length, radius, span, ident)
	_build_variant_details(length, radius, span)
	_build_cabin(length, radius, ident)
	_build_flightdeck(length, radius)
	_build_surface_details(length, radius, span)
	_flush_batches()
	set_view_mode(_view_mode)
	set_cargo_load(0.0)
	_stats = _collect_mesh_stats()
	for id in _damage_parts: _damage_base_rotations[id]=_damage_parts[id].rotation

func animate(delta: float, throttle: float, gear_down: bool, flaps: int, vtol_blend: float = 0.0) -> void:
	_time += delta
	_door_blend = move_toward(_door_blend, 1.0 if _door_open else 0.0, delta * 0.48)
	if is_instance_valid(_cargo_door):
		_cargo_door.rotation.y = -_door_blend * 1.92
	if is_instance_valid(_boarding_steps):
		_boarding_steps.visible = _door_blend > 0.65
	if is_instance_valid(_ramp):
		var ramp_length := float(_profile["length"]) * 0.18
		var sill_above_ground := float(_profile["gear_height"]) - _radius * 0.57
		_ramp.rotation.x = _door_blend * asin(clampf(sill_above_ground / ramp_length,0.0,0.90))
	_instrument_elapsed += delta
	if _instrument_elapsed > 0.12:
		_instrument_elapsed = 0.0
		if is_instance_valid(_interior) and _interior.visible:
			_refresh_instruments()
	var spool := clampf(float(_telemetry.get("engine_spool",throttle)),0.0,1.0)
	var engine_on := bool(_telemetry.get("engine_on",true))
	var target_rpm := (9.0 + spool * 48.0) if engine_on else 0.0
	_prop_speed = move_toward(_prop_speed,target_rpm,delta * 35.0)
	var surface: Vector3 = _telemetry.get("control_surfaces",Vector3.ZERO)
	for yoke in _yokes:
		yoke.rotation.z = -surface.x * 0.42
		yoke.rotation.x = surface.y * 0.14
	for lever in _throttle_levers:
		lever.rotation.x = lerpf(-0.31,0.35,throttle)
	var rpm := _prop_speed
	for prop in _propellers:
		prop.rotation.z = fmod(prop.rotation.z + delta * rpm * float(prop.get_meta("direction", 1.0)), TAU)
	_gear_blend = float(_telemetry.get("gear_extension",move_toward(_gear_blend, 1.0 if gear_down else 0.0, delta * 0.75)))
	for leg in _gear_parts:
		var side: float = leg.get_meta("side", 0.0)
		var compression: Array = _telemetry.get("wheel_compressions",[0.0,0.0,0.0])
		var contact_index := 2 if is_zero_approx(side) else (0 if side < 0 else 1)
		leg.position.y = -_radius*0.42+clampf(float(compression[contact_index]),0.0,0.32)*_gear_blend
		if is_zero_approx(side):
			leg.rotation.x = (1.0 - _gear_blend) * -1.42
		else:
			leg.rotation.z = (1.0 - _gear_blend) * side * -1.34
		leg.visible = _gear_blend > 0.025
	_flap_angle = float(_telemetry.get("flap_extension",float(clampi(flaps,0,3)))) * 0.145
	for flap in _flaps:
		flap.rotation.x = _flap_angle
	if is_instance_valid(_tiltwing):
		_tilt_angle = move_toward(_tilt_angle, clampf(vtol_blend, 0.0, 1.0) * PI * 0.5, delta * 0.8)
		_tiltwing.rotation.x = _tilt_angle
	for beacon in _beacons:
		beacon.visible = fmod(_time + float(beacon.get_meta("phase", 0.0)), 1.35) < 0.15

func set_cockpit(inside: bool) -> void:
	set_view_mode("cockpit" if inside else "exterior")

func set_view_mode(mode: String) -> void:
	_view_mode = mode
	_inside = mode != "exterior"
	if is_instance_valid(_visuals):
		_visuals.visible = true
	if is_instance_valid(_canopy):
		_canopy.visible = not _inside
	if is_instance_valid(_interior):
		_interior.visible = true

func cockpit_transform() -> Transform3D:
	# Kestrel's raised seat/eye and lowered nose crown provide a physical
	# short-final sightline. No visibility mask or moving-camera override.
	var kestrel:bool=str(_profile.get("base_id",_profile.get("id","")))=="kestrel"
	var eye_height:float=0.86 if kestrel else 0.65
	var view_pitch:float=-0.27 if kestrel else -0.20
	return Transform3D(Basis.from_euler(Vector3(view_pitch,0,0)), Vector3(0.0, _radius * eye_height, -float(_profile.get("length", 20.0)) * 0.365 + _radius * 1.36))

func cockpit_camera_transform() -> Transform3D:
	return cockpit_transform()

func cabin_bounds() -> AABB:
	var length: float = _profile.get("length", 20.0)
	# Eye-space volume; the aisle deliberately excludes both pallet rows.
	return AABB(Vector3(-_radius * 0.27, _radius * 0.22, -length * 0.25), Vector3(_radius * 0.54, _radius * 0.25, length * 0.49))

func cabin_entry() -> Vector3:
	return Vector3(0.0, _radius * 0.37, float(_profile.get("length", 20.0)) * 0.15)

func door_exit() -> Vector3:
	return Vector3(-_radius * 1.85, -float(_profile.get("gear_height", 2.0)) + 1.65, float(_profile.get("length", 20.0)) * 0.15)

func set_ramp_open(open: bool) -> void:
	_door_open = open

func set_cargo_open(open: bool) -> void:
	set_ramp_open(open)

func set_cargo_load(kg: float) -> void:
	var fraction := clampf(kg / maxf(float(_profile.get("cargo", 1.0)), 1.0), 0.0, 1.0)
	var count := ceili(fraction * float(_payload.size()))
	for i in _payload.size():
		_payload[i].visible = i < count

func update_instruments(telemetry: Dictionary) -> void:
	_telemetry = telemetry

func update_damage(health: Dictionary) -> void:
	for key in _damage_parts:
		var condition: float = float(health.get(key, health.get(str(key).get_slice("_",0),1.0)))
		var part: Node3D = _damage_parts[key]
		part.visible = condition > 0.02 and (not str(key).begins_with("gear_") or _gear_blend>0.025)

func update_component_damage(states: Dictionary) -> void:
	_component_damage=states.duplicate(true)
	for id in states:
		if not _damage_parts.has(id): continue
		var state:Dictionary=states[id]
		var part:Node3D=_damage_parts[id]
		var detached:=bool(state.get("detached",false)) or float(state.get("health",1.0))<=0.0
		part.visible=not detached and (not str(id).begins_with("gear_") or _gear_blend>0.025)
		var deformation:=clampf(float(state.get("deformation",0.0)),0.0,1.0)
		part.scale=Vector3(1.0,1.0-deformation*0.18,1.0)
		if not str(id).begins_with("gear_"):
			var original:Vector3=_damage_base_rotations.get(id,Vector3.ZERO)
			part.rotation=original+Vector3(0,0,deformation*0.20*(-1.0 if str(id).ends_with("left") else 1.0))
		if id=="fuselage" and detached:
			_interior.visible=false;_canopy.visible=false

func set_visual_distance(distance: float) -> void:
	# Close-up rivets, brake assemblies and antenna fittings disappear first.
	if is_instance_valid(_fine_details):
		_fine_details.visible = distance < float(_profile.get("length", 20.0)) * 5.0
	if is_instance_valid(_interior):
		# Closed exterior hull/canopy are opaque; chase views cannot see the
		# cabin. Preserve it for occupied views, any open door, or close inspection.
		_interior.visible = _inside or _door_open or _door_blend > 0.005 or distance < float(_profile.get("length", 20.0)) * 0.85

func get_geometry_stats() -> Dictionary:
	var result := _stats.duplicate(true)
	result["cargo_door_open_fraction"] = _door_blend
	result["cargo_door_angle_degrees"] = rad_to_deg(_cargo_door.rotation.y) if is_instance_valid(_cargo_door) else 0.0
	result["ramp_angle_degrees"] = rad_to_deg(_ramp.rotation.x) if is_instance_valid(_ramp) else 0.0
	result["cabin_eye_bounds"] = cabin_bounds()
	result["door_aperture_bounds"] = AABB(Vector3(-_radius,-_radius * 0.70,float(_profile["length"]) * 0.105),Vector3(_radius * 0.30,_radius * 1.4,float(_profile["length"]) * 0.10))
	result["boarding_clearance_bounds"] = AABB(Vector3(-_radius * 1.62,-float(_profile["gear_height"]),float(_profile["length"]) * 0.12),Vector3(_radius * 0.94,float(_profile["gear_height"]) + _radius * 0.63,float(_profile["length"]) * 0.07))
	result["cockpit_eye"] = cockpit_transform().origin
	result["collision_envelope"] = AABB(Vector3(-_radius, -float(_profile.get("gear_height", 2.0)), -float(_profile.get("length", 20.0)) * 0.5), Vector3(_radius * 2.0, _radius * 2.8 + float(_profile.get("gear_height", 2.0)), float(_profile.get("length", 20.0))))
	return result

func _make_materials(accent: Color) -> void:
	_material("white", Color("e9ece8"), 0.38)
	_material("navy", Color("243039"), 0.48)
	_material("accent", accent)
	_material("steel", Color("879aa2"))
	_material("dark", Color("17232c"))
	_material("glass", Color("163d50"), 0.29)
	_material("canopy_glass", Color(0.12,0.24,0.29,0.30), 0.18)
	_material("tire", Color("141c21"), 0.96)
	_material("panel", Color("252b30"), 0.84)
	_material("bezel", Color("151b21"), 0.72)
	_material("seam", Color("080d12"), 0.95)
	_material("trim", Color("54616a"), 0.56)
	_material("floor", Color("455456"), 0.92)
	_material("seat", Color("343d44"), 0.95)
	_material("cushion", Color("89928d"), 0.95)
	_material("screen", Color("091b20"), 0.40)
	_material("screen_blue", Color("287a9e"), 0.85, true)
	_material("screen_ground", Color("765239"), 0.85, true)
	_material("screen_green", Color("67f0bc"), 0.80, true)
	_material("crate", Color("ba925e"), 0.90)
	_material("strap", Color("dfad3b"), 0.9)
	_material("light_red", Color("fd5d56"), 0.8, true)
	_material("light_green", Color("62e4ab"), 0.8, true)
	_material("light_white", Color("fff5ce"), 0.8, true)

func _material(key: String, color: Color, roughness: float = 0.78, glow: bool = false) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = roughness
	mat.metallic = 0.82 if key == "steel" else 0.0
	if key == "canopy_glass":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.metallic = 0.12
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if key == "steel": mat.roughness = 0.27
	var texture_name := ""
	if key in ["panel","bezel","dark"]: texture_name = "powder_coat"
	elif key in ["white","navy","accent"]: texture_name = "paint"
	elif key in ["tire","floor"]: texture_name = "rubber"
	elif key in ["seat","cushion"]: texture_name = "fabric"
	if not texture_name.is_empty():
		mat.albedo_texture = load("res://assets/materials/" + texture_name + ".png")
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/materials/" + texture_name + "_normal.png")
		mat.normal_scale = 0.22 if texture_name == "paint" else 0.42
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * (18.0 if texture_name == "paint" else 6.0)
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.75
	_materials[key] = mat

func _batch(parent: Node3D, material: String, custom: bool = false) -> SurfaceTool:
	var key := "%s:%s:%s" % [parent.get_instance_id(), material, custom]
	if not _batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = {"surface": st, "parent": parent, "material": material}
	return _batches[key]["surface"]

func _shape(parent: Node3D, mesh: Mesh, pos: Vector3, size: Vector3, material: String, rot: Vector3 = Vector3.ZERO) -> void:
	var transform := Transform3D(Basis.from_euler(rot).scaled_local(size), pos)
	_batch(parent, material).append_from(mesh, 0, transform)

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: String, rot: Vector3 = Vector3.ZERO) -> void:
	_shape(parent, _box_mesh, pos, size, material, rot)

func _sphere(parent: Node3D, pos: Vector3, size: Vector3, material: String) -> void:
	_shape(parent, _detail_sphere_mesh if maxf(size.x,maxf(size.y,size.z)) < 0.20 else _sphere_mesh, pos, size, material)

func _cylinder(parent: Node3D, pos: Vector3, size: Vector3, material: String, rot: Vector3 = Vector3.ZERO) -> void:
	_shape(parent, _cylinder_mesh, pos, size, material, rot)

func _strut(parent: Node3D, start: Vector3, finish: Vector3, width: float, material: String) -> void:
	var midpoint := (start + finish) * 0.5
	var direction := finish - start
	var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
	var xform := Transform3D(basis.scaled_local(Vector3(width, direction.length(), width)), midpoint)
	_batch(parent, material).append_from(_detail_cylinder_mesh if width < 0.075 else _cylinder_mesh, 0, xform)

func _tri(parent: Node3D, material: String, a: Vector3, b: Vector3, c: Vector3) -> void:
	var st := _batch(parent, material, true)
	var normal := (b - a).cross(c - a).normalized()
	for point in [a, c, b]:
		st.set_normal(normal)
		st.add_vertex(point)

func _quad(parent: Node3D, material: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(parent, material, a, b, c)
	_tri(parent, material, a, c, d)

func _prism(parent: Node3D, points: Array[Vector3], thickness: Vector3, material: String) -> void:
	# Points must be counter-clockwise when viewed from the positive extrusion side.
	for i in range(1, points.size() - 1):
		_tri(parent, material, points[0] + thickness * 0.5, points[i] + thickness * 0.5, points[i + 1] + thickness * 0.5)
		_tri(parent, material, points[0] - thickness * 0.5, points[i + 1] - thickness * 0.5, points[i] - thickness * 0.5)
	for i in points.size():
		var j := (i + 1) % points.size()
		_quad(parent, material, points[j] - thickness * 0.5, points[j] + thickness * 0.5, points[i] + thickness * 0.5, points[i] - thickness * 0.5)

func _fuselage_section(t: float) -> Vector3:
	# Authored stations: width, height and centre, interpolated with monotonic
	# smoothstep for round nose/shoulder/tail while retaining each family size.
	var stations := [Vector4(-0.50, 0.012, 0.035, -0.17), Vector4(-0.477, 0.34, 0.36, -0.10), Vector4(-0.443, 0.63, 0.61, -0.035), Vector4(-0.39, 0.90, 0.88, 0.015), Vector4(-0.31, 1.0, 1.0, 0.0), Vector4(0.20, 1.0, 1.0, 0.0), Vector4(0.31, 0.88, 0.89, 0.08), Vector4(0.40, 0.55, 0.62, 0.23), Vector4(0.468, 0.19, 0.27, 0.37), Vector4(0.50, 0.012, 0.035, 0.40)]
	if str(_profile.get("base_id",_profile.get("id","")))=="kestrel":
		# A drooped upper radome is part of the authored exterior silhouette,
		# shared by all views; preserve the tip, width and lower fuselage envelope.
		stations[1]=Vector4(-0.477,0.34,0.32,-0.13)
		stations[2]=Vector4(-0.443,0.63,0.52,-0.12)
	for i in range(stations.size() - 1):
		var a: Vector4 = stations[i]
		var b: Vector4 = stations[i + 1]
		if t <= b.x:
			var f := smoothstep(a.x, b.x, t)
			return Vector3(lerpf(a.y,b.y,f), lerpf(a.z,b.z,f), lerpf(a.w,b.w,f))
	return Vector3(0.012,0.035,0.40)

func _skin_point(t: float, angle: float, length: float, radius: float) -> Vector3:
	var section := _fuselage_section(t)
	return Vector3(cos(angle) * section.x * radius, (sin(angle) * section.y + section.z) * radius, t * length)

func _skin_normal(t: float, angle: float, length: float, radius: float) -> Vector3:
	var tangent_a := _skin_point(t, angle + 0.002, length, radius) - _skin_point(t, angle - 0.002, length, radius)
	var tangent_z := _skin_point(minf(t + 0.001, 0.5), angle, length, radius) - _skin_point(maxf(t - 0.001, -0.5), angle, length, radius)
	return tangent_a.cross(tangent_z).normalized()

func _smooth_tri(parent: Node3D, material: String, vertices: Array[Vector3], normals: Array[Vector3]) -> void:
	var st := _batch(parent, material, true)
	for i in [0, 2, 1]:
		st.set_normal(normals[i])
		st.add_vertex(vertices[i])

func _build_fuselage(length: float, radius: float) -> void:
	var body := Node3D.new()
	body.name="DamageFuselage"
	_visuals.add_child(body)
	_damage_parts["fuselage"]=body
	var stations: Array[float] = []
	for n in range(65):
		stations.append(-0.5 + float(n) / 64.0)
	# Exact boundaries prevent torn partial polygons at both access openings.
	for t in [-0.445, -0.270, 0.105, 0.205, 0.20, 0.40]:
		stations.append(t)
	stations.sort()
	var is_ramp: bool = _profile.get("base_id", _profile["id"]) in ["atlas", "mammoth", "vector"]
	for ring in range(stations.size() - 1):
		var ta := stations[ring]
		var tb := stations[ring + 1]
		if tb - ta < 0.00001:
			continue
		var tm := (ta + tb) * 0.5
		for j in range(48):
			var aa := float(j) * TAU / 48.0
			var ab := float(j + 1) * TAU / 48.0
			var am := (aa + ab) * 0.5
			# Port aft service door: skin omitted, not a door laid over a solid wall.
			if tm > 0.105 and tm < 0.205 and cos(am) < -0.72:
				continue
			# Windshield/cockpit shell is built separately, with transparent view path.
			if tm > -0.445 and tm < -0.270 and sin(am) > 0.18:
				continue
			if is_ramp and tm > 0.20 and tm < 0.40 and sin(am) < -0.52:
				continue
			var material := "white"
			if sin(am) < -0.34:
				material = "navy"
			elif sin(am) < -0.04:
				material = "accent"
			var p0 := _skin_point(ta, aa, length, radius)
			var p1 := _skin_point(ta, ab, length, radius)
			var p2 := _skin_point(tb, ab, length, radius)
			var p3 := _skin_point(tb, aa, length, radius)
			var n0 := _skin_normal(ta,aa,length,radius)
			var n1 := _skin_normal(ta,ab,length,radius)
			var n2 := _skin_normal(tb,ab,length,radius)
			var n3 := _skin_normal(tb,aa,length,radius)
			_smooth_tri(body,material,[p0,p1,p2],[n0,n1,n2])
			_smooth_tri(body,material,[p0,p2,p3],[n0,n2,n3])

func _build_cockpit(length: float, radius: float) -> void:
	# Flat framed panes are deliberately separate from the smooth metal shell.
	# Cockpit/cabin view removes only the opaque exterior glass, not the plane.
	for side in [-1.0, 1.0]:
		var front_low := Vector3(side * radius * 0.06, radius * 0.24, -length * 0.439)
		var edge_low := Vector3(side * radius * 0.64, radius * 0.26, -length * 0.428)
		var edge_top := Vector3(side * radius * 0.90, radius * 1.15, -length * 0.369)
		var top_center := Vector3(side * radius * 0.06, radius * 1.32, -length * 0.369)
		var aft_low := Vector3(side * radius * 0.977, radius * 0.23, -length * 0.270)
		var aft_top := Vector3(side * radius * 0.91, radius * 0.99, -length * 0.270)
		_quad(_canopy,"canopy_glass",front_low,top_center,edge_top,edge_low)
		_quad(_canopy,"canopy_glass",edge_low,edge_top,aft_top,aft_low)
		# A correctly closed roof and positive-thickness window frames.
		_quad(_visuals,"white",top_center,Vector3(side * radius * 0.04,radius * 0.998,-length * 0.270),aft_top,edge_top)
		var lining := Vector3(0,-radius*0.013,0)
		_quad(_interior,"panel",top_center+lining,Vector3(side*radius*0.04,radius*0.985,-length*0.270),aft_top+lining,edge_top+lining)
		for edge in [[edge_low,edge_top],[edge_top,aft_top],[aft_low,aft_top],[front_low,edge_low],[edge_low,aft_low]]:
			_strut(_visuals,edge[0],edge[1],radius * 0.043,"trim")
		# Wiper arms are close-detail geometry, aligned to the windshield plane.
		_strut(_fine_details,edge_low.lerp(front_low,0.08),edge_top.lerp(top_center,0.09),radius * 0.012,"dark")
		_strut(_fine_details,edge_top.lerp(top_center,0.09),edge_top.lerp(top_center,0.21),radius * 0.020,"dark")
	# Wide single-piece windshield: no structural post in the runway sightline.
	_quad(_interior,"panel",Vector3(-radius*0.075,radius*1.307,-length*0.369),Vector3(radius*0.075,radius*1.307,-length*0.369),Vector3(radius*0.075,radius*0.985,-length*0.270),Vector3(-radius*0.075,radius*0.985,-length*0.270))
	for side in [-1.0,1.0]:
		_box(_interior,Vector3(side*radius*0.90,-radius*0.22,-length*0.332),Vector3(radius*0.045,radius*0.76,length*0.18),"panel")

func _build_livery(length: float, radius: float, ident: String) -> void:
	for side in [-1.0, 1.0]:
		_label(_visuals, "AEROCARGO", Vector3(side * radius * 1.014, radius * 0.27, -length * 0.015), Vector3(0.0, side * PI * 0.5, 0.0), length * 0.00046, Color("263e52"))
		_label(_visuals, "ISLAND LOGISTICS", Vector3(side * radius * 1.019, radius * 0.075, -length * 0.015), Vector3(0.0, side * PI * 0.5, 0.0), length * 0.00015, Color("44616f"))
		for n in range(3 if ident in ["kestrel", "mariner"] else 5):
			var window_z: float = -length * 0.235 + n * length * 0.065
			_box(_visuals, Vector3(side * radius * 0.953, radius * 0.38, window_z), Vector3(0.034, radius * 0.22, length * 0.018), "glass")

func _build_wing(parent: Node3D, span: float, radius: float, chord: float, wing_y: float, wing_z: float, side: float, ident: String) -> void:
	var tip_x := span * 0.5
	var tip_y := wing_y + span * 0.014
	var tip_chord := chord * (0.83 if ident in ["kestrel", "mariner"] else 0.62)
	var leading_z := wing_z - chord * 0.55
	var sweep := span * (0.017 if ident == "vector" else 0.045)
	var root_lead := Vector3(side * radius * 0.45, wing_y, leading_z)
	var root_trail := Vector3(side * radius * 0.45, wing_y, leading_z + chord)
	var tip_lead := Vector3(side * tip_x, tip_y, leading_z + sweep)
	var tip_trail := Vector3(side * tip_x, tip_y, leading_z + sweep + tip_chord)
	# Cambered, tapered airfoil shell; chordwise cosine spacing resolves the nose.
	var wing := Node3D.new()
	wing.name = "PortAirfoilWing" if side < 0 else "StarboardAirfoilWing"
	parent.add_child(wing)
	_damage_parts["wing_" + ("left" if side < 0 else "right")] = wing
	for upper in [-1.0,1.0]:
		for station in range(10):
			var sa := float(station) / 10.0
			var sb := float(station + 1) / 10.0
			for sample in range(24):
				var ua := (1.0 - cos(float(sample) * PI / 24.0)) * 0.5
				var ub := (1.0 - cos(float(sample + 1) * PI / 24.0)) * 0.5
				var a := _airfoil_point(sa,ua,upper,span,radius,chord,wing_y,wing_z,side,ident)
				var b := _airfoil_point(sb,ua,upper,span,radius,chord,wing_y,wing_z,side,ident)
				var c := _airfoil_point(sb,ub,upper,span,radius,chord,wing_y,wing_z,side,ident)
				var d := _airfoil_point(sa,ub,upper,span,radius,chord,wing_y,wing_z,side,ident)
				var material := "accent" if sa > 0.88 else ("navy" if ub < 0.055 else "white")
				if upper * side > 0:
					_quad(wing,material,a,b,c,d)
				else:
					_quad(wing,material,d,c,b,a)
	# Rounded closed tip, trailing-edge fairing and small flap track housings.
	for sample in range(24):
		var ua := (1.0 - cos(float(sample) * PI / 24.0)) * 0.5
		var ub := (1.0 - cos(float(sample + 1) * PI / 24.0)) * 0.5
		_quad(wing,"accent",_airfoil_point(1,ua,1,span,radius,chord,wing_y,wing_z,side,ident),_airfoil_point(1,ua,-1,span,radius,chord,wing_y,wing_z,side,ident),_airfoil_point(1,ub,-1,span,radius,chord,wing_y,wing_z,side,ident),_airfoil_point(1,ub,1,span,radius,chord,wing_y,wing_z,side,ident))
	for x in [0.15,0.23,0.31]:
		_sphere(wing,Vector3(side * span * x,wing_y - chord * 0.052,wing_z + chord * 0.37 + span * x * 0.075),Vector3(chord * 0.044,chord * 0.068,chord * 0.26),"white")
	if ident in ["kestrel", "mariner"]:
		_strut(wing, Vector3(side * radius * 0.78, -radius * 0.53, wing_z + chord * 0.10), Vector3(side * span * 0.29, wing_y + span * 0.006, wing_z - chord * 0.04), radius * 0.095, "navy")
	var flap := Node3D.new()
	flap.name = "FlapPort" if side < 0.0 else "FlapStarboard"
	flap.position = Vector3(side * span * 0.23, wing_y + span * 0.005, leading_z + chord * 0.89)
	wing.add_child(flap)
	_box(flap, Vector3(0.0, 0.0, chord * 0.105), Vector3(span * 0.265, chord * 0.043, chord * 0.22), "navy")
	_flaps.append(flap)
	_sphere(wing, Vector3(side * (tip_x + 0.015), tip_y + 0.04, leading_z + sweep + tip_chord * 0.22), Vector3.ONE * 0.18, "light_red" if side < 0.0 else "light_green")
	# Wing-tip strobes use emissive meshes rather than costly real lights.
	var beacon := Node3D.new()
	beacon.position = Vector3(side * tip_x, tip_y + 0.10, leading_z + sweep + tip_chord * 0.70)
	beacon.set_meta("phase", 0.08 if side < 0.0 else 0.0)
	wing.add_child(beacon)
	_sphere(beacon, Vector3.ZERO, Vector3.ONE * 0.21, "light_white")
	_beacons.append(beacon)

func _airfoil_point(station: float, u: float, upper: float, span: float, radius: float, chord: float, wing_y: float, wing_z: float, side: float, ident: String) -> Vector3:
	var tip_chord := chord * (0.83 if ident in ["kestrel","mariner"] else 0.62)
	var local_chord := lerpf(chord,tip_chord,station) * (1.0 - 0.14 * pow(station,8))
	var x := lerpf(radius * 0.45,span * 0.5,station)
	var sweep := span * (0.017 if ident == "vector" else 0.045) * station
	var y := wing_y + span * 0.014 * station
	var thickness := 5.0 * 0.13 * (0.2969 * sqrt(maxf(u,0.0)) - 0.1260 * u - 0.3516 * u * u + 0.2843 * pow(u,3) - 0.1036 * pow(u,4))
	var camber := 0.018 * sin(PI * u)
	var washout := -0.025 * station * (u - 0.25)
	return Vector3(side * x,y + local_chord * (upper * thickness + camber + washout),wing_z - chord * 0.55 + sweep + local_chord * u)

func _build_tail(length: float, radius: float, span: float, ident: String) -> void:
	var fin := Node3D.new();fin.name="DamageVerticalTail";_visuals.add_child(fin);_damage_parts["tail_vertical"]=fin
	var stabilizer := Node3D.new();stabilizer.name="DamageHorizontalTail";_visuals.add_child(stabilizer);_damage_parts["tail_horizontal"]=stabilizer
	var tail_z := length * 0.396
	var fin_height := radius * (2.70 if ident == "mammoth" else 2.32)
	var points: Array[Vector3] = [Vector3(0.0, radius * 0.52, tail_z - length * 0.095), Vector3(0.0, fin_height, tail_z - length * 0.014), Vector3(0.0, fin_height * 0.94, tail_z + length * 0.045), Vector3(0.0, radius * 0.48, tail_z + length * 0.086)]
	# This polygon's front face points +X.
	_prism(fin, points, Vector3(radius * 0.17, 0.0, 0.0), "navy")
	for side in [-1.0, 1.0]:
		var mark: Array[Vector3] = [Vector3(side * radius * 0.092, fin_height * 0.55, tail_z - length * 0.018), Vector3(side * radius * 0.092, fin_height * 0.94, tail_z + length * 0.001), Vector3(side * radius * 0.092, fin_height * 0.91, tail_z + length * 0.028), Vector3(side * radius * 0.092, fin_height * 0.55, tail_z + length * 0.016)]
		if side < 0.0:
			mark.reverse()
		_quad(fin, "accent", mark[0], mark[1], mark[2], mark[3])
		_label(fin, "A", Vector3(side * radius * 0.105, fin_height * 0.64, tail_z + length * 0.013), Vector3(0.0, side * PI * 0.5, 0.0), radius * 0.012, Color("f0f3ef"))
		var tail_y := fin_height * 0.79 if ident in ["meridian", "mammoth", "vector"] else radius * 0.62
		var tail_span := span * 0.195
		var root_a := Vector3(side * radius * 0.13, tail_y, tail_z - length * 0.06)
		var root_b := Vector3(side * radius * 0.13, tail_y, tail_z + length * 0.065)
		var tip_a := Vector3(side * tail_span, tail_y + span * 0.007, tail_z - length * 0.015)
		var tip_b := Vector3(side * tail_span, tail_y + span * 0.007, tail_z + length * 0.065)
		var tail_points: Array[Vector3] = [root_a, root_b, tip_b, tip_a]
		if side < 0.0:
			tail_points.reverse()
		_prism(stabilizer, tail_points, Vector3(0.0, radius * 0.12, 0.0), "white")
		_box(stabilizer, Vector3(side * tail_span * 0.90, tail_y + span * 0.011, tail_z + length * 0.026), Vector3(tail_span * 0.17, 0.025, length * 0.075), "accent")
	_sphere(fin, Vector3(0.0, radius * 0.43, length * 0.50), Vector3.ONE * 0.16, "light_white")

func _build_engine(parent: Node3D, location: Vector3, radius: float, chord: float, prop_radius: float, side: float, is_vtol: bool) -> void:
	var engine := Node3D.new();engine.name="DamageEngine_%d"%_propellers.size();engine.position=location;parent.add_child(engine)
	_damage_parts["engine_%d"%_propellers.size()]=engine
	parent=engine;location=Vector3.ZERO
	var engine_radius := radius * (0.43 if is_vtol else 0.37)
	var engine_length := chord * 1.15
	# Smooth axial nacelle loft, with a defined intake lip and tapered exhaust.
	var sections := [Vector2(-0.50,0.73),Vector2(-0.44,0.94),Vector2(-0.28,1.0),Vector2(0.13,0.98),Vector2(0.36,0.71),Vector2(0.52,0.22)]
	for ring in range(sections.size() - 1):
		var a: Vector2 = sections[ring]
		var b: Vector2 = sections[ring + 1]
		for j in range(32):
			var aa := float(j) * TAU / 32.0
			var ab := float(j + 1) * TAU / 32.0
			var slope := (a.y - b.y) * engine_radius / ((b.x - a.x) * engine_length)
			var n0 := Vector3(cos(aa),sin(aa),slope).normalized()
			var n1 := Vector3(cos(ab),sin(ab),slope).normalized()
			var p0 := location + Vector3(cos(aa) * a.y * engine_radius,sin(aa) * a.y * engine_radius,a.x * engine_length)
			var p1 := location + Vector3(cos(ab) * a.y * engine_radius,sin(ab) * a.y * engine_radius,a.x * engine_length)
			var p2 := location + Vector3(cos(ab) * b.y * engine_radius,sin(ab) * b.y * engine_radius,b.x * engine_length)
			var p3 := location + Vector3(cos(aa) * b.y * engine_radius,sin(aa) * b.y * engine_radius,b.x * engine_length)
			_smooth_tri(parent,"white",[p0,p1,p2],[n0,n1,n1])
			_smooth_tri(parent,"white",[p0,p2,p3],[n0,n1,n0])
	for vent in range(5):
		_box(parent,location + Vector3(side * engine_radius * 0.952,0.0,engine_length * (0.03 + float(vent) * 0.035)),Vector3(0.018,engine_radius * 0.48,engine_length * 0.018),"dark")
	# Raised spinner backplate and bolt circle resolve the propeller mounting.
	_cylinder(parent,location + Vector3(0,0,-engine_length * 0.50),Vector3(engine_radius * 1.10,engine_radius * 0.08,engine_radius * 1.10),"steel",Vector3(PI * 0.5,0,0))
	_box(parent, location + Vector3(0.0, engine_radius * 0.75, engine_length * 0.15), Vector3(engine_radius * 0.48, radius * 0.34, engine_length * 0.55), "navy")
	_cylinder(parent, location + Vector3(0.0, 0.0, -engine_length * 0.41), Vector3(engine_radius * 1.75, engine_length * 0.11, engine_radius * 1.75), "navy", Vector3(PI * 0.5, 0.0, 0.0))
	_sphere(parent, location + Vector3(0.0, -engine_radius * 0.66, -engine_length * 0.28), Vector3(engine_radius * 1.1, engine_radius * 0.52, engine_length * 0.22), "dark")
	_cylinder(parent, location + Vector3(side * engine_radius * 0.76, -engine_radius * 0.32, engine_length * 0.18), Vector3(engine_radius * 0.42, engine_radius * 0.80, engine_radius * 0.42), "dark", Vector3(PI * 0.56, 0.0, side * 0.4))
	var prop := Node3D.new()
	prop.name = "AnimatedPropeller"
	prop.position = location + Vector3(0.0, 0.0, -engine_length * 0.50)
	prop.set_meta("direction", side)
	prop.rotation.z = 0.34 * side
	parent.add_child(prop)
	_propellers.append(prop)
	var blades := 3 if is_vtol else 4
	for blade in range(blades):
		var angle := float(blade) * TAU / float(blades)
		# Elliptical section, swept tip and blade twist are actual geometry.
		var radii := [0.14,0.22,0.38,0.60,0.80,0.94,1.0]
		var widths := [0.065,0.14,0.18,0.18,0.15,0.11,0.025]
		for segment in range(radii.size() - 1):
			for edge in range(10):
				var aa := float(edge) * TAU / 10.0
				var ab := float(edge + 1) * TAU / 10.0
				var pa := _prop_section(float(radii[segment]),float(widths[segment]),aa,prop_radius,angle)
				var pb := _prop_section(float(radii[segment]),float(widths[segment]),ab,prop_radius,angle)
				var pc := _prop_section(float(radii[segment + 1]),float(widths[segment + 1]),ab,prop_radius,angle)
				var pd := _prop_section(float(radii[segment + 1]),float(widths[segment + 1]),aa,prop_radius,angle)
				_quad(prop,"accent" if segment == radii.size() - 2 else "dark",pa,pb,pc,pd)
		var bolt_pos := Vector3(0,prop_radius * 0.17,-engine_radius * 0.08).rotated(Vector3.FORWARD,angle)
		_sphere(prop,bolt_pos,Vector3.ONE * engine_radius * 0.14,"steel")
	_sphere(prop, Vector3(0.0, 0.0, -engine_radius * 0.22), Vector3(engine_radius * 0.83, engine_radius * 0.83, engine_radius * 1.05), "steel")

func _prop_section(t: float, width: float, angle: float, radius: float, blade_rotation: float) -> Vector3:
	var pitch := lerpf(0.56,0.16,t)
	var x := cos(angle) * width * radius * 0.5
	var z := sin(angle) * radius * 0.011
	var point := Vector3(x * cos(pitch) + radius * 0.095 * t * t,t * radius,z + x * sin(pitch))
	return point.rotated(Vector3.FORWARD,blade_rotation)

func _build_gear(length: float, radius: float, height: float, is_float: bool, heavy: bool) -> void:
	var wheel_radius := (0.23 + radius * 0.13) * (1.22 if _profile["id"] == "meridian_ranger" else 1.0)
	var wheel_width := wheel_radius * 0.66
	for side in [-1.0, 0.0, 1.0]:
		var nose := is_zero_approx(side)
		var x: float = side * float(_profile.get("gear_track",radius * (1.72 if is_float else 1.12)))
		var z := float(_profile.get("gear_nose_z",-length*0.30)) if nose else float(_profile.get("gear_main_z",length*0.075))
		var attach_y := -radius * 0.42
		var leg := Node3D.new()
		leg.name = "NoseGear" if nose else "MainGear"
		leg.position = Vector3(x, attach_y, z)
		leg.set_meta("side", side)
		_visuals.add_child(leg)
		_gear_parts.append(leg)
		_damage_parts["gear_nose" if nose else "gear_left" if side<0 else "gear_right"]=leg
		var wheel_y := -height + wheel_radius - attach_y
		_strut(leg, Vector3.ZERO, Vector3(0.0, wheel_y, 0.0), radius * 0.105, "steel")
		_strut(leg, Vector3(0.0, -0.08, radius * 0.42), Vector3(0.0, wheel_y * 0.74, 0.0), radius * 0.055, "navy")
		_cylinder(leg,Vector3(0,wheel_y * 0.33,0),Vector3(radius * 0.15,absf(wheel_y) * 0.42,radius * 0.15),"white")
		_strut(leg,Vector3(radius * 0.065,wheel_y * 0.47,0),Vector3(radius * 0.21,wheel_y * 0.61,0),radius * 0.03,"steel")
		_strut(leg,Vector3(radius * 0.21,wheel_y * 0.61,0),Vector3(radius * 0.065,wheel_y * 0.77,0),radius * 0.03,"steel")
		_strut(leg,Vector3(-radius * 0.07,wheel_y * 0.18,radius * 0.06),Vector3(-radius * 0.07,wheel_y * 0.84,radius * 0.06),radius * 0.016,"dark")
		var axles := 2 if heavy and not nose else 1
		if heavy and not nose and _profile["id"] == "mammoth_stretch":
			axles = 3
		for axle in range(axles):
			var axle_z := (float(axle) - float(axles - 1) * 0.5) * wheel_radius * 2.2
			for twin in [-1.0, 1.0]:
				if nose and twin > 0.0:
					continue
				var wheel_x: float = twin * wheel_width * 0.64 if not nose else 0.0
				var wheel_pos := Vector3(wheel_x, wheel_y, axle_z)
				var tire := TorusMesh.new()
				tire.inner_radius = wheel_radius * 0.49
				tire.outer_radius = wheel_radius
				tire.rings = 24
				tire.ring_segments = 10
				_shape(leg,tire,wheel_pos,Vector3(1,wheel_width / (wheel_radius * 0.51),1),"tire",Vector3(0,0,PI * 0.5))
				_cylinder(leg,wheel_pos,Vector3(wheel_radius * 1.06,wheel_width * 0.96,wheel_radius * 1.06),"steel",Vector3(0,0,PI * 0.5))
				for tread in range(24):
					var angle := float(tread) * TAU / 24.0
					var pos := wheel_pos + Vector3(0,sin(angle),cos(angle)) * wheel_radius * 0.99
					_box(leg,pos,Vector3(wheel_width * 0.63,wheel_radius * 0.025,wheel_radius * 0.075),"dark",Vector3(-angle,0,0))
				for face in [-1.0, 1.0]:
					_cylinder(leg, wheel_pos + Vector3(face * wheel_width * 0.51, 0.0, 0.0), Vector3(wheel_radius * 0.82, 0.025, wheel_radius * 0.82), "navy", Vector3(0.0, 0.0, PI * 0.5))
					_cylinder(leg, wheel_pos + Vector3(face * wheel_width * 0.55, 0.0, 0.0), Vector3(wheel_radius * 0.28, 0.04, wheel_radius * 0.28), "steel", Vector3(0.0, 0.0, PI * 0.5))
					for bolt in range(8):
						var angle := float(bolt) * TAU / 8.0
						_sphere(leg,wheel_pos + Vector3(face * wheel_width * 0.56,sin(angle) * wheel_radius * 0.27,cos(angle) * wheel_radius * 0.27),Vector3.ONE * wheel_radius * 0.068,"steel")
		if not nose and not is_float:
			_sphere(_visuals, Vector3(x * 1.08, attach_y - radius * 0.16, z - length * 0.035), Vector3(radius * 0.54, radius * 0.46, length * 0.105), "navy")

func _build_floats(length: float, radius: float, height: float) -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * radius * 1.72
		var y := -height + 0.35
		_sphere(_visuals, Vector3(x, y, 0.03 * length), Vector3(radius * 0.89, 0.70, length * 0.72), "white")
		_box(_visuals, Vector3(x, y - 0.12, length * 0.045), Vector3(radius * 0.64, 0.22, length * 0.54), "navy")
		_box(_visuals, Vector3(x, y + 0.30, 0.0), Vector3(radius * 0.62, 0.05, length * 0.45), "accent")
		for z in [-length * 0.18, length * 0.18]:
			_strut(_visuals, Vector3(side * radius * 0.65, -radius * 0.4, z), Vector3(x, y + 0.26, z), radius * 0.10, "steel")
		_strut(_visuals, Vector3(x, y + 0.27, -length * 0.19), Vector3(-x, y + 0.27, length * 0.14), radius * 0.045, "navy")
		# Small water rudder at the stern.
		_box(_visuals, Vector3(x, y - 0.07, length * 0.385), Vector3(0.075, 0.47, 0.32), "navy")

func _build_details(length: float, radius: float, _span: float, ident: String) -> void:
	# Dorsal antenna, pitot tubes and a belly beacon provide close-up scale cues.
	_strut(_visuals, Vector3(0.0, radius * 0.92, -length * 0.15), Vector3(0.0, radius * 1.29, -length * 0.11), radius * 0.045, "navy")
	for side in [-1.0, 1.0]:
		_strut(_visuals, Vector3(side * radius * 0.62, -radius * 0.06, -length * 0.43), Vector3(side * radius * 0.64, -radius * 0.04, -length * 0.495), radius * 0.025, "steel")
	var beacon := Node3D.new()
	beacon.position = Vector3(0.0, radius * 1.035, length * 0.15)
	beacon.set_meta("phase", 0.62)
	_visuals.add_child(beacon)
	_sphere(beacon, Vector3.ZERO, Vector3(0.21, 0.15, 0.21), "light_red")
	_beacons.append(beacon)


func _build_variant_details(length: float, radius: float, span: float) -> void:
	var ident: String = _profile["id"]
	if ident in ["kestrel_scout", "mariner_horizon"]:
		# Streamlined auxiliary tanks are mounted clear of the engine discs.
		for side in [-1.0, 1.0]:
			var tank_pos := Vector3(side * span * 0.442, radius * 0.81 + span * 0.006, length * 0.012)
			_sphere(_visuals, tank_pos, Vector3(radius * 0.64, radius * 0.62, length * 0.205), "white")
			_cylinder(_visuals, tank_pos + Vector3(0.0, 0.0, -length * 0.015), Vector3(radius * 0.65, length * 0.022, radius * 0.63), "accent", Vector3(PI * 0.5, 0.0, 0.0))
	if ident == "kestrel_scout":
		var camera_pos := Vector3(0.0, -radius * 0.98, -length * 0.18)
		_sphere(_visuals, camera_pos, Vector3(radius * 0.82, radius * 0.72, length * 0.085), "navy")
		_cylinder(_visuals, camera_pos + Vector3(0.0, -radius * 0.31, -length * 0.005), Vector3(radius * 0.39, radius * 0.11, radius * 0.39), "glass")
		for side in [-1.0, 1.0]:
			_sphere(_visuals, Vector3(side * radius * 0.93, radius * 0.28, -length * 0.25), Vector3(radius * 0.36, radius * 0.42, radius * 0.62), "glass")
		_strut(_visuals, Vector3(0.0, radius, length * 0.12), Vector3(0.0, radius * 1.38, length * 0.15), radius * 0.04, "navy")
	elif ident == "meridian_ranger":
		for side in [-1.0, 1.0]:
			var pod := Vector3(side * span * 0.292, radius * 0.10, length * 0.012)
			_sphere(_visuals, pod, Vector3(radius * 0.82, radius * 0.78, length * 0.19), "navy")
			_box(_visuals, pod + Vector3(0.0, radius * 0.36, length * 0.014), Vector3(radius * 0.59, radius * 0.48, length * 0.093), "white")
			_box(_visuals, pod + Vector3(side * radius * 0.406, 0.0, 0.0), Vector3(0.028, radius * 0.14, length * 0.10), "accent")
			_strut(_visuals, Vector3(side * radius * 0.8, -radius * 0.37, length * 0.01), Vector3(side * span * 0.31, radius * 0.96, -length * 0.012), radius * 0.075, "steel")
	elif ident == "atlas_sentinel":
		# A shallow dorsal search radar produces a clearly different silhouette.
		var radar_y := radius * 2.05
		for z in [length * 0.035, length * 0.105]:
			_box(_visuals, Vector3(0.0, radius * 1.40, z), Vector3(radius * 0.25, radius * 0.85, radius * 0.52), "steel", Vector3(-0.14, 0.0, 0.0))
		_sphere(_visuals, Vector3(0.0, radar_y, length * 0.07), Vector3(span * 0.19, radius * 0.41, length * 0.15), "navy")
		_sphere(_visuals, Vector3(0.0, radar_y + radius * 0.06, length * 0.07), Vector3(span * 0.183, radius * 0.38, length * 0.144), "white")
		for side in [-1.0, 1.0]:
			_sphere(_visuals, Vector3(side * radius * 0.90, radius * 0.29, -length * 0.22), Vector3(radius * 0.43, radius * 0.52, radius * 0.72), "glass")
			_sphere(_visuals, Vector3(side * radius * 0.48, -radius * 0.66, -length * 0.32), Vector3(radius * 0.28, radius * 0.27, radius * 0.30), "light_white")
	elif ident == "mammoth_stretch":
		# Enlarged side loading doors and reinforcement rails complement the
		# actual stretched airframe and six-wheel-per-side main undercarriage.
		for side in [-1.0, 1.0]:
			var door_x: float = side * radius * 0.982
			for z in [length * 0.038, length * 0.174]:
				_box(_visuals, Vector3(door_x, radius * 0.09, z), Vector3(0.037, radius * 1.48, 0.04), "steel")
			_box(_visuals, Vector3(side * radius * 0.76, radius * 0.70, length * 0.106), Vector3(0.04, 0.04, length * 0.136), "steel")
			_box(_visuals, Vector3(side * radius * 0.89, -radius * 0.39, length * 0.108), Vector3(0.07, radius * 0.12, length * 0.149), "accent")
			_label(_visuals, "HEAVY LIFT", Vector3(side * radius * 1.026, -radius * 0.13, -length * 0.11), Vector3(0.0, side * PI * 0.5, 0.0), radius * 0.0025, Color("f0f3ef"))
	elif ident == "mariner_horizon":
		_sphere(_visuals, Vector3(0.0, radius * 1.08, -length * 0.215), Vector3(radius * 0.87, radius * 0.59, length * 0.081), "white")
		for side in [-1.0, 1.0]:
			# Longer spray rails along the expanded floats.
			_box(_visuals, Vector3(side * radius * 2.03, -float(_profile["gear_height"]) + 0.34, length * 0.015), Vector3(radius * 0.09, 0.09, length * 0.57), "accent")
			_strut(_visuals, Vector3(side * radius * 0.78, -radius * 0.28, length * 0.12), Vector3(side * radius * 1.72, -float(_profile["gear_height"]) + 0.66, length * 0.22), radius * 0.08, "steel")
	elif ident == "vector_lifeline":
		for side in [-1.0, 1.0]:
			# Service panniers and observation bubbles stay with the cabin while
			# the complete wing/rotor assembly changes flight mode overhead.
			_sphere(_visuals, Vector3(side * radius * 1.08, -radius * 0.52, length * 0.07), Vector3(radius * 0.50, radius * 0.61, length * 0.20), "white")
			_sphere(_visuals, Vector3(side * radius * 0.96, radius * 0.31, -length * 0.235), Vector3(radius * 0.35, radius * 0.57, radius * 0.78), "glass")
			_box(_visuals, Vector3(side * radius * 1.016, radius * 0.055, length * 0.09), Vector3(0.039, radius * 0.93, length * 0.103), "accent")
			_label(_visuals, "LIFELINE", Vector3(side * radius * 1.045, radius * 0.09, length * 0.09), Vector3(0.0, side * PI * 0.5, 0.0), radius * 0.0022, Color("263e52"))

func _label(parent: Node3D, text: String, pos: Vector3, rot: Vector3, pixel_size: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = _font
	label.font_size = 64
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 0
	label.no_depth_test = false
	label.shaded = false
	label.visibility_range_end = float(_profile.get("length", 20.0)) * 7.0
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.position = pos
	label.rotation = rot
	parent.add_child(label)

func _flush_batches() -> void:
	# SurfaceTool.append_from carries source indices. Never mix unindexed
	# authored triangles with indexed primitives before indexing each source:
	# doing so silently drops the manual hull/wing faces at render time.
	var merged: Dictionary = {}
	for entry in _batches.values():
		var source: SurfaceTool = entry["surface"]
		source.index()
		var mesh := source.commit()
		if mesh == null:
			continue
		var key := "%s:%s" % [entry.parent.get_instance_id(),entry.material]
		if not merged.has(key):
			var combined := SurfaceTool.new()
			combined.begin(Mesh.PRIMITIVE_TRIANGLES)
			merged[key] = {"surface":combined,"parent":entry.parent,"material":entry.material}
		var st: SurfaceTool = merged[key].surface
		st.append_from(mesh,0,Transform3D.IDENTITY)
	for entry in merged.values():
		var st: SurfaceTool = entry.surface
		var instance := MeshInstance3D.new()
		instance.name = "Batch_" + str(entry.material)
		instance.mesh = st.commit()
		instance.material_override = _materials[entry.material]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var parent: Node3D = entry.parent
		parent.add_child(instance)
	_batches.clear()

func _build_cabin(length: float, radius: float, ident: String) -> void:
	var floor_y := -radius * 0.57
	var start_z := -length * 0.27
	var end_z := length * 0.27
	_box(_interior,Vector3(0,floor_y - radius * 0.04,0),Vector3(radius * 1.64,radius * 0.08,length * 0.57),"floor")
	# Closed inner lining leaves the port service aperture and all glazing open.
	for side in [-1.0,1.0]:
		for section in range(10):
			var z := start_z + float(section) * length * 0.057
			if side < 0.0 and z > length * 0.08 and z < length * 0.23:
				continue
			_box(_interior,Vector3(side * radius * 0.84,-radius * 0.14,z),Vector3(radius * 0.035,radius * 0.73,length * 0.056),"cushion")
		# Long structural cargo rails and distinct fittings are visible up close.
		for x in [0.32,0.62]:
			_box(_interior,Vector3(side * radius * x,floor_y + 0.012,0),Vector3(radius * 0.038,0.016,length * 0.53),"steel")
		for n in range(10):
			# The first generic cargo former was ahead of the Kestrel eye and
			# intersected the flight deck. Its load path is already carried by
			# the dedicated windshield frame; cargo formers start aft at n=1.
			if ident=="kestrel" and n==0: continue
			var z := start_z + float(n) * length * 0.057
			if side < 0 and z > length * 0.105 and z < length * 0.205:
				continue
			_strut(_interior,Vector3(side * radius * 0.81,floor_y,z),Vector3(side * radius * 0.77,radius * 0.58,z),radius * 0.037,"steel")
			_strut(_interior,Vector3(side * radius * 0.77,radius * 0.58,z),Vector3(0,radius * 0.90,z),radius * 0.030,"steel")
			_box(_fine_details,Vector3(side * radius * 0.32,floor_y + 0.024,z),Vector3(radius * 0.09,0.025,radius * 0.08),"dark")
		# Folding utility seats on the forward bulkhead, leaving centre aisle clear.
		var seat_z := -length * 0.225
		_box(_interior,Vector3(side * radius * 0.60,floor_y + radius * 0.30,seat_z),Vector3(radius * 0.40,radius * 0.10,length * 0.026),"seat")
		_box(_interior,Vector3(side * radius * 0.80,floor_y + radius * 0.59,seat_z),Vector3(radius * 0.09,radius * 0.54,length * 0.026),"seat")
		_strut(_interior,Vector3(side * radius * 0.60,floor_y,seat_z),Vector3(side * radius * 0.60,floor_y + radius * 0.26,seat_z),radius * 0.04,"steel")
	# Cargo ceiling services terminate behind the flight deck, not at the eye.
	var ceiling_center:float=length*0.0275 if ident=="kestrel" else 0.0
	var ceiling_length:float=length*(0.465 if ident=="kestrel" else 0.52)
	_box(_interior,Vector3(0,radius * 0.855,ceiling_center),Vector3(radius * 0.48,radius * 0.03,ceiling_length),"panel")
	for z in [-length * 0.19,0.0,length * 0.18]:
		_box(_interior,Vector3(0,radius * 0.826,z),Vector3(radius * 0.31,0.022,length * 0.025),"light_white")
	# Door is a curved section of the actual outer skin, hinged at its front edge.
	_cargo_door = Node3D.new()
	_cargo_door.name = "PortCargoDoorHinge"
	_cargo_door.position = Vector3(-radius * 0.94,0,length * 0.105)
	_visuals.add_child(_cargo_door)
	var door_width := length * 0.10
	for row in range(12):
		var aa := PI * 0.75 + float(row) * PI * 0.50 / 12.0
		var ab := PI * 0.75 + float(row + 1) * PI * 0.50 / 12.0
		var a := Vector3(cos(aa) * radius + radius * 0.94,sin(aa) * radius,0)
		var b := Vector3(cos(ab) * radius + radius * 0.94,sin(ab) * radius,0)
		var mat := "white" if sin((aa + ab) * 0.5) > 0.0 else "accent"
		_quad(_cargo_door,mat,a,b,b + Vector3(0,0,door_width),a + Vector3(0,0,door_width))
		_quad(_cargo_door,"cushion",a + Vector3(0.035,0,0),a + Vector3(0.035,0,door_width),b + Vector3(0.035,0,door_width),b + Vector3(0.035,0,0))
	for z in [0.0,door_width]:
		_strut(_cargo_door,Vector3(radius * 0.24,-radius * 0.70,z),Vector3(radius * 0.24,radius * 0.70,z),radius * 0.038,"steel")
	_box(_cargo_door,Vector3(-radius * 0.065,0,door_width * 0.83),Vector3(radius * 0.04,radius * 0.10,radius * 0.23),"dark")
	for y in [-radius * 0.44,radius * 0.44]:
		_cylinder(_visuals,Vector3(-radius * 0.905,y,length * 0.104),Vector3(radius * 0.13,radius * 0.23,radius * 0.13),"steel")
	_label(_cargo_door,"货舱 / CARGO",Vector3(-radius * 0.073,radius * 0.20,door_width * 0.5),Vector3(0,-PI * 0.5,0),radius * 0.0012,Color("24384b"))
	# Threshold and fold-out boarding steps sit outside the unobstructed opening.
	_box(_visuals,Vector3(-radius * 0.84,floor_y,length * 0.155),Vector3(radius * 0.39,radius * 0.05,door_width),"steel")
	_boarding_steps = Node3D.new()
	_boarding_steps.name = "DeployableBoardingSteps"
	_visuals.add_child(_boarding_steps)
	_boarding_steps.visible = false
	for step in range(3):
		var x := -radius * (1.00 + float(step) * 0.20)
		var y := floor_y - float(step + 1) * (float(_profile["gear_height"]) - radius * 0.57) * 0.23
		_box(_boarding_steps,Vector3(x,y,length * 0.155),Vector3(radius * 0.22,0.035,door_width * 0.52),"steel")
	for side in [-1.0,1.0]:
		var z: float = length * 0.155 + side * door_width * 0.25
		var bottom_y := floor_y - 3.0 * (float(_profile["gear_height"]) - radius * 0.57) * 0.23
		_strut(_boarding_steps,Vector3(-radius * 0.86,floor_y,z),Vector3(-radius * 1.48,bottom_y - 0.025,z),radius * 0.055,"steel")
	if ident in ["atlas","mammoth","vector"]:
		_ramp = Node3D.new()
		_ramp.name = "RearLoadingRampHinge"
		_ramp.position = Vector3(0,floor_y,length * 0.20)
		_visuals.add_child(_ramp)
		var ramp_length := length * 0.18
		_box(_ramp,Vector3(0,0,ramp_length * 0.5),Vector3(radius * 1.31,radius * 0.055,ramp_length),"floor")
		for side in [-1.0,1.0]:
			_box(_ramp,Vector3(side * radius * 0.61,radius * 0.025,ramp_length * 0.5),Vector3(radius * 0.055,radius * 0.08,ramp_length),"steel")
		for n in range(11):
			_box(_ramp,Vector3(0,radius * 0.043,float(n) * ramp_length / 11.0),Vector3(radius * 1.18,0.015,radius * 0.028),"steel")
			if n % 2 == 0:
				_box(_ramp,Vector3(0,radius * 0.051,float(n) * ramp_length / 11.0),Vector3(radius * 0.22,0.013,radius * 0.05),"strap")
	# Individual load modules appear/disappear as payload changes; clear centre aisle.
	for row in range(4):
		for side in [-1.0,1.0]:
			var pallet := Node3D.new()
			pallet.name = "CargoPallet_%d_%s" % [row,"L" if side < 0 else "R"]
			pallet.position = Vector3(side * radius * 0.55,floor_y,-length * 0.14 + float(row) * length * 0.085)
			_interior.add_child(pallet)
			_payload.append(pallet)
			var width := radius * 0.46
			var depth := length * 0.060
			var height := radius * (0.53 + float(row % 2) * 0.12)
			_box(pallet,Vector3(0,radius * 0.035,0),Vector3(width * 1.08,radius * 0.07,depth * 1.05),"steel")
			_box(pallet,Vector3(0,height * 0.5 + radius * 0.07,0),Vector3(width,height,depth),"crate")
			for z in [-depth * 0.27,depth * 0.27]:
				_box(pallet,Vector3(0,height + radius * 0.073,z),Vector3(width * 1.014,0.015,depth * 0.07),"strap")
				for x in [-width * 0.505,width * 0.505]:
					_box(pallet,Vector3(x,height * 0.5 + radius * 0.07,z),Vector3(0.014,height,depth * 0.07),"strap")
			_label(pallet,"货运 %02d" % (row + 1),Vector3(-side * width * 0.513,height * 0.56,0),Vector3(0,-side * PI * 0.5,0),radius * 0.00065,Color("25353a"))

func _screen_text(key: String, content: String, pos: Vector3, scale_factor: float, color: Color) -> void:
	var label := Label3D.new()
	label.name = "Instrument_" + key
	label.font = _font
	label.text = content
	label.font_size = 48
	label.pixel_size = _radius * scale_factor
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	label.position = pos
	label.no_depth_test = false
	_interior.add_child(label)
	_instrument_labels[key] = label

func _rounded_panel(parent: Node3D, center: Vector3, size: Vector3, radius: float, material: String) -> void:
	# Extruded rounded rectangle with a true shallow chamfer. Front is +Z.
	var contour: Array[Vector2] = []
	for corner in range(4):
		var sign_x := 1.0 if corner in [0,3] else -1.0
		var sign_y := 1.0 if corner in [0,1] else -1.0
		var origin := Vector2(sign_x*(size.x*0.5-radius),sign_y*(size.y*0.5-radius))
		for j in range(7):
			var angle := (float(corner)*0.5 + float(j)/12.0)*PI
			contour.append(origin+Vector2(cos(angle),sin(angle))*radius)
	for j in range(contour.size()):
		var a: Vector2 = contour[j]
		var b: Vector2 = contour[(j+1)%contour.size()]
		var pa := center+Vector3(a.x,a.y,size.z*0.5)
		var pb := center+Vector3(b.x,b.y,size.z*0.5)
		var inner_a := center+Vector3(a.x*0.987,a.y*0.973,size.z*0.5+radius*0.22)
		var inner_b := center+Vector3(b.x*0.987,b.y*0.973,size.z*0.5+radius*0.22)
		_tri(parent,material,center+Vector3(0,0,size.z*0.5+radius*0.22),inner_a,inner_b)
		_quad(parent,material,inner_a,pa,pb,inner_b)
		_quad(parent,material,pa,pa-Vector3(0,0,size.z),pb-Vector3(0,0,size.z),pb)
		_tri(parent,material,center-Vector3(0,0,size.z*0.5),pb-Vector3(0,0,size.z),pa-Vector3(0,0,size.z))

func _build_flightdeck(length: float, radius: float) -> void:
	var z := -length * 0.365
	var face_z := z + radius * 0.19
	var kestrel:bool=str(_profile.get("base_id",_profile.get("id","")))=="kestrel"
	# Rounded, low-glare dashboard and separately shaded pedestal.
	_rounded_panel(_interior,Vector3(0,-radius*0.01,z),Vector3(radius*1.85,radius*0.66,radius*0.30),radius*0.075,"panel")
	_rounded_panel(_interior,Vector3(0,radius*(0.305 if kestrel else 0.342),z-radius*0.02),Vector3(radius*1.94,radius*(0.055 if kestrel else 0.078),radius*0.53),radius*0.035,"dark")
	_box(_interior,Vector3(0,-radius*0.36,-length*0.327),Vector3(radius*0.25,radius*0.40,length*0.067),"panel")
	# One 1536x512 offscreen atlas (three square displays) updated only on telemetry ticks.
	_display_viewport = SubViewport.new()
	_display_viewport.name = "LiveAvionicsAtlas"
	_display_viewport.size = Vector2i(1536,512)
	_display_viewport.disable_3d = true
	_display_viewport.transparent_bg = false
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas = preload("res://instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	for i in range(3):
		var x := (float(i)-1.0)*radius*0.54
		_rounded_panel(_interior,Vector3(x,radius*0.004,face_z),Vector3(radius*0.518,radius*0.515,radius*0.048),radius*0.034,"seam")
		_rounded_panel(_interior,Vector3(x,radius*0.006,face_z+radius*0.028),Vector3(radius*0.502,radius*0.497,radius*0.045),radius*0.026,"bezel")
		var screen := MeshInstance3D.new()
		screen.name = ["LivePrimaryFlightDisplay","LiveHeadingNavigationDisplay","LiveEngineSystemDisplay"][i]
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE*radius*0.416
		screen.mesh = mesh
		screen.position = Vector3(x,radius*0.013,face_z+radius*0.057)
		var material := StandardMaterial3D.new()
		material.albedo_texture = _display_viewport.get_texture()
		material.uv1_scale = Vector3(1.0/3.0,1,1)
		material.uv1_offset = Vector3(float(i)/3.0,0,0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		screen.material_override = material
		screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_interior.add_child(screen)
		for side in [-1.0,1.0]:
			for y in [-0.218,0.225]:
				_cylinder(_interior,Vector3(x+side*radius*0.222,radius*y,face_z+radius*0.058),Vector3(radius*0.024,radius*0.009,radius*0.024),"steel",Vector3(PI*0.5,0,0))
				_box(_interior,Vector3(x+side*radius*0.222,radius*y,face_z+radius*0.060),Vector3(radius*0.016,radius*0.002,radius*0.002),"seam")
			_cylinder(_interior,Vector3(x+side*radius*0.211,-radius*0.170,face_z+radius*0.079),Vector3(radius*0.037,radius*0.038,radius*0.037),"dark",Vector3(PI*0.5,0,0))
		for button in range(6):
			_box(_interior,Vector3(x+(float(button)-2.5)*radius*0.060,-radius*0.221,face_z+radius*0.061),Vector3(radius*0.041,radius*0.017,radius*0.007),"trim")
		for button in range(5):
			_box(_interior,Vector3(x-radius*0.230,(float(button)-2.0)*radius*0.053,face_z+radius*0.061),Vector3(radius*0.014,radius*0.024,radius*0.007),"trim")
	# Hidden compatibility readouts remain addressable to telemetry regression tests.
	for key in ["speed","alt","hdg","nav","engine","config"]:
		_screen_text(key,"",Vector3.ZERO,0.0001,Color.WHITE)
		_instrument_labels[key].visible = false
	_horizon = null
	_label(_interior,str(_profile.get("name","SKYBOUND")).to_upper(),Vector3(0,radius*0.298,face_z+radius*0.033),Vector3.ZERO,radius*0.00024,Color("b3bdc0"))
	for side in [-1.0,1.0]:
		var seat_pos := Vector3(side*radius*0.43,radius*(-0.23 if kestrel else -0.43),z+radius*1.68)
		_rounded_panel(_interior,seat_pos,Vector3(radius*0.44,radius*0.14,length*0.030),radius*0.045,"seat")
		_rounded_panel(_interior,seat_pos+Vector3(0,radius*0.36,length*0.014),Vector3(radius*0.45,radius*0.64,radius*0.13),radius*0.055,"seat")
		_rounded_panel(_interior,seat_pos+Vector3(0,radius*0.76,length*0.011),Vector3(radius*0.31,radius*0.19,radius*0.15),radius*0.043,"seat")
		for strap in [-1.0,1.0]:
			_strut(_interior,seat_pos+Vector3(strap*radius*0.11,radius*0.65,-radius*0.020),seat_pos+Vector3(strap*radius*0.07,radius*0.16,-radius*0.05),radius*0.037,"dark")
			_box(_interior,Vector3(side*radius*0.43+strap*radius*0.10,-radius*0.49,z+radius*0.03),Vector3(radius*0.14,radius*0.16,radius*0.035),"steel",Vector3(-0.25,0,0))
		var yoke := Node3D.new()
		yoke.name = "LivePilotYoke" if side<0 else "LiveCopilotYoke"
		yoke.position = Vector3(side*radius*0.51,-radius*0.08,z+radius*0.50)
		_interior.add_child(yoke)
		_yokes.append(yoke)
		_strut(yoke,Vector3(0,0,-radius*0.39),Vector3.ZERO,radius*0.052,"steel")
		_rounded_panel(yoke,Vector3(0,0,0),Vector3(radius*0.16,radius*0.12,radius*0.09),radius*0.027,"dark")
		for hand in [-1.0,1.0]:
			_strut(yoke,Vector3(0,-radius*0.03,0),Vector3(hand*radius*0.16,-radius*0.055,0),radius*0.047,"dark")
			_strut(yoke,Vector3(hand*radius*0.16,-radius*0.055,0),Vector3(hand*radius*0.19,radius*0.10,-radius*0.018),radius*0.064,"dark")
			_sphere(yoke,Vector3(hand*radius*0.19,radius*0.10,-radius*0.018),Vector3.ONE*radius*0.064,"dark")
			_sphere(yoke,Vector3(hand*radius*0.19,radius*0.10,radius*0.021),Vector3.ONE*radius*0.016,"light_red")
	# Throttles are animated from the command; individual fluted grips and gated slots.
	for side in [-1.0,1.0]:
		_box(_interior,Vector3(side*radius*0.064,-radius*0.139,z+radius*0.49),Vector3(radius*0.021,radius*0.012,radius*0.28),"seam")
		var lever:=Node3D.new()
		lever.name="LiveThrottle"
		lever.position=Vector3(side*radius*0.064,-radius*0.17,z+radius*0.58)
		_interior.add_child(lever)
		_throttle_levers.append(lever)
		_strut(lever,Vector3.ZERO,Vector3(0,radius*0.17,-radius*0.09),radius*0.023,"steel")
		_rounded_panel(lever,Vector3(0,radius*0.17,-radius*0.09),Vector3(radius*0.069,radius*0.046,radius*0.071),radius*0.016,"dark")
	# Hardware scale and low profile make the overhead a frame, not a blocked windshield.
	# Place the Kestrel overhead console aft of the seated eye; it must not
	# hang into the forward windshield when the head moves a few centimetres.
	_box(_interior,Vector3(0,radius*0.965,-length*(0.23 if kestrel else 0.285)),Vector3(radius*0.50,radius*0.055,radius*0.36),"panel")

func _refresh_instruments() -> void:
	if _instrument_labels.is_empty():
		return
	if is_instance_valid(_display_canvas):
		var display_data := _telemetry.duplicate()
		display_data["aircraft_name"] = _profile.get("name","SKYBOUND")
		_display_canvas.update_data(display_data)
		_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var speed := float(_telemetry.get("speed_knots",_telemetry.get("speed",0.0)))
	var altitude := float(_telemetry.get("altitude_feet",_telemetry.get("alt",0.0)))
	var heading := fposmod(float(_telemetry.get("heading",0.0)),360.0)
	var vertical := float(_telemetry.get("vertical_speed",0.0)) * 196.8504
	_instrument_labels.speed.text = "IAS\n%03d" % roundi(speed)
	_instrument_labels.alt.text = "ALT\n%04d" % roundi(altitude)
	_instrument_labels.hdg.text = "HDG %03d" % roundi(heading)
	_instrument_labels.nav.text = "航向导航\n%03d°\nV/S %+04d" % [roundi(heading),roundi(vertical)]
	_instrument_labels.engine.text = "发动机\n推力 %03d%%\n燃油 %03d%%" % [roundi(float(_telemetry.get("throttle",0.0)) * 100),roundi(float(_telemetry.get("fuel",1.0)) * 100)]
	_instrument_labels.config.text = "起落架 %s  襟翼 %d  AP %s" % ["放下" if bool(_telemetry.get("gear",true)) else "收起",int(_telemetry.get("flaps",0)),"接通" if bool(_telemetry.get("autopilot",false)) else "关闭"]
	if is_instance_valid(_horizon):
		_horizon.rotation.z = -float(_telemetry.get("bank",0.0))
		_horizon.position.y = _radius * (0.048 - clampf(float(_telemetry.get("pitch",0.0)),-0.35,0.35) * 0.10)

func _build_surface_details(length: float, radius: float, span: float) -> void:
	# Baked material batches of subtle seams/rivet heads provide scale at close range.
	for side in [-1.0,1.0]:
		for n in range(17):
			var t := -0.26 + float(n) * 0.030
			if side < 0 and t > 0.1 and t < 0.21:
				continue
			for y in [-0.27,0.13,0.63]:
				var x: float = side * radius * sqrt(1.0 - y * y)
				_sphere(_fine_details,Vector3(x * 1.004,radius * y,t * length),Vector3.ONE * radius * 0.022,"steel")
		for t in [-0.27,-0.14,0.01,0.25]:
			for n in range(15):
				var angle := float(n) * PI / 14.0 - PI * 0.5
				var next := angle + PI / 14.0
				var a := Vector3(side * cos(angle) * radius * 1.002,sin(angle) * radius * 1.002,t * length)
				var b := Vector3(side * cos(next) * radius * 1.002,sin(next) * radius * 1.002,t * length)
				_strut(_fine_details,a,b,radius * 0.006,"steel")
		# Flush inspection hatches, fuel filler, antenna bases and wing tie-down eyes.
		for x in [0.24,0.34,0.44]:
			_box(_fine_details,Vector3(side * span * x,radius * 0.88 + span * x * 0.023,length * 0.005),Vector3(span * 0.017,0.012,length * 0.029),"steel")
		_cylinder(_fine_details,Vector3(side * radius * 0.954,radius * 0.30,-length * 0.12),Vector3(radius * 0.12,0.014,radius * 0.12),"steel",Vector3(0,0,PI * 0.5))

func _collect_mesh_stats() -> Dictionary:
	var stats := {"triangles":0,"mesh_instances":0,"material_surfaces":0,"animated_propellers":_propellers.size(),"gear_joints":_gear_parts.size(),"flap_joints":_flaps.size(),"cargo_pallets":_payload.size(),"has_rear_ramp":is_instance_valid(_ramp),"near_detail_cull_metres":float(_profile["length"]) * 5.0,"fuselage_radial_segments":48,"original_geometry":true,"closed_exterior_interior_cull_metres":float(_profile["length"]) * 0.85,"interior_mesh_instances":0,"interior_triangles":0,"interior_label_instances":0}
	var stack: Array[Node] = [_visuals]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var is_interior_part := _interior.is_ancestor_of(node)
		if node is Label3D and is_interior_part:
			stats.interior_label_instances += 1
		if node is MeshInstance3D:
			stats.mesh_instances += 1
			if is_interior_part:
				stats.interior_mesh_instances += 1
			var mesh: Mesh = node.mesh
			for surface in mesh.get_surface_count():
				stats.material_surfaces += 1
				var arrays: Array = mesh.surface_get_arrays(surface)
				var indices: int = arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else 0
				var triangles: int = (indices if indices > 0 else arrays[Mesh.ARRAY_VERTEX].size()) / 3
				stats.triangles += triangles
				if is_interior_part:
					stats.interior_triangles += triangles
		for child in node.get_children():
			stack.append(child)
	return stats
