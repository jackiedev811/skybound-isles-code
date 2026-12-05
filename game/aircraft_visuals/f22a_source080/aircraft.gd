extends "res://aircraft_visuals/fighter_source080/aircraft.gd"
## Saved-source F22 surfaces with the unchanged family animation/interaction ABI.
const CONTRACT080 = preload("res://aircraft_visuals/f22a_source080/contract.gd")
const IDENTITY080 = preload("res://aircraft_visuals/f22a_source080/identity.gd")
const NOZZLE_LIMIT := PI / 9.0
const GROUND := -2.10
const COMPONENTS080 := ["fuselage", "wing_left", "wing_right", "tail_horizontal", "tail_vertical", "engine_0", "engine_1", "gear_left", "gear_right", "gear_nose"]
var _stabilators: Array[Node3D] = []
var _rudders_f22: Array[Node3D] = []
var _ailerons_f22: Array[Node3D] = []
var _leading_f22: Array[Node3D] = []
var _nozzles: Array[Node3D] = []
var _gear_doors: Array[Node3D] = []
var _fuselage_present := true

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return CONTRACT080.geometry_contract(profile)

static func collision_shapes() -> Array[Dictionary]:
	return CONTRACT080.collision_shapes()

func source_configuration080() -> Dictionary:
	return {"aircraft_id": "f22a", "directory": "res://assets/original/f22a_master080/",
		"identity": IDENTITY080.DATA, "contract": CONTRACT080.geometry_contract({}),
		"components": COMPONENTS080}

func _after_build_source080() -> void:
	_fuselage_present = true
	_stabilators.clear()
	_rudders_f22.clear()
	_ailerons_f22.clear()
	_leading_f22.clear()
	_nozzles.clear()
	_gear_doors.clear()
	for side: String in ["left", "right"]:
		_stabilators.append(source080_groups["stabilator_" + side])
		_rudders_f22.append(source080_groups["rudder_" + side])
		_leading_f22.append(source080_groups["leading_" + side])
		_ailerons_f22.append(source080_groups["flaperon_" + side])
		_ailerons_f22.append(source080_groups["aileron_" + side])
		var nozzle: Node3D = source080_groups["nozzle_" + side]
		var index := 0 if side == "left" else 1
		# fighter_exhaust.gd deliberately resolves a direct, exact-name child.
		assert(nozzle.get_parent() == _parts["engine_%d" % index])
		nozzle.name = "PitchVectoringNozzle"
		nozzle.set_meta("axis", Vector3.RIGHT)
		nozzle.set_meta("engine_index", index)
		nozzle.set_meta("max_angle_rad", NOZZLE_LIMIT)
		nozzle.set_meta("exhaust_exit_local", Vector3(0, 0, 1.475))
		_nozzles.append(nozzle)
	for control: Dictionary in source080_manifest.primary_controls:
		var owner: Node3D = source080_groups[str(control.export)]
		owner.set_meta("hinge_axis", MANIFEST080.v3(control.axis_game_xyz).normalized())
	for gear: Dictionary in source080_manifest.gear:
		_parts[str(gear.id)].set_meta("gear_index", int(gear.gear_index))
	for door: Dictionary in source080_manifest.gear_doors:
		var owner: Node3D = source080_groups[str(door.export)]
		owner.set_meta("door_side", float(door.door_side))
		owner.set_meta("gear_index", int(door.gear_index))
		_gear_doors.append(owner)

