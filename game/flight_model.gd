class_name FlightModel
extends RefCounted
## Reduced-order rigid-body simulation for fictional aircraft, not a training device.
## SI units, world +Y up, aircraft -Z forward. See docs/FLIGHT_PHYSICS.md.
const WheelSupports = preload("res://wheel_support.gd")
const Gear161 = preload("res://gear_pose161.gd")
const Gear165 = preload("res://gear_pose165.gd")
const Skid170 = preload("res://bell_skid_pose170.gd")
var _wheel_support:Dictionary={}
var skid_force_sample170: Dictionary = {}
var wheel_steering:Array[float]=[0.0,0.0,0.0]
const FloatCurve = preload("res://float_hydrostatics.gd")
var _float_curve = FloatCurve.new()
var float_draft_m := 0.0
var float_body_clearance_m := 0.0
var float_displaced_volume_m3 := 0.0
const G := 9.80665
const RHO0 := 1.225
const MAX_STEP := 1.0 / 120.0
var profile: Dictionary = {}
var position := Vector3.ZERO
var velocity := Vector3.ZERO # Ground-relative inertial velocity; wind is NOT added twice.
var heading := 0.0
var pitch := 0.0
var bank := 0.0
var speed := 0.0 # True airspeed, retained legacy API.
var vertical_speed := 0.0 # Ground-relative vertical speed.
var throttle := 0.0
var fuel := 1.0
var payload_fraction := 0.0
var payload_mass_kg := -1.0 # Negative: derive from fraction * profile.cargo.
var flaps := 1
var cargo_door_open := false
var gear_down:bool=true:
	set(value):
		gear_down=true if _fixed_gear_profile() else value
var brakes := false
var grounded := true
var crashed := false
var crash_reason := ""
var has_flown := false
var assist := true
var vtol_blend := 0.0 # Pilot's target; nacelles slew rather than teleport.
var nacelle_blend := 0.0
var distance_flown := 0.0
var flight_seconds := 0.0
var touchdown_count := 0
var last_touchdown_rate := 0.0
var wind := Vector3.ZERO
var turbulence := 0.0
var engines_running := true
var engine_spool := 0.0
var engine_spools: Array[float] = []
var engine_enabled: Array[bool] = []
var engine_health: Array[float] = []
var differential_thrust := 0.0 # Positive increases left group / decreases right.
var trim := 0.0
var component_health := {"engine": 1.0, "wing": 1.0, "gear": 1.0, "control": 1.0}
var autopilot_enabled := false
var target_altitude := 0.0
var target_heading := 0.0
var angle_of_attack := 0.0
var sideslip := 0.0
var flight_path_angle := 0.0
var air_density := RHO0
var indicated_airspeed := 0.0
var load_factor := 0.0
var lift_force := 0.0
var drag_force := 0.0
var thrust_force := 0.0
var dynamic_pressure := 0.0
var lift_coefficient := 0.0
var drag_coefficient := 0.0
var stalled := false
var ground_effect := 1.0
var mass_kg := 0.0
var stall_margin := 1.0
var _clock := 0.0
var _pitch_rate := 0.0
var _roll_rate := 0.0
var _yaw_rate := 0.0
# Body frame: +X right, +Y up, -Z forward. Positive local X pitches up;
# positive Y yaws left; positive Z rolls left. Moments use that convention.
var orientation := Quaternion.IDENTITY
var angular_velocity := Vector3.ZERO
var control_surfaces := Vector3.ZERO # Normalized right aileron / up elevator / right rudder.
var gear_extension:float=1.0:
	set(value):
		gear_extension=1.0 if _fixed_gear_profile() else value
var flap_extension := 1.0
var brake_amount := 0.0
var separation := 0.0
var specific_force := Vector3.ZERO # Non-gravitational acceleration, body axes, m/s².
var wheel_loads: Array[float] = [0.0, 0.0, 0.0]
var wheel_compressions: Array[float] = [0.0, 0.0, 0.0]
var touchdown_impulse := 0.0 # Peak recent normal acceleration in g, decays for feedback.
var ground_contact_strength := 0.0
var _reported_angles := Vector3.ZERO
var _contact_elapsed := 0.0
var _airborne_elapsed := 0.0
var _last_surface := 0.0
var _has_contacted := false
var _reported_speed := 0.0
var _reported_vs := 0.0
var _last_air := Vector3.ZERO
var _last_force := Vector3.ZERO
var _overstress_seconds := 0.0
var _damage_effects: Dictionary = {}
var _engine_yaw_arms: Array[float] = []
var external_collision_detection := false
var _temperature_deviation := 0.0
var _surface_friction := 1.0
var _surface_roughness := 0.0

func _fixed_gear_profile()->bool:
	if bool(profile.get("fixed_gear",false)):return true
	var schema:Variant=profile.get("control_schema",{})
	return schema is Dictionary and schema.has("retractable_gear") and not bool(schema.retractable_gear)

func configure(data: Dictionary, spawn: Vector3, start_heading: float = 0.0) -> void:
	profile = data.duplicate(true)
	skid_force_sample170.clear()
	_wheel_support=WheelSupports.resolve(profile)
	_float_curve=FloatCurve.new()
	_float_curve.configure(profile.get("float_hull",{}))
	float_draft_m=0.0;float_body_clearance_m=0.0;float_displaced_volume_m3=0.0
	_damage_effects.clear()
	_temperature_deviation=0.0
	_surface_friction=1.0
	_surface_roughness=0.0
	# Existing profiles supply full-fuel/no-payload reference mass and clean 1g Vs.
	profile["cl_max"] = float(profile.get("cl_max", 1.8))
	profile["wing_area"] = float(profile.get("wing_area", 2.0 * float(profile.mass) * G / (RHO0 * pow(float(profile.stall_speed), 2.0) * float(profile.cl_max))))
	profile["fuel_capacity_kg"] = float(profile.get("fuel_capacity_kg", float(profile.mass) * 0.12))
	profile["fuel_endurance_s"] = float(profile.get("fuel_endurance_s", 7200.0))
	profile["gear_track"] = float(profile.get("gear_track", float(profile.wingspan) * 0.11))
	profile["gear_main_z"] = float(profile.get("gear_main_z", float(profile.length) * 0.055))
	profile["gear_nose_z"] = float(profile.get("gear_nose_z", -float(profile.length) * 0.29))
	profile["engine_count"] = int(profile.get("engine_count", 4 if str(profile.get("base_id", profile.id)) in ["atlas", "mammoth"] else 2))
	position = spawn
	velocity = Vector3.ZERO
	heading = start_heading
	pitch = 0.0
	bank = 0.0
	speed = 0.0
	vertical_speed = 0.0
	throttle = 0.0
	fuel = 1.0
	payload_fraction = 0.0
	payload_mass_kg = -1.0
	flaps = 1
	cargo_door_open = false
	gear_down = true
	brakes = false
	grounded = true
	crashed = false
	crash_reason = ""
	has_flown = false
	vtol_blend = clampf(float(profile.get("parked_nacelle_blend",0.0)),0.0,1.0) if bool(profile.get("vtol",false)) else 0.0
	nacelle_blend = vtol_blend
	distance_flown = 0.0
	flight_seconds = 0.0
	touchdown_count = 0
	last_touchdown_rate = 0.0
	engines_running = true
	engine_spool = 0.0
	engine_spools.clear()
	engine_enabled.clear()
	engine_health.clear()
	for _i in int(profile.engine_count):
		engine_spools.append(0.0)
		engine_enabled.append(true)
		engine_health.append(1.0)
	_engine_yaw_arms.clear()
	for i in engine_spools.size():
		var arm := float(profile.wingspan)*0.22*(1.0 if i<engine_spools.size()/2 else -1.0) if engine_spools.size()>1 else 0.0
		for part:Dictionary in profile.get("collision_components",[]):
			if str(part.get("id",""))=="engine_%d"%i:
				arm=-Vector3(part.get("center",part.get("a",Vector3.ZERO))).x
		_engine_yaw_arms.append(arm)
	differential_thrust = 0.0
	trim = 0.0
	component_health = {"engine": 1.0, "wing": 1.0, "gear": 1.0, "control": 1.0}
	autopilot_enabled = false
	target_altitude = spawn.y
	target_heading = heading
	angle_of_attack = 0.0
	sideslip = 0.0
	flight_path_angle = 0.0
	air_density = density_at(spawn.y)
	indicated_airspeed = 0.0
	load_factor = 0.0
	lift_force = 0.0
	drag_force = 0.0
	thrust_force = 0.0
	dynamic_pressure = 0.0
	lift_coefficient = 0.0
	drag_coefficient = 0.0
	stalled = false
	ground_effect = 1.0
	mass_kg = current_mass()
	stall_margin = 1.0
	_clock = 0.0
	_pitch_rate = 0.0
	_roll_rate = 0.0
	_yaw_rate = 0.0
	_reported_speed = 0.0
	_reported_vs = 0.0
	_overstress_seconds = 0.0
	_last_air = Vector3.ZERO
	_last_force = Vector3.ZERO
	orientation = Quaternion(Vector3.UP, heading)
	angular_velocity = Vector3.ZERO
	control_surfaces = Vector3.ZERO
	gear_extension = 1.0
	flap_extension = 1.0
	brake_amount = 0.0
	separation = 0.0
	specific_force = Vector3.ZERO
	var wheel_count:int=_wheel_support.points.size() if _wheel_support.get("valid",false) and _wheel_support.get("declared",false) else 3
	wheel_loads.resize(wheel_count);wheel_loads.fill(0.0)
	wheel_compressions.resize(wheel_count);wheel_compressions.fill(0.0)
	wheel_steering.resize(wheel_count);wheel_steering.fill(0.0)
	if not _wheel_support.get("valid",false):crash(str(_wheel_support.get("error","Invalid wheel support")))
	touchdown_impulse = 0.0
	ground_contact_strength = 0.0
	_reported_angles = Vector3(pitch, heading, -bank)
	_contact_elapsed = 0.0
	_airborne_elapsed = 0.0
	_has_contacted = false

