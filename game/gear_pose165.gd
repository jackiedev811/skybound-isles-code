extends RefCounted
## Source-owned DHC-6/Wipline amphibian kinematics; no force coefficients.
## Four installations / six finite tires feed three existing lumped supports.
## All authored poses/contacts remain in SOURCE coordinates. Convert to COM once.
const RIG_PATH := "res://assets/original/turboprop_master082/dhc6_400_amphibian/rig165.json"
const REFERENCE_COMPRESSION_M := 0.12
const PHYSICS_CG_OFFSET := Vector3(0.0, 0.0, -1.92)
const REFERENCES := ["dhc6_400_amphibian", "dhc6_400_amphibian_extended_fuel"]
static var _rig_cache: Dictionary = {}
static var _support_cache: Dictionary = {}
static var _ring_cache: Dictionary = {}
static var _snapshot_key: int = 0
static var _snapshot_cache: Dictionary = {}
static var _snapshot_inputs: Array = []

static func v(a: Variant) -> Vector3:
	return a if a is Vector3 else Vector3(float(a[0]), float(a[1]), float(a[2]))

static func rig() -> Dictionary:
	if _rig_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RIG_PATH))
		assert(parsed is Dictionary and parsed.get("schema") == "dhc6_amphibian_rig165.v1", "Invalid source amphibian rig165")
		_rig_cache = parsed
	return _rig_cache

static func active(profile: Dictionary) -> bool:
	return str(profile.get("reference_id", "")) in REFERENCES and profile.has("amphibian_rig165")

static func gear_by_support(data: Dictionary, id: String) -> Array:
	var result: Array = []
	for installation: Dictionary in data.installations:
		if str(installation.support_id) == id: result.append(installation)
	return result

static func gear_by_id(data: Dictionary, id: String) -> Dictionary:
	for installation: Dictionary in data.installations:
		if str(installation.id) == id: return installation
	return {}

static func around(pivot: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis.normalized(), angle)
	return Transform3D(b, pivot - b * pivot)

static func line_map(a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3) -> Transform3D:
	# Python segment_transform is row-major. Godot Basis arguments are COLUMNS.
	# Shortest-arc rotation followed by rank-one axial scale preserves both ends.
	var old := b0 - a0
	var moved := b1 - a1
	assert(old.length() > 0.000001 and moved.length() > 0.000001, "Degenerate source rig165 segment")
	var direction := old.normalized()
	var target := moved.normalized()
	var rotation: Basis
	if direction.dot(target) < -0.999999999:
		var axis := Vector3(0.0, -direction.z, direction.y) if absf(direction.x) < 0.9 else Vector3(-direction.y, direction.x, 0.0)
		rotation = Basis(axis.normalized(), PI)
	else:
		rotation = Basis(Quaternion(direction, target))
	var factor := moved.length() / old.length() - 1.0
	var axial := Basis(Vector3.RIGHT + direction * direction.x * factor, Vector3.UP + direction * direction.y * factor, Vector3.BACK + direction * direction.z * factor)
	var basis := rotation * axial
	return Transform3D(basis, a1 - basis * a0)