func _build_displays080() -> void:
	_display_viewport = SubViewport.new()
	_display_viewport.name = "F22LiveAvionics"
	_display_viewport.size = Vector2i(1024, 1024)
	_display_viewport.disable_3d = true
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas = preload("res://aircraft_visuals/f22a_instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	for record: Dictionary in source080_manifest.live_displays:
		var screen := MeshInstance3D.new()
		screen.name = str(record.name)
		var quad := QuadMesh.new()
		quad.size = Vector2(float(record.size_m[0]), float(record.size_m[1]))
		screen.mesh = quad
		screen.position = MANIFEST080.v3(record.position_game_xyz)
		var material := StandardMaterial3D.new()
		material.albedo_texture = _display_viewport.get_texture()
		material.uv1_scale = Vector3(float(record.uv_scale[0]), float(record.uv_scale[1]), 1)
		material.uv1_offset = Vector3(float(record.uv_offset[0]), float(record.uv_offset[1]), 0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		screen.material_override = material
		screen.set_meta("runtime_only_geometry", "live_display")
		screen.set_meta("display_index", int(record.display_index))
		_interior.add_child(screen)

func _animate_source080(_dt: float, spool: float, _gear_down: bool, flaps: int, _nacelle: float) -> void:
	# Shared base resets source-owner rest transforms after Family.animate.
	# No procedural meshes, support points or backend nozzle rates are written.
	var controls: Vector3 = _telemetry.get("control_surfaces", Vector3.ZERO)
	if not controls.is_finite(): controls = Vector3.ZERO
	var extension := float(_telemetry.get("flap_extension", float(flaps)))
	if not is_finite(extension): extension = 0.0
	for control: Dictionary in source080_manifest.primary_controls:
		var owner: Node3D = source080_groups[str(control.export)]
		var angle := 0.0
		match str(control.kind):
			"stabilator": angle = controls.y * float(control.pitch_gain) + controls.x * float(control.roll_gain)
			"rudder": angle = controls.z * float(control.yaw_gain)
			"flaperon", "aileron": angle = extension * float(control.flap_gain) + controls.x * float(control.roll_gain)
			"leading_edge_flap": angle = extension * float(control.flap_gain)
			_: continue
		owner.basis = Basis(MANIFEST080.v3(control.axis_game_xyz).normalized(), angle)
	var nozzle_pitch := float(_telemetry.get("nozzle_pitch_rad", 0.0))
	if not is_finite(nozzle_pitch): nozzle_pitch = 0.0
	for nozzle: Node3D in _nozzles:
		nozzle.rotation.x = clampf(nozzle_pitch, -NOZZLE_LIMIT, NOZZLE_LIMIT)
	for door: Node3D in _gear_doors:
		door.rotation.z = float(door.get_meta("door_side")) * 1.32 * sin(_gear_fraction * PI * 0.5)
	var compressions: Dictionary = _telemetry.get("wheel_compressions_by_id", {})
	var steering: Dictionary = _telemetry.get("wheel_steering_by_id", {})
	for leg: Node3D in _gear:
		var origin: Vector3 = leg.get_meta("gear_origin")
		var index: int = leg.get_meta("gear_index")
		var compression := clampf(float(compressions.get(str(leg.name), 0.0)), 0.0, 0.24)
		leg.position = origin + Vector3(0, (1.0 - _gear_fraction) * 0.32 + compression * _gear_fraction, 0)
		if index == 2: leg.rotation.y = float(steering.get("gear_nose", 0.0)) * _gear_fraction
		leg.rotation.x = (1.0 - _gear_fraction) * (-PI * 0.47 if index == 2 else PI * 0.47)
	if is_instance_valid(_stick): _stick.rotation = Vector3(controls.y * 0.22, 0, -controls.x * 0.25)
	if is_instance_valid(_collective):
		_collective.rotation.x = -float(_telemetry.get("collective", 0.0)) * 0.50
		_collective.position.z = -5.97 + float(_telemetry.get("throttle", spool)) * 0.22

func update_component_damage(states: Dictionary) -> void:
	var gear_bases: Array[Basis] = []
	for node: Node3D in _gear: gear_bases.append(node.basis)
	super.update_component_damage(states)
	for i in _gear.size():
		var state: Dictionary = states.get(str(_gear[i].name), {})
		if float(state.get("deformation", 0)) == 0: _gear[i].basis = gear_bases[i]
	if states.has("fuselage"):
		var state: Dictionary = states.fuselage
		_fuselage_present = not bool(state.get("detached", false)) and float(state.get("health", 1)) > 0
		_interior.visible = _fuselage_present
		_glazing.visible = _fuselage_present and _mode == "exterior"
		_details.visible = _fuselage_present

func update_damage(health: Dictionary) -> void:
	super.update_damage(health)
	_fuselage_present = float(health.get("fuselage", 1)) > 0.02
	_interior.visible = _fuselage_present
	_glazing.visible = _fuselage_present and _mode == "exterior"
	_details.visible = _fuselage_present

func set_view_mode(mode: String) -> void:
	super.set_view_mode(mode)
	if is_instance_valid(_interior): _interior.visible = _fuselage_present
	if is_instance_valid(_glazing): _glazing.visible = _fuselage_present and mode == "exterior"

func set_visual_distance(distance: float) -> void:
	super.set_visual_distance(distance)
	if not _fuselage_present:
		_interior.visible = false
		_details.visible = false

func cockpit_transform() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-0.13, 0, 0)), _eye)

func cabin_bounds() -> AABB:
	return AABB(_eye - Vector3(0.08, 0.04, 0.08), Vector3(0.16, 0.08, 0.16))

func cabin_entry() -> Vector3:
	return _eye

func door_exit() -> Vector3:
	return Vector3(-1.80, GROUND + 1.65, -5.75)

func get_geometry_stats() -> Dictionary:
	var result := super.get_geometry_stats()
	result["engine_nozzle_count"] = _nozzles.size()
	result["gear_door_count"] = _gear_doors.size()
	return result