func step(dt: float, controls: Vector3, world: Object) -> void:
	if crashed or profile.is_empty() or dt <= 0.0 or not is_finite(dt):
		return
	_sample_environment(world)
	# Accept legacy scenario attitude seeding at the API boundary, never inside dynamics.
	var input_angles := Vector3(pitch, heading, -bank)
	if input_angles.distance_squared_to(_reported_angles) > 1e-12:
		orientation = Basis.from_euler(input_angles).get_rotation_quaternion().normalized()
	# Legacy missions/tests may seed speed and vertical_speed directly after configure.
	if absf(speed - _reported_speed) > 0.0001 or absf(vertical_speed - _reported_vs) > 0.0001:
		var air_vy := vertical_speed - wind.y
		velocity = _horizontal_forward() * sqrt(maxf(0.0, speed * speed - air_vy * air_vy)) + wind
		velocity.y = vertical_speed
	if not controls.is_finite():
		controls = Vector3.ZERO
	controls = controls.clamp(Vector3(-1, -1, -1), Vector3(1, 1, 1))
	if autopilot_enabled and controls.length() > 0.15:
		autopilot_enabled = false
	# Bound integration interval but consume the entire supplied duration (up to 2 s).
	# A longer pause is a pause, not a fictitious multi-minute physics catch-up.
	var count := maxi(1, int(ceil(minf(dt, 2.0) / MAX_STEP)))
	var h := minf(dt, 2.0) / float(count)
	for _i in count:
		_substep(h, controls, world)
		if crashed:
			break
	_reported_speed = speed
	_reported_vs = vertical_speed

func _substep(dt: float, controls: Vector3, world: Object) -> void:
	_clock += dt
	var old_position := position
	var old_grounded := grounded
	var surface: float = _support_height(world,position)
	var water: bool = world.water_at(position)
	mass_kg = current_mass()
	air_density = density_at(position.y)
	var gust := Vector3(sin(_clock * 1.73) * 2.0, sin(_clock * 1.17) * 0.8, cos(_clock * 0.83)) * turbulence
	var air := velocity - wind - gust
	speed = air.length()
	indicated_airspeed = speed * sqrt(air_density / RHO0)
	flight_path_angle = atan2(air.y, maxf(Vector2(air.x, air.z).length(), 0.01))
	dynamic_pressure = 0.5 * air_density * speed * speed
	var basis := Basis(orientation)
	var forward := -basis.z
	var right := basis.x
	var up := basis.y
	var axial := air.dot(forward)
	angle_of_attack = atan2(-air.dot(up), axial) if speed > 0.5 else 0.0
	sideslip = asin(clampf(air.dot(right) / maxf(speed, 0.01), -1.0, 1.0)) if speed > 0.5 else 0.0
	if autopilot_enabled:
		controls = _autopilot_controls()
	gear_extension = move_toward(gear_extension, 1.0 if gear_down else 0.0, dt * 0.42)
	flap_extension = move_toward(flap_extension, float(clampi(flaps, 0, 3)), dt * 0.55)
	brake_amount = move_toward(brake_amount, 1.0 if brakes else 0.0, dt * 4.0)
	nacelle_blend = move_toward(nacelle_blend, clampf(vtol_blend, 0.0, 1.0) if profile.vtol else 0.0, dt * 0.30)
	var engine_data := _update_engines(dt, speed)
	thrust_force = engine_data.x
	var thrust_dir := (forward * cos(nacelle_blend * PI * 0.5) + up * sin(nacelle_blend * PI * 0.5)).normalized()
	var wing_height := maxf(0.2, position.y - surface + float(profile.length) * 0.045)
	var hg := 16.0 * wing_height / float(profile.wingspan)
	ground_effect = clampf(hg * hg / (1.0 + hg * hg), 0.2, 1.0)
	var aero := aerodynamic_coefficients(angle_of_attack, sideslip, ground_effect)
	lift_coefficient = aero.x
	drag_coefficient = aero.y
	var wing_ratio := lerpf(1.0, 0.16, nacelle_blend)
	lift_force = dynamic_pressure * float(profile.wing_area) * lift_coefficient * wing_ratio
	drag_force = dynamic_pressure * float(profile.wing_area) * drag_coefficient
	var air_dir := air / maxf(speed, 0.001)
	var lift_dir := (up - air_dir * up.dot(air_dir)).normalized()
	var lift := lift_dir * lift_force
	var drag := -air_dir * drag_force
	var side_force := right * (-sideslip * 0.65 - control_surfaces.z * 0.10 * float(component_health.control) * float(_damage_effects.get("tail_vertical",1.0))) * dynamic_pressure * float(profile.wing_area)
	var rotor_damping := -air * mass_kg * nacelle_blend * 0.18
	var thrust := _propulsion_force(thrust_dir,thrust_force)
	var non_gravity := lift + drag + side_force + thrust + rotor_damping
	var force := non_gravity + Vector3.DOWN * mass_kg * G
	load_factor = (lift + thrust).dot(up) / (mass_kg * G)
	stall_margin = 1.0 - absf(angle_of_attack - zero_lift_angle()) / maxf(0.01, critical_angle() - zero_lift_angle())
	stalled = absf(angle_of_attack - zero_lift_angle()) > critical_angle() - zero_lift_angle() and speed > 4.0 and nacelle_blend < 0.75
	separation = smoothstep(critical_angle() * 0.90, critical_angle() + 0.24, absf(angle_of_attack))
	_update_surfaces(dt, controls)
	var moment := _aerodynamic_moment(engine_data.y)
	var ground := _ground_forces(dt, controls, world, force, water)
	if crashed:
		return
	force += ground[0]
	non_gravity += ground[0]
	moment += basis.transposed() * ground[1]
	specific_force = basis.transposed() * non_gravity / mass_kg
	_last_air = air
	_last_force = force
	var inertia := _inertia()
	var momentum := angular_velocity * inertia
	var angular_accel := (moment - angular_velocity.cross(momentum)) / inertia
	angular_velocity += angular_accel * dt
	if not angular_velocity.is_finite() or not force.is_finite():
		crash("Simulation state invalid")
		return
	var angular_distance := angular_velocity.length() * dt
	if angular_distance > 0.0:
		orientation = (orientation * Quaternion(angular_velocity.normalized(), angular_distance)).normalized()
	_export_attitude()
	velocity += force / mass_kg * dt
	position += velocity * dt
	if not grounded:
		flight_seconds += dt
		_airborne_elapsed += dt
		if (_has_contacted and velocity.y > 0.0) or position.y > surface + float(profile.gear_height) + 0.25:
			has_flown = true
	else:
		if not old_grounded and _airborne_elapsed > 0.30:
			touchdown_count += 1
			last_touchdown_rate = minf(0.0, _last_contact_sink)
			autopilot_enabled = false
		_airborne_elapsed = 0.0
	var new_surface: float = _support_height(world,position)
	if not external_collision_detection:
		_check_airframe_contact(world, new_surface)
	if crashed:
		return
	# Airframe/terrain penetration is distinct from normal compliant wheel contact.
	if not external_collision_detection and position.y < new_surface + float(profile.gear_height) * 0.40:
		crash("Terrain strike")
	elif water and not bool(profile.floatplane) and position.y < new_surface + float(profile.gear_height):
		crash("Water impact • try a runway approach")
	elif not external_collision_detection and not water and gear_extension < 0.85 and position.y < new_surface + float(profile.gear_height) * 0.85:
		crash("Gear-up landing • lower gear before touchdown")
	elif water and bool(profile.floatplane) and gear_extension > 0.15 and position.y < new_surface + float(profile.gear_height):
		crash("Retract the amphibian's wheels before a water landing")
	if not grounded:
		var excess := maxf(0.0, absf(load_factor) - float(profile.get("limit_load", 3.8)))
		var overspeed := maxf(0.0, speed / float(profile.max_speed) - 1.15)
		_overstress_seconds += (excess * 0.12 + overspeed * 0.3) * dt
		if excess > 0.0 or overspeed > 0.0:
			apply_damage("wing", (excess * 0.004 + overspeed * 0.015) * dt)
	vertical_speed = velocity.y
	speed = (velocity - wind - gust).length()
	indicated_airspeed = speed * sqrt(air_density / RHO0)
	distance_flown += old_position.distance_to(position)

