extends "res://aircraft_visuals/ch47_source179/aircraft.gd"
## CH47 saved179 side-seat refinement, integration179.
static func rotor_definitions() -> Array: return preload("res://aircraft_visuals/ch47_source108/contracts.gd").rotor_definitions()
static func geometry_contract(profile: Dictionary = {}) -> Dictionary: return preload("res://aircraft_visuals/ch47_source108/contracts.gd").geometry_contract(profile)
