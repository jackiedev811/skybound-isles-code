extends RefCounted
## Source170 Bell high-skid geometry, not certified elastic/structural calibration.
## One rigid side transform drives source rail/step meshes, station rings and capsules.
const RIG_PATH := "res://assets/original/bell407_master170/skid_rig170.json"
const EXPECTED_RIG_SHA256 := "5291d744d3b9a9d38bb46bde6f0316aaecf64a392a1a21dd0b29885504437c82"
const STATION_IDS := ["skid_left_front","skid_left_rear","skid_right_front","skid_right_rear"]
const LEGACY_IDS := ["gear_left","gear_right","gear_nose"]
static var _rig_cache: Dictionary = {}

static func v(raw: Variant) -> Vector3:
	return raw if raw is Vector3 else Vector3(float(raw[0]),float(raw[1]),float(raw[2]))

static func rig() -> Dictionary:
	if _rig_cache.is_empty():
		if not FileAccess.file_exists(RIG_PATH) or FileAccess.get_sha256(RIG_PATH) != EXPECTED_RIG_SHA256:
			push_error("Bell170 source skid rig identity rejected")
			return {}
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RIG_PATH))
		if not parsed is Dictionary or str(parsed.get("schema","")) != "bell407_high_skid_rig170.v1" or int(parsed.get("revision",0)) != 170:
			push_error("Bell170 source skid rig schema rejected")
			return {}
		_rig_cache = parsed
	return _rig_cache

static func active(profile: Dictionary) -> bool:
	return str(profile.get("reference_id","")) == "bell407gxi" and int(profile.get("reference_physics_revision",0)) == 170 and not Dictionary(profile.get("skid_rig170",{})).is_empty()

static func station_by_id(data: Dictionary, id: String) -> Dictionary:
	for station: Dictionary in data.get("stations",[]):
		if str(station.id) == id: return station
	return {}

static func side_by_id(data: Dictionary, id: String) -> Dictionary:
	for side: Dictionary in data.get("sides",[]):
		if str(side.id) == id: return side
	return {}

static func support(station: Dictionary, transform: Transform3D, body_basis: Basis) -> Dictionary:
	# Project all 24 actual source ring vertices. Tied minima use their centroid,
	# which remains on the actual flat polygon edge, rather than an analytic circle.
	var normal := transform.basis.transposed() * body_basis.transposed() * Vector3.UP
	var lowest := INF
	var indices: Array[int] = []
	var vertices: Array = station.ring_vertices
	for i: int in vertices.size():
		lowest = minf(lowest,v(vertices[i]).dot(normal))
	var point := Vector3.ZERO
	for i: int in vertices.size():
		if v(vertices[i]).dot(normal) <= lowest + 0.00000001:
			point += v(vertices[i]); indices.append(i)
	point /= float(maxi(1,indices.size()))
	return {"point":transform * point,"source_point":point,"source_vertex_indices":indices}

static func terrain_support(station: Dictionary, transform: Transform3D, body_basis: Basis, body_position: Vector3, cg: Vector3, terrain: Callable) -> Dictionary:
	# On a slope the lowest world-Y vertex need not be the first terrain contact.
	# Evaluate all source vertices against actual terrain, without a circle proxy.
	var lowest := INF
	var vertices: Array = station.ring_vertices
	var clearances: Array[float] = []
	for raw: Variant in vertices:
		var point := body_position + body_basis*(transform*v(raw)-cg)
		var gap := point.y-float(terrain.call(point))
		clearances.append(gap); lowest=minf(lowest,gap)
	var source_point := Vector3.ZERO
	var indices: Array[int] = []
	for i: int in vertices.size():
		if clearances[i]<=lowest+0.00000001:
			source_point+=v(vertices[i]); indices.append(i)
	source_point/=float(maxi(1,indices.size()))
	var point := body_position+body_basis*(transform*source_point-cg)
	var ground := float(terrain.call(point))
	return {"point":point,"source_point":source_point,"source_vertex_indices":indices,"terrain_height":ground,"gap":point.y-ground,"minimum_vertex_gap":lowest}