func _check_airframe_contact(world: Object, local_surface: float) -> void:
	# Sparse geometry probes for wings/tail/nose, not a universal attitude threshold.
	# They run only near terrain; normal wheel compression remains the support model.
	var span: float = profile.wingspan
	var length: float = profile.length
	if position.y - local_surface > span * 0.52 + float(profile.gear_height):
		return
	var family: String = str(profile.get("base_id", profile.id))
	var radius := float(profile.get("fuselage_radius", 1.43 if family == "atlas" else 1.85 if family == "mammoth" else length * 0.049))
	var basis := Basis(orientation)
	var probes: Array[Vector3] = [Vector3(-span*0.47,radius*0.88+span*0.011,0),Vector3(span*0.47,radius*0.88+span*0.011,0),Vector3(0,-radius*0.48,length*0.42),Vector3(0,-radius*0.30,-length*0.44)]
	for i in probes.size():
		var point := position + basis * (probes[i]+Vector3(profile.get("airframe_datum_offset",Vector3.ZERO)))
		var terrain: float = world.height_at(point.x,point.z)
		if point.y < terrain - 0.04:
			crash("Terrain strike" if terrain - point.y > float(profile.gear_height) else "Wing strike • level the wings before touchdown" if i < 2 else "Airframe strike • reduce pitch before touchdown")
			return

func _export_attitude() -> void:
	var euler := Basis(orientation).get_euler()
	pitch = euler.x
	heading = euler.y
	bank = -euler.z
	_pitch_rate = angular_velocity.x
	_roll_rate = -angular_velocity.z
	_yaw_rate = angular_velocity.y
	_reported_angles = Vector3(pitch, heading, -bank)

func _inertia() -> Vector3:
	# Fictional mass-distribution estimates, not type-specific measured inertias.
	# Central cargo also contributes to inertia; optional authored values override reference.
	var mass_ratio := current_mass() / float(profile.mass)
	var span: float = profile.wingspan
	var length: float = profile.length
	return Vector3(float(profile.get("inertia_pitch", float(profile.mass) * length * length * 0.055)), float(profile.get("inertia_yaw", float(profile.mass) * (span * span + length * length) * 0.050)), float(profile.get("inertia_roll", float(profile.mass) * span * span * 0.026))) * mass_ratio

func _update_surfaces(dt: float, controls: Vector3) -> void:
	var command := controls
	if assist and not grounded:
		# Smooth, bounded outer-loop aid: it commands the same surfaces as the pilot.
		var neutral_weight := 1.0 - smoothstep(0.0, 0.22, absf(controls.x))
		if not autopilot_enabled:
			command.x += clampf(-bank * 0.30 + angular_velocity.z * 0.10, -0.30, 0.30) * neutral_weight
		command.z += clampf(sideslip * 1.8 + angular_velocity.y * 0.28, -0.40, 0.40) * (1.0 - absf(controls.z))
		if bool(profile.vtol) and nacelle_blend > 0.70 and not autopilot_enabled:
			command.y += clampf(-pitch * 1.1, -0.65, 0.65) * nacelle_blend * (1.0 - absf(controls.y))
		if angle_of_attack > critical_angle() * 0.84 and nacelle_blend < 0.65:
			command.y -= clampf((angle_of_attack - critical_angle() * 0.84) * 3.0, 0.0, 0.65)
	command = command.clamp(Vector3(-1,-1,-1), Vector3.ONE)
	var travel := float(profile.get("surface_travel_rate", 3.5)) * dt
	control_surfaces = Vector3(move_toward(control_surfaces.x, command.x, travel), move_toward(control_surfaces.y, command.y, travel), move_toward(control_surfaces.z, command.z, travel))

func _propulsion_force(direction:Vector3,amount:float)->Vector3:
	return direction*amount

func _pitch_control_health()->float:
	var components:Variant=profile.get("pitch_control_components",[])
	if not components is Array or components.is_empty():return float(_damage_effects.get("tail_horizontal",1.0))
	var total:=0.0
	for id:Variant in components:total+=clampf(float(_damage_effects.get(str(id),1.0)),0,1)
	return total/float(components.size())

func _aerodynamic_moment(engine_difference: float) -> Vector3:
	var span: float = profile.wingspan
	var chord: float = float(profile.get("mean_chord", float(profile.wing_area) / span))
	var q_area := dynamic_pressure * float(profile.wing_area) * lerpf(1.0, 0.10, nacelle_blend)
	var rate_scale := 0.5 / maxf(speed, 1.0)
	var pitch_hat := angular_velocity.x * chord * rate_scale
	var yaw_hat := angular_velocity.y * span * rate_scale
	var roll_hat := angular_velocity.z * span * rate_scale
	var healthy: float = component_health.control
	var aileron_effect := lerpf(1.0, 0.12, separation) * healthy * (float(_damage_effects.get("wing_left",1.0))+float(_damage_effects.get("wing_right",1.0)))*0.5
	var elevator_effect := lerpf(1.0, 0.48, separation) * healthy * _pitch_control_health()
	var roll_coeff := -float(profile.get("cl_aileron", 0.065)) * control_surfaces.x * aileron_effect + 0.08 * sideslip - 0.65 * roll_hat
	var trim_alpha := 0.075 + trim * 0.12 - flap_extension * 0.012
	var tail_h := _pitch_control_health()
	var tail_v := float(_damage_effects.get("tail_vertical",1.0))
	var pitch_coeff := -0.72 * (angle_of_attack - trim_alpha) * tail_h + float(profile.get("cm_elevator", 0.22)) * control_surfaces.y * elevator_effect - 18.0 * pitch_hat * (0.15+0.85*tail_h)
	# Separation shifts the pressure distribution toward a recoverable nose-down tendency.
	pitch_coeff -= separation * 0.045 * signf(angle_of_attack)
	var yaw_coeff := -0.10 * sideslip * tail_v - 0.22 * yaw_hat * (0.15+0.85*tail_v) - 0.050 * control_surfaces.z * healthy * float(_damage_effects.get("tail_vertical",1.0)) + 0.010 * control_surfaces.x * aileron_effect
	var moment := Vector3(q_area * chord * pitch_coeff, q_area * span * yaw_coeff, q_area * span * roll_coeff)
	var left_wing := float(_damage_effects.get("wing_left",1.0))
	var right_wing := float(_damage_effects.get("wing_right",1.0))
	moment.z += lift_force * (right_wing-left_wing) / maxf(.01,left_wing+right_wing) * span * .22
	moment.y -= engine_difference * span * 0.22
	if bool(profile.vtol):
		# Rotor differential authority is explicit and disappears with engine output.
		var rotor_scale := thrust_force * span * 0.065 * nacelle_blend
		moment += rotor_scale * Vector3(control_surfaces.y - angular_velocity.x * 0.75, -control_surfaces.z - angular_velocity.y * 0.7, -control_surfaces.x - angular_velocity.z * 0.75)
	return moment

