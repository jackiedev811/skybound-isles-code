extends RefCounted
## DHC-6 standard-wheel source rig. Geometry only; no force coefficients.
## Anchors/stops/reference compression are authored estimates, not certified rigging.
const RIG_PATH := "res://assets/original/turboprop_master082/dhc6_400_wheels/rig161.json"
static var _rig_cache: Dictionary = {}
static var _support_cache: Dictionary = {}
static var _droop_cache: Dictionary = {}
static var _ring_cache: Dictionary = {}
static func v(a: Variant) -> Vector3:
	return a if a is Vector3 else Vector3(float(a[0]),float(a[1]),float(a[2]))
static func rig() -> Dictionary:
	if _rig_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RIG_PATH))
		assert(parsed is Dictionary and parsed.get("schema") == "dhc6_standard_wheel_rig161.v1", "Invalid source gear rig161")
		_rig_cache = parsed
	return _rig_cache
static func active(profile: Dictionary) -> bool:
	return str(profile.get("reference_id", "")) in ["dhc6_400_wheels","dhc6_guardian_400"] and profile.has("wheel_rig161")
static func gear_by_id(data: Dictionary, id: String) -> Dictionary:
	for gear: Dictionary in data.gears:
		if str(gear.id) == id: return gear
	return {}
static func around(pivot: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis.normalized(), angle)
	return Transform3D(b,pivot-b*pivot)
static func support(gear: Dictionary, transform: Transform3D, normal: Vector3) -> Vector3:
	var id := str(gear.id)
	if not _support_cache.has(id):
		var vertices := PackedVector3Array()
		for raw: Variant in gear.tire_support_vertices_game_xyz: vertices.append(v(raw))
		_support_cache[id]=vertices
		# Verify source lathe ordering before using its exact angular candidates.
		# Any later irregular authored tire falls back to its complete vertex set.
		var rows: Array = gear.get("tire_profile_axial_radius_m",[])
		var count := 72
		var valid := rows.size()*count==vertices.size()
		var center := v(gear.wheel_center_game_xyz)
		if valid:
			for i in vertices.size():
				var row: Array = rows[i/count]
				var t := TAU*float(i%count)/float(count)
				var expected := center+Vector3(float(row[0]),float(row[1])*cos(t),float(row[1])*sin(t))
				if vertices[i].distance_to(expected)>0.000002: valid=false; break
		_ring_cache[id]=count if valid else 0
	var vertices: PackedVector3Array = _support_cache[id]
	var local_normal := transform.basis.transposed()*normal
	var indices := PackedInt32Array()
	var count := int(_ring_cache[id])
	if count>0 and Vector2(local_normal.y,local_normal.z).length()>0.0000001:
		var angular := int(round(atan2(-local_normal.z,-local_normal.y)/TAU*count))
		for row in vertices.size()/count:
			for neighbor in [-1,0,1]: indices.append(row*count+posmod(angular+neighbor,count))
	else:
		for i in vertices.size(): indices.append(i)
	var lowest := INF
	for i in indices: lowest=minf(lowest,vertices[i].dot(local_normal))
	var point := Vector3.ZERO
	var tied := 0
	# A flat tread contact uses the centroid of tied minima, not array order.
	for i in indices:
		if vertices[i].dot(local_normal)<=lowest+0.0000001:
			point+=vertices[i]
			tied+=1
	return transform*(point/maxi(1,tied))
static func main_transform(gear: Dictionary, signed_angle: float) -> Transform3D:
	var pivot := v(gear.hinge_fore_game_xyz)
	var side := signf(v(gear.wheel_center_game_xyz).x-pivot.x)
	return around(pivot,v(gear.hinge_axis_game_xyz),signed_angle*side)
