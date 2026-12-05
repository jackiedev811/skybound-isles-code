extends Node3D
## Live mission actors and rescue apparatus. No per-frame pose/velocity injection.
const Facade = preload("res://vehicle_facade.gd")
const Catalog = preload("res://aircraft_catalog.gd")
const Damage = preload("res://damage_state.gd")
var receiver_damage = Damage.new()
var world: Object
var player: Object
var fleet: Array = []
var receiver: RefCounted
var actor_visual: Node3D
var person: Node3D
var cable: MeshInstance3D
var mission_id := ""
var site_id := ""
var site_position := Vector3.ZERO
var operation := "idle"
var hoist_mode := "stopped"
var cable_length := 0.0
var search_hold := 0.0
var hoist_hold := 0.0
var identify_hold := 0.0
var survivor_located := false
var survivor_attached := false
var survivors_onboard := 0
var identified := false
var elapsed := 0.0
var event_sequence := 0
var events: Array = []
var _last_transfer := 0.0
var _pending_transfer := 0.0
var _actor_profile_id := ""
var _orbit_center := Vector3.ZERO
var _visuals_enabled := true
var _speed_integral := 0.0
var _formation_integral := 0.0
var _altitude_integral := 0.0
var _station_hold := 0.0
var _contact_ready := false
var _approach_offset := 8.0

func configure(terrain: Object, aircraft_model: Object, profiles: Array, visuals_enabled := true) -> void:
	world=terrain
	player=aircraft_model
	fleet=profiles
	_visuals_enabled=visuals_enabled

func start_for_mission(id: String, target_site := "") -> bool:
	clear()
	mission_id=id
	site_id=target_site
	if id.ends_with("_rescue"):
		if not _resolve_site(target_site): return false
		operation="rescue"
		if _visuals_enabled: _build_rescue_visuals()
		return true
	if id.ends_with("_tanker") or id.ends_with("_identify"):
		operation="tanker" if id.ends_with("_tanker") else "identify"
		_actor_profile_id="tempest_f7"
		var profile := _profile(_actor_profile_id)
		if profile.is_empty(): clear(); return false
		receiver=Facade.new()
		_orbit_center=Vector3(player.position.x,maxf(player.position.y if not player.grounded else player.position.y+650.0,900.0),player.position.z)
		var spawn := _orbit_center+Vector3(2200,0,0)
		var initial_heading:=0.0
		if operation=="tanker":
			initial_heading=player.heading
			spawn=_orbit_center+Basis(Vector3.UP,initial_heading)*Vector3(15,-8,120)
			if not player.grounded:
				spawn=player.refuel_contact_point()-Basis(player.orientation)*Vector3(profile.refuel_receiver.position)+Basis(Vector3.UP,initial_heading)*Vector3(15,-8,120)
		receiver.configure(profile,spawn,initial_heading)
		receiver_damage.configure(profile)
		# Initial mission placement only; subsequent motion comes from the backend.
		receiver.grounded=false
		receiver.has_flown=true
		receiver.gear_down=false
		receiver.gear_extension=0.0
		receiver.flaps=0
		receiver.flap_extension=0.0
		var initial_speed:float=clampf(player.speed,95.0,140.0) if operation=="tanker" and not player.grounded else 125.0
		receiver.speed=initial_speed
		receiver.velocity=player.velocity if operation=="tanker" and not player.grounded else Basis(Vector3.UP,initial_heading)*Vector3(0,0,-initial_speed)
		receiver.trim=receiver.trim_for_speed(initial_speed)
		receiver.pitch=receiver.trim_angle(initial_speed)
		receiver.orientation=Quaternion(Basis.from_euler(Vector3(receiver.pitch,initial_heading,0)))
		receiver.throttle=0.55
		receiver.engine_spools.fill(0.75)
		receiver.fuel=0.35
		receiver.set_autopilot(true,spawn.y,initial_heading)
		if operation=="tanker":
			player.set_refuel_receiver(receiver)
			player.set_externally_synchronized_transfer(true)
			_last_transfer=float(player.telemetry().get("transferred_total_kg",0.0))
		if _visuals_enabled:
			actor_visual=Catalog.create_aircraft(profile)
			add_child(actor_visual)
			actor_visual.build(Catalog.visual_profile(profile))
			actor_visual.set_view_mode("external")
			_update_visuals(0.0)
		return true
	operation="idle"
	return true