var _last_contact_sink := 0.0
func _ground_forces(dt: float, controls: Vector3, world: Object, external_force: Vector3, water: bool) -> Array[Vector3]:
	if Skid170.active(profile): skid_force_sample170.clear()
	if water and bool(profile.get("floatplane",false)) and _float_curve.valid:
		return _float_water_forces(dt,controls,world)
	var total_force := Vector3.ZERO
	var total_moment := Vector3.ZERO
	var basis := Basis(orientation)
	var world_omega := basis * angular_velocity
	var height: float = profile.gear_height
	var track: float = profile.gear_track
	var points: Array[Vector3] = [Vector3(-track,-height,float(profile.gear_main_z)),Vector3(track,-height,float(profile.gear_main_z)),Vector3(0,-height,float(profile.gear_nose_z))]
	var nose_fraction := clampf(float(profile.gear_main_z) / maxf(0.1, float(profile.gear_main_z) - float(profile.gear_nose_z)), 0.05, 0.40)
	var fractions: Array[float] = [(1.0-nose_fraction)*0.5,(1.0-nose_fraction)*0.5,nose_fraction]
	var gear_ids:Array[String]=["gear_left","gear_right","gear_nose"]
	var stations:Array=[]
	if _wheel_support.get("declared",false):
		if not _wheel_support.get("valid",false):return [Vector3.ZERO,Vector3.ZERO]
		stations=_wheel_support.points
		points.clear();gear_ids.clear();fractions.assign(_wheel_support.fractions)
		for station:Dictionary in stations:
			points.append(station.position);gear_ids.append(str(station.id))
	var skid_support170: Dictionary = {}
	if Skid170.active(profile) and not water:
		skid_support170 = Skid170.solve_supports(profile,basis,position,func(p:Vector3)->float:return _support_height(world,p))
		skid_force_sample170 = skid_support170.duplicate(true)
		skid_force_sample170.pose_phase = "pre_integration_ground_force"
		skid_force_sample170.evaluation_clock_s = _clock
		skid_force_sample170.dt_s = dt
		skid_force_sample170.body_basis = basis
		skid_force_sample170.body_position = position
		skid_force_sample170.forces_by_id = {}
		for station_id170: String in gear_ids:
			skid_force_sample170.forces_by_id[station_id170] = {"force":Vector3.ZERO,"normal_load":0.0,"health":0.0,"applied":false}
	var contact := false
	var minimum_gap := INF
	var normal_sum := 0.0
	var previous_normal := mass_kg * G * 0.5
	var previous_sum:=0.0
	for load_value:float in wheel_loads:previous_sum+=load_value
	previous_normal=maxf(previous_normal,previous_sum)
	var compliance:=clampf(float(profile.get("ground_compliance_m",0.12)),0.015,0.30)
	var stiffness := float(profile.mass) * G / compliance
	touchdown_impulse = move_toward(touchdown_impulse, 0.0, dt * 4.0)
	for i in points.size():
		wheel_steering[i]=0.0
		wheel_loads[i] = 0.0
		wheel_compressions[i] = 0.0
		var gear_id: String = gear_ids[i]
		var damage_id170: String = str(stations[i].get("damage_id",gear_id)) if Skid170.active(profile) and i<stations.size() else gear_id
		var gear_health := float(_damage_effects.get(damage_id170,1.0))
		if not skid_force_sample170.is_empty(): skid_force_sample170.forces_by_id[gear_id].health = gear_health
		if gear_health <= .05: continue
		var support_local:Vector3=points[i]
		# An explicit source-owned steering pivot moves only that station's contact
		# sampling/force arm. All existing spring, damping and friction formulas stay.
		if not water and i<stations.size() and stations[i].get("pivot") is Vector3 and bool(stations[i].get("steering",false)):
			var station168:Dictionary=stations[i]
			var yaw168:float=-controls.z*float(station168.get("max_steer_angle",0.5))*float(station168.get("steering_sign",-signf(points[i].z)))/(1.0+pow(ground_speed()/12.0,2.0))
			var pivot168:Vector3=station168.pivot
			support_local=pivot168+Basis(Vector3.UP,yaw168)*(support_local-pivot168)
		var offset := basis * support_local
		var point := position + offset
		var terrain: float = _support_height(world,point)
		var gap := point.y - terrain
		# Bell170 source rail rings share the rigid side pose used by meshes/capsules.
		# Geometry travel survives a zero damping-limited force during rebound.
		if not skid_support170.is_empty():
			var skid_contact170: Dictionary = skid_support170.contacts[gear_id]
			point = skid_contact170.point
			offset = skid_contact170.offset
			gap = skid_contact170.gap
			wheel_compressions[i] = float(skid_contact170.world_vertical_travel)
		# Source-owned DHC mechanism changes geometry, never spring/friction coefficients.
		elif Gear165.active(profile) and not water:
			var steer_input := -controls.z*0.50/(1.0+pow(ground_speed()/12.0,2.0)) if gear_id=="gear_nose" else 0.0
			var support165 := Gear165.solve_support(profile.amphibian_rig165,gear_id,steer_input,basis,position,func(p:Vector3)->float:return _support_height(world,p),gear_extension)
			point=support165.point
			offset=support165.offset
			gap=support165.gap
		elif Gear161.active(profile) and not water:
			var data: Dictionary = profile.wheel_rig161
			var source_gear := Gear161.gear_by_id(data,gear_id)
			var steer_input := -controls.z*0.50/(1.0+pow(ground_speed()/12.0,2.0)) if gear_id=="gear_nose" else 0.0
			var cg: Vector3 = profile.get("physics_cg_offset",Vector3.ZERO)
			var neutral := Gear161.solve(data,source_gear,0.0,steer_input,basis)
			point=position+basis*(Vector3(neutral.contact)-cg)
			terrain=_support_height(world,point)
			var travel := maxf(0.0,terrain-point.y)
			var solved: Dictionary = neutral
			for terrain_iteration in 4:
				solved=Gear161.solve(data,source_gear,travel,steer_input,basis)
				point=position+basis*(Vector3(solved.contact)-cg)
				var residual: float = _support_height(world,point)-point.y
				if absf(residual)<0.00001 or (travel==0.0 and residual<0.0) or travel>=float(data.input_safety_range_game_m[1]): break
				travel=maxf(0.0,travel+residual)
			offset=point-position
			gap=-travel if travel>0.0 else point.y-_support_height(world,point)
		minimum_gap = minf(minimum_gap, gap)
		if gap >= 0.0 or (gear_extension < 0.95 and not water):
			continue
		if water and not bool(profile.floatplane):
			continue
		var point_velocity := velocity + world_omega.cross(offset)
		if water and (absf(point_velocity.dot(basis.x)) > 3.0 or point_velocity.y < -5.5):
			crash("Water loop • remove sideways drift before touching down" if absf(point_velocity.dot(basis.x)) > 3.0 else "Hard water landing")
			return [Vector3.ZERO,Vector3.ZERO]
		var compression := -gap
		var k := stiffness * fractions[i] * (0.28 if water else 1.0) * maxf(.10,gear_health)
		# Progressive oleo travel supports braking weight transfer without a soft
		# nose strut collapsing simply because its static load fraction is small.
		var overtravel := maxf(0.0, compression / compliance - 1.0)
		var progressive := 1.0 + 2.5 * overtravel * overtravel if not water else 1.0
		var tangent := 1.0 + 2.5 * overtravel * overtravel + 5.0 * (compression / compliance) * overtravel if not water else 1.0
		var damping := 2.0 * 0.78 * sqrt(k * tangent * mass_kg * fractions[i])
		var normal := clampf(k * compression * progressive - damping * point_velocity.y, 0.0, mass_kg * G * 4.0)
		if normal <= 0.0:
			continue
		if not water and float(component_health.gear) < 0.20:
			crash("Landing gear collapse • repair before flight")
			return [Vector3.ZERO,Vector3.ZERO]
		contact = true
		_has_contacted = true
		if not grounded:
			_last_contact_sink = point_velocity.y
		wheel_loads[i] = normal
		wheel_compressions[i] = compression
		normal_sum += normal
		var steering := controls.z * 0.50 / (1.0 + pow(ground_speed() / 12.0, 2.0)) if i == 2 else 0.0
		var braked:=true
		if not stations.is_empty():
			var station:Dictionary=stations[i]
			steering=controls.z*float(station.get("max_steer_angle",0.5))*float(station.get("steering_sign",-signf(points[i].z)))/(1.0+pow(ground_speed()/12.0,2.0)) if bool(station.get("steering",false)) else 0.0
			braked=bool(station.get("braked",true))
		wheel_steering[i]=-steering # Godot local +Y yaw turns -Z toward -X; physical steering is right-positive.
		var wheel_forward := basis * Vector3(sin(steering), 0.0, -cos(steering))
		wheel_forward.y = 0.0
		wheel_forward = wheel_forward.normalized()
		var wheel_right := wheel_forward.cross(Vector3.UP)
		var along := point_velocity.dot(wheel_forward)
		var across := point_velocity.dot(wheel_right)
		var lateral := -across * mass_kg * fractions[i] * (1.2 if water else 10.0)
		var rolling := normal * (0.018 + _surface_roughness*0.025 + 0.93 * (brake_amount if braked else 0.0) * _surface_friction)
		var friction_share := normal / previous_normal
		var longitudinal := clampf(-along * mass_kg * friction_share / dt - external_force.dot(wheel_forward) * friction_share, -rolling, rolling)
		if water:
			var planing := exp(-pow((absf(along) - 9.0) / 7.5, 2.0))
			longitudinal = -signf(along) * mass_kg * fractions[i] * (0.28 * absf(along) + 1.6 * planing) / (1.0 + absf(along) / 12.0)
		var tire_force := wheel_forward * longitudinal + wheel_right * lateral
		var limit := normal * (0.22 if water else 0.95*_surface_friction)
		if tire_force.length() > limit:
			tire_force = tire_force.normalized() * limit
		var force := Vector3.UP * normal + tire_force
		if not skid_force_sample170.is_empty():
			skid_force_sample170.forces_by_id[gear_id] = {"force":force,"normal_load":normal,"health":gear_health,"applied":true,"offset":offset,"point":point,"compression":compression}
		total_force += force
		total_moment += offset.cross(force)
		if compression > 0.65 or point_velocity.y < -9.0:
			apply_damage("gear", dt * maxf(0.0, compression - 0.45) * 2.0)
	ground_contact_strength = normal_sum / maxf(1.0, mass_kg * G)
	touchdown_impulse = maxf(touchdown_impulse, maxf(0.0, ground_contact_strength - 1.0))
	grounded = contact or (grounded and not has_flown and minimum_gap < 0.25 and velocity.y < 0.2)
	if contact:
		_contact_elapsed += dt
	else:
		_contact_elapsed = 0.0
	return [total_force,total_moment]

