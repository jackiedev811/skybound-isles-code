extends "res://flight_backends/fixed_wing_backend.gd"
var ramp_fraction := 0.0
var ramp_requested := false
var payload_released_kg := 0.0
func configure(data: Dictionary, spawn: Vector3, start_heading:float=0.0)->void:
	super.configure(data,spawn,start_heading)
	ramp_fraction=0.0
	ramp_requested=false
	payload_released_kg=0.0
func step(dt:float,controls:Vector3,world:Object)->void:
	if dt<=0.0 or not is_finite(dt): return
	if cargo_door_open != ramp_requested:
		ramp_requested=cargo_door_open
	if ramp_requested and speed>75.0:
		ramp_requested=false
		cargo_door_open=false
		operating_message="Ramp interlock: slow below 75 m/s"
	ramp_fraction=move_toward(ramp_fraction,1.0 if ramp_requested else 0.0,minf(dt,2.0)*0.2)
	super.step(dt,controls,world)
func set_role_command(command:String,value:Variant=true)->bool:
	if command=="ramp":
		if bool(value) and speed>75.0: return false
		ramp_requested=bool(value)
		cargo_door_open=ramp_requested
		return true
	if command=="load_payload":
		if not grounded or ground_speed()>0.5 or ramp_fraction<0.95: return false
		payload_mass_kg=clampf(float(value),0.0,float(profile.cargo))
		payload_fraction=payload_mass_kg/float(profile.cargo)
		return true
	if command=="airdrop":
		if grounded or ramp_fraction<0.95 or speed<40.0 or speed>75.0: return false
		var aboard := payload_mass_kg if payload_mass_kg>=0.0 else payload_fraction*float(profile.cargo)
		var drop := minf(aboard,maxf(0.0,float(value)))
		if drop<=0.0: return false
		payload_mass_kg=aboard-drop
		payload_fraction=payload_mass_kg/float(profile.cargo)
		payload_released_kg+=drop
		return true
	return super.set_role_command(command,value)
func telemetry()->Dictionary:
	var data := super.telemetry()
	data.merge({"ramp_fraction":ramp_fraction,"ramp_requested":ramp_requested,"payload_released_kg":payload_released_kg},true)
	return data
func serialize_state()->Dictionary:
	var data := super.serialize_state()
	data["transport"]={"ramp_fraction":ramp_fraction,"ramp_requested":ramp_requested,"payload_released_kg":payload_released_kg}
	return data
func restore_state(data:Dictionary)->bool:
	var state:Variant=data.get("transport",{})
	if not state is Dictionary or not _finite_number(state.get("ramp_fraction",0.0)) or not _finite_number(state.get("payload_released_kg",0.0)) or not state.get("ramp_requested",false) is bool: return false
	if not super.restore_state(data): return false
	ramp_fraction=clampf(float(state.get("ramp_fraction",0.0)),0.0,1.0)
	ramp_requested=bool(state.get("ramp_requested",false))
	payload_released_kg=maxf(0.0,float(state.get("payload_released_kg",0.0)))
	return true
