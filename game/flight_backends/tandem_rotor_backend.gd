extends "res://flight_backends/rotorcraft_backend.gd"
## Two counter-rotating, mechanically coupled rotors. Reduced-order GAME model.
## Differential collective pitches; differential lateral cyclic yaws. No tail rotor.
## Shaft power is TOTAL installed power, split between declared engines.
var rotor_thrusts:Array[float]=[0.0,0.0]
var rotor_inflows:Array[float]=[0.0,0.0]
var rotor_collectives:Array[float]=[0.0,0.0]
var rotor_azimuths:Array[float]=[0.0,0.0]
var rotor_reaction_torques:Array[float]=[0.0,0.0]
var tandem_moment:=Vector3.ZERO
var rotor_discs:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]

func configure(data:Dictionary,spawn:Vector3,start_heading:float=0.0)->void:
	super.configure(data,spawn,start_heading)
	rotor_thrusts=[0.0,0.0];rotor_inflows=[0.0,0.0];rotor_collectives=[0.0,0.0]
	rotor_azimuths=[0.0,PI/3.0];rotor_reaction_torques=[0.0,0.0];tandem_moment=Vector3.ZERO;rotor_discs=[Vector2.ZERO,Vector2.ZERO]

func _blade_ct_slope()->float:
	var chord:float=float(profile.get("rotor_blade_chord_m",0.8128))
	var blades:int=int(profile.get("rotor_blade_count",3))
	var solidity:float=blades*chord/(PI*float(profile.rotor_radius))
	return solidity*float(profile.get("rotor_section_lift_slope_rad",5.7))/6.0

func _blade_pitch_range()->float:return float(profile.get("rotor_collective_pitch_range_rad",0.25))

