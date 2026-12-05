class_name GroundOperations
extends Node3D
## Original offline ground logistics. The pallet ledger owns all cargo mass.
## +Z is the truck's rear. Main applies aircraft_cargo_kg to the flight model.
## One service truck is staged at each airport; dispatch DRIVES it to the plane.

const VehicleCollision = preload("res://ground_vehicle_collision.gd")
const FieldhandVisual = preload("res://environment_v08/fieldhand/body_visual.gd")
const Frames = preload("res://aircraft_frames.gd")
const PALLET_KG: float = 200.0
const TRUCK_CAPACITY_KG: float = 2400.0
const FORWARD_LIMIT: float = 18.0
const REVERSE_LIMIT: float = 5.0
const TRANSFER_SPEED: float = 0.7
const ENTER_RADIUS: float = 7.0
const DEPOT_RADIUS: float = 14.0
const DROP_RADIUS: float = 115.0
const MAX_PALLETS: int = 160

var vehicle_position := Vector3.ZERO
var vehicle_heading: float = 0.0
var vehicle_speed: float = 0.0
var vehicle_cargo_kg: float = 0.0
var aircraft_cargo_kg: float = 0.0
var delivered_kg: float = 0.0
var ramp_open: bool = false
var destination_index: int = 1
var mission_drop_site_id:=""
var non_cargo_payload_kg:=0.0
var _drop_receipts:Array=[]
var cargo_start_kg: float = 0.0
var pallet_mass_kg: float = PALLET_KG
var truck_capacity_kg: float = TRUCK_CAPACITY_KG
var depot_position := Vector3.ZERO
var dropzone_position := Vector3.ZERO
var depot_cargo_kg: float = 0.0
var lost_cargo_kg: float = 0.0
var last_notice: String = ""
var vehicle_occupied: bool = false

var _world: Node3D
var _aircraft: Node3D
var _model: Object
var _profile: Dictionary = {}
var _fleet: Array[Dictionary] = []
var _pallets: Array[Dictionary] = []
var _active_vehicle: int = 0
var _materials: Dictionary = {}
var _batches: Dictionary = {}
var _depot_visuals: Array[Node3D] = []
var _plane_visuals: Array[Node3D] = []
var _ramp: Node3D
var _ramp_angle: float = 0.0
var _aircraft_root: Node3D
var _drop_marker: Node3D
var _delivery_label: Label3D
var _depot_label: Label3D
var _crate_mesh: ArrayMesh
var _box_mesh: BoxMesh
var _cylinder_mesh: CylinderMesh
var _paved_surfaces: Array[Dictionary] = []
var _tyre_profile: PackedVector2Array = PackedVector2Array()
var _last_destination: int = -1
var _transfer_cooldown: float = 0.0
var _clock: float = 0.0

func setup(world: Node3D, aircraft: Node3D, model: Object, profile: Dictionary) -> void:
	mission_drop_site_id=""
	_drop_receipts.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_world = world
	_cache_paved_surfaces()
	_tyre_profile.clear()
	_aircraft = aircraft
	_model = model
	_profile = profile.duplicate(true)
	_fleet.clear()
	_pallets.clear()
	_depot_visuals.clear()
	_plane_visuals.clear()
	_materials.clear()
	_batches.clear()
	_active_vehicle = 0
	vehicle_occupied = false
	ramp_open = false
	_ramp_angle = 0.0
	_transfer_cooldown = 0.0
	_clock = 0.0
	_last_destination = -1
	pallet_mass_kg = maxf(PALLET_KG, maxf(float(profile.get("cargo", 1800.0)), 0.0) / 10.0)
	truck_capacity_kg = maxf(TRUCK_CAPACITY_KG, pallet_mass_kg * 2.0)
	cargo_start_kg = minf(maxf(float(profile.get("cargo", 1800.0)), 0.0) * 0.7, pallet_mass_kg * MAX_PALLETS)
	_build_materials()
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3.ONE
	_cylinder_mesh = CylinderMesh.new()
	_cylinder_mesh.top_radius = 0.5
	_cylinder_mesh.bottom_radius = 0.5
	_cylinder_mesh.height = 1.0
	_cylinder_mesh.radial_segments = 12
	_cylinder_mesh.rings = 1
	_crate_mesh = _make_crate_mesh()
	var airports: Array = _airports()
	if airports.is_empty():
		airports = [{"position": _plane_position(), "heading": 0.0, "length": 900.0, "name": "AIRFIELD"}]
	var start: Vector3 = _plane_position()
	var start_heading: float = float(_model.get("heading"))
	var start_basis := Basis(Vector3.UP, start_heading)
	depot_position = start + start_basis * Vector3(17, 0, 9)
	depot_position.y = _height(depot_position) + 0.3
	for i: int in range(airports.size()):
		var airport: Dictionary = airports[i]
		var heading: float = float(airport.get("heading", 0.0))
		var pos: Vector3 = Vector3(airport.get("position", Vector3.ZERO)) + Basis(Vector3.UP, heading) * Vector3(65, 0, 75)
		if i == 0:
			pos = start + start_basis * Vector3(8, 0, 8)
			# On airborne/free-flight starts, stage on the origin airfield instead.
			if not bool(_model.get("grounded")):
				pos = Vector3(airport.get("position", Vector3.ZERO)) + Basis(Vector3.UP, heading) * Vector3(65, 0, 75)
				depot_position = pos + Vector3(8, 0, 0)
				depot_position.y = _height(depot_position) + 0.3
		pos.y = _truck_ground_height(pos)
		var truck: Dictionary = _build_truck(i)
		truck.merge({"position": pos, "heading": heading, "speed": 0.0, "wheel_angle": 0.0, "target": pos, "dispatch": false})
		_fleet.append(truck)
	var remaining: float = cargo_start_kg
	while remaining > 0.001 and _pallets.size() < MAX_PALLETS:
		var mass: float = minf(pallet_mass_kg, remaining)
		_pallets.append({"id": _pallets.size(), "kg": mass, "state": "depot"})
		remaining -= mass
	_build_depot()
	_build_aircraft_cargo()
	_build_dropzone()
	_sync_public_from_fleet()
	_refresh_mass_and_visuals()
	_update_destination()
	_update_vehicle_visuals(0.0)
	_sync_public_from_fleet()
	_update_aircraft_visuals(0.0)
	last_notice = "货运仓库就绪 · 装车、开舱，再装机"

func step(dt: float, driving: bool, controls: Vector2, throttle: float) -> void:
	# Compatibility entry point for isolated logistics tests. Main owns collision
	# checking and calls these two phases separately inside/after its transaction.
	step_vehicle_motion(dt,driving,controls,throttle)
	finish_accepted_step(dt)

func step_vehicle_motion(dt:float,driving:bool,controls:Vector2,throttle:float)->void:
	if not is_instance_valid(_world) or not is_instance_valid(_model) or _fleet.is_empty():return
	if not is_finite(dt) or dt<=0.0:return
	var remaining:=minf(dt,.25)
	while remaining>.00001:
		var h:=minf(remaining,1.0/60.0)
		_step_vehicles(h,driving,controls.x,throttle)
		remaining-=h

func finish_accepted_step(dt:float)->void:
	# Only accepted outer intervals advance irreversible pallet/drop receipts.
	if not is_instance_valid(_world) or not is_instance_valid(_model) or _fleet.is_empty():return
	if not is_finite(dt) or dt<=0.0:return
	var remaining:=minf(dt,.25)
	while remaining>.00001:
		var h:=minf(remaining,1.0/60.0)
		_clock+=h
		_transfer_cooldown=maxf(0.0,_transfer_cooldown-h)
		_step_airdrops(h)
		remaining-=h
	_update_destination()
	_update_vehicle_visuals(dt)
	_update_aircraft_visuals(dt)
	_sync_public_from_fleet()

func _vehicle_actor_state(index:int)->Dictionary:
	var truck:Dictionary=_fleet[index]
	var pose:=Transform3D(_truck_basis(truck.position,float(truck.heading)),truck.position)
	return VehicleCollision.body_state(pose,float(truck.speed),truck.get("collision_slip",Vector3.ZERO),truck.get("collision_angular_velocity",Vector3.ZERO),_mass_at("truck%d"%index))

func capture_transaction()->Dictionary:
	# No nodes, cargo bins, or arrays are replaced by transient frame rollback.
	_store_public_vehicle()
	var trucks:Array=[]
	var actors:Array=[]
	for i in _fleet.size():
		var values:Dictionary={}
		for key in _fleet[i]:
			if key in ["node","wheels","cargo"]:continue
			var value:Variant=_fleet[i][key]
			values[key]=value.duplicate(true) if value is Dictionary or value is Array else value
		trucks.append(values)
		actors.append(_vehicle_actor_state(i))
	return {"trucks":trucks,"actors":actors,"active_vehicle":_active_vehicle,"vehicle_occupied":vehicle_occupied,"vehicle_position":vehicle_position,"vehicle_heading":vehicle_heading,"vehicle_speed":vehicle_speed,"vehicle_cargo_kg":vehicle_cargo_kg,"last_notice":last_notice}