func _float_water_forces(dt:float,controls:Vector3,world:Object) -> Array[Vector3]:
	# Hull displacement drives vertical support. Three weighted support groups
	# approximate pitch/roll trim; this is not a CFD/slamming/wave solver.
	var density:float=float(profile.get("water_density_kg_m3",1000.0))
	var equilibrium:Dictionary=_float_curve.equilibrium(mass_kg,density)
	float_body_clearance_m=float(equilibrium.get("body_clearance_m",profile.gear_height))
	var basis:=Basis(orientation)
	var omega:Vector3=basis*angular_velocity
	var main_z:float=float(profile.get("float_support_main_z",profile.gear_main_z))
	var nose_z:float=float(profile.get("float_support_nose_z",profile.gear_nose_z))
	var track:float=float(profile.get("gear_track",1.4))
	var front_fraction:=clampf(main_z/maxf(0.1,main_z-nose_z),0.05,0.40)
	var fractions:Array[float]=[(1.0-front_fraction)*0.5,(1.0-front_fraction)*0.5,front_fraction]
	var horizontal_points:Array[Vector3]=[Vector3(-track,0,main_z),Vector3(track,0,main_z),Vector3(0,0,nose_z)]
	var force:=Vector3.ZERO;var moment:=Vector3.ZERO
	var normal_sum:=0.0;var contact:=false
	float_displaced_volume_m3=0.0
	var waterline:float=_support_height(world,position)-position.y
	float_draft_m=maxf(0.0,waterline-_float_curve.keel_y)
	touchdown_impulse=move_toward(touchdown_impulse,0.0,dt*4.0)
	for i in 3:
		wheel_loads[i]=0.0;wheel_compressions[i]=0.0
		var horizontal:Vector3=basis*horizontal_points[i]
		var sample_position:Vector3=position+horizontal
		if not world.water_at(sample_position):continue
		var y:float=_support_height(world,sample_position)-sample_position.y
		var displaced:Vector2=_float_curve.sample(y)
		if displaced.x<=0.000001:continue
		var health_left:float=float(_damage_effects.get("float_left",1.0))
		var health_right:float=float(_damage_effects.get("float_right",1.0))
		var health:float=health_left if i==0 else health_right if i==1 else (health_left+health_right)*0.5
		var buoyancy:float=density*G*displaced.x*fractions[i]*health
		var offset:Vector3=basis*(horizontal_points[i]+Vector3(0,(_float_curve.keel_y+y)*0.5,0))
		var point_velocity:Vector3=velocity+omega.cross(offset)
		if absf(point_velocity.dot(basis.x))>3.0 or point_velocity.y< -5.5:
			crash("Water loop • remove sideways drift before touching down" if absf(point_velocity.dot(basis.x))>3.0 else "Hard water landing")
			return [Vector3.ZERO,Vector3.ZERO]
		var stiffness:float=density*G*displaced.y*fractions[i]*health
		var damping:float=2.0*0.78*sqrt(maxf(0.0,stiffness*mass_kg*fractions[i]))
		var normal:=clampf(buoyancy-damping*point_velocity.y,0.0,mass_kg*G*4.0*fractions[i])
		float_displaced_volume_m3+=displaced.x*fractions[i]*health
		if normal<=0.0:continue
		contact=true;_has_contacted=true
		if not grounded:_last_contact_sink=point_velocity.y
		wheel_loads[i]=normal;wheel_compressions[i]=maxf(0.0,y-_float_curve.keel_y)
		normal_sum+=normal
		var steering:=controls.z*0.25/(1.0+pow(ground_speed()/8.0,2.0)) if i==2 else 0.0
		var forward:Vector3=basis*Vector3(sin(steering),0,-cos(steering));forward.y=0;forward=forward.normalized()
		var right:Vector3=forward.cross(Vector3.UP)
		var along:float=point_velocity.dot(forward);var across:float=point_velocity.dot(right)
		var planing:=exp(-pow((absf(along)-9.0)/7.5,2.0))
		var longitudinal:float=-signf(along)*mass_kg*fractions[i]*(0.28*absf(along)+1.6*planing)/(1.0+absf(along)/12.0)
		var lateral:float=-across*mass_kg*fractions[i]*1.2
		var drag:Vector3=(forward*longitudinal+right*lateral).limit_length(normal*0.22)
		var point_force:=Vector3.UP*normal+drag
		force+=point_force;moment+=offset.cross(point_force)
	ground_contact_strength=normal_sum/maxf(1.0,mass_kg*G)
	touchdown_impulse=maxf(touchdown_impulse,maxf(0.0,ground_contact_strength-1.0))
	grounded=contact
	_contact_elapsed=_contact_elapsed+dt if contact else 0.0
	return [force,moment]

func _update_engines(dt: float, airspeed: float) -> Vector2:
	var sum := 0.0
	var difference := 0.0
	var burning := 0.0
	for i in engine_spools.size():
		var arm:float=_engine_yaw_arms[i]
		var side:=signf(arm)
		var command := clampf(throttle * (1.0 + side * differential_thrust), 0.0, 1.0)
		var running := engines_running and engine_enabled[i] and fuel > 0.0 and engine_health[i] > 0.01
		if not running:
			command = 0.0
		var tau := 2.2 if command > engine_spools[i] else 1.1
		engine_spools[i] = lerpf(engine_spools[i], command, 1.0 - exp(-dt / tau))
		var output: float = engine_spools[i] * engine_health[i] * float(component_health.engine) if running else 0.0
		sum += output
		difference += output * arm / maxf(.01,float(profile.wingspan)*0.22)
		burning += (0.08 + 0.92 * engine_spools[i]) if running else 0.0
	engine_spool = sum / float(engine_spools.size())
	fuel = maxf(0.0, fuel - burning / float(engine_spools.size()) * dt / float(profile.fuel_endurance_s))
	# Kestrel reference pass: explicit fictional static-thrust calibration, not a POH value.
	var family: String = str(profile.get("base_id", profile.id))
	var reference_thrust := float(profile.mass) * float(profile.thrust) * float(profile.get("thrust_scale", 0.58 if family == "kestrel" else 1.0))
	if profile.vtol:
		reference_thrust = float(profile.mass) * G * 1.65
	var prop_factor := 1.0 / sqrt(1.0 + pow(airspeed / (float(profile.max_speed) * (0.55 if profile.vtol else 0.40)), 2.0))
	var density_factor := pow(air_density / RHO0, 0.70)
	var full_thrust := reference_thrust * prop_factor * density_factor
	return Vector2(full_thrust * sum, full_thrust * difference) / float(engine_spools.size())