func clear() -> void:
	if is_instance_valid(player) and player.has_method("set_refuel_receiver"):
		player.set_refuel_receiver(null)
		if player.has_method("set_externally_synchronized_transfer"): player.set_externally_synchronized_transfer(false)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	receiver=null; actor_visual=null; person=null; cable=null
	receiver_damage=Damage.new()
	mission_id=""; site_id=""; operation="idle"; hoist_mode="stopped"
	cable_length=0.0; search_hold=0.0; hoist_hold=0.0; identify_hold=0.0
	survivor_located=false; survivor_attached=false; survivors_onboard=0; identified=false
	elapsed=0.0; event_sequence=0; events.clear(); _last_transfer=0.0; _pending_transfer=0.0; _speed_integral=0.0; _formation_integral=0.0; _altitude_integral=0.0; _station_hold=0.0; _contact_ready=false; _approach_offset=8.0

func _profile(id: String) -> Dictionary:
	for profile: Dictionary in fleet:
		if str(profile.get("id",""))==id: return profile
	return {}

func _resolve_site(id: String) -> bool:
	if not is_instance_valid(world) or not world.has_method("get_mission_site"): return false
	var site: Dictionary=world.get_mission_site(id)
	if site.is_empty(): return false
	site_position=site.get("position",Vector3.ZERO)
	return site_position.is_finite()

func command(name: String, _value: Variant = true) -> bool:
	if operation!="rescue" or not survivor_located or survivors_onboard>0: return false
	if name=="hoist_lower": hoist_mode="lowering"; return true
	if name=="hoist_raise": hoist_mode="raising"; return true
	if name=="hoist_stop": hoist_mode="stopped"; return true
	return false

func step(dt: float, paused := false, finalize_fuel := true) -> void:
	if paused or dt<=0.0 or not is_finite(dt) or operation=="idle": return
	elapsed+=dt
	if is_instance_valid(receiver):
		receiver_damage.tick(dt)
		_step_actor(dt)
		if operation=="tanker":
			if finalize_fuel: finalize_transfer(dt)
		else: _step_identification(dt)
	if operation=="rescue": _step_rescue(dt)
	if _visuals_enabled: _update_visuals(dt)

func finalize_transfer(dt:float) -> void:
	if operation!="tanker" or not is_instance_valid(receiver) or dt<=0.0 or not is_finite(dt): return
	player.advance_transfer(dt)
	var total:=float(player.telemetry().get("transferred_total_kg",0.0))
	if total>_last_transfer+0.00001: _pending_transfer+=total-_last_transfer
	if _pending_transfer>=5.0 or (_pending_transfer>0.00001 and str(player.telemetry().get("transfer_state",""))!="transferring"):
		_emit("refuel_transferred_kg",_pending_transfer)
		_pending_transfer=0.0
	_last_transfer=total