func restore_transaction(snapshot:Dictionary)->bool:
	var trucks:Variant=snapshot.get("trucks",null)
	if not trucks is Array or trucks.size()!=_fleet.size():return false
	for values:Variant in trucks:
		if not values is Dictionary:return false
	for i in _fleet.size():
		var truck:Dictionary=_fleet[i]
		for key in truck.keys():
			if key not in ["node","wheels","cargo"] and not trucks[i].has(key):truck.erase(key)
		for key in trucks[i]:
			var value:Variant=trucks[i][key]
			truck[key]=value.duplicate(true) if value is Dictionary or value is Array else value
	_active_vehicle=int(snapshot.active_vehicle)
	vehicle_occupied=bool(snapshot.vehicle_occupied)
	vehicle_position=snapshot.vehicle_position
	vehicle_heading=float(snapshot.vehicle_heading)
	vehicle_speed=float(snapshot.vehicle_speed)
	vehicle_cargo_kg=float(snapshot.vehicle_cargo_kg)
	last_notice=str(snapshot.last_notice)
	return true

func collision_actor_records(previous:Dictionary={},_dt:float=1.0/60.0,bounds:Variant=null)->Array[Dictionary]:
	_store_public_vehicle()
	var records:Array[Dictionary]=[]
	var actors:Array=previous.get("actors",[])
	for i in _fleet.size():
		var current:=_vehicle_actor_state(i)
		var prior:Dictionary=actors[i] if i<actors.size() else current
		if bounds is AABB and not bounds.intersects(VehicleCollision.swept_bounds(prior,current)):continue
		records.append_array(VehicleCollision.actor_records(i,prior,current))
	return records

func accept_vehicle_contacts(previous:Dictionary,result:Dictionary)->void:
	var trucks:Array=previous.get("trucks",[])
	if trucks.size()!=_fleet.size():return
	# All vehicles share the aircraft's accepted swept time. No vehicle continues
	# through the discarded suffix against a plane that has stopped earlier.
	var fraction:=clampf(float(result.get("safe_fraction",1.0)),0.0,1.0)
	if fraction<1.0:
		fraction=maxf(0.0,fraction-.00001)
		for i in _fleet.size():
			var truck:Dictionary=_fleet[i]
			var prior:Dictionary=trucks[i]
			truck.position=Vector3(prior.position).lerp(truck.position,fraction)
			truck.heading=lerp_angle(float(prior.heading),float(truck.heading),fraction)
			var old_travel:=float(prior.get("wheel_travel",0.0))
			var travel:=lerpf(old_travel,float(truck.get("wheel_travel",old_travel)),fraction)
			truck.wheel_angle=fposmod(float(prior.wheel_angle)+travel-old_travel,TAU)
			truck.wheel_travel=travel
			truck.position.y=_truck_ground_height(truck.position,float(truck.wheel_angle))
	for contact:Dictionary in result.get("contacts",[]):
		if float(contact.get("toi",1.0))>float(result.get("safe_fraction",1.0))+.002:continue
		if bool(contact.get("permitted",false)) or bool(contact.get("support",false)):continue
		if float(contact.get("normal_speed",0.0))<=.01 and float(contact.get("penetration",0.0))<=.01:continue
		var index:=VehicleCollision.actor_index(str(contact.get("target_actor_id","")))
		if index<0 or index>=_fleet.size():continue
		_fleet[index].dispatch=false
		_fleet[index].target=_fleet[index].position
		last_notice="地勤卡车与飞机接触 · 自动行驶已停止"
	_sync_public_from_fleet()

func apply_collision_impact(impact:Dictionary)->bool:
	var index:=VehicleCollision.actor_index(str(impact.get("target_actor_id","")))
	if index<0 or index>=_fleet.size():return false
	var impulse:Variant=impact.get("impulse",null)
	var point:Variant=impact.get("point",null)
	if not impulse is Vector3 or not point is Vector3 or not impulse.is_finite() or not point.is_finite():return false
	var truck:Dictionary=_fleet[index]
	var actor:=_vehicle_actor_state(index)
	var pose:Transform3D=actor.pose
	var supported_normal:=pose.basis.y.normalized()
	var supported_impulse:Vector3=impulse-supported_normal*impulse.dot(supported_normal)
	var velocity:Vector3=Vector3(actor.velocity)+supported_impulse/float(actor.mass)
	velocity-=supported_normal*velocity.dot(supported_normal)
	var forward:Vector3=-pose.basis.z
	truck.speed=clampf(velocity.dot(forward),-REVERSE_LIMIT,FORWARD_LIMIT)
	truck.collision_slip=velocity-forward*float(truck.speed)
	var local_impulse:Vector3=pose.basis.transposed()*Vector3(impulse)
	var local_arm:Vector3=pose.basis.transposed()*(Vector3(point)-pose.origin)
	var yaw_delta:=local_arm.cross(local_impulse).y/float(Vector3(actor.inertia).y)
	truck.collision_yaw_rate=clampf(float(truck.get("collision_yaw_rate",0.0))+yaw_delta,-3.0,3.0)
	truck.collision_angular_velocity=Vector3(0,float(truck.collision_yaw_rate),0)
	truck.dispatch=false
	truck.target=truck.position
	truck.last_collision_impulse=impulse
	truck.collision_count=int(truck.get("collision_count",0))+1
	last_notice="地勤卡车发生碰撞 · 请停稳检查"
	_sync_public_from_fleet()
	return true

func vehicle_ground_speed(index:int=-1)->float:
	# Longitudinal speed alone misses collision-induced lateral sliding. Read-only
	# access/HUD queries must account for both, without rewriting the truck state.
	var i:=_active_vehicle if index<0 else index
	if i<0 or i>=_fleet.size():return 0.0
	var truck:Dictionary=_fleet[i]
	var heading:=vehicle_heading if i==_active_vehicle else float(truck.heading)
	var speed:=vehicle_speed if i==_active_vehicle else float(truck.speed)
	var velocity:=Vector3(-sin(heading),0,-cos(heading))*speed+Vector3(truck.get("collision_slip",Vector3.ZERO))
	return Vector2(velocity.x,velocity.z).length()

func vehicle_is_stopped(limit:float=TRANSFER_SPEED,index:int=-1)->bool:
	var i:=_active_vehicle if index<0 else index
	if i<0 or i>=_fleet.size():return true
	# A truck spinning around its COM is also unsafe to board or load.
	return vehicle_ground_speed(i)<=limit and absf(float(_fleet[i].get("collision_yaw_rate",0.0)))*VehicleCollision.FOOTPRINT_RADIUS<=limit

func enter_vehicle(player_pos: Vector3) -> bool:
	if vehicle_occupied or not _finite_vector(player_pos):
		return false
	_store_public_vehicle()
	var nearest: int = -1
	var distance: float = ENTER_RADIUS
	for i: int in range(_fleet.size()):
		var candidate: Dictionary = _fleet[i]
		var d: float = player_pos.distance_to(Vector3(candidate.position) + Vector3(0, 1.2, 0))
		if d < distance and vehicle_is_stopped(TRANSFER_SPEED, i):
			nearest = i
			distance = d
	if nearest < 0:
		last_notice = "请走到已停稳的地勤卡车旁（7 米内）"
		return false
	_active_vehicle = nearest
	_fleet[nearest].dispatch = false
	vehicle_occupied = true
	_sync_public_from_fleet()
	_refresh_mass_and_visuals()
	return true

func exit_vehicle() -> Vector3:
	# Even scripted exits are safe: the truck is parked before the pedestrian spawns.
	_store_public_vehicle()
	vehicle_occupied = false
	vehicle_speed = 0.0
	if not _fleet.is_empty():
		_fleet[_active_vehicle].speed = 0.0
		_fleet[_active_vehicle].collision_slip = Vector3.ZERO
		_fleet[_active_vehicle].collision_yaw_rate = 0.0
		_fleet[_active_vehicle].collision_angular_velocity = Vector3.ZERO
	var point: Vector3 = vehicle_position + Basis(Vector3.UP, vehicle_heading) * Vector3(-2.5, 0, -0.4)
	if _water(point):
		point = vehicle_position + Basis(Vector3.UP, vehicle_heading) * Vector3(2.5, 0, -0.4)
	point.y = _ground_surface_height(point) + 1.65
	return point

func get_vehicle_transform() -> Transform3D:
	if _fleet.is_empty():
		return Transform3D(Basis.IDENTITY, vehicle_position)
	return Transform3D(_truck_basis(vehicle_position, vehicle_heading), vehicle_position)

## Pallet transfer is atomic; this is the input/crew-confirmation debounce only.
## While the systems drawer pauses the world, main may advance this one timer.
## Does not step vehicles, falling cargo, animation or the simulation clock.
func advance_transfer_ui(dt:float)->bool:
	if not is_finite(dt) or dt<=0.0:return false
	var was_busy:bool=_transfer_cooldown>0.0
	_transfer_cooldown=maxf(0.0,_transfer_cooldown-minf(dt,0.25))
	return was_busy and _transfer_cooldown<=0.0

