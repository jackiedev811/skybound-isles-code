extends "res://flight_backends/fixed_wing_backend.gd"
## Rotor energy + blade-element thrust + induced inflow; no fixed-wing lift term.
## Reduced-order game model. No real type-specific rotor test data or certification.
var rotor_rpm := 0.0 # Fraction of design rotor speed, independent of collective.
var collective := 0.0
var cyclic := Vector2.ZERO
var pedal := 0.0
var induced_velocity := 0.0
var shaft_power := 0.0
var rotor_power := 0.0
var rotor_azimuth := 0.0
var tail_rotor_azimuth := 0.0
var tail_rotor_thrust := 0.0
var vortex_ring_factor := 0.0
var autorotation_power := 0.0
var _rotor_grounded := true
var hover_velocity_integral:=Vector2.ZERO
var hover_altitude_integral:=0.0

func configure(data:Dictionary,spawn:Vector3,start_heading:float=0.0)->void:
	super.configure(data,spawn,start_heading)
	rotor_rpm=0.0
	hover_velocity_integral=Vector2.ZERO;hover_altitude_integral=0.0
	collective=0.0
	cyclic=Vector2.ZERO
	pedal=0.0
	induced_velocity=0.0
	shaft_power=0.0
	rotor_power=0.0
	rotor_azimuth=0.0;tail_rotor_azimuth=0.0
	tail_rotor_thrust=0.0
	vortex_ring_factor=0.0
	autorotation_power=0.0
	flaps=0
	flap_extension=0.0
	gear_down=true
	nacelle_blend=1.0 # Legacy UI warnings only; no nacelle exists or transitions.