func aerodynamic_coefficients(alpha: float, beta: float = 0.0, induced_multiplier: float = 1.0) -> Vector2:
	var cl_max := max_lift_coefficient()
	var slope := lift_curve_slope()
	var effective := alpha - zero_lift_angle()
	var critical := cl_max / slope
	var cl := effective * slope
	var separation := maxf(0.0, absf(effective) - critical)
	if separation > 0.0:
		var post := cl_max * (0.42 + 0.58 * exp(-separation * 8.0))
		cl = signf(effective) * post * maxf(0.0, cos(minf(separation, PI * 0.5)))
	cl *= float(component_health.wing)
	var ar := pow(float(profile.wingspan), 2.0) / float(profile.wing_area)
	var induced := cl * cl / (PI * ar * 0.78) * induced_multiplier
	var parasite := float(_damage_effects.get("extra_drag",0.0)) + float(profile.get("cd0", 0.028)) + flap_extension * 0.012 + 0.014 * gear_extension
	if cargo_door_open:
		parasite += float(profile.get("cargo_door_cd", 0.016))
	parasite += (1.0 - float(component_health.wing)) * 0.18
	var cd := parasite + induced + pow(sin(beta), 2.0) * 0.30 + minf(1.6, 0.8 * (1.0 - exp(-separation * 5.0)) + separation * separation * 2.8)
	return Vector2(cl, cd)

func _support_height(world:Object,point:Vector3)->float:
	return float(world.support_height_at(point)) if world.has_method("support_height_at") else float(world.height_at(point.x,point.z))

func _sample_environment(world:Object)->void:
	if not world.has_method("surface_at"):
		_temperature_deviation=0.0
		_surface_friction=1.0
		_surface_roughness=0.0
		return
	var surface:Dictionary=world.surface_at(position)
	var elevation:=float(surface.get("elevation_m",world.height_at(position.x,position.z)))
	var isa_ground:=maxf(216.65,288.15-.0065*maxf(0.0,elevation))
	_temperature_deviation=clampf(float(surface.get("temperature_c",isa_ground-273.15))+273.15-isa_ground,-60.0,60.0)
	_surface_friction=clampf(float(surface.get("friction",1.0)),.05,1.5)
	_surface_roughness=clampf(float(surface.get("roughness",0.0)),0,1)

func density_at(altitude: float) -> float:
	# ISA troposphere approximation, extended with isothermal decay above 11 km.
	var h := clampf(altitude, -500.0, 11000.0)
	var rho := RHO0 * pow(1.0 - 2.25577e-5 * h, 4.25588)
	if altitude > 11000.0:
		rho *= exp(-(altitude - 11000.0) / 6341.6)
	var isa_temperature:=maxf(216.65,288.15-.0065*maxf(0.0,altitude))
	return maxf(rho*isa_temperature/maxf(180.0,isa_temperature+_temperature_deviation), 0.02)

func current_mass() -> float:
	var cargo := payload_mass_kg if payload_mass_kg >= 0.0 else clampf(payload_fraction, 0.0, 1.5) * float(profile.get("cargo", 0.0))
	return float(profile.get("mass", 4300.0)) - float(profile.get("fuel_capacity_kg", 0.0)) * (1.0 - clampf(fuel, 0.0, 1.0)) + maxf(0.0, cargo)

func lift_curve_slope() -> float:
	return float(profile.get("cl_max", 1.8)) / 0.33

func zero_lift_angle() -> float:
	return -0.05 - flap_extension * 0.18 / lift_curve_slope()

func max_lift_coefficient() -> float:
	return float(profile.get("cl_max", 1.8)) + flap_extension * 0.25

func critical_angle() -> float:
	return zero_lift_angle() + max_lift_coefficient() / lift_curve_slope()

func stall_speed_current(load: float = 1.0) -> float:
	var cl := maxf(0.1, max_lift_coefficient() * float(component_health.wing))
	return sqrt(2.0 * current_mass() * G * maxf(0.1, absf(load)) / (density_at(position.y) * float(profile.wing_area) * cl))

func trim_angle(airspeed: float, load: float = 1.0) -> float:
	var q := 0.5 * density_at(position.y) * maxf(1.0, airspeed * airspeed)
	var cl := current_mass() * G * load / (q * float(profile.wing_area) * maxf(0.1, float(component_health.wing)))
	return zero_lift_angle() + cl / lift_curve_slope()

func trim_for_speed(airspeed: float, load: float = 1.0) -> float:
	return clampf((trim_angle(airspeed, load) - 0.075 + flap_extension * 0.012) / 0.12, -1.0, 1.0)

func hover_throttle() -> float:
	if not bool(profile.get("vtol", false)):
		return 1.0
	var healthy_fraction := 0.0
	for i in engine_health.size():
		if engine_enabled[i] and engines_running and fuel > 0.0:
			healthy_fraction += engine_health[i] / float(engine_health.size())
	var health := maxf(0.05, float(component_health.engine) * healthy_fraction)
	return clampf(current_mass() / float(profile.mass) / (1.65 * pow(density_at(position.y) / RHO0, 0.7) * health), 0.0, 1.0)

func _autopilot_controls() -> Vector3:
	if grounded or stalled or float(component_health.control) < 0.3:
		autopilot_enabled = false
		return Vector3.ZERO
	var heading_error := wrapf(target_heading - heading, -PI, PI)
	if profile.vtol and nacelle_blend > 0.85:
		var hover_vs := clampf((target_altitude - position.y) * 0.25, -3.0, 4.0)
		throttle = clampf(hover_throttle() + (hover_vs - vertical_speed) * 0.045, 0.0, 1.0)
		var hover_pitch := clampf(velocity.dot(_horizontal_forward()) * 0.035, -0.18, 0.18)
		var hover_bank := clampf(-velocity.dot(_horizontal_right()) * 0.035, -0.18, 0.18)
		return Vector3(clampf((hover_bank - bank) * 3.0, -0.5, 0.5), clampf((hover_pitch - pitch) * 3.0, -0.5, 0.5), clampf(-heading_error * 1.5, -0.5, 0.5))
	var desired_bank := clampf(-heading_error * 1.6, -0.44, 0.44)
	var desired_vs := clampf((target_altitude - position.y) * 0.16, -5.0, 7.0)
	var desired_gamma := atan2(desired_vs, maxf(speed, 20.0))
	var desired_pitch := desired_gamma + minf(critical_angle() * 0.78, trim_angle(maxf(speed, 15.0), 1.0 / maxf(0.6, cos(bank))))
	var desired_alpha := desired_pitch - desired_gamma
	var trim_alpha := 0.075 + trim * 0.12 - flap_extension * 0.012
	var elevator_feedforward := 0.72 * (desired_alpha - trim_alpha) / maxf(0.05, float(profile.get("cm_elevator", 0.22)))
	var pitch_command := clampf(elevator_feedforward + (desired_pitch - pitch) * 3.8 - _pitch_rate * 0.55, -0.85, 0.85)
	var roll_command := clampf((desired_bank - bank) * 2.8 - _roll_rate * 0.3, -0.7, 0.7)
	return Vector3(roll_command, pitch_command, 0.0)

func set_autopilot(enabled: bool, altitude: float = -1.0, course: float = INF) -> void:
	autopilot_enabled = enabled and not grounded and not crashed
	target_altitude = position.y if altitude < 0.0 else altitude
	target_heading = heading if not is_finite(course) else course

func apply_component_effects(effects: Dictionary) -> void:
	# Collision component state is shared with the visual builder. Generic legacy
	# stress/engine failures still only reduce health; repair is an explicit action.
	_damage_effects = effects.duplicate(true)
	component_health.wing = minf(float(component_health.wing),clampf(float(effects.get("wing",1.0)),0,1))
	component_health.gear = minf(float(component_health.gear),clampf(float(effects.get("gear",1.0)),0,1))
	for i in engine_health.size():
		engine_health[i] = minf(engine_health[i],clampf(float(effects.get("engine_%d"%i,1.0)),0,1))