## Read-only UI contract. Uses the same guards and first-pallet capacity semantics
## as interact(), without changing truck selection, cargo, timers or notices.
func action_readiness(command:String)->Dictionary:
	var reason:=""
	var from_state:=""
	var capacity:=INF
	if _fleet.is_empty() or not is_instance_valid(_model):
		return {"available":false,"reason":"地勤服务暂不可用","kg":0.0}
	if bool(_model.get("crashed")) and command in ["load_aircraft","unload_aircraft","airdrop","toggle_ramp","call_truck"]:
		reason="飞机已受损，请重开航程"
	elif command=="toggle_ramp":
		if bool(_model.get("grounded")) and (_aircraft_ground_speed()>TRANSFER_SPEED or float(_model.get("throttle"))>0.12): reason="先停稳飞机，并将油门调至慢车"
		elif not bool(_model.get("grounded")) and float(_model.get("speed"))>_drop_speed_limit(): reason="先减速至货舱门操作速度"
	elif command=="call_truck":
		if vehicle_occupied: reason="先停稳并下车，再呼叫地勤"
		elif not bool(_model.get("grounded")) or _aircraft_ground_speed()>TRANSFER_SPEED or float(_model.get("throttle"))>0.12: reason="先停稳飞机，并将油门调至慢车"
		elif _airport_near(_plane_position())<0 or _water(_plane_position()): reason="仅陆地机场范围内提供地勤"
	elif _transfer_cooldown>0:
		reason="转运正在确认，请稍候"
	elif command=="load_truck":
		if not vehicle_is_stopped(): reason="先停稳卡车"
		elif _flat_distance(vehicle_position,depot_position)>DEPOT_RADIUS: reason="将卡车停到仓库14米内"
		from_state="depot"
		capacity=truck_capacity_kg-vehicle_cargo_kg
	elif command in ["load_aircraft","unload_aircraft"]:
		reason=_transfer_guard()
		from_state=_truck_state() if command=="load_aircraft" else "plane"
		capacity=aircraft_cargo_limit_kg()-aircraft_cargo_kg if command=="load_aircraft" else truck_capacity_kg-vehicle_cargo_kg
	elif command=="deliver_truck":
		if not vehicle_is_stopped(): reason="先停稳卡车"
		elif _flat_distance(vehicle_position,_destination_position(destination_index))>DROP_RADIUS: reason="将卡车驶入指定目的地的绿色交付区"
		from_state=_truck_state()
	elif command=="airdrop":
		var agl:float=_plane_position().y-_height(_plane_position())
		if not supports_airdrop():reason="此机型装载口不支持空投"
		elif bool(_model.get("grounded")): reason="先起飞再空投"
		elif not ramp_open: reason="先打开货舱门"
		elif agl<18 or agl>1200: reason="空投需要离地18至1200米"
		elif float(_model.get("speed"))>_drop_speed_limit(): reason="先减速至空投速度"
		from_state="plane"
	else:
		reason="未知地勤操作"
	var mass:=0.0
	if reason.is_empty() and not from_state.is_empty():
		for pallet in _pallets:
			if str(pallet.state)==from_state:
				mass=float(pallet.kg)
				break
		if mass<=0: reason="当前位置没有可转运的货物"
		elif mass>capacity+0.01: reason="剩余载重不足以容纳下一托盘"
	return {"available":reason.is_empty(),"reason":access_text(reason),"kg":mass}

func cargo_status()->Dictionary:
	var other:=0.0
	for i in range(_fleet.size()):
		if i!=_active_vehicle: other+=_mass_at("truck%d" % i)
	return {"depot":depot_cargo_kg,"truck":vehicle_cargo_kg,"other_trucks":other,"plane":aircraft_cargo_kg,"delivered":delivered_kg,"lost":lost_cargo_kg,"falling":_mass_at("flight"),"total":cargo_start_kg,"cooldown":_transfer_cooldown,"airport":_airport_near(_plane_position()),"at_destination":_airport_near(_plane_position())==destination_index,"truck_at_destination":_flat_distance(vehicle_position,_destination_position(destination_index))<=DROP_RADIUS,"truck_near_plane":_flat_distance(vehicle_position,_plane_position())<=maxf(15.0,float(_profile.get("length",15))*0.72),"truck_near_depot":_flat_distance(vehicle_position,depot_position)<=DEPOT_RADIUS,"dispatching":bool(_fleet[_active_vehicle].get("dispatch",false)) if not _fleet.is_empty() else false}

func interact(command: String) -> String:
	if _fleet.is_empty() or not is_instance_valid(_model):
		return "地勤服务暂不可用"
	_store_public_vehicle()
	if bool(_model.get("crashed")) and command in ["load_aircraft", "unload_aircraft", "airdrop", "toggle_ramp", "call_truck"]:
		return _notice("飞机已受损 · 请重开航程后使用货运设备")
	if command == "toggle_ramp":
		if bool(_model.get("grounded")) and (_aircraft_ground_speed() > TRANSFER_SPEED or float(_model.get("throttle")) > 0.12):
			return _notice("请先停稳飞机，并将发动机调至慢车")
		if not bool(_model.get("grounded")) and float(_model.get("speed")) > _drop_speed_limit():
			return _notice("请减速至 %d 节以下再操作货舱门" % int(_drop_speed_limit() * 1.94384))
		ramp_open = not ramp_open
		return _notice("货舱门正在打开" if ramp_open else "货舱门正在关闭")
	if command == "call_truck":
		return _notice(_dispatch_truck())
	if _transfer_cooldown > 0.0:
		return _notice("正在固定货盘 · 请稍候")
	var message: String = "未知地勤操作"
	match command:
		"load_truck":
			if not vehicle_is_stopped():
				message = "请先停稳卡车再装货"
			elif _flat_distance(vehicle_position, depot_position) > DEPOT_RADIUS:
				message = "请将卡车停在货运仓库 14 米内"
			else:
				message = _move_pallet("depot", _truck_state(), truck_capacity_kg - vehicle_cargo_kg, "货盘已装车")
		"load_aircraft", "unload_aircraft":
			message = _transfer_guard()
			if message.is_empty():
				if command == "load_aircraft":
					message = _move_pallet(_truck_state(), "plane", aircraft_cargo_limit_kg() - aircraft_cargo_kg, "货盘已固定在机舱")
				else:
					message = _move_pallet("plane", _truck_state(), truck_capacity_kg - vehicle_cargo_kg, "货盘已从飞机卸至卡车")
			elif message == "请将地勤卡车开到飞机旁" and command == "unload_aircraft" and not vehicle_occupied:
				message = _dispatch_truck()
		"deliver_truck":
			_update_destination()
			if not vehicle_is_stopped():
				message = "请先停稳卡车再交付"
			elif _flat_distance(vehicle_position, dropzone_position) > DROP_RADIUS:
				message = "请将卡车开入目的地绿色交付区"
			else:
				message = _move_pallet(_truck_state(), "delivered", INF, "货盘已交付")
		"airdrop":
			message = _release_airdrop()
	_refresh_mass_and_visuals()
	return _notice(message)

func serialize_state() -> Dictionary:
	_store_public_vehicle()
	var pallets: Array = []
	for pallet: Dictionary in _pallets:
		var entry: Dictionary = {"id": pallet.id, "state": pallet.state}
		if str(pallet.state) == "flight":
			entry["position"] = _pack_vector(pallet.position)
			entry["velocity"] = _pack_vector(pallet.velocity)
			entry["age"] = pallet.age
			entry["destination"] = pallet.destination
			entry["drop_site_id"]=str(pallet.get("drop_site_id",""))
		pallets.append(entry)
	var trucks: Array = []
	for truck: Dictionary in _fleet:
		trucks.append({"position": _pack_vector(truck.position), "heading": truck.heading, "speed": truck.speed, "wheel_angle":truck.wheel_angle})
	return {"version": 2, "aircraft_id": str(_profile.get("id", "")), "cargo_start_kg": cargo_start_kg, "destination": destination_index, "active_vehicle": _active_vehicle, "vehicle_occupied": vehicle_occupied, "ramp_open": ramp_open, "trucks": trucks, "pallets": pallets,"mission_drop_site_id":mission_drop_site_id,"drop_receipts":_drop_receipts.duplicate(true)}