func _step_actor(dt: float) -> void:
	if receiver.crashed: return
	receiver.wind=player.wind
	receiver.turbulence=player.turbulence
	var offset: Vector3=receiver.position-_orbit_center
	var angle:=atan2(offset.z,offset.x)-0.30
	var goal:=_orbit_center+Vector3(cos(angle)*2200.0,0,sin(angle)*2200.0)
	var target_speed:=125.0
	var following:=false
	var along_error:=0.0
	var leader_speed:=125.0
	# The receiver follows the actual contact station through flight controls only.
	if operation=="tanker" and not player.grounded and receiver.position.distance_to(player.position)<3500.0:
		var connector:Vector3=receiver.profile.get("refuel_receiver",{}).get("position",Vector3.ZERO)
		goal=player.refuel_contact_point()-Basis(receiver.orientation)*connector
		var transfer:Dictionary=player.telemetry()
		var stowed:=str(transfer.get("transfer_state","stowed")) in ["stowed","retracting","damaged"]
		var current_receiver:Vector3=receiver.position+receiver.velocity*dt
		var station_error:=Vector2(goal.x-current_receiver.x,goal.z-current_receiver.z).length()
		var approach_speed:=0.0
		var relative_speed:float=(receiver.velocity-player.velocity).length()
		if stowed:
			_contact_ready=false; _station_hold=0.0
			goal+=Basis(player.orientation).x*550.0+Basis(player.orientation).z*200.0
		else:
			if not _contact_ready:
				_station_hold=_station_hold+dt if station_error<0.45 and relative_speed<0.35 else 0.0
				if _station_hold>=3.0:_contact_ready=true
			elif station_error>0.8 or relative_speed>0.7:
				_contact_ready=false; _station_hold=0.0
			# Ease closure before reaching the port; constant-rate arrival overshoots
			# through the receptacle while the elevator/spool dynamics settle.
			var previous_offset:=_approach_offset
			_approach_offset=move_toward(_approach_offset,0.0 if _contact_ready else 8.0,dt*(minf(0.25,_approach_offset*0.16) if _contact_ready else 1.0))
			approach_speed=(previous_offset-_approach_offset)/dt
			# Keep the port on the lower side of the existing nozzle capture volume.
			# This is a flight-control target, never a connector collision exemption.
			goal.y-=_approach_offset+0.25
		var ahead:Vector3=-Basis(player.orientation).z
		var error:Vector3=goal-(receiver.position+receiver.velocity*dt)
		var along:=error.dot(ahead)
		following=true
		along_error=along
		leader_speed=player.velocity.dot(ahead)
		target_speed=clampf(player.speed+along*0.10,85.0,155.0)
		# Cancel the altitude autopilot's steady trim bias and feed forward
		# the moving station velocity through its existing 0.16/s outer loop.
		var altitude_error:float=goal.y-current_receiver.y
		_altitude_integral=clampf(_altitude_integral+altitude_error*dt*0.04,-8.0,8.0)
		var contact_altitude:float=goal.y+_altitude_integral+(player.velocity.y+approach_speed)/0.16
		# A pure pursuit heading oscillates laterally across the narrow port.
		# Aim against relative lateral motion without setting actor pose/rates.
		var lateral:Vector3=Basis(Vector3.UP,player.heading)*Vector3.RIGHT
		goal-=lateral*(receiver.velocity-player.velocity).dot(lateral)*5.0
		goal+=ahead*maxf(350.0,receiver.speed*5.0)
		goal.y=contact_altitude
	var delta:Vector3=goal-receiver.position
	var heading:=atan2(-delta.x,-delta.z)
	receiver.set_autopilot(true,goal.y,heading)
	var acceleration:=clampf((target_speed-receiver.speed)*0.35,-3.0,3.0)
	if following:
		var heading_axis:Vector3=-Basis(player.orientation).z
		# Integrate only in station: approach windup otherwise causes a long overshoot.
		if absf(along_error)<0.5: _formation_integral=clampf(_formation_integral+along_error*dt*0.002,-0.5,0.5)
		else: _formation_integral=0.0
		acceleration=clampf(along_error*0.15+(leader_speed-receiver.velocity.dot(heading_axis))*1.5+_formation_integral,-3.0,3.0)
		if receiver.speed>155.0: acceleration=minf(acceleration,(155.0-receiver.speed)*0.5)
	# Invert the same jet thrust curve for a force-demand speed controller.
	var telemetry:Dictionary=receiver.telemetry()
	var mass:float=receiver.current_mass()
	var gamma_sine:float=receiver.velocity.y/maxf(receiver.velocity.length(),1.0)
	var demand:=maxf(0.0,float(telemetry.get("drag_n",0.0))+mass*(acceleration+9.80665*gamma_sine))
	var density:float=receiver.density_at(receiver.position.y)
	var mach:=float(telemetry.get("mach",0.0))
	var available:float=float(receiver.profile.dry_thrust_n)*pow(density/1.225,0.70)*clampf(1.0-0.18*mach+0.12*mach*mach,0.83,1.18)
	var desired_useful:=sqrt(clampf(demand/maxf(available,1.0),0.0,1.0))
	receiver.throttle=clampf(((0.13+0.87*desired_useful)-0.16)/0.84*0.88,0.05,0.87)
	receiver.step(dt,Vector3.ZERO,world)