func _substep(dt:float,controls:Vector3,world:Object)->void:
	_clock+=dt
	var previous_position:=position
	var previous_grounded:=grounded
	var surface:float=world.support_height_at(position) if world.has_method("support_height_at") else world.height_at(position.x,position.z)
	var height:=maxf(0.1,position.y-surface)
	mass_kg=current_mass()
	air_density=density_at(position.y)
	var basis:=Basis(orientation)
	var gust:=Vector3(sin(_clock*1.7),sin(_clock*1.2)*0.4,cos(_clock*0.83))*turbulence
	var air:=velocity-wind-gust
	speed=air.length()
	indicated_airspeed=speed*sqrt(air_density/RHO0)
	if autopilot_enabled:
		var desired_vs:=clampf((target_altitude-position.y)*0.55,-3.0,3.0)
		throttle=clampf(hover_throttle()+(desired_vs-velocity.y)*0.045,0.05,0.95)
		var local_air:=basis.transposed()*velocity
		controls.x=clampf((-local_air.x*0.025-bank)*2.0,-0.5,0.5)
		controls.y=clampf((-local_air.z*0.025-pitch)*2.0,-0.5,0.5)
		controls.z=clampf(-wrapf(target_heading-heading,-PI,PI)*1.2+angular_velocity.y*0.4,-0.6,0.6)
		if bool(profile.get("physical_rotor_mast_forces",false)) and not grounded and rotor_rpm>.80:
			hover_velocity_integral=(hover_velocity_integral+Vector2(-local_air.x,-local_air.z)*dt*0.012).clamp(Vector2(-.4,-.4),Vector2(.4,.4))
			hover_altitude_integral=clampf(hover_altitude_integral+(target_altitude-position.y)*dt*0.002,-.2,.2)
			controls.x=clampf(controls.x+hover_velocity_integral.x,-.7,.7)
			controls.y=clampf(controls.y+hover_velocity_integral.y,-.7,.7)
			throttle=clampf(throttle+hover_altitude_integral,0.05,.95)
	collective=move_toward(collective,clampf(throttle,0.0,1.0),dt*0.45)
	var attitude_aid:=Vector2.ZERO
	if assist:
		attitude_aid=Vector2(-bank,-pitch)*0.60
		attitude_aid.x*=1.0-absf(controls.x)
		attitude_aid.y*=1.0-absf(controls.y)
	cyclic=cyclic.lerp((Vector2(controls.x,controls.y)+attitude_aid).limit_length(1.0),1.0-exp(-dt/0.16))
	pedal=move_toward(pedal,controls.z,dt*4.0)
	control_surfaces=Vector3(cyclic.x,cyclic.y,pedal)
	var radius:=float(profile.rotor_radius)
	var disk_area:=PI*radius*radius
	var omega_design:=float(profile.rotor_rpm_design)*TAU/60.0
	var omega:=maxf(0.0,rotor_rpm*omega_design)
	var tip_speed:=maxf(1.0,omega*radius)
	var main_health:=float(component_effects.get("rotor_main",1.0))
	var tail_health:=float(component_effects.get("rotor_tail",1.0))
	var disk_local:=Vector3(cyclic.x*0.12,1.0,cyclic.y*0.12).normalized()
	var disk_up:=basis*disk_local
	var axial_air:=air.dot(disk_up)
	var in_plane:float=(air-disk_up*axial_air).length()
	var pitch_range:=float(profile.get("rotor_collective_pitch_range_rad",0.19))
	var ct_slope:=float(profile.get("rotor_ct_slope",0.0475))
	var blade_pitch:=0.012+collective*pitch_range
	var inflow:float=(induced_velocity+axial_air)/tip_speed
	var ct:=maxf(0.0,ct_slope*(blade_pitch-1.5*inflow))
	var translational:=1.0+0.10*smoothstep(4.0,24.0,in_plane)
	var ground_boost:=1.0+0.12*exp(-height/(radius*0.75))
	# Vortex-ring loss is bounded and requires powered steep descent at low airspeed.
	vortex_ring_factor=smoothstep(2.5,7.0,-axial_air)*(1.0-smoothstep(5.0,16.0,in_plane))*collective
	thrust_force=air_density*disk_area*tip_speed*tip_speed*ct*translational*ground_boost*main_health*(1.0-vortex_ring_factor*0.48)
	thrust_force=minf(thrust_force,float(profile.mass)*G*3.2)
	var hover_induced:=sqrt(maxf(0.0,thrust_force)/(2.0*air_density*disk_area))
	var vi_target:=hover_induced/sqrt(1.0+pow(in_plane/maxf(hover_induced,1.0),2.0))
	induced_velocity=lerpf(induced_velocity,vi_target,1.0-exp(-dt/0.32))
	var profile_power:=float(profile.get("rotor_profile_power_w",34000.0))*pow(rotor_rpm,3.0)*(air_density/RHO0)
	rotor_power=maxf(0.0,thrust_force*(induced_velocity+maxf(0.0,axial_air))*1.16+profile_power)
	# Descending airflow can return energy to an unloaded rotor after engine loss.
	autorotation_power=maxf(0.0,-axial_air-1.8)*mass_kg*G*(1.0-collective)*0.32*main_health
	var running:=engines_running and engine_enabled[0] and fuel>0.0 and engine_health[0]>0.01
	var burn_fraction:=0.0
	if engine_spools.size()==1:
		var governor:=clampf((rotor_power-autorotation_power+maxf(0.0,1.0-rotor_rpm)*1100000.0)/float(profile.shaft_power_w),0.05,1.0) if running else 0.0
		engine_spools[0]=lerpf(engine_spools[0],governor,1.0-exp(-dt/(2.0 if governor>engine_spools[0] else 0.7)))
		engine_spool=engine_spools[0]
		shaft_power=engine_spool*float(profile.shaft_power_w)*engine_health[0]*float(component_health.engine)*pow(air_density/RHO0,0.50) if running else 0.0
		burn_fraction=(0.15+engine_spool*0.85) if running else 0.0
	else:
		# Total rated shaft power; both engines feed the common main/tail drivetrain.
		var count:=engine_spools.size()
		var rated:=float(profile.shaft_power_w)
		var available:=0.0
		for i in count:
			if engines_running and engine_enabled[i] and fuel>0.0:
				available+=rated/float(count)*engine_health[i]*float(component_health.engine)*pow(air_density/RHO0,0.50)
		var demand:=maxf(0.0,rotor_power-autorotation_power+(1.0-rotor_rpm)*rated*2.0)
		var governor:=clampf(demand/maxf(1.0,available),0.0,1.0) if available>0.0 else 0.0
		shaft_power=0.0;engine_spool=0.0
		for i in count:
			var engine_running:=engines_running and engine_enabled[i] and fuel>0.0 and engine_health[i]>0.01
			var command:=governor if engine_running else 0.0
			engine_spools[i]=lerpf(engine_spools[i],command,1.0-exp(-dt/(2.0 if command>engine_spools[i] else 0.7)))
			engine_spool+=engine_spools[i]/float(count)
			if engine_running:
				shaft_power+=engine_spools[i]*rated/float(count)*engine_health[i]*float(component_health.engine)*pow(air_density/RHO0,0.50)
				burn_fraction+=(0.15+engine_spools[i]*0.85)/float(count)
	var drive_torque:=minf(float(profile.get("rotor_drive_torque_limit_nm",24000.0)),shaft_power/maxf(omega,8.0))
	var aero_torque:float=(rotor_power-autorotation_power)/maxf(omega,8.0)
	omega=maxf(0.0,omega+(drive_torque-aero_torque)/float(profile.rotor_inertia)*dt)
	rotor_rpm=clampf(omega/omega_design,0.0,1.35)
	rotor_azimuth=fmod(rotor_azimuth+omega*dt,TAU)
	tail_rotor_azimuth=wrapf(tail_rotor_azimuth+omega*float(profile.get("tail_rotor_rpm_reference",2500))/float(profile.rotor_rpm_design)*float(profile.get("tail_rotor_rotation_sign",1.0))*dt,0,TAU)
	fuel=maxf(0.0,fuel-burn_fraction*dt/float(profile.fuel_endurance_s))
	# Main-rotor reaction torque remains if tail rotor is damaged; pedals cannot be cosmetic.
	var main_torque:float=rotor_power/maxf(omega,8.0)
	var tail_arm:=float(profile.get("tail_rotor_yaw_arm_m",float(profile.length)*0.40))
	var anti_torque:float=main_torque*(1.0 if assist else 0.90)
	var tail_limit:=mass_kg*float(profile.get("tail_rotor_force_limit_n_per_kg",2.5))*rotor_rpm*rotor_rpm
	# Positive-Y rotor azimuth is counterclockwise from above. Its body
	# reaction is negative Y; leftward yaw anti-torque is positive Y.
	# Right pedal reduces that anti-torque, retaining nose-right response.
	tail_rotor_thrust=clampf(anti_torque/tail_arm-pedal*mass_kg*1.3,-tail_limit,tail_limit)*tail_health
	var yaw_moment:float=-main_torque+tail_rotor_thrust*tail_arm
	var body_air:=basis.transposed()*air
	var drag_axes:Vector3=profile.get("rotor_body_drag_axes",Vector3(1.65,2.4,0.52))
	var body_drag:Vector3=-body_air*body_air.abs()*drag_axes*air_density
	var thrust:=disk_up*thrust_force
	var nongravity:=thrust+basis*body_drag
	var force:=nongravity+Vector3.DOWN*mass_kg*G
	var moment:=Vector3(cyclic.y,0.0,-cyclic.x)*thrust_force*0.60
	moment.y=yaw_moment
	if bool(profile.get("physical_rotor_mast_forces",false)):
		var mast:Vector3=profile.get("rotor_mast_position",Vector3.ZERO)
		var tail_mast:Vector3=profile.get("tail_rotor_mast_position",Vector3(0,0,tail_arm))
		var tail_direction:Vector3=Vector3(profile.get("tail_rotor_force_direction",Vector3.RIGHT)).normalized()
		var yaw_arm:float=tail_mast.cross(tail_direction).y
		var tail_force_local:=tail_direction*(tail_rotor_thrust*tail_arm/maxf(0.1,absf(yaw_arm)))*signf(yaw_arm)
		var tail_force:=basis*tail_force_local
		force+=tail_force;nongravity+=tail_force
		moment=mast.cross(disk_local*thrust_force)+tail_mast.cross(tail_force_local)+Vector3(0,-main_torque,0)
		# Reduced-order hub control moment, separately declared from mast force arm.
		moment+=Vector3(cyclic.y,0,-cyclic.x)*thrust_force*float(profile.get("rotor_hub_control_arm_m",0.0))
	var rate_damping:Vector3=profile.get("rotor_rate_damping",Vector3(8500.0,9500.0,6500.0))
	moment-=angular_velocity*rate_damping*maxf(0.15,rotor_rpm)
	gear_down=true
	gear_extension=1.0
	brake_amount=move_toward(brake_amount,1.0 if brakes else 0.0,dt*3.0) if str(profile.get("landing_gear_mode","skids"))=="wheels" else 1.0 # Skids stay non-rolling; wheeled types honor the brake command.
	var ground:=_ground_forces(dt,controls,world,force,world.water_at(position))
	force+=ground[0]
	nongravity+=ground[0]
	moment+=basis.transposed()*ground[1]
	var inertia:=_inertia()
	angular_velocity+=(moment-angular_velocity.cross(angular_velocity*inertia))/inertia*dt
	var angular_distance:=angular_velocity.length()*dt
	if angular_distance>0.0000001: orientation=(orientation*Quaternion(angular_velocity.normalized(),angular_distance)).normalized()
	_export_attitude()
	velocity+=force/mass_kg*dt
	position+=velocity*dt
	specific_force=basis.transposed()*nongravity/mass_kg
	load_factor=thrust_force/(mass_kg*G)
	lift_force=thrust_force
	drag_force=body_drag.length()
	stalled=false
	stall_margin=1.0
	separation=0.0
	angle_of_attack=0.0
	sideslip=atan2(body_air.x,maxf(1.0,-body_air.z))
	dynamic_pressure=0.5*air_density*speed*speed
	if not grounded:
		flight_seconds+=dt
		_airborne_elapsed+=dt
		if position.y-surface>float(profile.gear_height)+0.3: has_flown=true
	else:
		if not previous_grounded and _airborne_elapsed>0.3:
			touchdown_count+=1
			last_touchdown_rate=minf(0.0,_last_contact_sink)
		_airborne_elapsed=0.0
	if not external_collision_detection and position.y<surface+float(profile.gear_height)*0.4: crash("Helicopter fuselage contact")
	if world.water_at(position) and position.y<surface+float(profile.gear_height): crash("Helicopter water impact")
	if not velocity.is_finite() or not angular_velocity.is_finite(): crash("Rotor simulation state invalid")
	vertical_speed=velocity.y
	speed=(velocity-wind).length()
	indicated_airspeed=speed*sqrt(air_density/RHO0)
	distance_flown+=position.distance_to(previous_position)