func restore_state(state: Dictionary) -> bool:
	# Reject malformed snapshots atomically. Mass comes from setup's manifest,
	# never from mutable totals or repeated IDs in a save file.
	if int(_safe_number(state.get("version", 0), 0.0)) != 2 or str(state.get("aircraft_id", "")) != str(_profile.get("id", "")):
		return false
	if not is_equal_approx(_safe_number(state.get("cargo_start_kg", -1.0), -1.0), cargo_start_kg):
		return false
	if not state.get("pallets", null) is Array or not state.get("trucks", null) is Array:
		return false
	var restored_site:String=str(state.get("mission_drop_site_id",""))
	if not restored_site.is_empty() and _drop_site(restored_site).is_empty():return false
	if not state.get("drop_receipts",[]) is Array or state.get("drop_receipts",[]).size()>_pallets.size():return false
	for receipt in state.get("drop_receipts",[]):
		if not receipt is Dictionary or str(receipt.get("type",""))!="target_airdrop_kg" or _drop_site(str(receipt.get("site_id",""))).is_empty() or not receipt.get("id") is String or not is_finite(_safe_number(receipt.get("amount"),NAN)):return false
	var entries: Array = state.pallets
	var vehicles: Array = state.trucks
	if entries.size() != _pallets.size() or vehicles.size() != _fleet.size():
		return false
	var next_pallets: Array[Dictionary] = []
	var seen: Dictionary = {}
	var plane_total: float = 0.0
	var truck_totals: Array[float] = []
	truck_totals.resize(_fleet.size())
	truck_totals.fill(0.0)
	for entry in entries:
		if not entry is Dictionary:
			return false
		var id: int = int(_safe_number(entry.get("id", -1), -1.0))
		if id < 0 or id >= _pallets.size() or seen.has(id):
			return false
		seen[id] = true
		var where: String = str(entry.get("state", ""))
		var valid: bool = where in ["depot", "plane", "flight", "delivered", "lost"]
		for i: int in range(_fleet.size()):
			if where == "truck%d" % i:
				valid = true
				truck_totals[i] += float(_pallets[id].kg)
		if not valid:
			return false
		var pallet: Dictionary = {"id": id, "kg": float(_pallets[id].kg), "state": where}
		if where == "plane":
			plane_total += float(pallet.kg)
		if where == "flight":
			if not _valid_vector_array(entry.get("position", null)) or not _valid_vector_array(entry.get("velocity", null)):
				return false
			var pos: Vector3 = _unpack_vector(entry.position)
			var vel: Vector3 = _unpack_vector(entry.velocity)
			if absf(pos.x) > 12000.0 or absf(pos.z) > 12000.0 or absf(pos.y) > 8000.0 or vel.length() > 300.0:
				return false
			var drop_site:String=str(entry.get("drop_site_id",""))
			if not drop_site.is_empty() and _drop_site(drop_site).is_empty():return false
			pallet["drop_site_id"]=drop_site
			pallet.merge({"position": pos, "velocity": vel, "age": clampf(_safe_number(entry.get("age", 0.0), 0.0), 0.0, 1800.0), "destination": clampi(int(_safe_number(entry.get("destination", 1), 1)), 0, maxi(0, _airports().size() - 1))})
		next_pallets.append(pallet)
	if plane_total > float(_profile.get("cargo", 0.0)) + 0.01:
		return false
	for mass: float in truck_totals:
		if mass > truck_capacity_kg + 0.01:
			return false
	for entry in vehicles:
		if not entry is Dictionary or not _valid_vector_array(entry.get("position", null)):
			return false
		var pos: Vector3 = _unpack_vector(entry.position)
		if absf(pos.x) > 7750.0 or absf(pos.z) > 7750.0 or _water(pos):
			return false
	# Commit only once every record is checked; cancel old fallers first.
	for pallet: Dictionary in _pallets:
		if pallet.has("node") and is_instance_valid(pallet.node):
			pallet.node.queue_free()
	_pallets = next_pallets
	_pallets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.id) < int(b.id))
	for i: int in range(_fleet.size()):
		var pos: Vector3 = _unpack_vector(vehicles[i].position)
		pos.y = _truck_ground_height(pos)
		_fleet[i].position = pos
		_fleet[i].heading = wrapf(_safe_number(vehicles[i].get("heading", 0.0), 0.0), -PI, PI)
		_fleet[i].speed = 0.0 # Restored service trucks are parked, never unattended rolling.
		_fleet[i].dispatch = false
		_fleet[i].target = pos
		_fleet[i].collision_slip = Vector3.ZERO
		_fleet[i].collision_yaw_rate = 0.0
		_fleet[i].collision_angular_velocity = Vector3.ZERO
		_fleet[i].wheel_angle = fposmod(_safe_number(vehicles[i].get("wheel_angle",0.0),0.0),TAU)
		_fleet[i].wheel_travel = 0.0
		_fleet[i].steering = 0.0
	_active_vehicle = clampi(int(_safe_number(state.get("active_vehicle", 0), 0)), 0, _fleet.size() - 1)
	mission_drop_site_id=restored_site
	_drop_receipts=state.get("drop_receipts",[]).duplicate(true)
	destination_index = clampi(int(_safe_number(state.get("destination", 1), 1)), 0, maxi(0, _airports().size() - 1))
	ramp_open = bool(state.get("ramp_open", false))
	vehicle_occupied = state.get("vehicle_occupied", false) == true
	_transfer_cooldown = 0.0
	for pallet: Dictionary in _pallets:
		if str(pallet.state) == "flight":
			pallet["node"] = _build_falling_pallet()
			pallet.node.position = pallet.position
	_sync_public_from_fleet()
	_refresh_mass_and_visuals()
	_update_destination()
	_update_vehicle_visuals(0.0)
	_sync_public_from_fleet()
	_update_aircraft_visuals(0.0)
	return true

func _step_vehicles(dt: float, driving: bool, steer: float, throttle: float) -> void:
	_store_public_vehicle()
	for i: int in range(_fleet.size()):
		var truck: Dictionary = _fleet[i]
		var speed: float = float(truck.speed)
		var heading: float = float(truck.heading)
		var pos: Vector3 = truck.position
		var steering: float = 0.0
		var first_basis:=_truck_basis(pos,heading)
		var slip:Vector3=truck.get("collision_slip",Vector3.ZERO)
		slip=slip.move_toward(Vector3.ZERO,7.5*dt)
		var impact_yaw:=move_toward(float(truck.get("collision_yaw_rate",0.0)),0.0,3.0*dt)
		heading+=impact_yaw*dt
		if i == _active_vehicle and driving and vehicle_occupied:
			truck.dispatch = false
			var power: float = clampf(throttle, -1.0, 1.0) if is_finite(throttle) else 0.0
			steering = clampf(steer, -1.0, 1.0) if is_finite(steer) else 0.0
			var payload: float = _mass_at("truck%d" % i) / truck_capacity_kg
			var target: float = power * (FORWARD_LIMIT if power >= 0.0 else REVERSE_LIMIT)
			var acceleration: float = (3.4 / (1.0 + payload * 0.65)) if absf(target) > absf(speed) and target * speed >= 0.0 else 8.5
			if absf(power) < 0.03:
				acceleration = 3.0
			speed = move_toward(speed, target, acceleration * dt)
			heading -= steering * clampf(speed / 7.0, -0.75, 1.0) * 0.72 * dt
		elif bool(truck.dispatch):
			var offset: Vector3 = Vector3(truck.target) - pos
			offset.y = 0.0
			if offset.length() < 1.8:
				speed = move_toward(speed, 0.0, dt * 8.0)
				if absf(speed) < 0.1:
					truck.dispatch = false
					last_notice = "地勤卡车已到达飞机旁"
			else:
				var desired: float = atan2(-offset.x, -offset.z)
				var turn: float = angle_difference(heading, desired)
				heading = rotate_toward(heading, desired, dt * 0.7)
				speed = move_toward(speed, minf(8.0, offset.length() * 0.75) * maxf(0.0, cos(turn)), dt * 3.5)
		else:
			speed = move_toward(speed, 0.0, dt * 9.0)
		var next: Vector3 = pos + (Vector3(-sin(heading), 0, -cos(heading)) * speed + Vector3(slip.x,0,slip.z)) * dt
		var new_height: float = _height(next)
		var movement: float = _flat_distance(pos, next)
		var slope: float = absf(new_height - _height(pos)) / maxf(movement, 0.001)
		var valid: bool = absf(next.x) < 7750.0 and absf(next.z) < 7750.0 and not _water(next) and slope < 0.55
		# Sample both tyres so a truck cannot straddle open water.
		var side: Vector3 = Basis(Vector3.UP, heading) * Vector3(1.15, 0, 0)
		valid = valid and not _water(next + side) and not _water(next - side)
		if valid:
			next.y = _truck_ground_height(next, float(truck.wheel_angle))
			truck.position = next
		else:
			speed = 0.0
			slip=Vector3.ZERO
			impact_yaw=0.0
			truck.dispatch = false
			if i == _active_vehicle and driving:
				last_notice = "前方无法通行 · 卡车不能涉水或攀爬陡坡"
		truck.speed = speed
		truck.heading = wrapf(heading, -PI, PI)
		var roll:=speed*dt/.53
		truck.wheel_angle = fposmod(float(truck.wheel_angle) + roll, TAU)
		truck.wheel_travel=float(truck.get("wheel_travel",0.0))+roll
		truck.collision_slip=slip
		truck.collision_yaw_rate=impact_yaw
		truck.position.y=_truck_ground_height(truck.position,float(truck.wheel_angle))
		var last_basis:=_truck_basis(truck.position,float(truck.heading))
		truck.collision_angular_velocity=last_basis.transposed()*VehicleCollision.angular_velocity(first_basis,last_basis,dt)
		truck["steering"] = steering
	_sync_public_from_fleet()

func _aircraft_ground_speed() -> float:
	if is_instance_valid(_model) and _model.has_method("ground_speed"):
		return absf(float(_model.call("ground_speed")))
	return absf(float(_model.get("speed")))

func _transfer_guard() -> String:
	if not bool(_model.get("grounded")):
		return "请先着陆再转运货物"
	if _aircraft_ground_speed() > TRANSFER_SPEED or not vehicle_is_stopped():
		return "请先停稳飞机和卡车再转运货物"
	if float(_model.get("throttle")) > 0.12:
		return "请将发动机调至慢车后进行地勤作业"
	if not ramp_open:
		return "请先打开货舱门"
	if _water(_plane_position()):
		return "地面装卸需要停靠陆地机场"
	if _flat_distance(vehicle_position, _plane_position()) > maxf(15.0, float(_profile.get("length", 15.0)) * 0.72) or absf(vehicle_position.y - _plane_position().y) > 8.0:
		return "请将地勤卡车开到飞机旁"
	return ""