func _step_identification(dt:float) -> void:
	if identified or player.crashed or receiver.crashed or player.grounded: return
	var offset:Vector3=receiver.position-player.position
	var range_m:=offset.length()
	var relative:float=(receiver.velocity-player.velocity).length()
	var forward:Vector3=-Basis(player.orientation).z
	var in_view:=range_m>=80.0 and range_m<=600.0 and relative<=30.0 and forward.dot(offset.normalized())>0.75
	identify_hold=identify_hold+dt if in_view else 0.0
	if identify_hold>=5.0:
		identified=true
		_emit("target_identified",1.0)

func _step_rescue(dt:float) -> void:
	if player.crashed:
		hoist_mode="stopped"
		return
	var offset:Vector3=player.position-site_position
	var horizontal:=Vector2(offset.x,offset.z).length()
	var agl:=offset.y
	var speed:float=player.velocity.length()
	if not survivor_located:
		search_hold=search_hold+dt if horizontal<400.0 and agl>5.0 and agl<200.0 and speed<35.0 and _line_of_sight(player.position,site_position+Vector3(0,1,0)) else 0.0
		if search_hold>=3.0:
			survivor_located=true
			_emit("survivor_located",1.0)
	if survivors_onboard>0: return
	var terrain_y:float=world.height_at(player.position.x,player.position.z)
	var reachable_length:=clampf(player.position.y-terrain_y-2.8,0.0,40.0)
	if hoist_mode=="lowering": cable_length=minf(reachable_length,cable_length+dt*1.5)
	elif hoist_mode=="raising": cable_length=maxf(0.0,cable_length-dt*1.5)
	var hook:Vector3=player.position+Vector3(0,-2.0-cable_length,0)
	var stable:=horizontal<3.0 and agl>=5.0 and agl<=43.0 and speed<1.0 and absf(player.bank)<0.15 and absf(player.pitch)<0.15
	if not survivor_attached:
		hoist_hold=hoist_hold+dt if survivor_located and stable and hook.distance_to(site_position+Vector3(0,0.8,0))<1.5 else 0.0
		if hoist_hold>=3.0:
			survivor_attached=true
			hoist_mode="raising"
	if survivor_attached:
		# A carried person follows the visible physical cable end; aggressive flight aborts lifting.
		if speed>8.0 or absf(player.bank)>0.5 or absf(player.pitch)>0.5:
			hoist_mode="stopped"
		if cable_length<=1.0:
			survivors_onboard=1
			survivor_attached=false
			hoist_mode="stopped"
			_emit("survivor_hoisted",1.0)

func _line_of_sight(start:Vector3,finish:Vector3) -> bool:
	for index in range(1,24):
		var point:=start.lerp(finish,float(index)/24.0)
		if world.height_at(point.x,point.z)>point.y: return false
	return true

func _emit(kind:String,amount:float) -> void:
	event_sequence+=1
	events.append({"id":mission_id+":"+str(event_sequence),"type":kind,"amount":amount,"site_id":site_id})
func apply_collision_impact(impact:Dictionary) -> void:
	if not is_instance_valid(receiver): return
	var impulse:Vector3=impact.get("impulse",Vector3.ZERO)
	var point:Vector3=impact.get("point",receiver.position)
	if not impulse.is_finite() or not point.is_finite(): return
	var basis:=Basis(receiver.orientation)
	var inertia:Vector3=receiver.collision_inertia()
	var torque:Vector3=basis.transposed()*(point-receiver.position).cross(impulse)
	var angular_delta:=Vector3(torque.x/maxf(inertia.x,1.0),torque.y/maxf(inertia.y,1.0),torque.z/maxf(inertia.z,1.0))
	receiver.apply_collision_response(Transform3D(basis,receiver.position),receiver.velocity+impulse/maxf(receiver.current_mass(),1.0),receiver.angular_velocity+angular_delta)
	var contact:Dictionary={"component":str(impact.get("target_component","fuselage")),"target_id":str(impact.get("source_actor_id","player")),"target_kind":"aircraft","normal":impact.get("normal",Vector3.UP),"point":point,"normal_speed":float(impact.get("normal_speed",0.0)),"impulse_ns":impulse.length(),"material":"airframe","support":false}
	receiver_damage.apply_contact(contact,{"velocity":receiver.velocity})
	receiver_damage.apply_to_backend(receiver)
	if receiver_damage.fatal: receiver.crash("Airframe destroyed by collision")
	if is_instance_valid(actor_visual):actor_visual.update_component_damage(receiver_damage.visual_states())

