extends "res://flight_backends/fixed_wing_backend.gd"
## Separate turbojet/turbofan thrust model: no propeller efficiency curve.
var afterburner := 0.0
var mach := 0.0
var nozzle_pitch_rad:=0.0
var _vector_force:=Vector3.ZERO
var _vector_moment:=Vector3.ZERO
func configure(data:Dictionary,spawn:Vector3,start_heading:float=0.0)->void:
	super.configure(data,spawn,start_heading)
	nozzle_pitch_rad=0.0;_vector_force=Vector3.ZERO;_vector_moment=Vector3.ZERO
	if bool(profile.get("thrust_vectoring_enabled",false)):
		var nozzles:Variant=profile.get("engine_nozzles",[])
		var indices:Dictionary={}
		if not nozzles is Array or nozzles.size()!=engine_spools.size():crash("Invalid thrust-vectoring nozzle count");return
		for nozzle:Variant in nozzles:
			if not nozzle is Dictionary or not nozzle.get("pivot") is Vector3 or not nozzle.get("axis") is Vector3:crash("Invalid thrust-vectoring geometry");return
			var index:=int(nozzle.get("engine_index",-1));var limit:=float(nozzle.get("max_angle_rad",0))
			if index<0 or index>=engine_spools.size() or indices.has(index) or not nozzle.pivot.is_finite() or not nozzle.axis.is_finite() or Vector3(nozzle.axis).normalized().dot(Vector3.RIGHT)<.999 or not is_finite(limit) or limit<=0 or limit>PI/4:crash("Invalid thrust-vectoring limits");return
			indices[index]=true
func _vectoring()->bool:return bool(profile.get("thrust_vectoring_enabled",false)) and not bool(crashed)
func _propulsion_force(direction:Vector3,amount:float)->Vector3:
	return Basis(orientation)*_vector_force if _vectoring() else super._propulsion_force(direction,amount)
func _aerodynamic_moment(engine_difference:float)->Vector3:
	return super._aerodynamic_moment(0.0)+_vector_moment if _vectoring() else super._aerodynamic_moment(engine_difference)

func _update_engines(dt: float, airspeed: float) -> Vector2:
	var outputs:Array[float]=[]
	var total := 0.0
	var difference := 0.0
	var burn := 0.0
	var fighter := profile.has("afterburner_thrust_n")
	var dry_command := clampf(throttle/0.88,0.0,1.0) if fighter else clampf(throttle,0.0,1.0)
	afterburner = clampf((throttle-0.88)/0.12,0.0,1.0) if fighter else 0.0
	for i in engine_spools.size():
		var running := engines_running and engine_enabled[i] and fuel>0.0 and engine_health[i]>0.01
		var target := (0.16+dry_command*0.84) if running else 0.0
		var tau := float(profile.get("jet_spool_up_s",4.5)) if target>engine_spools[i] else float(profile.get("jet_spool_down_s",2.5))
		engine_spools[i] = lerpf(engine_spools[i],target,1.0-exp(-dt/tau))
		var useful := maxf(0.0,(engine_spools[i]-0.13)/0.87)
		var output := useful*useful*engine_health[i]*float(component_health.engine) if running else 0.0
		var side := 1.0 if i<engine_spools.size()/2 else -1.0
		if engine_spools.size()==1: side=0.0
		outputs.append(output)
		total += output
		difference += output*side
		burn += (0.06+0.94*useful)*(1.0+afterburner*2.8) if running else 0.0
	var n := float(engine_spools.size())
	engine_spool = total/n
	fuel = maxf(0.0,fuel-burn/n*dt/float(profile.fuel_endurance_s))
	mach = airspeed/sqrt(1.4*287.05*maxf(216.65,288.15-0.0065*position.y))
	var lapse := pow(air_density/RHO0,0.70)
	var ram := clampf(1.0-0.18*mach+0.12*mach*mach,0.83,1.18)
	var dry := float(profile.dry_thrust_n)
	var reference := lerpf(dry,float(profile.get("afterburner_thrust_n",dry)),afterburner)
	if _vectoring():
		var nozzles:Array=profile.engine_nozzles
		var limit:=PI/4
		for nozzle:Dictionary in nozzles:limit=minf(limit,float(nozzle.max_angle_rad))
		# Pitch-up requires aft reaction force down: -X nozzle rotation sends
		# exhaust upward. The visible hinge state is the same physical actuator.
		nozzle_pitch_rad=move_toward(nozzle_pitch_rad,-clampf(control_surfaces.y,-1,1)*limit,dt*maxf(.05,float(profile.get("nozzle_rate_rad_s",.9))))
		_vector_force=Vector3.ZERO;_vector_moment=Vector3.ZERO
		for nozzle:Dictionary in nozzles:
			var force:=Basis(Vector3(nozzle.axis).normalized(),nozzle_pitch_rad)*Vector3.FORWARD*(outputs[int(nozzle.engine_index)]/n*reference*lapse*ram)
			_vector_force+=force;_vector_moment+=Vector3(nozzle.pivot).cross(force)
	else:nozzle_pitch_rad=0.0
	return Vector2(total,difference)/n*reference*lapse*ram
func aerodynamic_coefficients(alpha: float,beta: float=0.0,induced_multiplier:float=1.0)->Vector2:
	var value := super.aerodynamic_coefficients(alpha,beta,induced_multiplier)
	var onset := 0.82 if str(profile.get("family",""))=="fighter" else 0.72
	value.y += pow(clampf((mach-onset)/0.28,0.0,1.5),2.0)*0.055
	return value
func telemetry()->Dictionary:
	var data := super.telemetry()
	data.merge({"mach":mach,"afterburner":afterburner,"nozzle_pitch_rad":nozzle_pitch_rad,"thrust_vectoring":_vectoring(),"propulsion_force_body":_vector_force if _vectoring() else Vector3(0,0,-thrust_force),"propulsion_moment_body":_vector_moment if _vectoring() else Vector3.ZERO,"prop_rpm_fraction":0.0,"jet_n1":engine_spools.duplicate(),"limit_load_g":float(profile.get("limit_load",2.5))},true)
	return data

func serialize_state()->Dictionary:
	var data:=super.serialize_state()
	if bool(profile.get("thrust_vectoring_enabled",false)):data.jet_vectoring={"nozzle_pitch_rad":nozzle_pitch_rad}
	return data
func restore_state(data:Dictionary)->bool:
	var angle:=0.0
	if bool(profile.get("thrust_vectoring_enabled",false)):
		var state:Variant=data.get("jet_vectoring")
		if not state is Dictionary or not _finite_number(state.get("nozzle_pitch_rad")):return false
		angle=float(state.nozzle_pitch_rad)
		for nozzle:Dictionary in profile.get("engine_nozzles",[]):
			if absf(angle)>float(nozzle.max_angle_rad)+.000001:return false
	if not super.restore_state(data):return false
	nozzle_pitch_rad=angle
	return true
