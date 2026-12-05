extends "res://aircraft_visuals/fighter_source080/aircraft.gd"
## Su27 source geometry is already in effective game coordinates. Only the live
## display retains the legacy panel transform; source meshes never inherit it.
const CONTRACT080 = preload("res://aircraft_visuals/su27s_source080/contract.gd")
const IDENTITY080 = preload("res://aircraft_visuals/su27s_source080/identity.gd")
const COMPONENTS080 := ["fuselage", "engine_0", "engine_1", "wing_left", "wing_right", "tail_horizontal", "tail_vertical", "gear_left", "gear_right", "gear_nose"]
var _display_panel_su080: Node3D

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return CONTRACT080.geometry_contract(profile)

static func collision_shapes() -> Array[Dictionary]:
	return CONTRACT080.collision_shapes()

func source_configuration080() -> Dictionary:
	return {"aircraft_id": "su27s", "directory": "res://assets/original/su27s_master080/",
		"identity": IDENTITY080.DATA, "contract": CONTRACT080.geometry_contract({}),
		"components": COMPONENTS080, "material_prefix": "SU27_"}

func _build_displays080() -> void:
	_display_panel_su080 = Node3D.new()
	_display_panel_su080.name = "Su27LiveInstrumentPanel"
	_display_panel_su080.scale = Vector3(.80, 1, 1)
	_display_panel_su080.position = Vector3(0, -.17, .22)
	_display_panel_su080.set_meta("legacy_display_mapping_applied_once", true)
	_interior.add_child(_display_panel_su080)
	_display_viewport = SubViewport.new()
	_display_viewport.name = "Su27LiveAvionics"
	_display_viewport.size = Vector2i(512, 512)
	_display_viewport.disable_3d = true
	_display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_display_panel_su080.add_child(_display_viewport)
	_display_canvas = preload("res://aircraft_visuals/family_instrument_display.gd").new()
	_display_viewport.add_child(_display_canvas)
	var display := MeshInstance3D.new()
	display.name = "LiveSu27GameDisplay"
	var quad := QuadMesh.new()
	quad.size = Vector2(.27, .22)
	display.mesh = quad
	display.position = Vector3(0, .83, -6.465)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _display_viewport.get_texture()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	display.material_override = material
	display.set_meta("runtime_only_geometry", "live_display")
	_display_panel_su080.add_child(display)

func _animate_source080(_dt: float, spool: float, _gear_down: bool, flaps: int, _nacelle: float) -> void:
	# Family supplies rigid gear translation and the >.12s UPDATE_ONCE canvas
	# lifecycle. The shared rest reset follows Family, so restore its original
	# stick and collective rotations below along with the Su27 control motions.
	var controls: Vector3 = _telemetry.get("control_surfaces", Vector3.ZERO)
	var extension := float(_telemetry.get("flap_extension", float(flaps)))
	for side: float in [-1.0, 1.0]:
		var suffix := "left" if side < 0 else "right"
		var tail: Node3D = source080_groups["tailplane_" + suffix]
		var rudder: Node3D = source080_groups["rudder_" + suffix]
		var flaperon: Node3D = source080_groups["flaperon_" + suffix]
		tail.rotation.x = -controls.y * .28 - controls.x * side * .10
		rudder.rotation.y = controls.z * .27
		flaperon.rotation.x = extension * .14 - controls.x * side * .12
	for id: String in ["gear_left", "gear_right", "gear_nose"]:
		var angle := (-1.27 if id == "gear_nose" else -2.70) * smoothstep(0, .45, _gear_fraction)
		for index in 2:
			var door: Node3D = source080_groups[id + "_door_" + str(index)]
			door.rotation.z = angle
	if is_instance_valid(_stick):
		_stick.rotation = Vector3(controls.y * .22, 0, -controls.x * .25)
	if is_instance_valid(_collective):
		_collective.rotation.x = -float(_telemetry.get("collective", 0.0)) * .50
		_collective.position.z = -5.91 + float(_telemetry.get("throttle", spool)) * .29
	# Original Su27 analog needles are static source geometry. Neither legacy
	# Su27.animate nor Family.animate drives them, so no new dial motion is added.

func cockpit_transform() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-.13, 0, 0)), _eye)

func cabin_bounds() -> AABB:
	return AABB(_eye - Vector3(.08, .04, .08), Vector3(.16, .08, .16))

func cabin_entry() -> Vector3:
	return _eye

func door_exit() -> Vector3:
	return Vector3(-1.55, -.45, -5.82)
