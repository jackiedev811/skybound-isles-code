class_name GroundVehicleCollision
extends RefCounted
## Collision-only contract for the original Fieldhand truck. Geometry is derived
## from GroundOperations._build_truck, not an OEM vehicle. Mass, COM and cuboid
## inertia are explicit GAME estimates; cargo mass comes only from its ledger.
const EMPTY_MASS_KG := 3200.0
const COM_LOCAL := Vector3(0, 1.20, 0)
const BODY_SIZE := Vector3(2.30, 2.62, 5.70)
const FOOTPRINT_RADIUS := 3.25
const ACTOR_PREFIX := "ground_truck_"
const PARTS := [
	{"id":"chassis", "center":Vector3(0,.68,.10), "half":Vector3(.98,.14,2.65)},
	{"id":"cab", "center":Vector3(0,1.70,-1.62), "half":Vector3(1.145,.92,1.21)},
	{"id":"bed", "center":Vector3(0,1.28,1.03), "half":Vector3(1.20,.40,1.82)},
	{"id":"mirrors", "center":Vector3(0,2.08,-1.85), "half":Vector3(1.415,.16,.10)},
	{"id":"beacons", "center":Vector3(0,2.72,-1.39), "half":Vector3(.75,.075,.14)},
	{"id":"tyre_fl", "center":Vector3(-1.04,.52,-1.63), "half":Vector3(.30,.575,.575)},
	{"id":"tyre_fr", "center":Vector3(1.04,.52,-1.63), "half":Vector3(.30,.575,.575)},
	{"id":"tyre_rl", "center":Vector3(-1.04,.52,1.76), "half":Vector3(.30,.575,.575)},
	{"id":"tyre_rr", "center":Vector3(1.04,.52,1.76), "half":Vector3(.30,.575,.575)}
]

static func actor_id(index:int)->String:
	return ACTOR_PREFIX + str(index)

static func actor_index(id:String)->int:
	if not id.begins_with(ACTOR_PREFIX): return -1
	var suffix:=id.trim_prefix(ACTOR_PREFIX)
	return suffix.to_int() if suffix.is_valid_int() and str(suffix.to_int())==suffix else -1

static func mass_properties(payload_kg:float)->Dictionary:
	var payload:=maxf(0.0,payload_kg) if is_finite(payload_kg) else 0.0
	var mass:=EMPTY_MASS_KG+payload
	# Uniform empty cuboid about the estimated COM; loaded pallets use a second
	# cuboid and parallel-axis shift, rather than editing a cosmetic cargo total.
	var empty:=EMPTY_MASS_KG/12.0*Vector3(BODY_SIZE.y**2+BODY_SIZE.z**2,BODY_SIZE.x**2+BODY_SIZE.z**2,BODY_SIZE.x**2+BODY_SIZE.y**2)
	var cargo_size:=Vector3(2.0,.95,2.8)
	var cargo:=payload/12.0*Vector3(cargo_size.y**2+cargo_size.z**2,cargo_size.x**2+cargo_size.z**2,cargo_size.x**2+cargo_size.y**2)
	cargo+=payload*Vector3(.40**2+1.0**2,1.0**2,.40**2)
	return {"mass":mass,"inertia":(empty+cargo).max(Vector3.ONE),"payload_kg":payload,"mass_basis":"GAME estimate: 3200 kg empty plus actual pallet ledger mass","inertia_basis":"GAME cuboids and estimated 1.2 m COM; road-supported planar/yaw response"}

static func body_state(mesh_pose:Transform3D,speed:float,slip:Vector3,omega:Vector3,payload_kg:float)->Dictionary:
	var properties:=mass_properties(payload_kg)
	var pose:=mesh_pose*Transform3D(Basis.IDENTITY,COM_LOCAL)
	var world_omega:=mesh_pose.basis*omega
	var velocity:Vector3=-mesh_pose.basis.z*speed+slip+world_omega.cross(mesh_pose.basis*COM_LOCAL)
	properties.merge({"pose":pose,"velocity":velocity,"angular_velocity":omega})
	return properties

static func angular_velocity(first:Basis,last:Basis,dt:float)->Vector3:
	if dt<=0.0 or not is_finite(dt): return Vector3.ZERO
	var delta:Quaternion=(last.get_rotation_quaternion()*first.get_rotation_quaternion().inverse()).normalized()
	if delta.w<0.0:delta=-delta
	var imaginary:=Vector3(delta.x,delta.y,delta.z)
	var sine:=imaginary.length()
	if sine<1e-10:return Vector3.ZERO
	return imaginary*(2.0*atan2(sine,delta.w)/(sine*dt))

static func swept_bounds(previous:Dictionary,current:Dictionary)->AABB:
	# A whole-body radius is conservative even during a tight turning arc.
	return AABB(Transform3D(previous.pose).origin,Vector3.ZERO).expand(Transform3D(current.pose).origin).grow(4.0)

static func actor_records(index:int,previous:Dictionary,current:Dictionary)->Array[Dictionary]:
	var records:Array[Dictionary]=[]
	var parts:Array=PARTS.duplicate()
	if float(current.get("payload_kg",0.0))>0.0:
		parts.append({"id":"cargo", "center":Vector3(0,1.54,.71), "half":Vector3(.95,.49,1.37)})
	for part:Dictionary in parts:
		var local:=Transform3D(Basis.IDENTITY,Vector3(part.center)-COM_LOCAL)
		var id:=actor_id(index)
		records.append({"id":id+"/"+str(part.id),"actor_id":id,"component":str(part.id),"kind":"ground_vehicle","material":"metal","shape":"obb","half_extents":part.half,"transform":Transform3D(current.pose)*local,"previous_transform":Transform3D(previous.pose)*local,"body_local_transform":local,"body_transform":current.pose,"previous_body_transform":previous.pose,"velocity":current.velocity,"previous_velocity":previous.velocity,"angular_velocity":current.angular_velocity,"previous_angular_velocity":previous.angular_velocity,"mass":current.mass,"inertia":current.inertia,"mass_basis":current.mass_basis,"inertia_basis":current.inertia_basis})
	return records