func hover_throttle()->float:
	var rho:=density_at(position.y)
	var radius:=float(profile.get("rotor_radius",6.0))
	var area:=PI*radius*radius
	var omega:=float(profile.get("rotor_rpm_design",390.0))*TAU/60.0*maxf(rotor_rpm,0.5)
	var tip:=omega*radius
	var weight:=current_mass()*G/maxf(0.15,float(component_effects.get("rotor_main",1.0)))
	var vi:=sqrt(weight/(2.0*rho*area))
	var theta:=weight/(rho*area*tip*tip*float(profile.get("rotor_ct_slope",0.0475)))+1.5*vi/tip
	return clampf((theta-0.012)/float(profile.get("rotor_collective_pitch_range_rad",0.19)),0.0,1.0)
func stall_speed_current(_load:float=1.0)->float: return 0.0
func stall_warning()->bool: return not grounded and rotor_rpm<0.88
func cargo_door_warning()->bool: return false
func trim_for_speed(_airspeed:float,_load:float=1.0)->float: return 0.0
func set_role_command(command:String,value:Variant=true)->bool:
	if command=="hover_hold":
		set_autopilot(bool(value))
		return autopilot_enabled==bool(value)
	if command=="collective":
		throttle=clampf(float(value),0.0,1.0)
		return true
	return super.set_role_command(command,value)