func _move_pallet(from: String, to: String, free_capacity: float, message: String) -> String:
	for pallet: Dictionary in _pallets:
		if str(pallet.state) != from:
			continue
		if float(pallet.kg) > free_capacity + 0.01:
			return "已达载重上限 · 请先卸下一些货物"
		pallet.state = to
		_transfer_cooldown = 0.45
		return "%s · %d kg" % [message, int(pallet.kg)]
	return "仓库中的货物已全部装走" if from == "depot" else "当前位置没有可转运的货物"

func _dispatch_truck() -> String:
	if vehicle_occupied:
		return "请先下车，再呼叫其他地勤车辆"
	if not bool(_model.get("grounded")) or _aircraft_ground_speed() > TRANSFER_SPEED or float(_model.get("throttle")) > 0.12:
		return "请先停稳飞机并调至慢车，再呼叫地勤"
	var airport_index: int = _airport_near(_plane_position())
	if airport_index < 0 or airport_index >= _fleet.size() or _water(_plane_position()):
		return "仅机场范围内提供地勤服务"
	_active_vehicle = airport_index
	var truck: Dictionary = _fleet[airport_index]
	var radius: float = maxf(9.0, float(_profile.get("length", 15.0)) * 0.4)
	var target: Vector3 = _plane_position() + Basis(Vector3.UP, float(_model.get("heading"))) * Vector3(radius, 0, 3.0)
	if is_instance_valid(_aircraft) and _aircraft.has_method("cargo_loading_point"):
		var anchor:Vector3=_aircraft.cargo_loading_point()
		target=_aircraft.global_transform*_vehicle_loading_standoff(anchor)
	target.y = _truck_ground_height(target)
	truck.target = target
	truck.dispatch = _flat_distance(truck.position, target) > 2.0
	_sync_public_from_fleet()
	_refresh_mass_and_visuals()
	return "本地地勤卡车正在驶向飞机" if bool(truck.dispatch) else "地勤卡车已在飞机旁"

func _vehicle_loading_standoff(anchor:Vector3)->Vector3:
	# The loading anchor and returned station are authored/visual-local. The
	# flight profile's collision points have already been rebased about the COM;
	# undo that rebase before comparing them with an authored loading station.
	var visual_profile:=Frames.visual_profile(_profile)
	var visual_pose:=Transform3D(Basis(Vector3.UP,float(_model.get("heading"))) if is_instance_valid(_model) else Basis.IDENTITY,_plane_position())
	visual_pose.origin-=visual_pose.basis*Vector3(_profile.get("physics_cg_offset",Vector3.ZERO))
	if is_instance_valid(_aircraft):visual_pose=_aircraft.global_transform
	var ground_point:=visual_pose.origin
	ground_point.y=_truck_ground_height(ground_point)
	var ground_y:float=(visual_pose.affine_inverse()*ground_point).y
	var access:Dictionary=visual_profile.get("cargo_access",{})
	var rear:=bool(access.get("has_rear_ramp",false)) or str(access.get("kind",""))=="rear_ramp"
	var side:=1.0 if str(access.get("side",""))=="right" else -1.0 if str(access.get("side",""))=="left" else signf(anchor.x)
	if side==0.0:rear=true
	var result:=anchor
	var extent:=float(visual_profile.get("length",15.0))*.5 if rear else float(visual_profile.get("fuselage_radius",1.0))
	for part:Dictionary in visual_profile.get("collision_components",[]):
		var a:Vector3=part.get("a",part.get("center",Vector3.ZERO))
		var b:Vector3=part.get("b",a)
		var r:=float(part.get("radius",0.0))
		if minf(a.y,b.y)-r>ground_y+2.9 or maxf(a.y,b.y)+r<ground_y-.1:continue
		if rear:
			if minf(a.x,b.x)-r>anchor.x+VehicleCollision.FOOTPRINT_RADIUS or maxf(a.x,b.x)+r<anchor.x-VehicleCollision.FOOTPRINT_RADIUS:continue
			extent=maxf(extent,maxf(a.z,b.z)+r)
		else:
			if minf(a.z,b.z)-r>anchor.z+VehicleCollision.FOOTPRINT_RADIUS or maxf(a.z,b.z)+r<anchor.z-VehicleCollision.FOOTPRINT_RADIUS:continue
			extent=maxf(extent,maxf(a.x*side,b.x*side)+r)
	if rear:result.z=maxf(anchor.z,extent+VehicleCollision.FOOTPRINT_RADIUS+.25)
	else:result.x=side*maxf(absf(anchor.x),extent+VehicleCollision.FOOTPRINT_RADIUS+.25)
	return result

func _release_airdrop() -> String:
	if not supports_airdrop():return "此机型装载口不支持空投"
	if bool(_model.get("grounded")):
		return "请先起飞再空投货物"
	if not ramp_open:
		return "请先打开货舱门再空投"
	var pos: Vector3 = _plane_position()
	var agl: float = pos.y - _height(pos)
	if agl < 18.0 or agl > 1200.0:
		return "请保持离地高度 18–1200 米进行空投"
	if float(_model.get("speed")) > _drop_speed_limit():
		return "请减速至 %d 节以下再空投" % int(_drop_speed_limit() * 1.94384)
	for pallet: Dictionary in _pallets:
		if str(pallet.state) != "plane":
			continue
		var heading: float = float(_model.get("heading"))
		var velocity := Vector3(-sin(heading), 0, -cos(heading)) * float(_model.get("speed"))
		var model_velocity: Variant = _model.get("velocity")
		if model_velocity is Vector3 and _finite_vector(model_velocity):
			velocity = model_velocity
		else:
			var wind: Variant = _model.get("wind")
			if wind is Vector3:
				velocity += wind
			velocity.y = float(_model.get("vertical_speed"))
		velocity.y -= 1.5
		var release: Vector3 = pos + Basis(Vector3.UP, heading) * Vector3(0, -0.5, float(_profile.get("length", 15.0)) * 0.33)
		pallet.merge({"state": "flight", "position": release, "velocity": velocity, "age": 0.0, "destination": destination_index,"drop_site_id":mission_drop_site_id, "node": _build_falling_pallet()}, true)
		pallet.node.position = release
		_transfer_cooldown = 0.7
		return "货盘已释放 · 0.6 秒后打开降落伞"
	return "机舱内没有可空投的货物"

func _step_airdrops(dt: float) -> void:
	var changed: bool = false
	var wind: Vector3 = Vector3.ZERO
	var model_wind: Variant = _model.get("wind")
	if model_wind is Vector3:
		wind = model_wind
	for pallet: Dictionary in _pallets:
		if str(pallet.state) != "flight":
			continue
		pallet.age = float(pallet.age) + dt
		var velocity: Vector3 = pallet.velocity
		if float(pallet.age) < 0.6:
			velocity.y -= 9.81 * dt
		else:
			velocity.y = move_toward(velocity.y, -4.8, dt * 12.0)
			velocity.x = move_toward(velocity.x, wind.x, dt * 23.0)
			velocity.z = move_toward(velocity.z, wind.z, dt * 23.0)
		var pos: Vector3 = Vector3(pallet.position) + velocity * dt
		pallet.position = pos
		pallet.velocity = velocity
		if is_instance_valid(pallet.get("node", null)):
			pallet.node.position = pos
			var canopy: Node3D = pallet.node.get_node("Parachute")
			canopy.visible = float(pallet.age) >= 0.6
			canopy.scale = Vector3.ONE * clampf((float(pallet.age) - 0.6) / 0.5, 0.05, 1.0)
			pallet.node.rotation.y += dt * 0.11
		if pos.y <= _height(pos) + 0.65 or float(pallet.age) > 1800.0:
			var goal: Vector3 = _destination_position(int(pallet.destination))
			var site:Dictionary=_drop_site(str(pallet.get("drop_site_id","")))
			if not site.is_empty():goal=site.position
			var radius:float=float(site.get("radius_m",site.get("radius",DROP_RADIUS))) if not site.is_empty() else DROP_RADIUS
			var success: bool = not _water(pos) and _flat_distance(pos, goal) <= radius and velocity.y > -7.5 and float(pallet.age) <= 1800.0
			pallet.state = "delivered" if success else "lost"
			if success and not site.is_empty():_drop_receipts.append({"id":"drop:%s:%d"%[str(pallet.drop_site_id),int(pallet.id)],"type":"target_airdrop_kg","site_id":str(pallet.drop_site_id),"amount":float(pallet.kg)})
			if is_instance_valid(pallet.get("node", null)):
				pallet.node.queue_free()
			pallet.erase("node")
			last_notice = "空投命中交付区 · 已交付 %d 千克" % int(pallet.kg) if success else "空投未落入交付区 · 货盘已损失"
			changed = true
	if changed:
		_refresh_mass_and_visuals()

func _drop_speed_limit() -> float:
	return minf(105.0, maxf(65.0, float(_profile.get("stall_speed", 30.0)) * 1.9))