static func installation_pose(installation: Dictionary, extension: float = 1.0, compression: float = REFERENCE_COMPRESSION_M, caster: float = 0.0) -> Dictionary:
	# Faithful port of saved pose_amphibian165.installation_pose; no attitude hacks.
	var e := clampf(extension, 0.0, 1.0)
	var c := clampf(compression, float(installation.compression_range_m[0]), float(installation.compression_range_m[1]))
	var load := (c - float(installation.reference_compression_m)) * e
	if str(installation.kind) == "main_draglink_oleo":
		var pivot := v(installation.drag_pivot)
		var down := v(installation.axle_down)
		var y := float(installation.axle_up_y) + (down.y - float(installation.axle_up_y)) * e + load
		var length := float(installation.drag_length_m)
		var z := pivot.z + sqrt(maxf(0.0, length * length - (y - pivot.y) * (y - pivot.y)))
		var axle := Vector3(pivot.x, y, z)
		var upper := v(installation.oleo_top)
		var join := upper + (axle - upper).normalized() * float(installation.oleo_cylinder_length_m)
		var half_width := float(installation.axle_half_width_m)
		var centers: Array = []
		for offset: Variant in installation.wheel_offsets_x_m: centers.append(axle + Vector3(float(offset), 0.0, 0.0))
		return {"axle": axle, "draglink": [pivot, axle], "oleo_upper": [upper, join], "oleo_lower": [join, axle], "axle_endpoints": [axle - Vector3(half_width, 0.0, 0.0), axle + Vector3(half_width, 0.0, 0.0)], "wheel_centers": centers, "caster_rad": 0.0, "extension": e, "compression": c}
	var carriage := v(installation.carriage_up).lerp(v(installation.carriage_down), e)
	var kingpin := carriage + Vector3(0.0, -float(installation.spring_nominal_length_m) + load, 0.0)
	var yaw := caster * e
	var center := kingpin + Basis(Vector3.UP, yaw) * Vector3(0.0, -float(installation.fork_drop_m), float(installation.caster_trail_m))
	return {"carriage": carriage, "kingpin": kingpin, "carriage_endpoints": [v(installation.guide_top), carriage], "spring": [carriage, kingpin], "fork_endpoints": [kingpin, center], "wheel_centers": [center], "caster_rad": yaw, "extension": e, "compression": c}

static func part_transform(part: Dictionary, pose: Dictionary, spin: float = 0.0) -> Transform3D:
	match str(part.kind):
		"endpoint_segment":
			var rest: Array = part.rest_endpoints_game_xyz
			var moved: Array = pose[str(part.pose_endpoint_key)]
			return line_map(v(rest[0]), v(rest[1]), v(moved[0]), v(moved[1]))
		"caster_fork":
			var b := Basis(v(part.caster_axis_game_xyz).normalized(), float(pose.caster_rad))
			return Transform3D(b, v(pose.kingpin) - b * v(part.rest_kingpin_game_xyz))
		"wheel":
			var b := Basis(Vector3.UP, float(pose.caster_rad)) * Basis(v(part.spin_axis_game_xyz).normalized(), spin)
			return Transform3D(b, v(pose.wheel_centers[int(part.wheel_index)]) - b * v(part.rest_center_game_xyz))
	return Transform3D.IDENTITY

static func tire_support(tire: Dictionary, transform: Transform3D, normal: Vector3) -> Dictionary:
	# Exact finite saved tire vertices, including wheel spin and shoulder width.
	# No radius/spherical proxy, no fabricated support ring, no tire scaling.
	var id := str(tire.group)
	if not _support_cache.has(id):
		var vertices := PackedVector3Array()
		for raw: Variant in tire.tire_support_vertices_game_xyz: vertices.append(v(raw))
		assert(not vertices.is_empty(), "Missing saved source tire vertices165")
		_support_cache[id] = vertices
		var rows: Array = tire.get("tire_profile_axial_radius_m", [])
		var count := int(tire.get("tire_angular_segments", 0))
		var valid := count >= 8 and rows.size() * count == vertices.size()
		var center := v(tire.rest_center_game_xyz)
		if valid:
			for i in vertices.size():
				var row: Array = rows[i / count]
				var angle := TAU * float(i % count) / float(count)
				var expected := center + Vector3(float(row[0]), float(row[1]) * cos(angle), float(row[1]) * sin(angle))
				if vertices[i].distance_to(expected) > 0.000002:
					valid = false
					break
		_ring_cache[id] = count if valid else 0
	var vertices: PackedVector3Array = _support_cache[id]
	var local_normal := transform.basis.transposed() * normal
	var indices := PackedInt32Array()
	var count := int(_ring_cache[id])
	# A verified source lathe can use neighboring angular vertices from EACH
	# real row. Near axle-parallel normals retain the complete finite mesh.
	if count > 0 and Vector2(local_normal.y, local_normal.z).length() > 0.001:
		var angular := int(round(atan2(-local_normal.z, -local_normal.y) / TAU * float(count)))
		for row in vertices.size() / count:
			for neighbor in [-1, 0, 1]: indices.append(row * count + posmod(angular + neighbor, count))
	else:
		for i in vertices.size(): indices.append(i)
	var lowest := INF
	for i in indices: lowest = minf(lowest, vertices[i].dot(local_normal))
	var centroid := Vector3.ZERO
	var tied := 0
	for i in indices:
		if vertices[i].dot(local_normal) <= lowest + 0.0000001:
			centroid += vertices[i]
			tied += 1
	var contact := transform * (centroid / float(maxi(1, tied)))
	var minimum := lowest + transform.origin.dot(normal)
	return {"point": contact, "projection": minimum, "residual_m": absf(contact.dot(normal) - minimum), "vertex_count": vertices.size(), "candidate_count": indices.size(), "tied_vertices": tied}