static func solve_side(data: Dictionary, side: Dictionary, front_world_travel: float, rear_world_travel: float, body_basis: Basis = Basis.IDENTITY) -> Dictionary:
	var front := station_by_id(data,str(side.front_id))
	var rear := station_by_id(data,str(side.rear_id))
	var pivot := v(side.pivot)
	var span := v(rear.center).z - v(front.center).z
	var by := body_basis.y.y
	var bz := body_basis.z.y
	var normal := body_basis.transposed() * Vector3.UP
	var neutral_front := support(front,Transform3D.IDENTITY,body_basis)
	var neutral_rear := support(rear,Transform3D.IDENTITY,body_basis)
	var target_front: float = Vector3(neutral_front.point).dot(normal) + front_world_travel
	var target_rear: float = Vector3(neutral_rear.point).dot(normal) + rear_world_travel
	var denominator := span * Vector2(by,bz).length()
	var ratio := (target_rear-target_front) / denominator if absf(denominator)>0.000000001 else 0.0
	var reachable := absf(denominator)>0.000000001 and absf(by)>0.000000001 and absf(ratio)<=1.0
	# Only the trigonometric domain is protected. Requested travel is never clipped
	# to the source's finite 0..0.20m coverage envelope; out-of-range is reported.
	var theta := asin(clampf(ratio,-1.0,1.0)) - atan2(bz,by)
	var rotation := Basis(Vector3.RIGHT,-theta)
	var transform := Transform3D(rotation,pivot-rotation*pivot)
	var rotated_front := support(front,transform,body_basis)
	var rotated_rear := support(rear,transform,body_basis)
	var remaining := 0.5 * (target_front + target_rear - Vector3(rotated_front.point).dot(normal) - Vector3(rotated_rear.point).dot(normal))
	var lift := remaining / by if absf(by)>0.000000001 else 0.0
	transform.origin += Vector3.UP * lift
	var front_contact := support(front,transform,body_basis)
	var rear_contact := support(rear,transform,body_basis)
	var residual := maxf(absf(Vector3(front_contact.point).dot(normal)-target_front),absf(Vector3(rear_contact.point).dot(normal)-target_rear))
	var travel_range: Array = data.get("operational_travel_m",[0.0,0.20])
	var attitude_limit := deg_to_rad(float(data.get("operational_attitude_deg",15.0)))
	var euler := body_basis.get_euler()
	var covered := front_world_travel>=float(travel_range[0])-0.0000001 and rear_world_travel>=float(travel_range[0])-0.0000001 and front_world_travel<=float(travel_range[1])+0.0000001 and rear_world_travel<=float(travel_range[1])+0.0000001 and absf(euler.x)<=attitude_limit+0.0000001 and absf(euler.z)<=attitude_limit+0.0000001
	return {"id":str(side.id),"rigid_transform":transform,"front_id":str(side.front_id),"rear_id":str(side.rear_id),"front_world_travel":front_world_travel,"rear_world_travel":rear_world_travel,"rotation_x_rad":-theta,"local_y_translation_m":lift,"front_contact":front_contact,"rear_contact":rear_contact,"within_source_coverage":covered,"reachable":reachable,"height_residual_m":residual}

static func snapshot(profile: Dictionary, compressions_by_id: Dictionary, body_basis: Basis = Basis.IDENTITY) -> Dictionary:
	var poses: Dictionary = {}
	if not active(profile): return poses
	var data: Dictionary = profile.skid_rig170
	for side: Dictionary in data.sides:
		poses[str(side.id)] = solve_side(data,side,float(compressions_by_id.get(str(side.front_id),0.0)),float(compressions_by_id.get(str(side.rear_id),0.0)),body_basis)
	var covered := true
	var reachable := true
	for pose: Dictionary in poses.values():
		covered = covered and bool(pose.within_source_coverage)
		reachable = reachable and bool(pose.reachable)
	return {"sides":poses,"within_source_coverage":covered,"reachable":reachable}