func collision_inertia() -> Vector3:
	return _inertia()

func apply_collision_response(pose: Transform3D, linear_velocity: Vector3, body_rates: Vector3) -> void:
	position = pose.origin
	orientation = pose.basis.get_rotation_quaternion().normalized()
	velocity = linear_velocity
	angular_velocity = body_rates
	_export_attitude()
	speed = (velocity-wind).length()
	vertical_speed = velocity.y
	_reported_speed = speed
	_reported_vs = vertical_speed

func apply_damage(component: String, amount: float) -> void:
	if component_health.has(component) and amount > 0.0:
		component_health[component] = clampf(float(component_health[component]) - amount, 0.0, 1.0)

func set_engine_enabled(index: int, enabled: bool) -> void:
	if index >= 0 and index < engine_enabled.size():
		engine_enabled[index] = enabled

func _touchdown(water: bool, surface_rise_rate: float, _contact_height: float) -> void:
	# Compatibility hook: actual support/rotation is always resolved by wheel forces.
	last_touchdown_rate = velocity.y - maxf(surface_rise_rate, 0.0)
	if water and not bool(profile.floatplane):
		crash("Water impact • try a runway approach")
	elif not water and gear_extension < 0.85:
		crash("Gear-up landing • lower gear before touchdown")

func crash(reason: String) -> void:
	crashed = true
	crash_reason = reason
	velocity = Vector3.ZERO
	speed = 0.0
	vertical_speed = 0.0
	throttle = 0.0
	autopilot_enabled = false

func cargo_door_warning() -> bool:
	return cargo_door_open and not grounded and speed > stall_speed_current() * 1.5

func ground_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

func altitude_agl(world: Object) -> float:
	return maxf(0.0, position.y - _support_height(world,position) - float(profile.get("gear_height", 2.0)))

func stall_warning() -> bool:
	return not grounded and nacelle_blend < 0.65 and (stalled or angle_of_attack > critical_angle() * 0.83 or speed < stall_speed_current() * 1.07)

func _horizontal_forward() -> Vector3:
	return Vector3(-sin(heading), 0.0, -cos(heading))

func _horizontal_right() -> Vector3:
	return Vector3(cos(heading), 0.0, -sin(heading))

func _forward() -> Vector3:
	return -Basis(orientation).z

func _right() -> Vector3:
	return Basis(orientation).x

func _wheel_values_by_id(values:Array[float])->Dictionary:
	var ids:Array=["gear_left","gear_right","gear_nose"]
	if _wheel_support.get("valid",false) and _wheel_support.get("declared",false):
		ids.clear()
		for station:Dictionary in _wheel_support.points:ids.append(str(station.id))
	var result:Dictionary={}
	for i in mini(ids.size(),values.size()):result[ids[i]]=values[i]
	return result

func telemetry() -> Dictionary:
	return {"float_draft_m":float_draft_m,"float_body_clearance_m":float_body_clearance_m,"float_displaced_volume_m3":float_displaced_volume_m3,"tas_mps": speed, "ias_mps": indicated_airspeed, "groundspeed_mps": Vector2(velocity.x, velocity.z).length(), "pitch_control_health":_pitch_control_health(),"aoa_deg": rad_to_deg(angle_of_attack), "sideslip_deg": rad_to_deg(sideslip), "load_g": load_factor, "mass_kg": current_mass(), "fuel_kg": fuel * float(profile.fuel_capacity_kg), "density_kg_m3": air_density, "lift_n": lift_force, "drag_n": drag_force, "thrust_n": thrust_force, "cl": lift_coefficient, "cd": drag_coefficient, "stall_speed_mps": stall_speed_current(), "stall_margin": stall_margin, "stalled": stalled, "spool": engine_spool, "nacelle": nacelle_blend, "hover_throttle": hover_throttle(), "specific_energy": G * position.y + 0.5 * velocity.length_squared(), "autopilot": autopilot_enabled, "cargo_door_open": cargo_door_open, "cargo_door_warning": cargo_door_warning(), "body_rates": angular_velocity, "control_surfaces": control_surfaces, "gear_extension": gear_extension, "flap_extension": flap_extension, "brake_amount": brake_amount, "separation": separation, "specific_force": specific_force, "skid_force_sample170":skid_force_sample170.duplicate(true),"skid_poses170":Skid170.snapshot(profile,_wheel_values_by_id(wheel_compressions),Basis(orientation)),"wheel_poses161":Gear161.snapshot(profile,_wheel_values_by_id(wheel_compressions),_wheel_values_by_id(wheel_steering),Basis(orientation)),"wheel_poses165":Gear165.snapshot(profile,_wheel_values_by_id(wheel_compressions),_wheel_values_by_id(wheel_steering),Basis(orientation),gear_extension),"wheel_loads_by_id":_wheel_values_by_id(wheel_loads),"wheel_compressions_by_id":_wheel_values_by_id(wheel_compressions),"wheel_steering_by_id":_wheel_values_by_id(wheel_steering),"wheel_loads": wheel_loads.duplicate(), "wheel_compressions": wheel_compressions.duplicate(), "touchdown_impulse": touchdown_impulse, "ground_contact_strength": ground_contact_strength, "prop_rpm_fraction": (0.45 + 0.55 * engine_spool) if engine_spool > 0.02 else 0.0}

func serialize_state() -> Dictionary:
	return {"version": 3, "profile_id": str(profile.get("id", "")), "position": [position.x, position.y, position.z], "velocity": [velocity.x, velocity.y, velocity.z], "heading": heading, "pitch": pitch, "bank": bank, "throttle": throttle, "fuel": fuel, "payload_fraction": payload_fraction, "payload_mass_kg": payload_mass_kg, "flaps": flaps, "cargo_door_open": cargo_door_open, "gear_down": gear_down, "brakes": brakes, "grounded": grounded, "crashed": crashed, "crash_reason": crash_reason, "has_flown": has_flown, "assist": assist, "vtol_blend": vtol_blend, "nacelle_blend": nacelle_blend, "engines_running": engines_running, "engine_spools": engine_spools.duplicate(), "engine_enabled": engine_enabled.duplicate(), "engine_health": engine_health.duplicate(), "differential_thrust": differential_thrust, "trim": trim, "component_health": component_health.duplicate(), "distance_flown": distance_flown, "flight_seconds": flight_seconds, "touchdown_count": touchdown_count, "last_touchdown_rate": last_touchdown_rate, "clock": _clock, "angle_of_attack": angle_of_attack, "engine_spool": engine_spool, "pitch_rate": _pitch_rate, "roll_rate": _roll_rate, "yaw_rate": _yaw_rate, "wind": [wind.x, wind.y, wind.z], "turbulence": turbulence, "autopilot_enabled": autopilot_enabled, "target_altitude": target_altitude, "target_heading": target_heading, "orientation": [orientation.x,orientation.y,orientation.z,orientation.w], "angular_velocity": [angular_velocity.x,angular_velocity.y,angular_velocity.z], "control_surfaces": [control_surfaces.x,control_surfaces.y,control_surfaces.z], "gear_extension":gear_extension, "flap_extension":flap_extension, "brake_amount":brake_amount, "airborne_elapsed":_airborne_elapsed, "contact_elapsed":_contact_elapsed, "has_contacted":_has_contacted, "wheel_loads":wheel_loads.duplicate(), "wheel_compressions":wheel_compressions.duplicate(), "wheel_steering":wheel_steering.duplicate(), "wheel_support_ids":_wheel_values_by_id(wheel_loads).keys(), "touchdown_impulse":touchdown_impulse, "last_contact_sink":_last_contact_sink,"damage_effects":_damage_effects.duplicate(true),"external_collision_detection":external_collision_detection,"temperature_deviation":_temperature_deviation,"surface_friction":_surface_friction,"surface_roughness":_surface_roughness}