func actors() -> Array:
	if not is_instance_valid(receiver): return []
	return [{"id":"mission_receiver","model":receiver,"profile":receiver.profile,"visual":actor_visual}]

func drain_events() -> Array:
	var result:=events.duplicate(true)
	events.clear()
	return result
func status() -> Dictionary:
	return {"operation":operation,"site_id":site_id,"site_position":site_position,"refuel_approach_phase":"contact" if _contact_ready else "align_below","refuel_station_hold_s":_station_hold,"survivor_located":survivor_located,"survivors_onboard":survivors_onboard,"rescue_payload_kg":90.0*(survivors_onboard+int(survivor_attached)),"hoist_mode":hoist_mode,"cable_length_m":cable_length,"hoist_attached":survivor_attached,"search_hold_s":search_hold,"identify_hold_s":identify_hold,"target_identified":identified,"target_position":receiver.position if is_instance_valid(receiver) else site_position,"target_crashed":receiver.crashed if is_instance_valid(receiver) else false,"receiver_distance_m":player.refuel_contact_point().distance_to(receiver.position+Basis(receiver.orientation)*Vector3(receiver.profile.get("refuel_receiver",{}).get("position",Vector3.ZERO))) if is_instance_valid(receiver) and operation=="tanker" else INF}

func _build_rescue_visuals() -> void:
	person=Node3D.new(); add_child(person)
	var body:=MeshInstance3D.new(); var mesh:=CapsuleMesh.new()
	mesh.radius=0.24; mesh.height=1.5; body.mesh=mesh
	var material:=StandardMaterial3D.new(); material.albedo_color=Color("ff822c")
	body.material_override=material; body.position.y=0.8; person.add_child(body)
	cable=MeshInstance3D.new(); var shaft:=CylinderMesh.new()
	shaft.top_radius=0.035; shaft.bottom_radius=0.035; shaft.height=1.0; cable.mesh=shaft
	var rope:=StandardMaterial3D.new(); rope.albedo_color=Color("d6d9da"); cable.material_override=rope
	add_child(cable)
func _update_visuals(dt:float) -> void:
	if is_instance_valid(actor_visual) and is_instance_valid(receiver):
		actor_visual.transform=Catalog.visual_transform(receiver)
		actor_visual.animate(dt,receiver.throttle,receiver.gear_down,receiver.flaps)
		actor_visual.update_instruments(receiver.telemetry())
		actor_visual.update_component_damage(receiver_damage.visual_states())
	if is_instance_valid(person):
		person.visible=survivors_onboard==0
		person.position=player.position+Vector3(0,-2.0-cable_length-0.8,0) if survivor_attached else site_position
	if is_instance_valid(cable):
		cable.visible=cable_length>0.1 and survivors_onboard==0
		cable.position=player.position+Vector3(0,-2.0-cable_length*0.5,0)
		cable.scale=Vector3(1,maxf(0.01,cable_length),1)

func serialize() -> Dictionary:
	return {"version":1,"mission_id":mission_id,"site_id":site_id,"operation":operation,"hoist_mode":hoist_mode,"cable_length":cable_length,"search_hold":search_hold,"hoist_hold":hoist_hold,"identify_hold":identify_hold,"survivor_located":survivor_located,"survivor_attached":survivor_attached,"survivors_onboard":survivors_onboard,"identified":identified,"elapsed":elapsed,"event_sequence":event_sequence,"events":events.duplicate(true),"last_transfer":_last_transfer,"pending_transfer":_pending_transfer,"speed_integral":_speed_integral,"formation_integral":_formation_integral,"altitude_integral":_altitude_integral,"station_hold":_station_hold,"contact_ready":_contact_ready,"approach_offset":_approach_offset,"orbit_center":[_orbit_center.x,_orbit_center.y,_orbit_center.z],"receiver_damage":receiver_damage.serialize_state(),"receiver":receiver.serialize_state() if is_instance_valid(receiver) else {}}