static func solve_supports(profile: Dictionary, body_basis: Basis, body_position: Vector3, terrain: Callable) -> Dictionary:
	var data: Dictionary = profile.skid_rig170
	var cg: Vector3 = profile.get("physics_cg_offset",Vector3.ZERO)
	var travel: Dictionary = {}
	var neutral: Dictionary = {}
	for station: Dictionary in data.stations:
		var id := str(station.id)
		var raw := terrain_support(station,Transform3D.IDENTITY,body_basis,body_position,cg,terrain)
		neutral[id] = raw.point
		travel[id] = maxf(0.0,-float(raw.gap))
	var poses: Dictionary = {}
	var contacts: Dictionary = {}
	var iterations := 0
	var residual := INF
	# Terrain is evaluated at each moved, lowest source-ring point. Four travel
	# targets are coupled through their side's fixed-length rigid rail transform.
	for iteration: int in 16:
		iterations = iteration+1
		poses = snapshot(profile,travel,body_basis).sides
		contacts.clear()
		var next_travel := travel.duplicate()
		residual = 0.0
		for station: Dictionary in data.stations:
			var id := str(station.id)
			var pose: Dictionary = poses[str(station.side)]
			var raw := terrain_support(station,pose.rigid_transform,body_basis,body_position,cg,terrain)
			var point: Vector3 = raw.point
			var ground: float = raw.terrain_height
			var error := ground-point.y
			var amount := float(travel[id])
			var correction := maxf(0.0,amount+error)
			next_travel[id] = correction
			residual = maxf(residual,absf(correction-amount))
			contacts[id] = {"id":id,"side":str(station.side),"damage_id":str(station.damage_id),"point":point,"offset":point-body_position,"source_point":raw.source_point,"source_vertex_indices":raw.source_vertex_indices,"neutral_point":neutral[id],"terrain_height":ground,"terrain_residual_m":point.y-ground,"world_vertical_travel":amount,"gap":-amount if amount>0.0 else point.y-ground,"within_source_coverage":pose.within_source_coverage,"reachable":pose.reachable}
		if residual < 0.0000001: break
		# The last published contacts and poses must describe the same travel values.
		if iteration<15: travel = next_travel
	return {"contacts":contacts,"poses":poses,"travel_by_id":travel,"iterations":iterations,"solve_residual_m":residual,"converged":residual<0.00001}

static func bow_weight(data: Dictionary, point: Vector3) -> float:
	var inner := float(data.get("bow_weight_inner_x",0.55))
	var outer := float(data.get("bow_weight_outer_x",1.02))
	var t := clampf((absf(point.x)-inner)/(outer-inner),0.0,1.0)
	return t*t*(3.0-2.0*t)

static func deform_point(data: Dictionary, point: Vector3, transform: Transform3D) -> Vector3:
	return point + bow_weight(data,point)*(transform*point-point)

static func deform_jacobian(data: Dictionary, point: Vector3, transform: Transform3D) -> Basis:
	var inner := float(data.get("bow_weight_inner_x",0.55))
	var outer := float(data.get("bow_weight_outer_x",1.02))
	var t := clampf((absf(point.x)-inner)/(outer-inner),0.0,1.0)
	var weight := t*t*(3.0-2.0*t)
	var derivative := signf(point.x)*6.0*t*(1.0-t)/(outer-inner) if absf(point.x)>inner and absf(point.x)<outer else 0.0
	var delta := transform*point-point
	return Basis(Vector3.RIGHT.lerp(transform.basis.x,weight)+delta*derivative,Vector3.UP.lerp(transform.basis.y,weight),Vector3.BACK.lerp(transform.basis.z,weight))

static func deform_normal(data: Dictionary, point: Vector3, normal: Vector3, transform: Transform3D) -> Vector3:
	return (deform_jacobian(data,point,transform).inverse().transposed()*normal).normalized()

static func deform_tangent(data: Dictionary, point: Vector3, normal: Vector3, tangent: Vector3, transform: Transform3D) -> Vector3:
	var jacobian := deform_jacobian(data,point,transform)
	var n := (jacobian.inverse().transposed()*normal).normalized()
	var t := jacobian*tangent
	return (t-n*t.dot(n)).normalized()

