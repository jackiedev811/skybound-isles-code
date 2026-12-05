class_name F22AAircraft
extends "res://aircraft_visuals/f22a_source080/aircraft.gd"
## Normal-route wrapper staged for source080 review; admission is external.

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return preload("res://aircraft_visuals/f22a_source080/contract.gd").geometry_contract(profile)

static func collision_shapes() -> Array[Dictionary]:
	return preload("res://aircraft_visuals/f22a_source080/contract.gd").collision_shapes()