func _masts()->Array:
	return profile.get("rotor_masts",[Vector3(0,2.0,-5.8),Vector3(0,3.0,5.8)])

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
	var area:=PI*radius*radius
	var omega_design:=float(profile.rotor_rpm_design)*TAU/60.0
	var omega:=maxf(0.0,rotor_rpm*omega_design)
	var tip:=maxf(1.0,omega*radius)
	var masts:=_masts()
	var mast_span:float=maxf(0.1,float(masts[1].z)-float(masts[0].z))
	# Static load split is geometric, preserving pitch equilibrium about the COM.
	var front_share:float=clampf(float(masts[1].z)/mast_span,0.1,0.9)
	var fractions:Array[float]=[front_share,1.0-front_share]
	var thrust:=Vector3.ZERO
	var moment:=Vector3.ZERO
	rotor_power=0.0;autorotation_power=0.0;thrust_force=0.0;vortex_ring_factor=0.0
	var differential:=clampf(cyclic.y*0.14-angular_velocity.x*0.10,-0.20,0.20)
	for i in 2:
		var front_sign:float=1.0 if i==0 else -1.0
		var spin:float=1.0 if i==0 else -1.0
		var health:float=clampf(float(component_effects.get("rotor_front" if i==0 else "rotor_rear",1.0)),0.0,1.0)
		rotor_collectives[i]=clampf(collective+front_sign*differential+(fractions[i]-0.5)*0.4,0.0,1.0)
		# Fore/aft lateral thrust differential creates pedal yaw by real lever arms.
		var disk_local:=Vector3(cyclic.x*0.12+front_sign*pedal*0.08,1.0,cyclic.y*0.045).normalized()
		var disc_pitch:=atan2(disk_local.z,disk_local.y)
		var disc_roll:float=-atan2(disk_local.x*cos(disc_pitch),disk_local.y)
		rotor_discs[i]=Vector2(-disc_roll/0.12,disc_pitch/0.12)
		var disk_up:=basis*disk_local
		var offset:Vector3=basis*Vector3(masts[i])
		var point_air:Vector3=air+(basis*angular_velocity).cross(offset)
		var axial:float=point_air.dot(disk_up)
		var planar:float=(point_air-disk_up*axial).length()
		var pitch_blade:=0.012+rotor_collectives[i]*_blade_pitch_range()
		var ct:=maxf(0.0,_blade_ct_slope()*(pitch_blade-1.5*(rotor_inflows[i]+axial)/tip))
		var vortex:float=smoothstep(2.5,7.0,-axial)*(1.0-smoothstep(5.0,16.0,planar))*rotor_collectives[i]
		vortex_ring_factor=maxf(vortex_ring_factor,vortex)
		var local_height:float=maxf(0.1,height+offset.y)
		var boost:=1.0+0.12*exp(-local_height/(radius*0.75))
		var lift:float=air_density*area*tip*tip*ct*(1.0+0.10*smoothstep(4.0,24.0,planar))*boost*health*(1.0-vortex*0.48)
		lift=minf(lift,float(profile.mass)*G*1.6)
		rotor_thrusts[i]=lift;thrust_force+=lift
		var vi:=sqrt(maxf(0.0,lift)/(2.0*air_density*area))
		var vi_target:=vi/sqrt(1.0+pow(planar/maxf(vi,1.0),2.0))
		rotor_inflows[i]=lerpf(rotor_inflows[i],vi_target,1.0-exp(-dt/0.32))
		var profile_power:float=float(profile.get("rotor_profile_power_w",150000.0))*pow(rotor_rpm,3.0)*(air_density/RHO0)*health
		var power:float=maxf(0.0,lift*(rotor_inflows[i]+maxf(0.0,axial))*1.16+profile_power)
		rotor_power+=power
		autorotation_power+=maxf(0.0,-axial-1.8)*mass_kg*G*fractions[i]*(1.0-rotor_collectives[i])*0.32*health
		rotor_reaction_torques[i]=-spin*power/maxf(omega,8.0)
		var local_force:Vector3=disk_local*lift
		thrust+=basis*local_force
		moment+=Vector3(masts[i]).cross(local_force)+Vector3.UP*rotor_reaction_torques[i]
	induced_velocity=(rotor_inflows[0]+rotor_inflows[1])*0.5
	# The interconnecting drivetrain shares both engine outputs between both rotors.
	var total_rated:float=float(profile.shaft_power_w)
	var count:=engine_spools.size()
	var available:=0.0
	for i in count:
		if engines_running and engine_enabled[i] and fuel>0.0:
			available+=total_rated/float(count)*engine_health[i]*float(component_health.engine)*pow(air_density/RHO0,0.50)
	var demand:float=maxf(0.0,rotor_power-autorotation_power+(1.0-rotor_rpm)*total_rated*2.0)
	var governor:=clampf(demand/maxf(1.0,available),0.0,1.0) if available>0.0 else 0.0
	shaft_power=0.0;engine_spool=0.0
	var burn:=0.0
	for i in count:
		var running:=engines_running and engine_enabled[i] and fuel>0.0 and engine_health[i]>0.01
		var command:=governor if running else 0.0
		engine_spools[i]=lerpf(engine_spools[i],command,1.0-exp(-dt/(2.0 if command>engine_spools[i] else 0.7)))
		engine_spool+=engine_spools[i]/float(count)
		if running:
			shaft_power+=engine_spools[i]*total_rated/float(count)*engine_health[i]*float(component_health.engine)*pow(air_density/RHO0,0.50)
			burn+=(0.15+engine_spools[i]*0.85)/float(count)
	var torque_limit:float=float(profile.get("rotor_drive_torque_limit_nm",total_rated/maxf(omega_design*0.5,1.0)))
	var drive_torque:=minf(torque_limit,shaft_power/maxf(omega,8.0))
	var aero_torque:float=(rotor_power-autorotation_power)/maxf(omega,8.0)
	omega=maxf(0.0,omega+(drive_torque-aero_torque)/float(profile.rotor_inertia)*dt)
	rotor_rpm=clampf(omega/omega_design,0.0,1.35)
	rotor_azimuth=wrapf(rotor_azimuth+omega*dt,0.0,TAU)
	rotor_azimuths=[rotor_azimuth,wrapf(PI/3.0-rotor_azimuth,0.0,TAU)]
	fuel=maxf(0.0,fuel-burn*dt/float(profile.fuel_endurance_s))
	tail_rotor_thrust=0.0
	var body_air:=basis.transposed()*air
	var body_drag:=Vector3(-body_air.x*absf(body_air.x)*9.0,-body_air.y*absf(body_air.y)*12.0,-body_air.z*absf(body_air.z)*2.4)*air_density
	var nongravity:=thrust+basis*body_drag
	var force:=nongravity+Vector3.DOWN*mass_kg*G
	var inertia:=_inertia()
	# Explicit rate damping represents reduced-order stability augmentation.
	moment-=angular_velocity*inertia*Vector3(1.4,0.8,1.4)*maxf(0.15,rotor_rpm)
	tandem_moment=moment
	gear_down=true;gear_extension=1.0
	brake_amount=move_toward(brake_amount,1.0 if brakes else 0.0,dt*3.0)
	var ground:=_ground_forces(dt,controls,world,force,world.water_at(position))
	force+=ground[0]
	nongravity+=ground[0]
	moment+=basis.transposed()*ground[1]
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
	if not external_collision_detection and position.y<surface+float(profile.gear_height)*0.4: crash("Tandem rotorcraft fuselage contact")
	if world.water_at(position) and position.y<surface+float(profile.gear_height): crash("Helicopter water impact")
	if not velocity.is_finite() or not angular_velocity.is_finite(): crash("Rotor simulation state invalid")
	vertical_speed=velocity.y
	speed=(velocity-wind).length()
	indicated_airspeed=speed*sqrt(air_density/RHO0)
	distance_flown+=position.distance_to(previous_position)

