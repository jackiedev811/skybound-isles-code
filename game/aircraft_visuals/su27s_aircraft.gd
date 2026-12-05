class_name Su27SAircraft
extends "res://aircraft_visuals/su27s_source080/aircraft.gd"
## Isolated source080 wrapper. Admission is owned by the external route validator.
const SU27_CONTRACT080 = preload("res://aircraft_visuals/su27s_source080/contract.gd")

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return SU27_CONTRACT080.geometry_contract(profile)

static func collision_shapes() -> Array[Dictionary]:
	return SU27_CONTRACT080.collision_shapes()