func restore_state(data: Dictionary) -> bool:
	# Source170 removes only obsolete three-contact Bell caches. No body, fuel,
	# cargo, flight or unrelated validation fields are changed by the migration.
	data = Skid170.migrate_legacy_state(profile,data)
	# Validate the complete payload before mutating live flight state.
	if not _finite_number(data.get("version", 0)) or not _finite_number(data.get("flaps", 1)):
		return false
	if profile.is_empty() or int(data.get("version", 0)) not in [2,3] or str(data.get("profile_id", "")) != str(profile.id):
		return false
	for key in ["position", "velocity", "wind"]:
		var a: Variant = data.get(key)
		if not a is Array or a.size() != 3:
			return false
		for value: Variant in a:
			if not _finite_number(value) or absf(float(value)) > (10000000.0 if key == "position" else 5000.0):
				return false
	var scalar_keys := ["heading", "pitch", "bank", "throttle", "fuel", "payload_fraction", "payload_mass_kg", "vtol_blend", "nacelle_blend", "differential_thrust", "trim", "distance_flown", "flight_seconds", "last_touchdown_rate", "turbulence", "target_altitude", "target_heading", "clock", "pitch_rate", "roll_rate", "yaw_rate", "angle_of_attack", "engine_spool"]
	for key in scalar_keys:
		if data.has(key) and not _finite_number(data[key]):
			return false
	var health: Variant = data.get("component_health", {})
	if not health is Dictionary:
		return false
	for key in component_health.keys():
		if health.has(key) and not _finite_number(health[key]):
			return false
	for key in ["engine_spools", "engine_enabled", "engine_health"]:
		var a: Variant = data.get(key, [])
		if not a is Array or a.size() != engine_spools.size():
			return false
		for value: Variant in a:
			if key == "engine_enabled":
				if not value is bool:
					return false
			elif not _finite_number(value):
				return false
	var bool_keys := ["cargo_door_open", "gear_down", "brakes", "grounded", "crashed", "has_flown", "assist", "engines_running", "autopilot_enabled"]
	for key in bool_keys:
		if data.has(key) and not data[key] is bool:
			return false
	if not _finite_number(data.get("touchdown_count", 0)):
		return false
	for environment_key in ["temperature_deviation","surface_friction","surface_roughness"]:
		if data.has(environment_key) and not _finite_number(data[environment_key]):return false
	if data.has("damage_effects"):
		if not data.damage_effects is Dictionary or data.damage_effects.size()>80:return false
		for key:Variant in data.damage_effects:
			if not (key is String or key is StringName) or not _finite_number(data.damage_effects[key]) or float(data.damage_effects[key])<0 or float(data.damage_effects[key])>1:return false
	if data.has("external_collision_detection") and not data.external_collision_detection is bool:return false
	if data.has("wheel_support_ids"):
		if not data.wheel_support_ids is Array or data.wheel_support_ids!=_wheel_values_by_id(wheel_loads).keys():return false
	if data.has("wheel_steering"):
		if not data.wheel_steering is Array or data.wheel_steering.size()!=wheel_loads.size():return false
		for angle:Variant in data.wheel_steering:
			if not _finite_number(angle) or absf(float(angle))>PI:return false
	# Validate the entire new payload before mutating state; version-2 saves migrate once.
	if int(data.version) == 3:
		for key in ["orientation","angular_velocity","control_surfaces","wheel_loads","wheel_compressions"]:
			var a: Variant = data.get(key)
			if not a is Array or a.size() != (4 if key == "orientation" else wheel_loads.size() if key in ["wheel_loads","wheel_compressions"] else 3):
				return false
			for v: Variant in a:
				if not _finite_number(v) or absf(float(v)) > 100000000.0:
					return false
		for deflection:Variant in data.control_surfaces:
			if absf(float(deflection))>1.000001:return false
		var oq := Quaternion(float(data.orientation[0]),float(data.orientation[1]),float(data.orientation[2]),float(data.orientation[3]))
		if oq.length_squared() < 0.5 or oq.length_squared() > 1.5:
			return false
		for key in ["gear_extension","flap_extension","brake_amount","airborne_elapsed","contact_elapsed","touchdown_impulse","last_contact_sink"]:
			if not _finite_number(data.get(key)):
				return false
		if not data.get("has_contacted") is bool:
			return false
	position = Vector3(float(data.position[0]), float(data.position[1]), float(data.position[2]))
	velocity = Vector3(float(data.velocity[0]), float(data.velocity[1]), float(data.velocity[2]))
	for key in scalar_keys:
		if data.has(key) and key not in ["clock", "pitch_rate", "roll_rate", "yaw_rate"]:
			set(key, float(data[key]))
	for key in bool_keys:
		if data.has(key):
			set(key, bool(data[key]))
	flaps = clampi(int(data.get("flaps", 1)), 0, 3)
	touchdown_count = maxi(0, int(data.get("touchdown_count", 0)))
	crash_reason = str(data.get("crash_reason", ""))
	heading = wrapf(heading, -PI, PI)
	pitch = wrapf(pitch, -PI, PI)
	bank = wrapf(bank, -PI, PI)
	throttle = clampf(throttle, 0.0, 1.0)
	fuel = clampf(fuel, 0.0, 1.0)
	trim = clampf(trim, -1.0, 1.0)
	differential_thrust = clampf(differential_thrust, -1.0, 1.0)
	payload_mass_kg = clampf(payload_mass_kg, -1.0, float(profile.cargo) * 1.5)
	payload_fraction = clampf(payload_fraction, 0.0, 1.5)
	vtol_blend = clampf(vtol_blend, 0.0, 1.0)
	nacelle_blend = clampf(nacelle_blend, 0.0, 1.0)
	for key in component_health.keys():
		component_health[key] = clampf(float(health.get(key, 1.0)), 0.0, 1.0)
	for i in engine_spools.size():
		engine_enabled[i] = data.engine_enabled[i]
		engine_spools[i] = clampf(float(data.engine_spools[i]), 0.0, 1.0)
		engine_health[i] = clampf(float(data.engine_health[i]), 0.0, 1.0)
	wind = Vector3(float(data.wind[0]), float(data.wind[1]), float(data.wind[2]))
	_clock = float(data.get("clock", 0.0))
	_pitch_rate = float(data.get("pitch_rate", 0.0))
	_roll_rate = float(data.get("roll_rate", 0.0))
	_yaw_rate = float(data.get("yaw_rate", 0.0))
	if int(data.version) == 3:
		orientation = Quaternion(float(data.orientation[0]),float(data.orientation[1]),float(data.orientation[2]),float(data.orientation[3])).normalized()
		angular_velocity = Vector3(float(data.angular_velocity[0]),float(data.angular_velocity[1]),float(data.angular_velocity[2]))
		control_surfaces = Vector3(float(data.control_surfaces[0]),float(data.control_surfaces[1]),float(data.control_surfaces[2]))
		gear_extension = clampf(float(data.gear_extension),0,1)
		flap_extension = clampf(float(data.flap_extension),0,3)
		brake_amount = clampf(float(data.brake_amount),0,1)
		_airborne_elapsed = float(data.airborne_elapsed)
		_contact_elapsed = float(data.contact_elapsed)
		_has_contacted = bool(data.has_contacted)
		touchdown_impulse = float(data.touchdown_impulse)
		_last_contact_sink = float(data.last_contact_sink)
		for i in wheel_loads.size():
			wheel_loads[i] = float(data.wheel_loads[i])
			wheel_compressions[i] = float(data.wheel_compressions[i])
			wheel_steering[i] = float(data.wheel_steering[i]) if data.has("wheel_steering") else 0.0
	else:
		orientation = Basis.from_euler(Vector3(pitch,heading,-bank)).get_rotation_quaternion()
		angular_velocity = Vector3(_pitch_rate,_yaw_rate,-_roll_rate)
		control_surfaces = Vector3.ZERO
		gear_extension = 1.0 if gear_down else 0.0
		flap_extension = float(flaps)
		brake_amount = 1.0 if brakes else 0.0
		_has_contacted = grounded
	_damage_effects = data.get("damage_effects",{}).duplicate(true)
	external_collision_detection = bool(data.get("external_collision_detection",false))
	_temperature_deviation=clampf(float(data.get("temperature_deviation",0.0)),-60,60)
	_surface_friction=clampf(float(data.get("surface_friction",1.0)),.05,1.5)
	_surface_roughness=clampf(float(data.get("surface_roughness",0.0)),0,1)
	_export_attitude()
	speed = (velocity - wind).length()
	vertical_speed = velocity.y
	_reported_speed = speed
	_reported_vs = vertical_speed
	mass_kg = current_mass()
	air_density=density_at(position.y)
	indicated_airspeed=speed*sqrt(air_density/RHO0)
	skid_force_sample170.clear()
	return true

func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
