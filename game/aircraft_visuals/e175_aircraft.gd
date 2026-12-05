extends "res://aircraft_visuals/e175_source093/e175_mechanics.gd"
class_name E175Aircraft
## Normal-route source086 adapter; external visual/source guards still decide admission.
const CONTRACTS086 = preload("res://aircraft_visuals/e175_source093/contracts/e175.gd")

static func geometry_contract(profile: Dictionary) -> Dictionary:
    return CONTRACTS086.geometry_contract(profile)

static func e175_door_apertures() -> Array[Dictionary]:
    return CONTRACTS086.e175_door_apertures()

func _source_reference086(_profile_in: Dictionary) -> String:
    return "e175_original"
