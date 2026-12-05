extends RefCounted
## Source078 visual-only equivalent of the existing F16/F35 suspension helpers.
## Every span uses its own saved-source endpoints, never a merged legacy fit.
## Coordinates here stay in full-game datum; the adapter compensates the parent.
const SPAN_ROLES := ["upper_barrel", "piston", "hose", "upper_link", "lower_link"]
const ROLES := ["upper_barrel", "piston", "hose", "upper_link", "lower_link", "wheel", "collar", "elbow", "static"]

static func v3(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))

static func evaluate(suspension: Dictionary, compression: float, extension: float) -> Dictionary:
	if not is_finite(compression): compression = 0.0
	var amount := clampf(compression, 0.0, float(suspension.max_travel_m)) * clampf(extension, 0.0, 1.0)
	var lift := Vector3.UP * amount
	var collar_lift := Vector3.UP * maxf(0.0, amount - float(suspension.free_stroke_m))
	var rest_upper := v3(suspension.upper_anchor_game_xyz)
	var rest_elbow := v3(suspension.elbow_game_xyz)
	var rest_lower := v3(suspension.lower_anchor_game_xyz)
	var elbow := _elbow(rest_upper + collar_lift, rest_lower + lift, rest_elbow + collar_lift,
		rest_upper.distance_to(rest_elbow), rest_elbow.distance_to(rest_lower))
	var result: Dictionary = {}
	for item: Dictionary in suspension.span_bindings:
		var transform := Transform3D.IDENTITY
		if amount != 0.0:
			var start := v3(item.start_game_xyz) if item.has("start_game_xyz") else Vector3.ZERO
			var end := v3(item.end_game_xyz) if item.has("end_game_xyz") else Vector3.ZERO
			match str(item.role):
				"wheel": transform.origin = lift
				"collar": transform.origin = collar_lift
				"elbow": transform.origin = elbow - rest_elbow
				"upper_barrel": transform = _span(start, end, start, end + collar_lift)
				"piston", "hose": transform = _span(start, end, start + collar_lift, end + lift)
				"upper_link": transform = _span(start, end, start + collar_lift, elbow)
				"lower_link": transform = _span(start, end, elbow, end + lift)
		result[str(item.group)] = transform
	return result

# Same span frame and two-link solution as the existing per-family helpers.
static func _frame(start: Vector3, end: Vector3) -> Transform3D:
	var y := (end - start).normalized()
	var x := Vector3.RIGHT
	if absf(y.dot(x)) > 0.9: x = Vector3.FORWARD
	x = x.cross(y).normalized()
	return Transform3D(Basis(x, y, x.cross(y).normalized()), (start + end) * 0.5)

static func _span(a: Vector3, b: Vector3, aa: Vector3, bb: Vector3) -> Transform3D:
	var next := _frame(aa, bb)
	next.basis.y *= aa.distance_to(bb) / maxf(0.000001, a.distance_to(b))
	return next * _frame(a, b).affine_inverse()

static func _elbow(upper: Vector3, lower: Vector3, rest: Vector3, a: float, b: float) -> Vector3:
	var axis := (lower - upper).normalized()
	var distance := upper.distance_to(lower)
	var along := (a * a - b * b + distance * distance) / (2.0 * maxf(0.000001, distance))
	var off := rest - upper - axis * (rest - upper).dot(axis)
	if off.length_squared() < 0.000001: off = Vector3.FORWARD - axis * Vector3.FORWARD.dot(axis)
	return upper + axis * along + off.normalized() * sqrt(maxf(0.0, a * a - along * along))
