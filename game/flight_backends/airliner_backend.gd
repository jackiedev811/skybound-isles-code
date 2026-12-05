extends "res://flight_backends/jet_backend.gd"
var passenger_count := 0
var comfort := 100.0
var comfort_events := 0
var flight_phase := "parked"
var _last_acceleration := Vector3.ZERO
var _previous_touchdowns := 0
func configure(data:Dictionary,spawn:Vector3,start_heading:float=0.0)->void:
	super.configure(data,spawn,start_heading)
	passenger_count=0
	comfort=100.0
	comfort_events=0
	flight_phase="parked"
	_last_acceleration=Vector3.ZERO
	_previous_touchdowns=0
func current_mass()->float:
	return super.current_mass()+float(passenger_count)*float(profile.get("passenger_mass_kg",90.0))
func set_role_command(command:String,value:Variant=true)->bool:
	if command in ["board_passengers","unload_passengers"]:
		if not grounded or ground_speed()>0.35 or not cargo_door_open:
			operating_message="Stop on the ground and open the cabin door before boarding"
			return false
		if command=="unload_passengers": passenger_count=0
		else: passenger_count=clampi(int(value),0,int(profile.passenger_capacity))
		operating_message="%d passengers aboard"%passenger_count
		return true
	return super.set_role_command(command,value)
func step(dt:float,controls:Vector3,world:Object)->void:
	super.step(dt,controls,world)
	if dt<=0.0 or not is_finite(dt): return
	var h:=minf(dt,2.0)
	if grounded:
		flight_phase="parked" if ground_speed()<0.5 else "takeoff_roll" if throttle>0.75 and not has_flown else "landing_roll" if has_flown else "taxi"
	else:
		flight_phase="approach" if altitude_agl(world)<600.0 and gear_down else "climb" if vertical_speed>1.5 else "descent" if vertical_speed< -1.5 else "cruise"
	var jerk:float=(specific_force-_last_acceleration).length()/maxf(h,0.001)
	_last_acceleration=specific_force
	var penalty:=maxf(0.0,absf(load_factor-1.0)-0.25)*1.2+maxf(0.0,absf(bank)-deg_to_rad(30.0))*0.8
	penalty+=maxf(0.0,jerk-8.0)*0.012 if not grounded else 0.0
	if passenger_count>0 and not grounded: comfort=maxf(0.0,comfort-penalty*h)
	if touchdown_count>_previous_touchdowns:
		if last_touchdown_rate< -2.5 and passenger_count>0:
			comfort=maxf(0.0,comfort-(absf(last_touchdown_rate)-2.5)*6.0)
			comfort_events+=1
		_previous_touchdowns=touchdown_count
func telemetry()->Dictionary:
	var data:=super.telemetry()
	data.merge({"passenger_count":passenger_count,"passenger_capacity":int(profile.get("passenger_capacity",0)),"passenger_mass_kg":float(passenger_count)*float(profile.get("passenger_mass_kg",90.0)),"comfort":comfort,"comfort_events":comfort_events,"flight_phase":flight_phase},true)
	return data
func serialize_state()->Dictionary:
	var data:=super.serialize_state()
	data["airliner"]={"passenger_count":passenger_count,"comfort":comfort,"comfort_events":comfort_events,"flight_phase":flight_phase,"last_acceleration":[_last_acceleration.x,_last_acceleration.y,_last_acceleration.z]}
	return data
func restore_state(data:Dictionary)->bool:
	var state:Variant=data.get("airliner",{})
	if not state is Dictionary: return false
	for key in ["passenger_count","comfort","comfort_events"]:
		if not _finite_number(state.get(key)): return false
	var a:Variant=state.get("last_acceleration",[0.0,0.0,0.0])
	if not a is Array or a.size()!=3: return false
	for v in a:
		if not _finite_number(v): return false
	if not super.restore_state(data): return false
	passenger_count=clampi(int(state.passenger_count),0,int(profile.passenger_capacity))
	comfort=clampf(float(state.comfort),0.0,100.0)
	comfort_events=maxi(0,int(state.comfort_events))
	flight_phase=str(state.get("flight_phase","parked"))
	_last_acceleration=Vector3(float(a[0]),float(a[1]),float(a[2]))
	_previous_touchdowns=touchdown_count
	return true
