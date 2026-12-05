class_name FlightCollisionSystem
extends RefCounted
const Gear161 = preload("res://gear_pose161.gd")
const Gear165 = preload("res://gear_pose165.gd")
const Skid170 = preload("res://bell_skid_pose170.gd")
## Bounded continuous component contacts. World/visuals author the actual primitives.
## Swept capsule-vs-solid queries use conservative advancement, not endpoint overlap.
const Damage = preload("res://damage_state.gd")
const MAX_COMPONENTS := 64
const MAX_OBSTACLES := 512
const MAX_CONTACTS := 32
const MAX_ITERATIONS := 72
const MAX_TERRAIN_STEPS := 512
const CONTACT_EPS := 0.003
var damage = Damage.new()
var definition: Dictionary = {}
var primitives: Array[Dictionary] = []
var configured := false
var configuration_error := ""
var _contact_permissions: Array[Dictionary] = []
var last_result: Dictionary = {}
var _property_name_cache: Dictionary = {}
var _runtime_name_cache: Dictionary = {}

# Narrow source166 ATR fallback: preserve the existing nominal spring stations.
# Collision spheres use that same axle centre plus already-computed compression.
static func _atr_wheel_fallback166(data:Dictionary)->bool:
	return str(data.get("reference_id","")) in ["atr42_600","atr72_600f"] and int(data.get("reference_geometry_revision",0))==166 and Array(data.get("wheel_support_points",[])).is_empty()

func configure(data: Dictionary) -> void:
	definition = data.duplicate(true)
	primitives.clear()
	configuration_error=""
	_contact_permissions.clear()
	_property_name_cache.clear()
	_runtime_name_cache.clear()
	var specs: Array = definition.get("collision_components", [])
	if specs.is_empty():
		specs = _legacy_components(definition)
		definition.collision_components = specs
	if specs.size()>MAX_COMPONENTS:configuration_error="component_budget"
	for source: Dictionary in specs:
		if primitives.size() >= MAX_COMPONENTS: break
		var id := str(source.get("id", ""))
		var radius := float(source.get("radius", 0.0))
		if id.is_empty() or radius <= 0.0 or not is_finite(radius): continue
		var shape := str(source.get("shape", "sphere"))
		if shape not in ["sphere", "capsule"]: continue
		var a: Vector3 = source.get("a", source.get("center", Vector3.ZERO))
		var b: Vector3 = source.get("b", a) if shape == "capsule" else a
		if not a.is_finite() or not b.is_finite(): continue
		var primitive:Dictionary={"id": id, "group": str(source.get("group", "fuselage")), "a": a, "b": b, "radius": radius, "role": str(source.get("role", "wheel" if id.begins_with("gear_") else "body")),"rotor_assembly_id":str(source.get("rotor_assembly_id",""))}
		if Skid170.active(definition) and source.has("skid_side170"):
			primitive.skid_side170 = str(source.skid_side170)
			primitive.skid_rig170 = definition.skid_rig170
			primitive.skid_cg170 = definition.get("physics_cg_offset",Vector3.ZERO)
		if Gear165.active(definition) and str(source.get("role",""))=="wheel":
			primitive.installation_id=str(source.installation_id)
			primitive.tire_group=str(source.tire_group)
			primitive.gear_rig165=definition.amphibian_rig165
			primitive.gear_cg165=definition.get("physics_cg_offset",Vector3.ZERO)
		if str(source.get("articulation","")) in ["nacelle","nozzle","control_surface"]:
			if not _set_nacelle_metadata(primitive,source):
				configuration_error="nacelle_metadata"
				continue
		primitives.append(primitive)
	# The tanker boom is authored as an articulated shaft, matching the visual pivot.
	for p:Dictionary in primitives:
		if str(p.id)=="tanker_boom":
			var boom:Dictionary=_boom_settings(definition,p.a)
			if boom.is_empty():configuration_error="boom_metadata";continue
			p.pivot=boom.pivot
			p.a=Vector3.ZERO
			p.b=Vector3(0,0,boom.length_m)
			p.angle_max=boom.deployed_angle_rad
			p.articulation="boom"
		elif str(p.id)=="rotor_main" or not str(p.get("rotor_assembly_id","")).is_empty():
			if not _set_rotor_metadata(p,definition):configuration_error="rotor_metadata"
		if str(p.role)=="wheel":
			if _atr_wheel_fallback166(definition) and str(p.id) in ["gear_left","gear_right","gear_nose"]:
				p.wheel_pivot=p.a
			if Gear161.active(definition):
				p.gear_rig161=definition.wheel_rig161
				p.gear_cg161=definition.get("physics_cg_offset",Vector3.ZERO)
			for station:Dictionary in definition.get("wheel_support_points",[]):
				if str(station.id)==str(p.id):p.wheel_pivot=station.get("pivot",station.position+Vector3.UP*float(station.get("radius",p.radius)))
	damage.configure(definition)
	configured = not primitives.is_empty() and configuration_error.is_empty()
	last_result = {}

func _set_rotor_metadata(p:Dictionary,data:Dictionary)->bool:
	var assembly_id:String=str(p.get("rotor_assembly_id",""))
	var assembly:Dictionary={}
	for item:Dictionary in data.get("rotor_assemblies",[]):
		if str(item.id)==assembly_id:assembly=item;break
	if not assembly_id.is_empty() and assembly.is_empty():return false
	p.pivot=assembly.get("pivot",data.get("rotor_mast_position",(Vector3(p.a)+Vector3(p.b))*.5))
	p.neutral_basis=assembly.get("neutral_basis",Basis(Vector3.RIGHT,-deg_to_rad(float(data.get("rotor_mast_tilt_degrees",0)))))
	if not p.pivot is Vector3 or not p.pivot.is_finite() or not p.neutral_basis is Basis or not p.neutral_basis.is_finite():return false
	p.axis=p.neutral_basis*Vector3.UP
	p.phase_key=str(assembly.get("phase_key","rotor_azimuth"))
	p.disc_key=str(assembly.get("disc_key","rotor_disc"))
	p.a=Vector3(p.a)-Vector3(p.pivot);p.b=Vector3(p.b)-Vector3(p.pivot)
	p.articulation="rotor"
	return true

