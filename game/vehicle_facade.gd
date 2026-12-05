class_name VehicleFacade
extends RefCounted
## Stable simulation surface for input/HUD/ground-ops/save and family-specific dynamics.
const G := 9.80665
const RHO0 := 1.225
const MAX_STEP := 1.0 / 120.0
const Legacy = preload("res://flight_model.gd")
const FixedWing = preload("res://flight_backends/fixed_wing_backend.gd")
const Rotorcraft = preload("res://flight_backends/rotorcraft_backend.gd")
const TandemRotor = preload("res://flight_backends/tandem_rotor_backend.gd")
const PowerPropeller = preload("res://flight_backends/power_propeller_backend.gd")
const Jet = preload("res://flight_backends/jet_backend.gd")
const Transport = preload("res://flight_backends/transport_backend.gd")
const Tanker = preload("res://flight_backends/tanker_backend.gd")
const Airliner = preload("res://flight_backends/airliner_backend.gd")
var backend: RefCounted = Legacy.new()
var backend_kind := "legacy_propeller"
var _properties: Dictionary = {}
func _init()->void:
	_refresh_properties()
func _refresh_properties()->void:
	_properties.clear()
	for item in backend.get_property_list(): _properties[str(item.name)]=true
func _get(property:StringName)->Variant:
	if _properties.has(str(property)): return backend.get(property)
	return null
func _set(property:StringName,value:Variant)->bool:
	if _properties.has(str(property)):
		if _fixed_gear_enabled() and str(property) in ["gear_down","gear_extension"]:
			backend.gear_down=true;backend.gear_extension=1.0
			return true
		backend.set(property,value)
		if str(property)=="fuel" and backend.has_method("refresh_fuel_availability"):backend.refresh_fuel_availability()
		return true
	return false
func _get_property_list()->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if backend!=null:
		for item in backend.get_property_list():
			if str(item.name) not in ["script","RefCounted"]: result.append(item)
	return result
func configure(data:Dictionary,spawn:Vector3,start_heading:float=0.0)->void:
	backend_kind=str(data.get("backend","legacy_propeller"))
	match backend_kind:
		"rotorcraft": backend=Rotorcraft.new()
		"power_propeller": backend=PowerPropeller.new()
		"tandem_rotor", "tandem_rotorcraft": backend=TandemRotor.new()
		"jet": backend=Jet.new()
		"transport": backend=Transport.new()
		"tanker": backend=Tanker.new()
		"airliner": backend=Airliner.new()
		_: backend=Legacy.new()
	backend.configure(data,spawn,start_heading)
	if data.has("initial_fuel_fraction"):backend.fuel=clampf(float(data.initial_fuel_fraction),0.0,1.0)
	if backend.has_method("refresh_fuel_availability"):backend.refresh_fuel_availability()
	_enforce_fixed_gear()
	_refresh_properties()
func _fixed_gear_enabled()->bool:
	var p:Dictionary=backend.profile
	if bool(p.get("fixed_gear",false)):return true
	var schema:Variant=p.get("control_schema",{})
	return schema is Dictionary and schema.has("retractable_gear") and not bool(schema.retractable_gear)
func _enforce_fixed_gear()->void:
	if _fixed_gear_enabled():backend.gear_down=true;backend.gear_extension=1.0
func step(dt:float,controls:Vector3,world:Object)->void:
	_enforce_fixed_gear()
	backend.step(dt,controls,world)
	_enforce_fixed_gear()
func telemetry()->Dictionary:
	var data:Dictionary=backend.telemetry()
	data["family"]=str(backend.profile.get("family","propeller"))
	data["backend"]=backend_kind
	data["throttle"]=backend.throttle
	return data
func serialize_state()->Dictionary:
	var data:Dictionary=backend.serialize_state()
	data["backend_kind"]=backend_kind
	return data
func restore_state(data:Dictionary)->bool:
	if str(data.get("backend_kind",backend_kind))!=backend_kind: return false
	var restored:bool=backend.restore_state(data)
	if restored:_enforce_fixed_gear()
	return restored
func serialize()->Dictionary: return serialize_state()
func restore(data:Dictionary)->bool: return restore_state(data)
func ground_speed()->float: return backend.ground_speed()
func altitude_agl(world:Object)->float: return backend.altitude_agl(world)
func stall_warning()->bool: return backend.stall_warning()
func stall_speed_current(load:float=1.0)->float: return backend.stall_speed_current(load)
func hover_throttle()->float: return backend.hover_throttle()
func trim_for_speed(airspeed:float,load:float=1.0)->float: return backend.trim_for_speed(airspeed,load)
func trim_angle(airspeed:float,load:float=1.0)->float: return backend.trim_angle(airspeed,load)
func current_mass()->float: return backend.current_mass()
func density_at(altitude:float)->float: return backend.density_at(altitude)
func cargo_door_warning()->bool: return backend.cargo_door_warning()
func set_autopilot(enabled:bool,altitude:float=-1.0,course:float=INF)->void: backend.set_autopilot(enabled,altitude,course)
func set_engine_enabled(index:int,enabled:bool)->void: backend.set_engine_enabled(index,enabled)
func apply_damage(component:String,amount:float)->void: backend.apply_damage(component,amount)
func crash(reason:String)->void: backend.crash(reason)
func set_role_command(command:String,value:Variant=true)->bool:
	return backend.set_role_command(command,value) if backend.has_method("set_role_command") else false
func backend_identity()->Object:return backend
func set_refuel_receiver(other:Object)->void:
	if backend.has_method("set_refuel_receiver"): backend.set_refuel_receiver(other)
func set_externally_synchronized_transfer(enabled:bool)->void:
	if backend_kind=="tanker": backend.externally_synchronized_transfer=enabled
func advance_transfer(dt:float)->void:
	if backend.has_method("advance_transfer"): backend.advance_transfer(dt)
func refuel_contact_point()->Vector3:
	return backend.refuel_contact_point() if backend.has_method("refuel_contact_point") else backend.position
func apply_component_effects(effects:Dictionary)->void:
	if backend.has_method("apply_component_effects"):
		backend.apply_component_effects(effects)
		return
	for key in ["engine","wing","gear","control"]:
		if effects.has(key): backend.component_health[key]=clampf(float(effects[key]),0.0,1.0)
	for i in backend.engine_health.size():
		if effects.has("engine_%d"%i): backend.engine_health[i]=clampf(float(effects["engine_%d"%i]),0.0,1.0)
func apply_damage_effects(effects:Dictionary)->void: apply_component_effects(effects)
func apply_collision_response(pose:Transform3D,new_velocity:Vector3,body_rates:Vector3)->void:
	backend.apply_collision_response(pose,new_velocity,body_rates)
func collision_inertia()->Vector3: return backend.collision_inertia()