static func solve(data: Dictionary, installation: Dictionary, compression: float = REFERENCE_COMPRESSION_M, steering: float = 0.0, body_basis: Basis = Basis.IDENTITY, spin: float = 0.0, extension: float = 1.0) -> Dictionary:
	var pose := installation_pose(installation, extension, compression, steering)
	var neutral := installation_pose(installation, extension, 0.0, steering)
	var normal := (body_basis.transposed() * Vector3.UP).normalized()
	var parts: Dictionary = {}
	var tires: Dictionary = {}
	var endpoint_residual := 0.0
	var support_residual := 0.0
	var cg := v(data.get("physics_cg_offset_game_xyz", PHYSICS_CG_OFFSET))
	for part_id: String in data.parts:
		var part: Dictionary = data.parts[part_id]
		if str(part.installation_id) != str(installation.id): continue
		var transform := part_transform(part, pose, spin)
		parts[part_id] = transform
		if str(part.kind) == "endpoint_segment":
			var rest: Array = part.rest_endpoints_game_xyz
			var moved: Array = pose[str(part.pose_endpoint_key)]
			for i in 2: endpoint_residual = maxf(endpoint_residual, (transform * v(rest[i])).distance_to(v(moved[i])))
	for tire: Dictionary in data.visual_contacts:
		if str(tire.installation_id) != str(installation.id): continue
		var id := str(tire.group)
		var transform: Transform3D = parts[id]
		var part: Dictionary = data.parts[id]
		var neutral_transform := part_transform(part, neutral, spin)
		var actual := tire_support(tire, transform, normal)
		var unloaded := tire_support(tire, neutral_transform, normal)
		var center := transform * v(tire.rest_center_game_xyz)
		support_residual = maxf(support_residual, float(actual.residual_m))
		tires[id] = {"id": id, "installation_id": str(installation.id), "support_id": str(installation.support_id), "wheel_transform": transform, "rest_center_game_xyz": v(tire.rest_center_game_xyz), "wheel_center": center, "contact": actual.point, "neutral_contact": unloaded.point, "physics_center": center - cg, "physics_contact": v(actual.point) - cg, "physics_neutral_contact": v(unloaded.point) - cg, "normal_projection_m": actual.projection, "support_residual_m": actual.residual_m, "support_vertex_count": actual.vertex_count}
	var closure := 0.0
	if str(installation.kind) == "main_draglink_oleo": closure = absf(v(pose.axle).distance_to(v(installation.drag_pivot)) - float(installation.drag_length_m))
	return {"id": str(installation.id), "support_id": str(installation.support_id), "parts": parts, "pose": pose, "tires": tires, "contacts": tires, "normal_source": normal, "compression_input": compression, "compression_applied": pose.compression, "extension": pose.extension, "caster_rad": pose.caster_rad, "endpoint_residual_m": endpoint_residual, "support_residual_m": support_residual, "link_closure_error": closure, "clamped": not is_equal_approx(compression, float(pose.compression)) or not is_equal_approx(extension, float(pose.extension)), "physics_cg_offset": cg}