func _refresh_mass_and_visuals() -> void:
	depot_cargo_kg = _mass_at("depot")
	aircraft_cargo_kg = _mass_at("plane")
	delivered_kg = _mass_at("delivered")
	lost_cargo_kg = _mass_at("lost")
	vehicle_cargo_kg = _mass_at(_truck_state())
	var depot_count: int = _count_at("depot")
	for i: int in range(_depot_visuals.size()):
		_depot_visuals[i].visible = i < depot_count
	for i: int in range(_plane_visuals.size()):
		_plane_visuals[i].visible = i < _count_at("plane") and ramp_open and not _aircraft.has_method("set_cargo_load")
	for i: int in range(_fleet.size()):
		var visuals: Array = _fleet[i].cargo
		var count: int = _count_at("truck%d" % i)
		for j: int in range(visuals.size()):
			visuals[j].visible = j < count
	if is_instance_valid(_depot_label):
		_depot_label.text = "货运仓库\n剩余 %d 千克" % int(depot_cargo_kg)
	if is_instance_valid(_delivery_label):
		_delivery_label.text = "交付 / 空投区\n%d / %d 千克" % [int(delivered_kg), int(cargo_start_kg)]

func _mass_at(where: String) -> float:
	var total: float = 0.0
	for pallet: Dictionary in _pallets:
		if str(pallet.state) == where:
			total += float(pallet.kg)
	return total

func _count_at(where: String) -> int:
	var count: int = 0
	for pallet: Dictionary in _pallets:
		if str(pallet.state) == where:
			count += 1
	return count

func _truck_state() -> String:
	return "truck%d" % _active_vehicle

func _sync_public_from_fleet() -> void:
	if _fleet.is_empty():
		return
	var truck: Dictionary = _fleet[_active_vehicle]
	vehicle_position = truck.position
	vehicle_heading = float(truck.heading)
	vehicle_speed = float(truck.speed)
	vehicle_cargo_kg = _mass_at(_truck_state())

func _store_public_vehicle() -> void:
	if _fleet.is_empty():
		return
	# Public pose supports main's spawn/load integration, never cargo mass edits.
	if _finite_vector(vehicle_position):
		_fleet[_active_vehicle].position = vehicle_position
	if is_finite(vehicle_heading):
		_fleet[_active_vehicle].heading = vehicle_heading
	if is_finite(vehicle_speed):
		_fleet[_active_vehicle].speed = clampf(vehicle_speed, -REVERSE_LIMIT, FORWARD_LIMIT)

func _update_destination() -> void:
	destination_index = clampi(destination_index, 0, maxi(0, _airports().size() - 1))
	dropzone_position = _destination_position(destination_index)
	if is_instance_valid(_drop_marker) and _last_destination != destination_index:
		_drop_marker.position = _drop_site(mission_drop_site_id).get("position",dropzone_position) if not mission_drop_site_id.is_empty() else dropzone_position
		_last_destination = destination_index

func _destination_position(index: int) -> Vector3:
	var airports: Array = _airports()
	if airports.is_empty():
		return depot_position
	var airport: Dictionary = airports[clampi(index, 0, airports.size() - 1)]
	# Delivery area on the clear western side of the runway, away from hangars.
	var pos: Vector3 = Vector3(airport.position) + Basis(Vector3.UP, float(airport.get("heading", 0.0))) * Vector3(-90, 0, 0)
	pos.y = _height(pos) + 0.34
	return pos

func _airport_near(pos: Vector3) -> int:
	var airports: Array = _airports()
	for i: int in range(airports.size()):
		var airport: Dictionary = airports[i]
		var local: Vector3 = Basis(Vector3.UP, float(airport.get("heading", 0.0))).inverse() * (pos - Vector3(airport.position))
		if absf(local.x) < 230.0 and absf(local.z) < float(airport.get("length", 900.0)) * 0.5 + 100.0:
			return i
	return -1

func _airports() -> Array:
	if not is_instance_valid(_world):
		return []
	var value: Variant = _world.get("airports")
	return value if value is Array else []

func _plane_position() -> Vector3:
	var value: Variant = _model.get("position") if is_instance_valid(_model) else Vector3.ZERO
	return value if value is Vector3 else Vector3.ZERO

func _height(pos: Vector3) -> float:
	return float(_world.call("height_at", pos.x, pos.z)) if is_instance_valid(_world) and _world.has_method("height_at") else 0.0

func _cache_paved_surfaces() -> void:
	# Read the actual procedural paving geometry, rather than assuming terrain
	# height includes the raised asphalt/apron meshes. No scenery is modified.
	_paved_surfaces.clear()
	if not is_instance_valid(_world):
		return
	for child: Node in _world.get_children():
		if not child is MultiMeshInstance3D or str(child.name) not in ["Runway asphalt", "Runway shoulders", "Apron", "Taxiway"]:
			continue
		var mm: MultiMesh = child.multimesh
		if mm == null:
			continue
		for index: int in range(mm.instance_count):
			var shape: Transform3D = child.global_transform * mm.get_instance_transform(index)
			if shape == Transform3D.IDENTITY:
				continue # Dummy/headless rendering does not retain GPU instance data.
			_paved_surfaces.append({"inverse": shape.affine_inverse(), "top": (shape * Vector3(0, 0.5, 0)).y})

	if _paved_surfaces.is_empty() and _world.has_method("runway_at"):
		# Deterministic headless fallback mirrors FlightWorld._build_airport's
		# documented metre-sized paving boxes; terrain-only test worlds skip it.
		for airport: Dictionary in _airports():
			var airport_basis := Basis(Vector3.UP, float(airport.get("heading", 0.0)))
			var origin: Vector3 = airport.position
			var width: float = float(airport.get("width", 52.0))
			var length: float = float(airport.get("length", 900.0))
			var shapes: Array = [
				[Vector3(0, 0.08, 0), Vector3(width + 14.0, 0.16, length + 14.0)],
				[Vector3(0, 0.17, 0), Vector3(width, 0.18, length)],
				[Vector3(120, 0.13, 30), Vector3(150, 0.2, 320)],
				[Vector3(53, 0.15, 120), Vector3(100, 0.2, 21)],
				[Vector3(53, 0.15, -120), Vector3(100, 0.2, 21)]
			]
			for data: Array in shapes:
				var shape := Transform3D(airport_basis * Basis.from_scale(data[1]), origin + airport_basis * Vector3(data[0]))
				_paved_surfaces.append({"inverse": shape.affine_inverse(), "top": (shape * Vector3(0, 0.5, 0)).y})

func airport_surface_at(pos:Vector3)->int:
	# Mission arrival requires rendered runway/taxiway/apron paving, not the
	# broad service-call geofence (which intentionally includes nearby grass).
	var airport:int=_airport_near(pos)
	if airport<0:return -1
	for surface in _paved_surfaces:
		var local:Vector3=surface.inverse*pos
		if absf(local.x)<=0.5 and absf(local.z)<=0.5:return airport
	return -1

func _ground_surface_height(pos: Vector3) -> float:
	var height: float = _height(pos)
	for surface: Dictionary in _paved_surfaces:
		var local: Vector3 = surface.inverse * pos
		if absf(local.x) <= 0.5 and absf(local.z) <= 0.5:
			height = maxf(height, float(surface.top))
	return height

func _truck_ground_height(pos: Vector3, wheel_angle: float = 0.0) -> float:
	# Use the mesh's actual tyre+tread support envelope, including wheel spin.
	# The 0.52 is the axle's local height; profile vertices are axle-relative.
	var tyre_bottom: float = -0.555
	if not _tyre_profile.is_empty():
		tyre_bottom = INF
		var sine: float = sin(wheel_angle)
		var cosine: float = cos(wheel_angle)
		for point: Vector2 in _tyre_profile:
			tyre_bottom = minf(tyre_bottom, cosine * point.x - sine * point.y)
	return _ground_surface_height(pos) - (0.52 + tyre_bottom)

func _cache_tyre_profile(wheel: Node3D) -> void:
	if not _tyre_profile.is_empty():
		return
	var seen: Dictionary = {}
	for child: Node in wheel.get_children():
		if not child is MeshInstance3D or not str(child.name).begins_with("rubber"):
			continue
		for surface: int in range(child.mesh.get_surface_count()):
			var vertices: PackedVector3Array = child.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in vertices:
				var point: Vector3 = child.transform * vertex
				var profile := Vector2(point.y, point.z)
				if not seen.has(profile):
					seen[profile] = true
					_tyre_profile.append(profile)

func _water(pos: Vector3) -> bool:
	return bool(_world.call("water_at", pos)) if is_instance_valid(_world) and _world.has_method("water_at") else false

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _notice(message: String) -> String:
	message=access_text(message)
	last_notice = message
	return message

func _pack_vector(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _unpack_vector(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))

func _valid_vector_array(value: Variant) -> bool:
	if not value is Array or value.size() != 3:
		return false
	for number in value:
		if not number is float and not number is int:
			return false
		if not is_finite(float(number)):
			return false
	return true

func _safe_number(value: Variant, fallback: float) -> float:
	if (value is int or value is float) and is_finite(float(value)):
		return float(value)
	return fallback

func _finite_vector(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)

func _truck_basis(pos: Vector3, heading: float) -> Basis:
	var facing := Basis(Vector3.UP, heading)
	var right: Vector3 = facing.x
	var rear: Vector3 = facing.z
	var dx: float = (_height(pos + right) - _height(pos - right)) * 0.5
	var dz: float = (_height(pos + rear * 1.8) - _height(pos - rear * 1.8)) / 3.6
	return facing * Basis.from_euler(Vector3(-atan(dz), 0, atan(dx)))

