extends "res://aircraft_visuals/uh60_source178/aircraft.gd"
## Public source-only UH60. Stage178 visible refinement; inherited typed physics contract unchanged.
const STATIC151 = preload("res://aircraft_visuals/uh60_source178/contracts128.gd")
static func geometry_contract(profile: Dictionary = {}) -> Dictionary: return STATIC151.geometry_contract(profile)
static func rotor_definitions() -> Array: return STATIC151.rotor_definitions()