func telemetry()->Dictionary:
	var data:=super.telemetry()
	data.merge({"rotor_rpm":rotor_rpm,"rotor_rpm_actual":rotor_rpm*float(profile.get("rotor_rpm_design",390.0)),"collective":collective,"cyclic":cyclic,"pedal":pedal,"rotor_azimuth":rotor_azimuth,"tail_rotor_azimuth":tail_rotor_azimuth,"tail_rotor_rpm":rotor_rpm,"induced_velocity_mps":induced_velocity,"shaft_power_w":shaft_power,"rotor_power_w":rotor_power,"tail_rotor_thrust_n":tail_rotor_thrust,"vortex_ring":vortex_ring_factor,"autorotation_power_w":autorotation_power,"low_rotor_rpm":rotor_rpm<0.88 and not grounded,"prop_rpm_fraction":0.0,"stall_speed_mps":0.0,"stalled":false},true)
	return data
func serialize_state()->Dictionary:
	var data:=super.serialize_state()
	data["rotorcraft"]={"rotor_rpm":rotor_rpm,"collective":collective,"cyclic":[cyclic.x,cyclic.y],"pedal":pedal,"induced_velocity":induced_velocity,"rotor_azimuth":rotor_azimuth,"tail_rotor_azimuth":tail_rotor_azimuth,"hover_velocity_integral":[hover_velocity_integral.x,hover_velocity_integral.y],"hover_altitude_integral":hover_altitude_integral}
	return data