func _update_vehicle_visuals(_dt: float) -> void:
	for truck: Dictionary in _fleet:
		var body: Node3D = truck.node
		var pos: Vector3 = truck.position
		pos.y = _truck_ground_height(pos, float(truck.wheel_angle))
		truck.position = pos
		body.transform = Transform3D(_truck_basis(truck.position, float(truck.heading)), truck.position)
		var wheels: Array = truck.wheels
		for i: int in range(wheels.size()):
			var swivel: Node3D = wheels[i]
			swivel.rotation.y = -float(truck.get("steering", 0.0)) * 0.42 if i < 2 else 0.0
			swivel.get_child(0).rotation.x = float(truck.wheel_angle)

func _update_aircraft_visuals(dt: float) -> void:
	if not is_instance_valid(_aircraft_root):
		return
	# Own the ramp node here rather than mutating the aircraft art module.
	if is_instance_valid(_aircraft):
		_aircraft_root.global_transform = _aircraft.global_transform
	else:
		_aircraft_root.position = _plane_position()
	_ramp_angle = move_toward(_ramp_angle, 1.0 if ramp_open else 0.0, minf(dt, 0.25) * 0.9)
	_ramp.rotation.x = lerpf(-PI * 0.5, 0.50, _ramp_angle)
	_ramp.visible = _ramp_angle > 0.015 and not _aircraft.has_method("set_ramp_open")
	if _aircraft.has_method("set_ramp_open"):
		_aircraft.call("set_ramp_open", ramp_open)
	if _aircraft.has_method("set_cargo_load"):
		_aircraft.call("set_cargo_load", aircraft_cargo_kg)
	for i: int in range(_plane_visuals.size()):
		_plane_visuals[i].visible = i < _count_at("plane") and ramp_open and not _aircraft.has_method("set_cargo_load")

func _build_materials() -> void:
	var colors: Dictionary = {"cream": Color("e9dfc3"), "orange": Color("dc7c39"), "navy": Color("243948"), "steel": Color("83939b"), "dark": Color("16232a"), "glass": Color("366777"), "rubber": Color("242b2e"), "wood": Color("b98f5a"), "strap": Color("46737c"), "white": Color("f9eeca"), "red": Color("ec604b"), "green": Color("6bddb0"), "canopy": Color("efe4c5")}
	for key: String in colors:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[key]
		mat.roughness = 0.4 if key == "glass" else 0.84
		mat.metallic = 0.35 if key == "steel" else 0.0
		if key in ["white", "red", "green"]:
			mat.emission_enabled = true
			mat.emission = colors[key]
			mat.emission_energy_multiplier = 0.4
		_materials[key] = mat

func _append(parent: Node3D, material: String, mesh: Mesh, point: Vector3, size: Vector3, rotation: Vector3 = Vector3.ZERO) -> void:
	var key: String = "%d/%s" % [parent.get_instance_id(), material]
	if not _batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = {"surface": st, "parent": parent, "material": material}
	var builder: SurfaceTool = _batches[key].surface
	builder.append_from(mesh, 0, Transform3D((Basis.from_euler(rotation) * Basis.from_scale(size)), point))

func _box(parent: Node3D, material: String, point: Vector3, size: Vector3, rotation: Vector3 = Vector3.ZERO) -> void:
	_append(parent, material, _box_mesh, point, size, rotation)

func _flush_batches() -> void:
	for key: String in _batches:
		var batch: Dictionary = _batches[key]
		var mesh: ArrayMesh = batch.surface.commit()
		mesh.surface_set_material(0, _materials[batch.material])
		var instance := MeshInstance3D.new()
		instance.name = str(batch.material) + " details"
		instance.mesh = mesh
		batch.parent.add_child(instance)
	_batches.clear()

func _build_truck(index: int) -> Dictionary:
	var truck := Node3D.new()
	truck.name = "Original Fieldhand Utility Truck %d" % index
	add_child(truck)
	_box(truck, "navy", Vector3(0, 0.68, 0.1), Vector3(1.95, 0.24, 5.3))
	_box(truck, "steel", Vector3(0, 0.95, 1.05), Vector3(2.25, 0.15, 3.15))
	_box(truck, "orange", Vector3(0, 1.28, -1.62), Vector3(2.04, 0.9, 1.8))
	_box(truck, "cream", Vector3(0, 2.0, -1.36), Vector3(1.98, 1.06, 1.2))
	_box(truck, "cream", Vector3(0, 2.56, -1.37), Vector3(2.16, 0.12, 1.53))
	_box(truck, "glass", Vector3(0, 2.13, -1.978), Vector3(1.74, 0.65, 0.035), Vector3(-0.08, 0, 0))
	_box(truck, "navy", Vector3(0, 2.10, -2.005), Vector3(0.048, 0.7, 0.05))
	_box(truck, "orange", Vector3(0, 1.55, -2.25), Vector3(2.03, 0.23, 0.67))
	_box(truck, "dark", Vector3(0, 1.11, -2.53), Vector3(1.03, 0.4, 0.035))
	for row: int in range(4):
		_box(truck, "steel", Vector3(0, 0.97 + row * 0.09, -2.554), Vector3(0.97, 0.024, 0.025))
	_box(truck, "steel", Vector3(0, 0.78, -2.72), Vector3(2.29, 0.18, 0.22))
	_box(truck, "steel", Vector3(0, 0.76, 2.75), Vector3(2.3, 0.18, 0.20))
	_box(truck, "white", Vector3(0, 1.04, -2.575), Vector3(0.30, 0.13, 0.025))
	_box(truck, "orange", Vector3(0, 1.25, 2.56), Vector3(2.2, 0.5, 0.12))
	_box(truck, "orange", Vector3(0, 1.65, -0.64), Vector3(2.21, 1.20, 0.09))
	var wheels: Array[Node3D] = []
	for z: float in [-1.63, 1.76]:
		for side: float in [-1.0, 1.0]:
			var swivel := Node3D.new()
			swivel.position = Vector3(side * 1.04, 0.52, z)
			truck.add_child(swivel)
			var wheel := Node3D.new()
			swivel.add_child(wheel)
			_append(wheel, "rubber", _cylinder_mesh, Vector3.ZERO, Vector3(1.06, 0.36, 1.06), Vector3(0, 0, PI * 0.5))
			_append(wheel, "steel", _cylinder_mesh, Vector3(side * 0.20, 0, 0), Vector3(0.57, 0.035, 0.57), Vector3(0, 0, PI * 0.5))
			_append(wheel, "dark", _cylinder_mesh, Vector3(side * 0.23, 0, 0), Vector3(0.19, 0.075, 0.19), Vector3(0, 0, PI * 0.5))
			for tread: int in range(12):
				var angle: float = tread * TAU / 12.0
				_box(wheel, "rubber", Vector3(0, sin(angle) * 0.51, cos(angle) * 0.51), Vector3(0.38, 0.12, 0.09), Vector3(-angle, 0, 0))
			wheels.append(swivel)
	for side: float in [-1.0, 1.0]:
		_box(truck, "orange", Vector3(side * 1.12, 1.36, 1.0), Vector3(0.10, 0.58, 3.16))
		for z: float in [-0.4, 0.6, 1.6, 2.45]:
			_box(truck, "steel", Vector3(side * 1.17, 1.4, z), Vector3(0.055, 0.6, 0.075))
		_box(truck, "glass", Vector3(side * 1.01, 2.14, -1.4), Vector3(0.026, 0.66, 0.92))
		_box(truck, "dark", Vector3(side * 1.02, 1.63, -1.13), Vector3(0.055, 0.05, 0.25))
		_box(truck, "steel", Vector3(side * 1.19, 2.03, -1.85), Vector3(0.4, 0.05, 0.07))
		_box(truck, "navy", Vector3(side * 1.38, 2.08, -1.85), Vector3(0.07, 0.32, 0.2))
		_box(truck, "steel", Vector3(side * 1.1, 0.77, -0.92), Vector3(0.32, 0.08, 0.75))
		_box(truck, "white", Vector3(side * 0.78, 1.12, -2.563), Vector3(0.34, 0.3, 0.055))
		_box(truck, "red", Vector3(side * 0.9, 0.98, 2.63), Vector3(0.25, 0.19, 0.05))
		_box(truck, "orange", Vector3(side * 0.61, 2.7, -1.39), Vector3(0.18, 0.19, 0.18))
	_box(truck, "dark", Vector3(0, 2.65, -1.39), Vector3(1.50, 0.08, 0.27))
	var cargo: Array[Node3D] = []
	for row: int in range(3):
		for side: int in range(2):
			var crate: Node3D = _crate(truck, Vector3((side - 0.5) * 1.0, 1.05, -0.2 + row * 0.91), 0.78)
			cargo.append(crate)
	_flush_batches()
	_cache_tyre_profile(wheels[0].get_child(0) as Node3D)
	FieldhandVisual.attach(truck)
	return {"node": truck, "wheels": wheels, "cargo": cargo}

func _make_crate_mesh() -> ArrayMesh:
	var holder := Node3D.new()
	_box(holder, "wood", Vector3(0, 0.66, 0), Vector3(1.05, 1.05, 1.02))
	for side: float in [-1.0, 1.0]:
		_box(holder, "strap", Vector3(side * 0.34, 0.69, 0), Vector3(0.075, 1.12, 1.065))
		_box(holder, "wood", Vector3(side * 0.40, 0.07, 0), Vector3(0.16, 0.14, 1.17))
	for h: float in [0.25, 0.66, 1.05]:
		_box(holder, "cream", Vector3(0, h, 0.52), Vector3(1.04, 0.038, 0.023))
	_box(holder, "white", Vector3(0, 0.8, 0.545), Vector3(0.30, 0.23, 0.025))
	var mesh := ArrayMesh.new()
	for key: String in _batches:
		var batch: Dictionary = _batches[key]
		var combined: ArrayMesh = batch.surface.commit()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, combined.surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, _materials[batch.material])
	_batches.clear()
	holder.free()
	return mesh