func restore(data:Dictionary, keep_actor := false) -> bool:
	if int(data.get("version",0))!=1: return false
	for key in ["cable_length","search_hold","hoist_hold","identify_hold","elapsed","last_transfer"]:
		if not data.get(key) is float and not data.get(key) is int: return false
		if not is_finite(float(data[key])) or float(data[key])<0.0: return false
	for key in ["speed_integral","formation_integral","pending_transfer","altitude_integral"]:
		if not is_finite(float(data.get(key,0.0))): return false
	for key in ["survivor_located","survivor_attached","identified"]:
		if not data.get(key,false) is bool: return false
	if not data.get("events",[]) is Array or data.get("events",[]).size()>4096: return false
	for receipt in data.get("events",[]):
		if not receipt is Dictionary or str(receipt.get("id","")).is_empty(): return false
		if not is_finite(float(receipt.get("amount",-1.0))) or float(receipt.get("amount",-1.0))<0.0: return false
	var center:Variant=data.get("orbit_center",[])
	if not center is Array or center.size()!=3: return false
	if keep_actor:
		if str(data.get("mission_id",""))!=mission_id or str(data.get("site_id",""))!=site_id: return false
		if not data.get("receiver",{}).is_empty() and not is_instance_valid(receiver): return false
	elif not start_for_mission(str(data.get("mission_id","")),str(data.get("site_id",""))): return false
	if is_instance_valid(receiver):
		if not receiver.restore_state(data.get("receiver",{})): clear(); return false
		if data.has("receiver_damage") and not receiver_damage.restore_state(data.receiver_damage): clear(); return false
		receiver_damage.apply_to_backend(receiver)
		_orbit_center=Vector3(float(center[0]),float(center[1]),float(center[2]))
		if not _orbit_center.is_finite(): clear(); return false
		if operation=="tanker" and not keep_actor:
			player.set_refuel_receiver(receiver)
			player.set_externally_synchronized_transfer(true)
	hoist_mode=str(data.get("hoist_mode","stopped"))
	if hoist_mode not in ["lowering","raising","stopped"]: clear(); return false
	cable_length=clampf(float(data.cable_length),0.0,40.0)
	search_hold=float(data.search_hold); hoist_hold=float(data.hoist_hold); identify_hold=float(data.identify_hold)
	survivor_located=bool(data.get("survivor_located",false)); survivor_attached=bool(data.get("survivor_attached",false))
	survivors_onboard=clampi(int(data.get("survivors_onboard",0)),0,1); identified=bool(data.get("identified",false))
	elapsed=float(data.elapsed); event_sequence=maxi(0,int(data.get("event_sequence",0)))
	events=data.get("events",[]).duplicate(true); _last_transfer=float(data.last_transfer)
	_pending_transfer=maxf(0.0,float(data.get("pending_transfer",0.0)))
	_speed_integral=clampf(float(data.get("speed_integral",0.0)),-0.35,0.35)
	_formation_integral=clampf(float(data.get("formation_integral",0.0)),-0.5,0.5)
	_altitude_integral=clampf(float(data.get("altitude_integral",0.0)),-8.0,8.0)
	_station_hold=maxf(0.0,float(data.get("station_hold",0.0)))
	_contact_ready=bool(data.get("contact_ready",false))
	_approach_offset=clampf(float(data.get("approach_offset",8.0)),0.0,8.0)
	if _visuals_enabled: _update_visuals(0.0)
	return true

func capture_transaction() -> Dictionary:
	var runtime:Dictionary={}
	if is_instance_valid(receiver):
		for property:Dictionary in receiver.backend.get_property_list():
			if (int(property.get("usage",0)) & PROPERTY_USAGE_SCRIPT_VARIABLE)==0: continue
			var key:=str(property.name)
			if key in ["script","profile"]: continue
			var value:Variant=receiver.backend.get(key)
			runtime[key]=value.duplicate(true) if value is Dictionary or value is Array else value
	return {"state":serialize(),"receiver_object":receiver,"receiver_runtime":runtime}

func restore_transaction(checkpoint:Dictionary) -> bool:
	# In-place frame rollback preserves the exact live receiver reference and player link.
	if checkpoint.get("receiver_object")!=receiver: return false
	if not restore(checkpoint.get("state",{}),true): return false
	if is_instance_valid(receiver):
		for key:String in checkpoint.get("receiver_runtime",{}):
			var value:Variant=checkpoint.receiver_runtime[key]
			receiver.backend.set(key,value.duplicate(true) if value is Dictionary or value is Array else value)
	if _visuals_enabled: _update_visuals(0.0)
	return true
