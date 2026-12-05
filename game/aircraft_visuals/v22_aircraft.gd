extends "res://aircraft_visuals/v22_source182/aircraft.gd"
## Thin direct V22 registration wrapper; no fallback builder.
const CONTRACT123_WRAPPER = preload("res://aircraft_visuals/v22_source123/contracts123.gd")

static func geometry_contract(profile: Dictionary = {}) -> Dictionary:
	return CONTRACT123_WRAPPER.geometry_contract(profile)