func restore_state(data:Dictionary)->bool:
	var state:Variant=data.get("rotorcraft",{})
	if not state is Dictionary: return false
	for key in ["rotor_rpm","collective","pedal","induced_velocity","rotor_azimuth"]:
		if not _finite_number(state.get(key)): return false
	if not _finite_number(state.get("tail_rotor_azimuth",0.0)):return false
	var c:Variant=state.get("cyclic")
	if not c is Array or c.size()!=2 or not _finite_number(c[0]) or not _finite_number(c[1]): return false
	var hi:Variant=state.get("hover_velocity_integral",[0.0,0.0])
	if not hi is Array or hi.size()!=2 or not _finite_number(hi[0]) or not _finite_number(hi[1]):return false
	if not _finite_number(state.get("hover_altitude_integral",0.0)):return false
	if not super.restore_state(data): return false
	hover_velocity_integral=Vector2(float(hi[0]),float(hi[1])).clamp(Vector2(-.4,-.4),Vector2(.4,.4))
	hover_altitude_integral=clampf(float(state.get("hover_altitude_integral",0.0)),-.2,.2)
	rotor_rpm=clampf(float(state.rotor_rpm),0.0,1.35)
	collective=clampf(float(state.collective),0.0,1.0)
	cyclic=Vector2(float(c[0]),float(c[1])).limit_length(1.0)
	pedal=clampf(float(state.pedal),-1.0,1.0)
	induced_velocity=maxf(0.0,float(state.induced_velocity))
	rotor_azimuth=wrapf(float(state.rotor_azimuth),0.0,TAU)
	tail_rotor_azimuth=wrapf(float(state.get("tail_rotor_azimuth",0)),0,TAU)
	return true