static func main_angle(gear: Dictionary, height: float, normal: Vector3) -> float:
	var lo := -0.50
	var hi := 0.50
	var angle := 0.0
	var pivot := v(gear.hinge_fore_game_xyz)
	var side := signf(v(gear.wheel_center_game_xyz).x-pivot.x)
	var axis := v(gear.hinge_axis_game_xyz).normalized()*side
	# Safeguarded Newton solve on the actual evaluated tire support hull.
	# Piecewise vertex changes preserve continuity; no spherical visual proxy.
	for iteration in 10:
		var point := support(gear,main_transform(gear,angle),normal)
		var error := height-point.dot(normal)
		if absf(error)<0.0000001: return angle
		if error>0.0: lo=angle
		else: hi=angle
		var derivative := normal.dot(axis.cross(point-pivot))
		var next := angle+error/derivative if absf(derivative)>0.05 else (lo+hi)*0.5
		angle=next if next>lo and next<hi else (lo+hi)*0.5
	return angle
static func droop_angle(gear: Dictionary, reference: float) -> float:
	var id := str(gear.id)
	if not _droop_cache.has(id):
		_droop_cache[id]=main_angle(gear,support(gear,Transform3D.IDENTITY,Vector3.UP).y-reference,Vector3.UP)
	return float(_droop_cache[id])
static func line_map(a0: Vector3,b0: Vector3,a1: Vector3,b1: Vector3, stretch: bool=false) -> Transform3D:
	var old := b0-a0
	var new := b1-a1
	if old.length()<0.000001 or new.length()<0.000001: return Transform3D(Basis.IDENTITY,a1-a0)
	var direction := old.normalized()
	var rotation := Basis(Quaternion(direction,new.normalized()))
	var factor := new.length()/old.length()-1.0 if stretch else 0.0
	var scaling := Basis(Vector3.RIGHT+direction*direction.x*factor,Vector3.UP+direction*direction.y*factor,Vector3.BACK+direction*direction.z*factor)
	var b := rotation*scaling
	return Transform3D(b,a1-b*a0)
static func solve(data: Dictionary,gear: Dictionary,compression: float,steering: float=0.0,body_basis: Basis=Basis.IDENTITY,spin: float=0.0) -> Dictionary:
	var reference := float(data.reference_compression_game_m)
	var maximum := float(data.input_safety_range_game_m[1])
	var c := clampf(compression,0.0,maximum)
	var normal := body_basis.transposed()*Vector3.UP
	var center := v(gear.wheel_center_game_xyz)
	var parts: Dictionary = gear.parts
	var poses: Dictionary = {}
	poses[str(parts.fixed)]=Transform3D.IDENTITY
	var wheel := Transform3D.IDENTITY
	var neutral := Transform3D.IDENTITY
	var angle := 0.0
	var closure := 0.0
	if str(gear.kind)=="hinged_urethane_main":
		neutral=main_transform(gear,droop_angle(gear,reference))
		var neutral_height := support(gear,neutral,normal).dot(normal)
		angle=droop_angle(gear,reference) if c==0.0 else main_angle(gear,neutral_height+c,normal)
		wheel=main_transform(gear,angle)
		poses[str(parts.leg)]=wheel
		var absorber: Dictionary = gear.absorber
		var upper := v(absorber.upper_game_xyz)
		var lower := v(absorber.lower_game_xyz)
		var moved_lower := wheel*lower
		var shock := line_map(upper,lower,upper,moved_lower,true)
		var separator := v(absorber.separator_game_xyz)
		var rotation := line_map(upper,lower,upper,moved_lower).basis
		var separator_pose := Transform3D(rotation,shock*separator-rotation*separator)
		poses[str(parts.separator)]=separator_pose
		var upper_ends: Array = absorber.compression_upper_endpoints_game_xyz
		var lower_ends: Array = absorber.compression_lower_endpoints_game_xyz
		var rebound_ends: Array = absorber.rebound_endpoints_game_xyz
		# Rubber endpoints follow their own rigid platen; plates never stretch.
		poses[str(parts.compression_upper)]=line_map(v(upper_ends[0]),v(upper_ends[1]),v(upper_ends[0]),separator_pose*v(upper_ends[1]),true)
		poses[str(parts.compression_lower)]=line_map(v(lower_ends[0]),v(lower_ends[1]),separator_pose*v(lower_ends[0]),wheel*v(lower_ends[1]),true)
		poses[str(parts.rebound)]=line_map(v(rebound_ends[0]),v(rebound_ends[1]),wheel*v(rebound_ends[0]),v(rebound_ends[1]),true)
	else:
		var axis := v(gear.strut_axis_game_xyz).normalized()
		var steer_axis := v(gear.steer_axis_game_xyz).normalized()
		var steer := clampf(steering,-deg_to_rad(float(gear.steering_limit_degrees)),deg_to_rad(float(gear.steering_limit_degrees)))
		var collar := around(v(gear.steer_pivot_game_xyz),steer_axis,steer)
		neutral=Transform3D(Basis.IDENTITY,-axis*reference)
		var target_height := support(gear,neutral,normal).dot(normal)+c
		var projection := normal.dot(axis)
		var travel := (target_height-support(gear,collar,normal).dot(normal))/maxf(0.15,projection)
		wheel=Transform3D(Basis.IDENTITY,axis*travel)*collar
		poses[str(parts.steer)]=collar
		poses[str(parts.lower)]=wheel
		var links: Dictionary = gear.torque_links
		var old_a := v(links.upper_game_xyz)
		var old_b := v(links.lower_game_xyz)
		var old_e := v(links.elbow_game_xyz)
		var a := collar*old_a
		var b := wheel*old_b
		var distance := a.distance_to(b)
		var l1 := float(links.lengths_m[0])
		var l2 := float(links.lengths_m[1])
		var along := (b-a).normalized()
		var bend := collar.basis*v(links.bend_direction_game_xyz)
		bend=(bend-along*bend.dot(along)).normalized()
		var x := (l1*l1-l2*l2+distance*distance)/(2.0*maxf(distance,0.000001))
		var elbow := a+along*x+bend*sqrt(maxf(0.0,l1*l1-x*x))
		poses[str(parts.link_upper)]=line_map(old_a,old_e,a,elbow)
		poses[str(parts.link_lower)]=line_map(old_e,old_b,elbow,b)
		closure=maxf(absf(a.distance_to(elbow)-l1),absf(elbow.distance_to(b)-l2))
	poses[str(parts.wheel)]=wheel*around(center,v(gear.wheel_spin_axis_game_xyz),spin)
	return {"id":str(gear.id),"parts":poses,"wheel_transform":wheel,"wheel_center":wheel*center,"contact":support(gear,wheel,normal),"neutral_contact":support(gear,neutral,normal),"main_hinge_signed_angle":angle,"compression_input":compression,"compression_applied":c,"link_closure_error":closure,"clamped":compression>maximum}