static func snapshot(profile: Dictionary, compressions_by_id: Dictionary, steering_by_id: Dictionary, body_basis: Basis, extension: float = 1.0) -> Dictionary:
	if not active(profile): return {}
	var data: Dictionary = profile.amphibian_rig165
	var inputs: Array = [profile.get("reference_id", ""), data.get("solver_sha256", ""), compressions_by_id, steering_by_id, body_basis, extension]
	var key := hash(inputs)
	if key == _snapshot_key and inputs == _snapshot_inputs and not _snapshot_cache.is_empty(): return _snapshot_cache
	var result: Dictionary = {}
	for installation: Dictionary in data.installations:
		var id := str(installation.id)
		var support_id := str(installation.support_id)
		var compression := float(compressions_by_id.get(id, compressions_by_id.get(support_id, 0.0)))
		var steering := float(steering_by_id.get(id, steering_by_id.get(support_id, 0.0)))
		result[id] = solve(data, installation, compression, steering, body_basis, 0.0, extension)
	_snapshot_key = key
	_snapshot_inputs = inputs.duplicate(true)
	_snapshot_cache = result
	return result

static func contacts_by_tire(poses: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for installation: Dictionary in poses.values(): result.merge(installation.tires)
	return result

static func configure_contract(contract: Dictionary) -> void:
	if not str(contract.get("reference_id", "")) in REFERENCES: return
	var data := rig().duplicate(true)
	contract.amphibian_rig165 = data
	var stations: Array = []
	for support_id: String in data.support_ids:
		var center := Vector3.ZERO
		var count := 0
		var radius := 0.0
		var member_ids: Array = []
		for installation: Dictionary in gear_by_support(data, support_id):
			var result := solve(data, installation, 0.0)
			radius = maxf(radius, float(installation.wheel_radius_m))
			for tire: Dictionary in result.tires.values():
				center += v(tire.contact)
				count += 1
				member_ids.append(str(tire.id))
		# Existing lumped station stays at the mean; terrain integration tests ALL
		# member contacts and chooses the most restrictive clearance separately.
		stations.append({"id": support_id, "position": center / float(maxi(1, count)), "radius": radius, "steering": support_id == "gear_nose", "max_steer_angle": 0.5, "steering_sign": 1.0, "braked": true, "amphibian_tire_ids165": member_ids})
	contract.wheel_support_points = stations
	contract.gear_height = -float(stations[0].position.y)
	contract.gear_track = absf(float(stations[0].position.x))
	contract.gear_main_z = float(stations[0].position.z)
	contract.gear_nose_z = float(stations[2].position.z)
	contract.nominal_standing_reference = true
	contract.reference_compression_game_m = float(data.reference_compression_game_m)
	# Source contract is intentionally not COM-rebased here. AircraftFrames does
	# that once. The rig itself remains source-owned and is never rebased.

static func physical_transform(authored: Transform3D, cg: Vector3 = PHYSICS_CG_OFFSET) -> Transform3D:
	return Transform3D(Basis.IDENTITY, -cg) * authored * Transform3D(Basis.IDENTITY, cg)

static func geometry_support(data: Dictionary, support_id: String, compression: float, steering: float, body_basis: Basis, position: Vector3, terrain_height: Callable, extension: float = 1.0) -> Dictionary:
	# Terrain is queried at EACH actual member's current x/z. The minimum gap
	# binds the existing force support; no extra contact force is created.
	var poses: Dictionary = {}
	var selected: Dictionary = {"actual_gap": INF}
	var members: Dictionary = {}
	var member_samples: Dictionary = {}
	for installation: Dictionary in gear_by_support(data, support_id):
		var posed := solve(data, installation, compression, steering, body_basis, 0.0, extension)
		poses[str(installation.id)] = posed
		for tire: Dictionary in posed.tires.values():
			var offset := body_basis * v(tire.physics_contact)
			var point := position + offset
			var terrain := float(terrain_height.call(point))
			var actual_gap := point.y - terrain
			members[str(tire.id)] = actual_gap
			member_samples[str(tire.id)] = {"point": point, "offset": offset, "terrain_height": terrain, "installation_id": str(installation.id)}
			if actual_gap < float(selected.actual_gap):
				selected = {"tire_id": str(tire.id), "installation_id": str(installation.id), "support_id": support_id, "point": point, "offset": offset, "terrain_height": terrain, "actual_gap": actual_gap, "compression": float(posed.compression_applied)}
	assert(not members.is_empty(), "Unknown amphibian support165")
	# Tied actual tire gaps share one force station at their contact centroid.
	# This preserves a dual-main axle center and the paired-bow centerline on
	# flat ground, rather than applying the lumped force to dictionary-first tire.
	var tied_ids: Array = []
	var installation_ids: Array = []
	var centroid := Vector3.ZERO
	var terrain_sum := 0.0
	for tire_id: String in members:
		if float(members[tire_id]) > float(selected.actual_gap) + 0.0000001: continue
		var sample: Dictionary = member_samples[tire_id]
		tied_ids.append(tire_id)
		centroid += v(sample.point)
		terrain_sum += float(sample.terrain_height)
		if not str(sample.installation_id) in installation_ids: installation_ids.append(str(sample.installation_id))
	selected.point = centroid / float(tied_ids.size())
	selected.offset = v(selected.point) - position
	selected.terrain_height = terrain_sum / float(tied_ids.size())
	selected.tire_ids = tied_ids
	selected.tire_id = str(tied_ids[0]) if tied_ids.size() == 1 else ""
	selected.installation_ids = installation_ids
	selected.installation_id = str(installation_ids[0]) if installation_ids.size() == 1 else ""
	selected.poses = poses
	selected.member_gaps = members
	return selected

static func solve_support(data: Dictionary, support_id: String, steering: float, body_basis: Basis, position: Vector3, terrain_height: Callable, extension: float = 1.0) -> Dictionary:
	var installations := gear_by_support(data, support_id)
	assert(not installations.is_empty(), "Unknown amphibian support165")
	var maximum := INF
	for installation: Dictionary in installations: maximum = minf(maximum, float(installation.compression_range_m[1]))
	var low := geometry_support(data, support_id, 0.0, steering, body_basis, position, terrain_height, extension)
	if float(low.actual_gap) >= 0.0:
		low.merge({"effective_compression": 0.0, "gap": low.actual_gap, "saturated": false, "converged": true, "iterations": 0})
		return low
	var high := geometry_support(data, support_id, maximum, steering, body_basis, position, terrain_height, extension)
	var iterations := 0
	if float(high.actual_gap) >= 0.0:
		# Safeguarded secant in the bounded authored travel. Keeping the feasible
		# upper bracket avoids selecting a tire penetration at a terrain edge.
		for iteration in 18:
			if absf(float(high.actual_gap)) < 0.00001: break
			var span := float(high.compression) - float(low.compression)
			if span < 0.000001: break
			var fraction := clampf(-float(low.actual_gap) / maxf(0.0000001, float(high.actual_gap) - float(low.actual_gap)), 0.02, 0.98)
			var travel := float(low.compression) + span * fraction
			var sample := geometry_support(data, support_id, travel, steering, body_basis, position, terrain_height, extension)
			iterations += 1
			if float(sample.actual_gap) >= 0.0: high = sample
			else: low = sample
	var residual := maxf(0.0, -float(high.actual_gap))
	var effective := float(high.compression) + residual
	high.merge({"effective_compression": effective, "gap": -effective, "saturated": residual > 0.00001, "converged": absf(float(high.actual_gap)) < 0.00001, "iterations": iterations})
	return high
