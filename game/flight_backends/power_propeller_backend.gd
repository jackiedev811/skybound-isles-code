extends "res://flight_backends/fixed_wing_backend.gd"
## Shaft-power actuator-disk propulsion. Propeller efficiency, SFC and response are
## declared GAME estimates; published shaft ratings do not certify this model.
var shaft_power_w_actual:=0.0
var prop_rpm_fraction:=0.0
var propulsive_power_w:=0.0
var _shaft_thrust_moment:=Vector3.ZERO
func configure(data:Dictionary,spawn:Vector3,start_heading:float=0.0)->void:
	super.configure(data,spawn,start_heading)
	shaft_power_w_actual=0;prop_rpm_fraction=0;propulsive_power_w=0;_shaft_thrust_moment=Vector3.ZERO
func _update_engines(dt:float,airspeed:float)->Vector2:
	var count:=engine_spools.size()
	var total:=0.0;var yaw:=0.0;var useful:=0.0;var burn_kg:=0.0
	shaft_power_w_actual=0.0;propulsive_power_w=0.0;_shaft_thrust_moment=Vector3.ZERO
	var piston:=str(profile.get("propulsion_kind","turboprop"))=="piston_fixed_pitch"
	var rho:=maxf(.1,air_density)
	var density_ratio:=clampf(rho/RHO0,.0,1.15)
	var lapse:=density_ratio if piston else minf(1.0,pow(density_ratio/.75,.7))
	var area:=PI*pow(float(profile.get("propeller_radius",1.0)),2)
	var rating:=float(profile.get("shaft_power_w",100000.0))/maxi(1,count)
	for i in count:
		var running:=engines_running and engine_enabled[i] and fuel>0 and engine_health[i]>.01
		var arm:float=_engine_yaw_arms[i]
		var idle_fraction:=float(profile.get("engine_idle_power_fraction",.015 if piston else .005))
		var command:=maxf(idle_fraction,clampf(throttle*(1.0+signf(arm)*differential_thrust),0,1)) if running else 0.0
		var response:=float(profile.get("engine_response_s",.40 if piston else 2.2))
		engine_spools[i]=lerpf(engine_spools[i],command,1.0-exp(-dt/maxf(.05,response)))
		var output:float=engine_spools[i]*engine_health[i]*float(component_health.engine) if running else 0.0
		var power:=rating*output*lapse
		shaft_power_w_actual+=power;useful+=output/maxi(1,count)
		# Fixed-pitch off-design advance-ratio loss differs from a governed turbine
		# prop. No real blade element, mixture or constant-speed lever simulation.
		var efficiency:=float(profile.get("propeller_efficiency",.78 if piston else .84))
		if piston:efficiency*=clampf(1.0-.20*pow(airspeed/maxf(1.0,float(profile.max_speed))-.6,2),.60,1.0)
		var delivered:=power*clampf(efficiency,.1,.95)
		var forward_speed:=maxf(0.0,airspeed)
		var lo:=0.0;var hi:=pow(maxf(delivered,0.0)/(2*rho*area),1.0/3.0)+1.0
		for iteration in 22:
			var vi:float=(lo+hi)*.5
			if 2*rho*area*vi*pow(forward_speed+vi,2)>delivered:hi=vi
			else:lo=vi
		var induced:float=(lo+hi)*.5
		var thrust:=delivered/maxf(.01,forward_speed+induced) if delivered>0 else 0.0
		total+=thrust;yaw+=thrust*arm/maxf(.01,float(profile.wingspan)*.22)
		var positions:Array=profile.get("engine_positions",[])
		if i<positions.size():_shaft_thrust_moment+=Vector3(positions[i]).cross(Vector3(0,0,-thrust))
		else:_shaft_thrust_moment.y-=thrust*arm
		propulsive_power_w+=thrust*forward_speed
		if running:burn_kg+=(power/1000.0*float(profile.get("specific_fuel_consumption_kg_kwh",.29 if piston else .34))/3600.0+float(profile.get("idle_fuel_kg_s",.0008 if piston else .003)))*dt
	engine_spool=useful
	var rpm_target:=pow(maxf(0.0,useful),1.0/3.0) if piston else .55+.45*useful if useful>.001 else 0.0
	prop_rpm_fraction=lerpf(prop_rpm_fraction,rpm_target,1.0-exp(-dt/(.3 if piston else .8)))
	fuel=maxf(0.0,fuel-burn_kg/maxf(1.0,float(profile.fuel_capacity_kg)))
	return Vector2(total,yaw)
func _aerodynamic_moment(_engine_difference:float)->Vector3:
	# Each engine thrust line is located about the same COM as contacts/visuals.
	# Reaction torque, propwash and gyroscopic moments remain unmodeled here.
	return super._aerodynamic_moment(0.0)+_shaft_thrust_moment
func telemetry()->Dictionary:
	var data:=super.telemetry()
	data.merge({"shaft_power_w":shaft_power_w_actual,"propulsive_power_w":propulsive_power_w,"prop_rpm_fraction":prop_rpm_fraction,"prop_rpm_actual":prop_rpm_fraction*float(profile.get("prop_rpm",2000)),"propulsion_kind":str(profile.get("propulsion_kind","turboprop"))},true)
	return data
func serialize_state()->Dictionary:
	var data:=super.serialize_state()
	data.power_propeller={"shaft_power_w_actual":shaft_power_w_actual,"prop_rpm_fraction":prop_rpm_fraction,"propulsive_power_w":propulsive_power_w}
	return data
func restore_state(data:Dictionary)->bool:
	var state:Variant=data.get("power_propeller",{})
	if not state is Dictionary:return false
	for key:String in ["shaft_power_w_actual","prop_rpm_fraction","propulsive_power_w"]:
		if not _finite_number(state.get(key,0.0)) or float(state.get(key,0))<0:return false
	if float(state.get("prop_rpm_fraction",0))>1.5:return false
	if not super.restore_state(data):return false
	shaft_power_w_actual=float(state.get("shaft_power_w_actual",0));prop_rpm_fraction=float(state.get("prop_rpm_fraction",0));propulsive_power_w=float(state.get("propulsive_power_w",0))
	return true