func _legacy_components(data: Dictionary) -> Array[Dictionary]:
	var length := float(data.get("length", 13.4))
	var span := float(data.get("wingspan", 18.2))
	var radius := float(data.get("fuselage_radius", length * 0.049))
	var gear := float(data.get("gear_height", 1.85))
	var track := float(data.get("gear_track", radius * 1.12))
	var main_z := float(data.get("gear_main_z", length * 0.035))
	var nose_z := float(data.get("gear_nose_z", -length * 0.30))
	var out: Array[Dictionary] = [
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-length*.32),"b":Vector3(0,0,length*.33),"radius":radius*.80},
		{"id":"wing_left","group":"wing","shape":"capsule","a":Vector3(-radius,radius*.86,0),"b":Vector3(-span*.48,radius*.86+span*.011,0),"radius":maxf(.12,radius*.20)},
		{"id":"wing_right","group":"wing","shape":"capsule","a":Vector3(radius,radius*.86,0),"b":Vector3(span*.48,radius*.86+span*.011,0),"radius":maxf(.12,radius*.20)},
		{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-span*.17,radius*.8,length*.37),"b":Vector3(span*.17,radius*.8,length*.37),"radius":radius*.16},
		{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,radius*.6,length*.36),"b":Vector3(0,radius*2.7,length*.37),"radius":radius*.18},
		{"id":"gear_left","group":"gear","shape":"sphere","center":Vector3(-track,-gear+.32,main_z),"radius":.32},
		{"id":"gear_right","group":"gear","shape":"sphere","center":Vector3(track,-gear+.32,main_z),"radius":.32},
		{"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-gear+.28,nose_z),"radius":.28}]
	for i in int(data.get("engine_count", 2)):
		var side := -1.0 if i < int(data.get("engine_count",2))/2 else 1.0
		out.append({"id":"engine_%d"%i,"group":"engine","shape":"capsule","a":Vector3(side*span*.19,0,-length*.15),"b":Vector3(side*span*.19,0,length*.02),"radius":radius*.46})
	return out

func capture(backend: Object, transactional: bool = true) -> Dictionary:
	var pose := Transform3D(Basis(backend.get("orientation")), backend.get("position"))
	var mass := float(backend.current_mass()) if backend.has_method("current_mass") else float(backend.get("mass_kg"))
	var inertia := Vector3.ONE * maxf(1.0, mass * 10.0)
	if backend.has_method("collision_inertia"): inertia = backend.collision_inertia()
	elif backend.has_method("_inertia"): inertia = backend._inertia()
	var rpm: Variant = backend.get("rotor_rpm_fraction") if _has_property(backend,"rotor_rpm_fraction") else backend.get("rotor_rpm") if _has_property(backend,"rotor_rpm") else 0.0
	var boom := float(backend.get("boom_extension")) if _has_property(backend,"boom_extension") else 0.0
	var azimuth := float(backend.get("rotor_azimuth")) if _has_property(backend,"rotor_azimuth") else 0.0
	var captured := {"pose":pose,"velocity":backend.get("velocity"),"angular_velocity":backend.get("angular_velocity"),"mass":maxf(1.0,mass),"inertia":inertia,"gear_extension":float(backend.get("gear_extension")),"rotor_rpm_fraction":float(rpm),"boom_extension":boom,"rotor_azimuth":azimuth,"nacelle_blend":float(backend.get("nacelle_blend")) if _has_property(backend,"nacelle_blend") else 0.0,"crashed":bool(backend.get("crashed"))}
	var actor_profile:Dictionary=backend.get("profile")
	if not actor_profile.get("rotor_assemblies",[]).is_empty() or not actor_profile.get("wheel_support_points",[]).is_empty() or _atr_wheel_fallback166(actor_profile):
		var telemetry:Dictionary=backend.telemetry()
		for assembly:Dictionary in actor_profile.get("rotor_assemblies",[]):
			for descriptor:String in ["phase_key","rpm_key","disc_key"]:
				var key:String=str(assembly.get(descriptor,""))
				if not key.is_empty():captured[key]=telemetry.get(key,backend.get(key) if _has_property(backend,key) else Vector2.ZERO if descriptor=="disc_key" else 0.0)
		captured.wheel_compressions_by_id=telemetry.get("wheel_compressions_by_id",{}).duplicate()
		captured.wheel_steering_by_id=telemetry.get("wheel_steering_by_id",{}).duplicate()
		captured.wheel_poses161=telemetry.get("wheel_poses161",{}).duplicate(true)
		captured.wheel_poses165=telemetry.get("wheel_poses165",{}).duplicate(true)
		captured.skid_poses170=telemetry.get("skid_poses170",{}).duplicate(true)
	captured.control_surfaces=backend.get("control_surfaces") if _has_property(backend,"control_surfaces") else Vector3.ZERO
	captured.nozzle_pitch_rad=float(backend.get("nozzle_pitch_rad")) if _has_property(backend,"nozzle_pitch_rad") else 0.0
	captured.rotor_disc=backend.get("cyclic") if _has_property(backend,"cyclic") else Vector2.ZERO
	captured.native_component_health=Dictionary(backend.get("component_health")).duplicate(true) if _has_property(backend,"component_health") else {}
	captured.native_engine_health=Array(backend.get("engine_health")).duplicate() if _has_property(backend,"engine_health") else []
	if transactional and backend.has_method("serialize_state"):
		captured.backend_state=backend.serialize_state().duplicate(true)
		captured.runtime_state=_runtime_snapshot(backend)
		captured.collision_state=serialize_state()
		captured.collision_events=damage._events.duplicate(true)
		captured.contact_permissions=_contact_permissions.duplicate(true)
		captured.dependent_states=[]
		if _has_property(backend,"receiver"):
			var receiver:Variant=backend.get("receiver")
			if receiver is Object and is_instance_valid(receiver) and receiver!=backend and receiver.has_method("serialize_state"):
				captured.dependent_states.append({"object":receiver,"state":receiver.serialize_state().duplicate(true),"runtime_state":_runtime_snapshot(receiver)})
	return captured

func step(dt: float, previous: Dictionary, backend: Object, world: Object, aircraft_obstacles: Array = []) -> Dictionary:
	if dt <= 0.0 or not is_finite(dt): return {"contacts":[],"events":[],"requires_subdivision":false}
	if not configured:
		_rollback(backend,previous)
		return {"contacts":[],"events":[],"requires_subdivision":true,"reason":configuration_error}
	var current := capture(backend,false)
	# A native backend failure must not erase the impact velocity before attribution.
	if bool(current.crashed) and not bool(previous.get("crashed",false)):
		current.velocity = previous.velocity
	var result := query_motion(previous, current, world, aircraft_obstacles, dt)
	if bool(result.requires_subdivision):
		# Explicit conservative stop: the caller may retry with smaller substeps.
		# Never silently advance an unchecked high-speed/over-budget interval.
		result.rollback_complete=_rollback(backend,previous)
		result.events = []
		last_result = result
		return result
	damage.tick(dt)
	_ingest_native_damage(previous,current,backend)
	var response := resolve_contacts(previous,current,result.contacts)
	if bool(response.changed):
		_apply_response(backend,response.pose,response.velocity,response.angular_velocity)
	for contact: Dictionary in result.contacts:
		if float(contact.toi)>float(result.safe_fraction)+.002 or bool(contact.get("permitted",false)) or bool(contact.get("buoyant_support",false)): continue
		damage.apply_contact(contact,{"velocity":current.velocity,"rotor_rpm_fraction":current.rotor_rpm_fraction})
	damage.apply_to_backend(backend)
	if damage.fatal and backend.has_method("crash"):
		backend.crash("Airframe destroyed by collision")
	result.events = damage.drain_events()
	result.debris = damage.debris.duplicate(true)
	result.target_impulses = response.target_impulses
	last_result = result
	return result

func _ingest_native_damage(previous:Dictionary,current:Dictionary,backend:Object)->void:
	# Native overload, overspeed and strut stress happen inside model.step. Import
	# only this accepted interval's health loss into the same component authority
	# used by visuals. Existing component damage is never subtracted a second time.
	var old_health:Dictionary=previous.get("native_component_health",{})
	var new_health:Dictionary=current.get("native_component_health",{})
	var backend_health:Dictionary=backend.get("component_health") if _has_property(backend,"component_health") else {}
	for group:String in ["wing","gear","control","engine"]:
		var old:=float(old_health.get(group,1.0))
		var now:=float(new_health.get(group,old))
		if now>=old-.000000001:continue
		var aggregate:=float(damage.effects().get(group,1.0))
		# Wing/gear are aggregate health; engine/control generic fields are additional
		# multipliers. Fold the latter into components, then remove that extra factor.
		var remaining:=maxf(0.0,aggregate-(old-now)) if group in ["wing","gear"] else aggregate*now/maxf(old,.000000001)
		damage.limit_group_health(group,remaining)
		if backend_health.has(group):backend_health[group]=1.0
	var old_engines:Array=previous.get("native_engine_health",[])
	var new_engines:Array=current.get("native_engine_health",[])
	for i in mini(old_engines.size(),new_engines.size()):
		var lost:=float(old_engines[i])-float(new_engines[i])
		if lost>0.000000001:
			var id:="engine_%d"%i
			var authoritative:=float(damage.effects().get(id,1.0))
			damage.inject_failure(id,authoritative*lost/maxf(float(old_engines[i]),.000000001))

func query_motion(previous: Dictionary, current: Dictionary, world: Object, aircraft_obstacles: Array = [], dt: float = 1.0/60.0) -> Dictionary:
	if not configured:return {"contacts":[],"requires_subdivision":true,"safe_fraction":0.0,"reason":configuration_error}
	if float(definition.get("rotor_rpm_design",0.0))*TAU/60.0*maxf(float(previous.get("rotor_rpm_fraction",0.0)),float(current.get("rotor_rpm_fraction",0.0)))*dt > PI*.90:
		return {"contacts":[],"requires_subdivision":true,"safe_fraction":0.0,"reason":"rotor_motion_budget"}
	for assembly:Dictionary in definition.get("rotor_assemblies",[]):
		var rpm_key:String=str(assembly.get("rpm_key","rotor_rpm_fraction"))
		if float(assembly.get("rpm_design",0))*TAU/60.0*maxf(float(previous.get(rpm_key,0)),float(current.get(rpm_key,0)))*dt>PI*.90:
			return {"contacts":[],"requires_subdivision":true,"safe_fraction":0.0,"reason":"rotor_assembly_motion_budget"}
	var from_pose: Transform3D = previous.pose
	var to_pose: Transform3D = current.pose
	var bounds := _motion_bounds(previous,current)
	var obstacles: Array = world.get_collision_obstacles(bounds) if world.has_method("get_collision_obstacles") else []
	obstacles = obstacles.duplicate(true)
	obstacles.append_array(aircraft_obstacles)
	var result := {"contacts":[],"requires_subdivision":false,"safe_fraction":1.0,"obstacle_count":obstacles.size(),"component_count":primitives.size(),"reason":""}
	if obstacles.size() > MAX_OBSTACLES:
		result.requires_subdivision = true
		result.reason = "obstacle_budget"
		return result
	# Endpoint-pivot interpolation is exact for a stationary body and one hinge.
	# When both rotate, bound the nonlinear remainder; subdivide rather than
	# treating a pivot's curved path as an unchecked straight chord.
	for part:Dictionary in primitives:
		if str(part.get("articulation","")) in ["nacelle","nozzle","control_surface"]:
			var delta:float=absf(float(part.angle_max)*(_actuator_value(part,current)-_actuator_value(part,previous)))
			if _hinge_curve_error(previous.pose,current.pose,part.pivot,part.a,part.b,delta)>CONTACT_EPS*.5:
				result.requires_subdivision=true;result.reason="compound_articulation_budget";return result
	for obstacle:Dictionary in obstacles:
		if str(obstacle.get("articulation","")) in ["nacelle","nozzle","control_surface"]:
			var delta:float=absf(float(obstacle.articulation_angle)-float(obstacle.previous_articulation_angle))
			if _hinge_curve_error(obstacle.previous_body_transform,obstacle.body_transform,obstacle.articulation_pivot,obstacle.a,obstacle.b,delta)>CONTACT_EPS*.5:
				result.requires_subdivision=true;result.reason="compound_articulation_budget";return result
	var found: Array[Dictionary] = []
	for primitive: Dictionary in primitives:
		if damage.components.has(str(primitive.id)) and bool(damage.components[str(primitive.id)].detached): continue
		if str(primitive.role) == "wheel" and float(current.get("gear_extension",1.0)) < .95 and not primitive.has("gear_rig165"): continue
		var poses:=_component_poses(primitive,previous,current)
		var part_start:Transform3D=poses[0]
		var part_end:Transform3D=poses[1]
		var terrain := _sweep_terrain(primitive,part_start,part_end,world)
		if bool(terrain.get("overflow",false)):
			result.requires_subdivision = true
			result.reason = "terrain_budget"
			return result
		if terrain.has("toi"):
			var water:bool=world.has_method("water_at") and world.water_at(terrain.point)
			found.append(_contact(primitive,terrain,{"id":"terrain","kind":"terrain","material":"water" if water else "soil","water":water,"velocity":Vector3.ZERO},previous,current,dt))
		var primitive_bounds := _primitive_motion_bounds(primitive,part_start,part_end)
		for obstacle: Dictionary in obstacles:
			var target_bounds := _obstacle_bounds(obstacle,dt)
			if not primitive_bounds.intersects(target_bounds): continue
			var hit := _sweep_solid(primitive,part_start,part_end,obstacle,dt)
			if bool(hit.get("overflow",false)):
				result.requires_subdivision = true
				result.reason = "advancement_budget"
				return result
			if hit.has("toi"):
				found.append(_contact(primitive,hit,obstacle,previous,current,dt))
	found.sort_custom(func(a:Dictionary,b:Dictionary):
		if absf(float(a.toi)-float(b.toi)) > .000001: return float(a.toi)<float(b.toi)
		return str(a.component)+str(a.target_id)<str(b.component)+str(b.target_id))
	var contacts: Array[Dictionary] = []
	var pairs := {}
	var unique:Array[Dictionary]=[]
	for c: Dictionary in found:
		c.permitted=_connector_permits(c,previous,current)
		# A catalog can approximate one fuselage with many same-ID shapes. Keep
		# exempt port contact separate from an off-port contact on that same body.
		var pair := str(c.component)+"|"+str(c.target_id)+("|connector" if bool(c.permitted) else "|solid")
		if pairs.has(pair): continue
		pairs[pair] = true
		unique.append(c)
		if not bool(c.support) and not bool(c.permitted) and (float(c.normal_speed) > .01 or float(c.penetration)>.01):
			result.safe_fraction = minf(float(result.safe_fraction),float(c.toi))
	# Resolve only the reachable first impact manifold. Later contacts belong to
	# the next motion query; they cannot damage objects behind an earlier wall.
	for support_pass in [false,true]:
		for c:Dictionary in unique:
			if bool(c.support)!=support_pass or float(c.toi)>float(result.safe_fraction)+.002:continue
			if contacts.size()<MAX_CONTACTS:contacts.append(c)
	result.candidate_contact_count=unique.size()
	result.contact_budget_limited=unique.size()>MAX_CONTACTS
	result.contacts = contacts
	return result

func set_contact_permissions(values:Array)->void:
	# These are exact in-game connector contacts, never whole-aircraft immunity.
	_contact_permissions.clear()
	for value:Variant in values:
		if _contact_permissions.size()>=4:break
		if not value is Dictionary or str(value.get("kind",""))!="refuel_connector" or not bool(value.get("compatible",false)):continue
		if str(value.get("target_actor_id","")).is_empty():continue
		if not value.get("point") is Vector3 or not value.get("source_tip") is Vector3:continue
		if not Vector3(value.point).is_finite() or not Vector3(value.source_tip).is_finite():continue
		var permission:Dictionary=value.duplicate(true)
		permission.radius=clampf(float(value.get("radius",.60)),.05,.75)
		_contact_permissions.append(permission)

func _connector_permits(contact:Dictionary,previous:Dictionary,current:Dictionary)->bool:
	if str(definition.get("family",""))!="tanker" or str(contact.component)!="tanker_boom" or str(contact.target_kind)!="aircraft" or str(contact.target_component)!="fuselage":return false
	var fraction:=clampf(float(contact.get("toi",1.0)),0.0,1.0)
	if lerpf(float(previous.get("boom_extension",0.0)),float(current.get("boom_extension",0.0)),fraction)<.97 or Vector3(contact.relative_velocity).length()>1.3 or float(contact.alignment)<.97:return false
	var body_pose:=Transform3D(previous.pose).interpolate_with(current.pose,fraction)
	var euler:Vector3=body_pose.basis.get_euler()
	if absf(euler.x)>.18 or absf(euler.z)>.18:return false
	var tip:=Vector3.INF
	var current_tip:=Vector3.INF
	for p:Dictionary in primitives:
		if str(p.id)=="tanker_boom":
			var poses:=_component_poses(p,previous,current)
			current_tip=Transform3D(poses[1])*Vector3(p.b)
			tip=Transform3D(poses[0]).interpolate_with(poses[1],fraction)*Vector3(p.b)
			break
	for permission:Dictionary in _contact_permissions:
		if str(permission.target_actor_id)!=str(contact.target_actor_id):continue
		if current_tip.distance_to(permission.source_tip)>.75:continue
		var port:Vector3=permission.point
		if contact.has("target_current_body_pose"):
			# Permission coordinates describe the current actors, whereas a sweep
			# contact can precede them by metres. Carry the authored port back to TOI.
			var now:Transform3D=contact.target_current_body_pose
			var at_contact:Transform3D=contact.target_body_pose
			port=at_contact.origin+at_contact.basis*(now.basis.transposed()*(port-now.origin))
		if tip.distance_to(port)>1.4:continue
		if Vector3(contact.point).distance_to(port)<=float(permission.radius):return true
	return false

func _contact(p:Dictionary, hit:Dictionary, obstacle:Dictionary, previous:Dictionary, current:Dictionary, dt:float)->Dictionary:
	var fraction := float(hit.toi)
	var pose:Transform3D = Transform3D(previous.pose).interpolate_with(current.pose,fraction)
	var point:Vector3 = hit.point
	var velocity:Vector3 = Vector3(previous.velocity).lerp(current.velocity,fraction)
	var supplied_omega:Vector3 = pose.basis * Vector3(previous.angular_velocity).lerp(current.angular_velocity,fraction)
	# The COM velocity is authoritative. Never finite-difference translated world
	# points: at kilometre coordinates tiny intervals disappear in float32, turning
	# two co-moving aircraft into a fictitious full-airspeed scraping collision.
	var body_omega:=_swept_angular_velocity(Transform3D(previous.pose).basis,Transform3D(current.pose).basis,dt)
	if body_omega.length_squared()<1e-12:body_omega=supplied_omega
	var surface_velocity:=velocity+body_omega.cross(point-pose.origin)
	var articulation:=str(p.get("articulation",""))
	if articulation in ["boom","rotor","nacelle","nozzle","control_surface"]:
		var pivot:Vector3=pose.origin+pose.basis*Vector3(p.pivot)
		var axis:Vector3=p.axis if articulation in ["nacelle","nozzle","control_surface"] else Vector3.RIGHT if articulation=="boom" else Vector3(p.get("axis",Vector3.UP))
		var angle_delta:float=float(p.angle_max)*(_actuator_value(p,current)-_actuator_value(p,previous)) if articulation in ["nacelle","nozzle","control_surface"] else float(p.get("angle_max",.315))*(float(current.get("boom_extension",0.0))-float(previous.get("boom_extension",0.0))) if articulation=="boom" else wrapf(float(current.get(str(p.get("phase_key","rotor_azimuth")),0.0))-float(previous.get(str(p.get("phase_key","rotor_azimuth")),0.0)),-PI,PI)
		var local_omega:Vector3=_swept_angular_velocity(_rotor_local_basis(p,previous),_rotor_local_basis(p,current),dt) if articulation=="rotor" else axis*(angle_delta/maxf(dt,.000001))
		surface_velocity+=(pose.basis*local_omega).cross(point-pivot)
	var target_pose:Transform3D=Transform3D(obstacle.get("previous_body_transform",obstacle.get("body_transform",obstacle.get("transform",Transform3D.IDENTITY)))).interpolate_with(obstacle.get("body_transform",obstacle.get("transform",Transform3D.IDENTITY)),fraction)
	var other_velocity:Vector3=Vector3(obstacle.get("previous_velocity",obstacle.get("velocity",Vector3.ZERO))).lerp(obstacle.get("velocity",Vector3.ZERO),fraction)
	var supplied_target_omega:Vector3=target_pose.basis*Vector3(obstacle.get("previous_angular_velocity",obstacle.get("angular_velocity",Vector3.ZERO))).lerp(obstacle.get("angular_velocity",Vector3.ZERO),fraction)
	var target_omega:=Vector3.ZERO
	if obstacle.has("previous_body_transform"):
		target_omega=_swept_angular_velocity(Transform3D(obstacle.previous_body_transform).basis,Transform3D(obstacle.get("body_transform",target_pose)).basis,dt)
	# Match the actual interpolated contact path, including the first steering
	# interval; endpoint-rate interpolation could halve the swept angular speed.
	if target_omega.length_squared()<1e-12:target_omega=supplied_target_omega
	other_velocity+=target_omega.cross(point-target_pose.origin)
	if str(obstacle.get("articulation","")) in ["nacelle","nozzle","control_surface","boom","rotor"]:
		var target_pivot:Vector3=target_pose.origin+target_pose.basis*Vector3(obstacle.articulation_pivot)
		var target_axis:Vector3=target_pose.basis*Vector3(obstacle.articulation_axis)
		var target_rate:float=(float(obstacle.articulation_angle)-float(obstacle.previous_articulation_angle))/maxf(dt,.000001)
		var local_rate:Variant=_swept_angular_velocity(obstacle.previous_articulation_basis,obstacle.articulation_basis,dt) if obstacle.get("articulation","")=="rotor" and obstacle.has("previous_articulation_basis") else null
		other_velocity+=((target_pose.basis*Vector3(local_rate)) if local_rate is Vector3 else target_axis*target_rate).cross(point-target_pivot)
	var relative:=surface_velocity-other_velocity
	var surface_velocity_offset:=surface_velocity-(velocity+supplied_omega.cross(point-pose.origin))
	var normal:Vector3 = hit.normal
	var closing := maxf(0.0,-relative.dot(normal))
	var tangent := (relative-normal*relative.dot(normal)).length()
	var kind := str(obstacle.get("kind","obstacle"))
	# Retained stowed165 tires may enter the water plane with the floats.
	# Float displacement owns support; soil, piers and other solids stay collidable.
	var stowed165_water:bool=Gear165.active(definition) and p.has("gear_rig165") and str(p.role)=="wheel" and kind=="terrain" and bool(definition.get("floatplane",false)) and bool(obstacle.get("water",false)) and float(current.get("gear_extension",1.0))<.15 and normal.y>.55
	var buoyant_support:bool=str(p.role)=="float_hull" and bool(definition.get("floatplane",false)) and bool(obstacle.get("water",false)) and float(current.get("gear_extension",1))<.15 and normal.y>.55 or stowed165_water
	var support:bool=buoyant_support or (str(p.role)=="wheel" and kind in ["terrain","landing_surface"] and not bool(obstacle.get("water",false)) and normal.y>.55 and (not p.has("gear_rig165") or float(current.get("gear_extension",1.0))>=.95))
	return {"component":str(p.id),"group":str(p.group),"role":str(p.role),"target_id":str(obstacle.get("id","obstacle")),"target_kind":kind,"target_component":str(obstacle.get("component","")),"target_actor_id":str(obstacle.get("actor_id",obstacle.get("id",""))),"material":str(obstacle.get("material","solid")),"normal":normal,"point":point,"toi":fraction,"penetration":float(hit.get("penetration",0.0)),"normal_speed":closing,"tangent_speed":tangent,"relative_velocity":relative,"surface_velocity_offset":surface_velocity_offset,"target_velocity":other_velocity,"alignment":(-pose.basis.z).dot(-target_pose.basis.z),"target_mass":float(obstacle.get("mass",0.0)),"target_inertia":obstacle.get("inertia",Vector3.ONE*maxf(1.0,float(obstacle.get("mass",1.0)))*10.0),"target_body_pose":target_pose,"target_current_body_pose":obstacle.get("body_transform",obstacle.get("transform",Transform3D.IDENTITY)),"support":support,"buoyant_support":buoyant_support,"impulse_ns":0.0}

func _swept_angular_velocity(first:Basis,last:Basis,dt:float)->Vector3:
	var delta:Quaternion=(last.get_rotation_quaternion()*first.get_rotation_quaternion().inverse()).normalized()
	if delta.w<0.0:delta=-delta
	var imaginary:=Vector3(delta.x,delta.y,delta.z)
	var sine:=imaginary.length()
	if sine<1e-10:return Vector3.ZERO
	return imaginary*(2.0*atan2(sine,delta.w)/(sine*maxf(dt,.000001)))

func resolve_contacts(previous:Dictionary,current:Dictionary,contacts:Array)->Dictionary:
	var result := {"changed":false,"pose":current.pose,"velocity":current.velocity,"angular_velocity":current.angular_velocity,"target_impulses":[]}
	var first := 1.0
	for c:Dictionary in contacts:
		if not bool(c.support) and not bool(c.get("permitted",false)) and (float(c.normal_speed)>.01 or float(c.penetration)>.01): first=minf(first,float(c.toi))
	if first>=1.0 and contacts.is_empty(): return result
	var pose:Transform3D = Transform3D(previous.pose).interpolate_with(current.pose,maxf(0.0,first-.00001))
	var velocity:Vector3 = current.velocity
	var omega:Vector3 = current.angular_velocity
	var mass:=maxf(1.0,float(current.mass))
	var inertia:Vector3=current.inertia
	inertia=inertia.max(Vector3.ONE)
	var applied:=0
	for c:Dictionary in contacts:
		if bool(c.support) or bool(c.get("permitted",false)) or float(c.toi)>first+.002 or applied>=4: continue
		if float(c.normal_speed)<=.01 and float(c.penetration)<=.01: continue
		var normal:Vector3=c.normal
		var r:Vector3=c.point-pose.origin
		var relative:Vector3=velocity+(pose.basis*omega).cross(r)+Vector3(c.get("surface_velocity_offset",Vector3.ZERO))-Vector3(c.target_velocity)
		var vn:=relative.dot(normal)
		var rb:=pose.basis.transposed()*r
		var nb:=pose.basis.transposed()*normal
		var effective_inverse:=1.0/mass+nb.dot(((rb.cross(nb))/inertia).cross(rb))+_target_inverse_mass(c,normal)
		var impulse:=maxf(0.0,-vn*1.05/maxf(.000001,effective_inverse))
		if impulse>0:
			var world_impulse:=normal*impulse
			velocity+=normal*impulse/mass
			omega+=rb.cross(nb*impulse)/inertia
			var tangent:=relative-normal*vn
			if tangent.length()>.001:
				var tangent_dir:=tangent.normalized()
				var tb:=pose.basis.transposed()*tangent_dir
				var tangent_inverse:=1.0/mass+tb.dot(((rb.cross(tb))/inertia).cross(rb))+_target_inverse_mass(c,tangent_dir)
				var friction:=minf(impulse*.35,tangent.length()/maxf(.000001,tangent_inverse))
				velocity-=tangent_dir*friction/mass
				omega-=rb.cross(tb*friction)/inertia
				world_impulse-=tangent_dir*friction
			c.impulse_ns=impulse
			result.target_impulses.append({"target_id":c.target_id,"target_actor_id":c.target_actor_id,"target_component":c.target_component,"impulse":-world_impulse,"point":c.point,"normal":-normal,"normal_speed":c.normal_speed,"impulse_ns":impulse,"source_actor_id":str(definition.get("id","player"))})
		pose.origin+=normal*(.012+minf(.5,maxf(0.0,float(c.penetration))))
		applied+=1
	if applied>0:
		result.changed=true
		result.pose=pose
		result.velocity=velocity
		result.angular_velocity=omega
	return result

func _target_inverse_mass(contact:Dictionary,direction:Vector3)->float:
	var mass:=float(contact.get("target_mass",0.0))
	if mass<=0.0:return 0.0
	var pose:Transform3D=contact.get("target_body_pose",Transform3D.IDENTITY)
	var r:Vector3=pose.basis.transposed()*(Vector3(contact.point)-pose.origin)
	var n:Vector3=pose.basis.transposed()*direction
	var inertia:Vector3=contact.get("target_inertia",Vector3.ONE*mass*10.0)
	return 1.0/mass+n.dot(((r.cross(n))/inertia.max(Vector3.ONE)).cross(r))

func _runtime_snapshot(backend:Object)->Dictionary:
	# Save-format restore deliberately clears some live relationships (e.g. tanker
	# contact). A frame rollback must restore those exact transient variables too.
	var subject:Object=backend.get("backend") if _has_property(backend,"backend") else backend
	var values:Dictionary={}
	for key:String in _property_names(subject,true):
		if key in ["script","profile"]:continue
		var value:Variant=subject.get(key)
		values[key]=value.duplicate(true) if value is Dictionary or value is Array else value
	return values

func _restore_runtime(backend:Object,values:Dictionary)->void:
	var subject:Object=backend.get("backend") if _has_property(backend,"backend") else backend
	for key:String in values:
		var value:Variant=values[key]
		subject.set(key,value.duplicate(true) if value is Dictionary or value is Array else value)

func rollback_capture(backend:Object,previous:Dictionary)->bool:
	# Public frame-transaction rollback, including damage, debris and live connectors.
	return _rollback(backend,previous)

func _rollback(backend:Object,previous:Dictionary)->bool:
	var complete:=false
	if previous.has("backend_state") and backend.has_method("restore_state"):
		complete=bool(backend.restore_state(previous.backend_state))
		if complete:_restore_runtime(backend,previous.get("runtime_state",{}))
	else:
		_apply_response(backend,previous.pose,previous.velocity,previous.angular_velocity)
	for dependent:Dictionary in previous.get("dependent_states",[]):
		var object:Object=dependent.object
		if is_instance_valid(object) and object.has_method("restore_state"):
			var restored:=bool(object.restore_state(dependent.state))
			if restored:_restore_runtime(object,dependent.get("runtime_state",{}))
			complete=restored and complete
		else:complete=false
	if previous.has("collision_state"):
		var restored_collision:=restore_state(previous.collision_state)
		if restored_collision:
			damage._events.assign(previous.get("collision_events",[]))
			_contact_permissions.assign(previous.get("contact_permissions",[]))
		complete=restored_collision and complete
	return complete

func _apply_response(backend:Object,pose:Transform3D,velocity:Vector3,omega:Vector3)->void:
	if backend.has_method("apply_collision_response"):
		backend.apply_collision_response(pose,velocity,omega)
		return
	backend.set("position",pose.origin)
	backend.set("orientation",pose.basis.get_rotation_quaternion().normalized())
	backend.set("velocity",velocity)
	backend.set("angular_velocity",omega)
	if backend.has_method("_export_attitude"): backend._export_attitude()
	var air_speed:float=(velocity-Vector3(backend.get("wind"))).length()
	backend.set("speed",air_speed)
	backend.set("vertical_speed",velocity.y)
	if _has_property(backend,"_reported_speed"): backend.set("_reported_speed",air_speed)
	if _has_property(backend,"_reported_vs"): backend.set("_reported_vs",velocity.y)

func _sweep_solid(p:Dictionary,start:Transform3D,finish:Transform3D,o:Dictionary,dt:float)->Dictionary:
	var end_target:Transform3D=o.get("transform",Transform3D(Basis.IDENTITY,o.get("center",Vector3.ZERO)))
	var start_target:Transform3D=o.get("previous_transform",end_target)
	if not o.has("previous_transform"): start_target.origin-=Vector3(o.get("velocity",Vector3.ZERO))*dt
	# Rigid offset shapes follow their body's rotational arc. Interpolating box
	# centres directly cuts across that arc and can miss a turning cab or mirror.
	var body_local:Variant=o.get("body_local_transform")
	var body_arc:bool=body_local is Transform3D and o.get("body_transform") is Transform3D and o.get("previous_body_transform") is Transform3D
	var body_start:Transform3D=o.previous_body_transform if body_arc else start_target
	var body_finish:Transform3D=o.body_transform if body_arc else end_target
	if body_arc:
		start_target=body_start*Transform3D(body_local)
		end_target=body_finish*Transform3D(body_local)
	var local_radius:=maxf(Vector3(p.a).length(),Vector3(p.b).length())+float(p.radius)
	var angle:=start.basis.get_rotation_quaternion().angle_to(finish.basis.get_rotation_quaternion())
	var target_angle:=body_start.basis.get_rotation_quaternion().angle_to(body_finish.basis.get_rotation_quaternion())
	var target_radius:=_target_radius(o)
	if body_arc:
		var scale:Vector3=Transform3D(body_local).basis.get_scale().abs()
		target_radius=Transform3D(body_local).origin.length()+target_radius*maxf(scale.x,maxf(scale.y,scale.z))
	var bound:float=(finish.origin-start.origin-(body_finish.origin-body_start.origin)).length()+angle*local_radius+target_angle*target_radius
	var t:=0.0
	for _i in MAX_ITERATIONS:
		var pose:=start.interpolate_with(finish,t)
		var target:Transform3D=body_start.interpolate_with(body_finish,t)*Transform3D(body_local) if body_arc else start_target.interpolate_with(end_target,t)
		var distance:=_distance_to_solid(p,pose,o,target)
		if float(distance.separation)<=CONTACT_EPS:
			distance.toi=t
			return distance
		if bound<.000001: return {}
		var advance:=maxf(.000001,(float(distance.separation)-CONTACT_EPS*.5)/bound*.90)
		if t+advance>1.0:
			var endpoint:=_distance_to_solid(p,finish,o,end_target)
			if float(endpoint.separation)<=CONTACT_EPS:
				endpoint.toi=1.0
				return endpoint
			return {}
		t+=advance
	return {"overflow":true}

func _distance_to_solid(p:Dictionary,pose:Transform3D,o:Dictionary,target:Transform3D)->Dictionary:
	var a:Vector3=pose*Vector3(p.a)
	var b:Vector3=pose*Vector3(p.b)
	var radius:float=p.radius
	var shape:=str(o.get("shape","obb"))
	if shape=="obb":
		var inverse:=target.affine_inverse()
		var closest:=_segment_box(inverse*a,inverse*b,o.get("half_extents",Vector3.ONE))
		var local_a:Vector3=closest[0]
		var local_b:Vector3=closest[1]
		var delta:=local_a-local_b
		var distance:=delta.length()
		var n:=Vector3.UP
		var penetration:=0.0
		if distance>.000001:
			n=target.basis*(delta/distance)
			penetration=maxf(0.0,radius-distance)
		else:
			var half:Vector3=o.get("half_extents",Vector3.ONE)
			var face:=half-local_a.abs()
			var axis:=0 if face.x<=face.y and face.x<=face.z else 1 if face.y<=face.z else 2
			var normal_local:=Vector3.ZERO
			normal_local[axis]=1.0 if local_a[axis]>=0 else -1.0
			n=target.basis*normal_local
			local_b=local_a
			local_b[axis]=normal_local[axis]*half[axis]
			penetration=radius+maxf(0.0,face[axis])
		return {"separation":distance-radius,"normal":n.normalized(),"point":target*local_b,"penetration":penetration}
	var ta:Vector3=target*Vector3(o.get("a",Vector3.ZERO))
	var tb:Vector3=target*Vector3(o.get("b",o.get("a",Vector3.ZERO))) if shape=="capsule" else ta
	var pair:=_closest_segments(a,b,ta,tb)
	var delta:Vector3=pair[0]-pair[1]
	var distance:=delta.length()
	var n:=delta/distance if distance>.000001 else Vector3.UP
	var target_r:=maxf(.001,float(o.get("radius",1.0)))
	return {"separation":distance-radius-target_r,"normal":n,"point":Vector3(pair[1])+n*target_r,"penetration":maxf(0.0,radius+target_r-distance)}

func _segment_box(a:Vector3,b:Vector3,half:Vector3)->Array[Vector3]:
	var d:=b-a
	var cuts:Array[float]=[0.0,1.0]
	for axis in 3:
		if absf(d[axis])<1e-9:continue
		for side in [-1.0,1.0]:
			var t:float=(half[axis]*side-a[axis])/d[axis]
			if t>0 and t<1:cuts.append(t)
	cuts.sort()
	var best:=INF
	var best_a:=a
	var best_b:=a.clamp(-half,half)
	for i in cuts.size()-1:
		var lo:float=cuts[i]
		var hi:float=cuts[i+1]
		var midpoint:=a+d*((lo+hi)*.5)
		var numerator:=0.0
		var denominator:=0.0
		for axis in 3:
			if absf(midpoint[axis])>half[axis]:
				var edge:float=half[axis]*signf(midpoint[axis])
				numerator+=d[axis]*(a[axis]-edge)
				denominator+=d[axis]*d[axis]
		var t:=clampf(-numerator/denominator,lo,hi) if denominator>1e-12 else lo
		var point:=a+d*t
		var box_point:=point.clamp(-half,half)
		var distance:=point.distance_squared_to(box_point)
		if distance<best:
			best=distance;best_a=point;best_b=box_point
	return [best_a,best_b]

func _closest_segments(p1:Vector3,q1:Vector3,p2:Vector3,q2:Vector3)->Array[Vector3]:
	var d1:=q1-p1
	var d2:=q2-p2
	var r:=p1-p2
	var a:=d1.dot(d1)
	var e:=d2.dot(d2)
	var f:=d2.dot(r)
	var s:=0.0
	var t:=0.0
	if a<=1e-12 and e<=1e-12:return [p1,p2]
	if a<=1e-12:t=clampf(f/e,0,1)
	else:
		var c:=d1.dot(r)
		if e<=1e-12:s=clampf(-c/a,0,1)
		else:
			var b:=d1.dot(d2)
			var denominator:=a*e-b*b
			s=clampf((b*f-c*e)/denominator,0,1) if absf(denominator)>1e-12 else 0.0
			t=(b*s+f)/e
			if t<0:t=0;s=clampf(-c/a,0,1)
			elif t>1:t=1;s=clampf((b-c)/a,0,1)
	return [p1+d1*s,p2+d2*t]

func _sweep_terrain(p:Dictionary,start:Transform3D,finish:Transform3D,world:Object)->Dictionary:
	var grid:Dictionary=world.collision_terrain_grid() if world.has_method("collision_terrain_grid") else {"cell_size":75.0,"origin":Vector2.ZERO}
	# Only the world's explicit, certified maximum permits this conservative skip.
	# Full swept component bounds include radius and rotational arc sagitta; solids
	# and other aircraft are still queried independently above this terrain ceiling.
	if bool(grid.get("max_height_certified",false)) and is_finite(float(grid.get("max_height",INF))):
		if _primitive_motion_bounds(p,start,finish).position.y>float(grid.max_height)+CONTACT_EPS:return {}
	var cell:=maxf(.25,float(grid.get("cell_size",75.0)))
	var origin:Vector2=grid.get("origin",Vector2.ZERO)
	var travel:float=(finish.origin-start.origin).length()+start.basis.get_rotation_quaternion().angle_to(finish.basis.get_rotation_quaternion())*maxf(Vector3(p.a).length(),Vector3(p.b).length())
	var spacing:=minf(4.0,cell*.20)
	var count:=maxi(1,int(ceil(travel/spacing)))
	if count>MAX_TERRAIN_STEPS:return {"overflow":true}
	var cuts:Array[float]=[0.0,1.0]
	for i in range(1,count):cuts.append(float(i)/count)
	# Include actual grid and triangle transitions for both swept capsule endpoints.
	for local:Vector3 in [Vector3(p.a),Vector3(p.b)]:
		var a:Vector3=start*local
		var b:Vector3=finish*local
		_add_grid_cuts(cuts,a,b,cell,origin)
	if cuts.size()>MAX_TERRAIN_STEPS*4:return {"overflow":true}
	cuts.sort()
	var last_t:=0.0
	var last:=_terrain_distance(p,start,world,cell,origin)
	if float(last.separation)<=CONTACT_EPS:
		last.toi=0.0
		return last
	for t:float in cuts:
		if t<=last_t:continue
		var info:=_terrain_distance(p,start.interpolate_with(finish,t),world,cell,origin)
		if float(info.separation)<=CONTACT_EPS:
			var lo:=last_t
			var hi:=t
			for _i in 13:
				var mid:float=(lo+hi)*.5
				var probe:=_terrain_distance(p,start.interpolate_with(finish,mid),world,cell,origin)
				if float(probe.separation)<=CONTACT_EPS:hi=mid;info=probe
				else:lo=mid
			info.toi=hi
			return info
		last_t=t
	return {}

func _terrain_distance(p:Dictionary,pose:Transform3D,world:Object,cell:float,origin:Vector2)->Dictionary:
	var a:Vector3=pose*Vector3(p.a)
	var b:Vector3=pose*Vector3(p.b)
	var cuts:Array[float]=[0.0,1.0]
	_add_grid_cuts(cuts,a,b,cell,origin)
	var best:=INF
	var result:Dictionary={}
	for t:float in cuts:
		var point:=a.lerp(b,t)
		var height:float=_terrain_height(world,point.x,point.z)
		var epsilon:=minf(.20,cell*.05)
		var dx:float=(_terrain_height(world,point.x+epsilon,point.z)-_terrain_height(world,point.x-epsilon,point.z))/(2.0*epsilon)
		var dz:float=(_terrain_height(world,point.x,point.z+epsilon)-_terrain_height(world,point.x,point.z-epsilon))/(2.0*epsilon)
		var normal:=Vector3(-dx,1.0,-dz).normalized()
		var separation:float=(point.y-height)*normal.y-float(p.radius)
		if separation<best:
			best=separation
			result={"separation":separation,"normal":normal,"point":point-normal*float(p.radius),"penetration":maxf(0.0,-separation)}
	return result

func _terrain_height(world:Object,x:float,z:float)->float:
	return float(world.terrain_height_at(x,z)) if world.has_method("terrain_height_at") else float(world.height_at(x,z))

func _add_grid_cuts(cuts:Array[float],a:Vector3,b:Vector3,cell:float,origin:Vector2)->void:
	for axis in 3:
		var av:float=a.x-origin.x if axis==0 else a.z-origin.y if axis==1 else a.x+a.z-origin.x-origin.y
		var bv:float=b.x-origin.x if axis==0 else b.z-origin.y if axis==1 else b.x+b.z-origin.x-origin.y
		if absf(bv-av)<1e-9:continue
		var first:=int(floor(minf(av,bv)/cell))+1
		var last:=int(floor(maxf(av,bv)/cell))
		if last-first>MAX_TERRAIN_STEPS:
			# Sentinel capacity triggers an explicit overflow rather than a silent skip.
			for _i in MAX_TERRAIN_STEPS*4+1:cuts.append(.5)
			return
		for edge in range(first,last+1):
			var t:float=(float(edge)*cell-av)/(bv-av)
			if t>0 and t<1:cuts.append(t)

func _actuator_value(part:Dictionary,state:Dictionary)->float:
	var key:String=str(part.get("angle_key",""))
	if key=="control_surfaces":return Vector3(state.get(key,Vector3.ZERO)).clamp(-Vector3.ONE,Vector3.ONE).dot(Vector3(part.get("angle_weights",Vector3.ZERO)))
	return float(state.get(key,0.0))

func _component_poses(p:Dictionary,previous:Dictionary,current:Dictionary)->Array[Transform3D]:
	var first:Transform3D=previous.pose
	var last:Transform3D=current.pose
	if p.has("skid_rig170"):
		first=first*_skid_pose170(p,previous)
		last=last*_skid_pose170(p,current)
	elif p.has("gear_rig165"):
		first=first*_wheel_pose165(p,previous)
		last=last*_wheel_pose165(p,current)
	elif p.has("gear_rig161"):
		first=first*_wheel_pose161(p,previous)
		last=last*_wheel_pose161(p,current)
	elif p.has("wheel_pivot"):
		var pivot:Vector3=p.wheel_pivot
		var steer_a:=Basis(Vector3.UP,float(Dictionary(previous.get("wheel_steering_by_id",{})).get(p.id,0)))
		var steer_b:=Basis(Vector3.UP,float(Dictionary(current.get("wheel_steering_by_id",{})).get(p.id,0)))
		first=first*Transform3D(steer_a,pivot-steer_a*pivot+Vector3.UP*float(Dictionary(previous.get("wheel_compressions_by_id",{})).get(p.id,0)))
		last=last*Transform3D(steer_b,pivot-steer_b*pivot+Vector3.UP*float(Dictionary(current.get("wheel_compressions_by_id",{})).get(p.id,0)))
	if str(p.get("articulation","")) in ["nacelle","nozzle","control_surface"]:
		first=first*Transform3D(Basis(Vector3(p.axis),float(p.angle_max)*_actuator_value(p,previous)),p.pivot)
		last=last*Transform3D(Basis(Vector3(p.axis),float(p.angle_max)*_actuator_value(p,current)),p.pivot)
	elif str(p.get("articulation",""))=="boom":
		first=first*Transform3D(Basis(Vector3.RIGHT,float(p.get("angle_max",.315))*float(previous.get("boom_extension",0.0))),p.pivot)
		last=last*Transform3D(Basis(Vector3.RIGHT,float(p.get("angle_max",.315))*float(current.get("boom_extension",0.0))),p.pivot)
	elif str(p.get("articulation",""))=="rotor":
		first=first*Transform3D(_rotor_local_basis(p,previous),p.pivot)
		last=last*Transform3D(_rotor_local_basis(p,current),p.pivot)
	return [first,last]

func _rotor_local_basis(p:Dictionary,state:Dictionary)->Basis:
	# Authored endpoints already include fixed mast tilt. Conjugate the animated
	# phase/cyclic basis, rather than applying that fixed tilt to them twice.
	var neutral:Basis=p.get("neutral_basis",Basis.IDENTITY)
	var disc:Vector2=state.get(str(p.get("disc_key","rotor_disc")),Vector2.ZERO)
	return neutral*Basis.from_euler(Vector3(disc.y*.12,0,-disc.x*.12))*Basis(Vector3.UP,float(state.get(str(p.get("phase_key","rotor_azimuth")),0)))*neutral.inverse()

func _motion_bounds(previous:Dictionary,current:Dictionary)->AABB:
	var bounds:=AABB(Transform3D(previous.pose).origin,Vector3.ZERO)
	for p:Dictionary in primitives:
		var poses:=_component_poses(p,previous,current)
		var component_bounds:AABB=_primitive_motion_bounds(p,poses[0],poses[1])
		if p.has("pivot"):
			var body_angle:float=Transform3D(previous.pose).basis.get_rotation_quaternion().angle_to(Transform3D(current.pose).basis.get_rotation_quaternion())
			component_bounds=component_bounds.grow(Vector3(p.pivot).length()*(1-cos(body_angle*.5)))
		bounds=bounds.merge(component_bounds)
	return bounds

func _primitive_motion_bounds(p:Dictionary,start:Transform3D,finish:Transform3D)->AABB:
	var bounds:=AABB(start*Vector3(p.a),Vector3.ZERO)
	for point:Vector3 in [start*Vector3(p.b),finish*Vector3(p.a),finish*Vector3(p.b)]:bounds=bounds.expand(point)
	var angle:=start.basis.get_rotation_quaternion().angle_to(finish.basis.get_rotation_quaternion())
	var arc:=maxf(Vector3(p.a).length(),Vector3(p.b).length())*(1.0-cos(angle*.5))
	return bounds.grow(float(p.radius)+arc+CONTACT_EPS)

func _target_radius(o:Dictionary)->float:
	if str(o.get("shape","obb"))=="obb":return Vector3(o.get("half_extents",Vector3.ONE)).length()
	return maxf(Vector3(o.get("a",Vector3.ZERO)).length(),Vector3(o.get("b",Vector3.ZERO)).length())+float(o.get("radius",1.0))

func _obstacle_bounds(o:Dictionary,dt:float)->AABB:
	var transform:Transform3D=o.get("transform",Transform3D(Basis.IDENTITY,o.get("center",Vector3.ZERO)))
	var old:Transform3D=o.get("previous_transform",transform)
	if not o.has("previous_transform"):old.origin-=Vector3(o.get("velocity",Vector3.ZERO))*dt
	var radius:=_target_radius(o)
	if o.get("body_local_transform") is Transform3D and o.get("body_transform") is Transform3D and o.get("previous_body_transform") is Transform3D:
		var local:Transform3D=o.body_local_transform
		var scale:Vector3=local.basis.get_scale().abs()
		radius=local.origin.length()+radius*maxf(scale.x,maxf(scale.y,scale.z))
		transform=o.body_transform;old=o.previous_body_transform
	return AABB(old.origin-Vector3.ONE*radius,Vector3.ONE*radius*2).merge(AABB(transform.origin-Vector3.ONE*radius,Vector3.ONE*radius*2))

func aircraft_obstacles(data:Dictionary,previous:Dictionary,current:Dictionary,actor_id:String)->Array[Dictionary]:
	# Caller supplies the other aircraft's two poses; do not include the player itself.
	var result:Array[Dictionary]=[]
	var specs:Array=data.get("collision_components",_legacy_components(data))
	for spec:Dictionary in specs:
		var id:=str(spec.get("id",""))
		var component_damage:Dictionary=current.get("component_damage",{})
		if component_damage.has(id) and bool(component_damage[id].get("detached",false)):continue
		if id.begins_with("gear_") and float(current.get("gear_extension",1.0))<.95 and not Gear165.active(data):continue
		if str(spec.get("articulation","")) in ["nacelle","nozzle","control_surface"]:
			var part:Dictionary={"a":spec.get("a",Vector3.ZERO),"b":spec.get("b",Vector3.ZERO)}
			if not _set_nacelle_metadata(part,spec):continue
			var poses:=_component_poses(part,previous,current)
			result.append({"id":actor_id+"/"+id,"actor_id":actor_id,"component":id,"kind":"aircraft","material":"airframe","shape":str(spec.get("shape","capsule")),"transform":poses[1],"previous_transform":poses[0],"a":part.a,"b":part.b,"radius":float(spec.get("radius",.5)),"velocity":current.get("velocity",Vector3.ZERO),"previous_velocity":previous.get("velocity",current.get("velocity",Vector3.ZERO)),"angular_velocity":current.get("angular_velocity",Vector3.ZERO),"previous_angular_velocity":previous.get("angular_velocity",current.get("angular_velocity",Vector3.ZERO)),"mass":current.get("mass",0.0),"inertia":current.get("inertia",Vector3.ONE),"body_transform":current.pose,"previous_body_transform":previous.pose,"articulation":part.articulation,"articulation_pivot":part.pivot,"articulation_axis":part.axis,"previous_articulation_angle":float(part.angle_max)*_actuator_value(part,previous),"articulation_angle":float(part.angle_max)*_actuator_value(part,current),"is_rotor_envelope":bool(part.get("is_rotor_envelope",false))})
			continue
		if id in ["tanker_boom","rotor_main"] or not str(spec.get("rotor_assembly_id","")).is_empty():
			var part:Dictionary={"a":spec.get("a",spec.get("center",Vector3.ZERO)),"b":spec.get("b",spec.get("a",spec.get("center",Vector3.ZERO))),"rotor_assembly_id":str(spec.get("rotor_assembly_id",""))}
			var axis:Vector3=Vector3.RIGHT if id=="tanker_boom" else Basis(Vector3.RIGHT,-deg_to_rad(float(data.get("rotor_mast_tilt_degrees",0))))*Vector3.UP
			var angle_key:String="boom_extension" if id=="tanker_boom" else "rotor_azimuth"
			var multiplier:=1.0
			if id=="tanker_boom":
				var boom:Dictionary=_boom_settings(data,part.a)
				if boom.is_empty():continue
				part.pivot=boom.pivot;part.a=Vector3.ZERO;part.b=Vector3(0,0,boom.length_m);part.articulation="boom";part.angle_max=boom.deployed_angle_rad;multiplier=float(boom.deployed_angle_rad)
			else:
				if not _set_rotor_metadata(part,data):continue
				angle_key=str(part.phase_key);axis=part.axis
			var poses:=_component_poses(part,previous,current)
			var first_angle:float=float(previous.get(angle_key,0))*multiplier
			var last_angle:float=float(current.get(angle_key,0))*multiplier
			if str(part.articulation)=="rotor":last_angle=first_angle+wrapf(last_angle-first_angle,-PI,PI)
			result.append({"id":actor_id+"/"+id,"actor_id":actor_id,"component":id,"kind":"aircraft","material":"airframe","shape":str(spec.get("shape","capsule")),"transform":poses[1],"previous_transform":poses[0],"a":part.a,"b":part.b,"radius":float(spec.get("radius",.5)),"velocity":current.get("velocity",Vector3.ZERO),"previous_velocity":previous.get("velocity",current.get("velocity",Vector3.ZERO)),"angular_velocity":current.get("angular_velocity",Vector3.ZERO),"previous_angular_velocity":previous.get("angular_velocity",current.get("angular_velocity",Vector3.ZERO)),"mass":current.get("mass",0.0),"inertia":current.get("inertia",Vector3.ONE),"body_transform":current.pose,"previous_body_transform":previous.pose,"articulation":part.articulation,"previous_articulation_basis":_rotor_local_basis(part,previous) if str(part.articulation)=="rotor" else Basis(axis,first_angle),"articulation_basis":_rotor_local_basis(part,current) if str(part.articulation)=="rotor" else Basis(axis,last_angle),"articulation_pivot":part.pivot,"articulation_axis":axis,"previous_articulation_angle":first_angle,"articulation_angle":last_angle})
			continue
		var ordinary:Dictionary={"id":id}
		if Skid170.active(data) and spec.has("skid_side170"):
			ordinary.skid_side170 = str(spec.skid_side170)
			ordinary.skid_rig170 = data.skid_rig170
			ordinary.skid_cg170 = data.get("physics_cg_offset",Vector3.ZERO)
		if _atr_wheel_fallback166(data) and id in ["gear_left","gear_right","gear_nose"]:
			ordinary.wheel_pivot=spec.get("center",spec.get("a",Vector3.ZERO))
		if Gear165.active(data) and str(spec.get("role",""))=="wheel":
			ordinary.installation_id=str(spec.installation_id)
			ordinary.tire_group=str(spec.tire_group)
			ordinary.gear_rig165=data.amphibian_rig165
			ordinary.gear_cg165=data.get("physics_cg_offset",Vector3.ZERO)
		if Gear161.active(data) and not Gear161.gear_by_id(data.wheel_rig161,id).is_empty():
			ordinary.gear_rig161=data.wheel_rig161
			ordinary.gear_cg161=data.get("physics_cg_offset",Vector3.ZERO)
		for station:Dictionary in data.get("wheel_support_points",[]):
			if str(station.id)==id:ordinary.wheel_pivot=station.get("pivot",station.position+Vector3.UP*float(station.get("radius",spec.get("radius",.5))))
		var ordinary_poses:=_component_poses(ordinary,previous,current)
		result.append({"id":actor_id+"/"+id,"actor_id":actor_id,"component":id,"kind":"aircraft","material":"airframe","shape":str(spec.get("shape","sphere")),"transform":ordinary_poses[1],"previous_transform":ordinary_poses[0],"a":spec.get("a",spec.get("center",Vector3.ZERO)),"b":spec.get("b",spec.get("a",spec.get("center",Vector3.ZERO))),"radius":float(spec.get("radius",.5)),"velocity":current.get("velocity",Vector3.ZERO),"previous_velocity":previous.get("velocity",current.get("velocity",Vector3.ZERO)),"angular_velocity":current.get("angular_velocity",Vector3.ZERO),"previous_angular_velocity":previous.get("angular_velocity",current.get("angular_velocity",Vector3.ZERO)),"mass":current.get("mass",0.0),"inertia":current.get("inertia",Vector3.ONE),"body_transform":current.pose,"previous_body_transform":previous.pose})
	return result

func serialize_state()->Dictionary:
	return {"version":1,"profile_id":str(definition.get("id","aircraft")),"damage":damage.serialize_state()}

func restore_state(data:Dictionary)->bool:
	if data.get("version")!=1 or str(data.get("profile_id",""))!=str(definition.get("id","aircraft")) or not data.get("damage") is Dictionary:return false
	var restored:=damage.restore_state(data.damage)
	if restored:_contact_permissions.clear()
	return restored

func _property_names(object:Object,script_only:bool=false)->Dictionary:
	# Script layouts are immutable during simulation. Cache metadata, never values:
	# each capture/restore still deep-copies all mutable state. A facade may change
	# backend family, so key the underlying script rather than the facade instance.
	var script:Script=object.get_script()
	var cache:Dictionary=_runtime_name_cache if script_only else _property_name_cache
	var id:int=script.get_instance_id() if script!=null else 0
	if id!=0 and cache.has(id):return cache[id]
	var names:Dictionary={}
	for property:Dictionary in object.get_property_list():
		if script_only and (int(property.get("usage",0)) & PROPERTY_USAGE_SCRIPT_VARIABLE)==0:continue
		names[str(property.name)]=true
	if id!=0:
		if cache.size()>=64:cache.clear()
		cache[id]=names
	return names

func _has_property(object:Object,key:String)->bool:
	if object.has_method("backend_identity"):
		if key=="backend":return true
		var subject:Object=object.backend_identity()
		if is_instance_valid(subject):return _property_names(subject).has(key)
	return _property_names(object).has(key)

func _set_nacelle_metadata(output:Dictionary,source:Dictionary)->bool:
	# Authored local endpoints are offsets from the pivot at zero tilt, not
	# aircraft-datum points. Only audited, bounded actuator keys are accepted.
	for field in ["pivot","axis","local_a","local_b"]:
		if not source.get(field) is Vector3 or not Vector3(source[field]).is_finite():return false
	var axis:Vector3=source.axis
	var angle:Variant=source.get("angle_max")
	if axis.length_squared()<.000001 or not (angle is int or angle is float) or not is_finite(float(angle)) or absf(float(angle))>PI+.000001:return false
	if str(source.get("angle_key","")) not in ["nacelle_blend","nozzle_pitch_rad","control_surfaces"]:return false
	if str(source.get("articulation","nacelle"))=="nozzle" and str(source.angle_key)!="nozzle_pitch_rad":return false
	var weights:Vector3=Vector3.ZERO
	if str(source.angle_key)=="control_surfaces":
		if str(source.get("articulation",""))!="control_surface" or not source.get("angle_weights") is Vector3:return false
		weights=source.angle_weights
		if not weights.is_finite() or absf(weights.x)+absf(weights.y)+absf(weights.z)>PI:return false
	output.angle_weights=weights
	output.merge({"articulation":str(source.get("articulation","nacelle")),"pivot":source.pivot,"axis":axis.normalized(),"angle_key":str(source.angle_key),"angle_max":float(angle),"a":source.local_a,"b":source.local_b,"is_rotor_envelope":bool(source.get("is_rotor_envelope",false))},true)
	return true

func _boom_settings(profile:Dictionary,fallback_pivot:Vector3)->Dictionary:
	var authored:Variant=profile.get("refuel_boom",{})
	if not authored is Dictionary:return {}
	var pivot:Variant=authored.get("pivot",fallback_pivot)
	var length:Variant=authored.get("length_m",float(profile.get("length",34.0))*.325)
	var angle:Variant=authored.get("deployed_angle_rad",.315)
	if not pivot is Vector3 or not Vector3(pivot).is_finite():return {}
	if not (length is float or length is int) or not is_finite(float(length)) or float(length)<=0 or float(length)>100:return {}
	if not (angle is float or angle is int) or not is_finite(float(angle)) or absf(float(angle))>PI:return {}
	return {"pivot":pivot,"length_m":float(length),"deployed_angle_rad":float(angle)}

func _hinge_curve_error(first:Transform3D,last:Transform3D,pivot:Vector3,a:Vector3,b:Vector3,hinge_angle:float)->float:
	var body_angle:float=first.basis.get_rotation_quaternion().angle_to(last.basis.get_rotation_quaternion())
	return pivot.length()*(1-cos(body_angle*.5))+maxf(a.length(),b.length())*body_angle*hinge_angle*.5

func _wheel_pose161(part: Dictionary,state: Dictionary) -> Transform3D:
	var id := str(part.id)
	var stored: Dictionary = Dictionary(state.get("wheel_poses161",{})).get(id,{})
	if stored.is_empty():
		var data: Dictionary = part.gear_rig161
		var gear := Gear161.gear_by_id(data,id)
		stored=Gear161.solve(data,gear,float(Dictionary(state.get("wheel_compressions_by_id",{})).get(id,0.0)),float(Dictionary(state.get("wheel_steering_by_id",{})).get(id,0.0)),Transform3D(state.pose).basis)
	return Gear161.physical_transform(stored.wheel_transform,part.gear_cg161)

func _wheel_pose165(part:Dictionary,state:Dictionary) -> Transform3D:
	var installation_id:=str(part.installation_id)
	var stored:Dictionary=Dictionary(state.get("wheel_poses165",{})).get(installation_id,{})
	if stored.is_empty():
		var data:Dictionary=part.gear_rig165
		for installation:Dictionary in data.installations:
			if str(installation.id)!=installation_id:continue
			stored=Gear165.solve(data,installation,float(Dictionary(state.get("wheel_compressions_by_id",{})).get(part.id,0.0)),float(Dictionary(state.get("wheel_steering_by_id",{})).get(part.id,0.0)),Transform3D(state.pose).basis,0.0,float(state.get("gear_extension",1.0)))
	assert(not stored.is_empty() and stored.parts.has(str(part.tire_group)))
	return Gear165.physical_transform(stored.parts[str(part.tire_group)],part.gear_cg165)

func _skid_pose170(part: Dictionary,state: Dictionary) -> Transform3D:
	var side_id := str(part.skid_side170)
	var stored: Dictionary = Dictionary(Dictionary(state.get("skid_poses170",{})).get("sides",{})).get(side_id,{})
	if stored.is_empty():
		var data: Dictionary = part.skid_rig170
		var side: Dictionary = Skid170.side_by_id(data,side_id)
		var travel: Dictionary = state.get("wheel_compressions_by_id",{})
		stored = Skid170.solve_side(data,side,float(travel.get(str(side.front_id),0.0)),float(travel.get(str(side.rear_id),0.0)),Transform3D(state.pose).basis)
	return Skid170.physical_transform(stored.rigid_transform,part.skid_cg170)