static func physical_transform(transform: Transform3D, cg: Vector3) -> Transform3D:
	return Transform3D(transform.basis,transform.origin+transform.basis*cg-cg)

static func configure_contract(contract: Dictionary) -> Dictionary:
	var data := rig().duplicate(true)
	if data.is_empty():
		contract.candidate_error = "bell_skid170_source_identity"
		contract.portable_contract_error = "bell_skid170_source_identity"
		return contract
	contract.skid_rig170 = data
	contract.reference_geometry_revision = 170
	contract.reference_physics_revision = 170
	contract.reference_variant = "Bell407GXi, January2025 high skid gear with AA long step"
	var urls: Array = contract.get("reference_source_urls",[]).duplicate()
	for key: String in ["reference_source_url","reference_photo_url"]:
		if data.has(key) and not urls.has(str(data[key])): urls.append(str(data[key]))
	contract.reference_source_urls = urls
	contract.gear_height = 1.60
	contract.gear_track = 1.265
	contract.gear_main_z = 0.43
	contract.gear_nose_z = -1.59
	contract.ground_compliance_m = 0.025
	var stations: Array = []
	for id: String in STATION_IDS:
		var station := station_by_id(data,id)
		var contact := support(station,Transform3D.IDENTITY,Basis.IDENTITY)
		stations.append({"id":id,"damage_id":str(station.damage_id),"side":str(station.side),"position":contact.point,"radius":0.055,"steering":false,"braked":true})
	contract.wheel_support_points = stations
	var collision: Array = []
	for component: Dictionary in contract.get("collision_components",[]):
		if str(component.id) not in ["gear_left","gear_right"]: collision.append(component)
	for capsule: Dictionary in data.collision_capsules:
		collision.append({"id":str(capsule.id),"group":"gear","shape":"capsule","a":v(capsule.a),"b":v(capsule.b),"radius":float(capsule.radius),"role":"wheel","skid_side170":str(capsule.side),"source_object170":str(capsule.source_object),"source_kind170":str(capsule.kind)})
	contract.collision_components = collision
	var estimates: Array = contract.get("detail_estimates",[]).duplicate()
	for i: int in range(estimates.size()-1,-1,-1):
		if "Skid ground support uses three equivalent" in str(estimates[i]): estimates.remove_at(i)
	estimates.append("High skids and AA long step follow January2025 manufacturer envelope; station locations, tube radii, bow shape and elastic deformation are source/photo-fit game estimates, not certified rigging")
	estimates.append("Four actual 24-vertex rail ring stations share source-owned rigid side pose with visuals/capsules; static support fractions are geometric, force coefficients unchanged")
	contract.detail_estimates = estimates
	return contract

static func migrate_legacy_state(profile: Dictionary, original: Dictionary) -> Dictionary:
	# Only the obsolete three-contact Bell version3 cache changes. All original
	# flight/save validation still executes against the resulting complete payload.
	if not active(profile) or original.get("version") != 3 or not original.get("wheel_support_ids") is Array or original.wheel_support_ids != LEGACY_IDS: return original
	for key: String in ["wheel_loads","wheel_compressions"]:
		var values: Variant = original.get(key)
		if not values is Array or values.size()!=3: return original
		for value: Variant in values:
			if not (value is float or value is int) or not is_finite(float(value)) or absf(float(value))>100000000.0: return original
	if original.has("wheel_steering"):
		if not original.wheel_steering is Array or original.wheel_steering.size()!=3: return original
		for value: Variant in original.wheel_steering:
			if not (value is float or value is int) or not is_finite(float(value)) or absf(float(value))>PI: return original
	var result := original.duplicate(true)
	for key: String in ["wheel_loads","wheel_compressions","wheel_steering"]: result[key] = [0.0,0.0,0.0,0.0]
	result.wheel_support_ids = STATION_IDS.duplicate()
	return result
