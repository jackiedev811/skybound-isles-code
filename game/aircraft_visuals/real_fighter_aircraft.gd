class_name RealFighterAircraft
extends "res://aircraft_visuals/f16c_source078/aircraft.gd"
## Explicit Script-resource interface required by AircraftReferences.candidate_profile.
## Godot Script.has_method does not discover an inherited static method here.
const SOURCE_CONTRACT078 = preload("res://aircraft_visuals/f16c_source078/contract.gd")

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return SOURCE_CONTRACT078.geometry_contract(profile)