static func configure_contract(contract: Dictionary) -> void:
	var data := rig().duplicate(true)
	contract.wheel_rig161=data
	var stations: Array = []
	for gear: Dictionary in data.gears:
		var result := solve(data,gear,0.0)
		stations.append({"id":str(gear.id),"position":result.contact,"radius":float(gear.wheel_radius_m),"steering":str(gear.id)=="gear_nose","max_steer_angle":0.5,"steering_sign":1.0,"braked":true})
	contract.wheel_support_points=stations
	contract.gear_height=-float(stations[0].position.y)
	contract.gear_track=absf(float(stations[0].position.x))
	contract.gear_main_z=float(stations[0].position.z)
	contract.gear_nose_z=float(stations[2].position.z)
	contract.nominal_standing_reference=true
	contract.reference_compression_game_m=float(data.reference_compression_game_m)
	for component: Dictionary in contract.collision_components:
		var gear := gear_by_id(data,str(component.id))
		if not gear.is_empty():
			component.center=v(gear.wheel_center_game_xyz)
			component.radius=float(gear.wheel_radius_m)
static func snapshot(profile: Dictionary,compressions: Dictionary,steering: Dictionary,body_basis: Basis) -> Dictionary:
	if not active(profile): return {}
	var data: Dictionary = profile.wheel_rig161
	var result: Dictionary = {}
	for gear: Dictionary in data.gears:
		var id := str(gear.id)
		result[id]=solve(data,gear,float(compressions.get(id,0.0)),float(steering.get(id,0.0)),body_basis)
	return result
static func physical_transform(authored: Transform3D,cg: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY,-cg)*authored*Transform3D(Basis.IDENTITY,cg)