func hover_throttle()->float:
	var rho:=density_at(position.y)
	var radius:=float(profile.get("rotor_radius",9.15))
	var area:=PI*radius*radius
	var omega:=float(profile.get("rotor_rpm_design",225.0))*TAU/60.0*maxf(rotor_rpm,0.5)
	var tip:=omega*radius
	var health:float=maxf(0.15,(float(component_effects.get("rotor_front",1.0))+float(component_effects.get("rotor_rear",1.0)))*0.5)
	var half_weight:=current_mass()*G/(2.0*health)
	var vi:=sqrt(half_weight/(2.0*rho*area))
	var theta:=half_weight/(rho*area*tip*tip*_blade_ct_slope())+1.5*vi/tip
	return clampf((theta-0.012)/_blade_pitch_range(),0.0,1.0)

func telemetry()->Dictionary:
	var data:=super.telemetry()
	data.merge({"rotor_layout":"tandem","rotor_thrusts_n":rotor_thrusts.duplicate(),"rotor_inflows_mps":rotor_inflows.duplicate(),"rotor_collectives":rotor_collectives.duplicate(),"rotor_azimuths":rotor_azimuths.duplicate(),"rotor_reaction_torques_nm":rotor_reaction_torques.duplicate(),"tandem_moment_nm":tandem_moment,"tail_rotor_thrust_n":0.0,"rotor_front_azimuth":rotor_azimuths[0],"rotor_rear_azimuth":rotor_azimuths[1],"rotor_front_rpm":rotor_rpm,"rotor_rear_rpm":rotor_rpm,"rotor_front_cyclic":rotor_discs[0],"rotor_rear_cyclic":rotor_discs[1]})
	return data

func serialize_state()->Dictionary:
	var data:=super.serialize_state()
	data["tandem_rotor"]={"inflows":rotor_inflows.duplicate(),"thrusts":rotor_thrusts.duplicate(),"collectives":rotor_collectives.duplicate(),"azimuths":rotor_azimuths.duplicate(),"reactions":rotor_reaction_torques.duplicate()}
	return data

func restore_state(data:Dictionary)->bool:
	var state:Variant=data.get("tandem_rotor")
	if not state is Dictionary:return false
	for key in ["inflows","thrusts","collectives","azimuths","reactions"]:
		var values:Variant=state.get(key)
		if not values is Array or values.size()!=2:return false
		for v in values:
			if not _finite_number(v) or absf(float(v))>100000000.0:return false
	for i in 2:
		if float(state.inflows[i])<0.0 or float(state.thrusts[i])<0.0 or float(state.collectives[i])<0.0 or float(state.collectives[i])>1.0:return false
	if not super.restore_state(data):return false
	rotor_inflows.assign(state.inflows);rotor_thrusts.assign(state.thrusts);rotor_collectives.assign(state.collectives)
	rotor_azimuths.assign(state.azimuths);rotor_reaction_torques.assign(state.reactions)
	for i in 2:
		var sign_front:=1.0 if i==0 else -1.0
		var a:=atan(cyclic.y*0.045)
		rotor_discs[i]=Vector2(atan((cyclic.x*0.12+sign_front*pedal*0.08)*cos(a))/0.12,a/0.12)
	return true