func _crate(parent: Node3D, point: Vector3, uniform_scale: float = 1.0) -> Node3D:
	var instance := MeshInstance3D.new()
	instance.name = "Strapped cargo pallet"
	instance.mesh = _crate_mesh
	instance.position = point
	instance.scale = Vector3.ONE * uniform_scale
	parent.add_child(instance)
	return instance

func _build_depot() -> void:
	var depot := Node3D.new()
	depot.name = "Cargo depot manifest"
	depot.position = depot_position
	add_child(depot)
	_box(depot, "navy", Vector3(0, -0.12, 0), Vector3(8.7, 0.19, 6.0))
	for side: float in [-1.0, 1.0]:
		_box(depot, "orange", Vector3(side * 4.3, 0.02, 0), Vector3(0.13, 0.04, 6.0))
	for row: int in range(3):
		for col: int in range(4):
			_depot_visuals.append(_crate(depot, Vector3((col - 1.5) * 1.5, 0, (row - 1) * 1.5)))
	_depot_label = _label(depot, "货运仓库", Vector3(0, 5.0, 0), Color("ffd599"))
	_flush_batches()

func _build_aircraft_cargo() -> void:
	_aircraft_root = Node3D.new()
	_aircraft_root.name = "Cargo hold and animated rear service ramp"
	add_child(_aircraft_root)
	var length: float = float(_profile.get("length", 15.0))
	var width: float = clampf(length * 0.077, 1.05, 2.2)
	_ramp = Node3D.new()
	_ramp.name = "Animated rear ramp"
	_ramp.position = Vector3(0, -float(_profile.get("gear_height", 2.0)) * 0.28, length * 0.31)
	_aircraft_root.add_child(_ramp)
	var ramp_length: float = clampf(length * 0.17, 2.5, 5.5)
	_box(_ramp, "steel", Vector3(0, 0, ramp_length * 0.5), Vector3(width, 0.10, ramp_length))
	for i: int in range(8):
		_box(_ramp, "dark", Vector3(0, 0.055, ramp_length * (i + 0.5) / 8.0), Vector3(width * 0.93, 0.026, 0.035))
	for side: float in [-1.0, 1.0]:
		_box(_ramp, "orange", Vector3(side * width * 0.47, 0.065, ramp_length * 0.5), Vector3(0.06, 0.04, ramp_length))
	for i: int in range(6):
		var row: int = i / 2
		var side: float = float(i % 2) - 0.5
		_plane_visuals.append(_crate(_aircraft_root, Vector3(side * width * 0.6, -0.45, length * 0.23 - row * 0.95), 0.64))
	_flush_batches()

func _build_dropzone() -> void:
	_drop_marker = Node3D.new()
	_drop_marker.name = "Destination ground delivery and parachute drop zone"
	add_child(_drop_marker)
	# A runway-sized, readable outline with an X target; no transparent overdraw.
	for i: int in range(32):
		var a: float = TAU * i / 32.0
		_box(_drop_marker, "green", Vector3(sin(a) * DROP_RADIUS, 0, cos(a) * DROP_RADIUS), Vector3(3.2, 0.08, 12.0), Vector3(0, a + PI * 0.5, 0))
	for angle: float in [-PI * 0.25, PI * 0.25]:
		_box(_drop_marker, "green", Vector3(0, 0.05, 0), Vector3(3.5, 0.09, 32), Vector3(0, angle, 0))
	_delivery_label = _label(_drop_marker, "交付 / 空投区", Vector3(0, 11, 0), Color("9ef5d5"))
	_flush_batches()

func _build_falling_pallet() -> Node3D:
	var root := Node3D.new()
	root.name = "Gravity and parachute cargo drop"
	add_child(root)
	_crate(root, Vector3(0, -0.6, 0), 1.0)
	var canopy := Node3D.new()
	canopy.name = "Parachute"
	root.add_child(canopy)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors: Array[Color] = [Color("efe4c5"), Color("dc7c39")]
	for section: int in range(12):
		var a: float = TAU * section / 12.0
		var b: float = TAU * (section + 1) / 12.0
		for ring: int in range(3):
			var p: float = float(ring) / 3.0 * PI * 0.5
			var q: float = float(ring + 1) / 3.0 * PI * 0.5
			var v1 := Vector3(sin(a) * sin(p) * 2.6, 4.1 + cos(p) * 1.2, cos(a) * sin(p) * 2.6)
			var v2 := Vector3(sin(b) * sin(p) * 2.6, 4.1 + cos(p) * 1.2, cos(b) * sin(p) * 2.6)
			var v3 := Vector3(sin(a) * sin(q) * 2.6, 4.1 + cos(q) * 1.2, cos(a) * sin(q) * 2.6)
			var v4 := Vector3(sin(b) * sin(q) * 2.6, 4.1 + cos(q) * 1.2, cos(b) * sin(q) * 2.6)
			for point: Vector3 in [v1, v3, v2, v2, v3, v4]:
				st.set_color(colors[section % 2])
				st.add_vertex(point)
		var top := Vector3(sin(a) * 2.6, 4.1, cos(a) * 2.6)
		var lower := Vector3(sin(a) * 0.48, 0.45, cos(a) * 0.48)
		var rope := MeshInstance3D.new()
		var cord := CylinderMesh.new()
		cord.top_radius = 0.016
		cord.bottom_radius = 0.016
		cord.height = top.distance_to(lower)
		cord.radial_segments = 3
		cord.rings = 1
		rope.mesh = cord
		rope.material_override = _materials.cream
		rope.position = (top + lower) * 0.5
		rope.quaternion = Quaternion(Vector3.UP, (top - lower).normalized())
		canopy.add_child(rope)
	st.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = st.commit()
	var fabric := StandardMaterial3D.new()
	fabric.vertex_color_use_as_albedo = true
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	fabric.roughness = 1.0
	surface.material_override = fabric
	canopy.add_child(surface)
	canopy.visible = false
	return root

func _label(parent: Node3D, text: String, point: Vector3, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = load("res://fonts/SkyboundUI.otf") as Font
	label.position = point
	label.font_size = 40
	label.pixel_size = 0.022
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.outline_size = 2
	# Keep signs at physical scale, with close-range culling so a pedestrian or
	# nearby chase camera cannot turn the billboard into a screen-filling panel.
	label.visibility_range_begin = 5.0
	label.visibility_range_end = 800.0
	label.visibility_range_begin_margin = 1.0
	label.visibility_range_end_margin = 50.0
	parent.add_child(label)
	return label

func _drop_site(id:String)->Dictionary:
	if id.is_empty() or not is_instance_valid(_world) or not _world.has_method("get_mission_site"):return {}
	return _world.get_mission_site(id)

func set_mission_drop_site(id:String)->bool:
	if not id.is_empty() and _drop_site(id).is_empty():return false
	mission_drop_site_id=id
	if is_instance_valid(_drop_marker):
		_drop_marker.position=_drop_site(id).position if not id.is_empty() else dropzone_position
	return true

func drain_drop_receipts()->Array:
	var receipts:Array=_drop_receipts.duplicate(true)
	_drop_receipts.clear()
	return receipts

func aircraft_cargo_limit_kg()->float:
	var limit:float=float(_profile.get("cargo",0))
	var mtow:float=float(_profile.get("mtow_kg",0))
	var mzfw:float=float(_profile.get("max_zero_fuel_mass_kg",0))
	if (mtow<=0 and mzfw<=0) or not _model.has_method("current_mass"):return limit
	var current_payload:float=float(_model.get("payload_mass_kg"))
	if current_payload<0:current_payload=float(_model.get("payload_fraction"))*float(_profile.get("cargo",0))
	var base_mass:float=float(_model.current_mass())-maxf(0,current_payload)+maxf(0,non_cargo_payload_kg)
	if mtow>0:limit=minf(limit,mtow-base_mass)
	if mzfw>0:
		var fuel_mass:float=float(_model.get("fuel"))*float(_profile.get("fuel_capacity_kg",0))
		limit=minf(limit,mzfw-(base_mass-fuel_mass))
	return maxf(0,limit)

func supports_airdrop()->bool:
	var access:Variant=_profile.get("cargo_access",{})
	return bool(access.get("supports_airdrop",false)) if access is Dictionary and not access.is_empty() else float(_profile.get("cargo",0))>0

func access_text(text:String)->String:
	var access:Dictionary=_profile.get("cargo_access",{})
	var label:String={"side_cargo_door":"侧货门","rear_ramp":"后货舱坡道","cabin_door":"机舱门","lower_hold_door":"下货舱门"}.get(str(access.get("kind","")),"货舱门")
	var normalized:String=text
	for existing in ["后货舱坡道","下货舱门","侧货门","货舱门／坡道","货舱门"]:normalized=normalized.replace(existing,"{CARGO_ACCESS}")
	return normalized.replace("{CARGO_ACCESS}",label)
