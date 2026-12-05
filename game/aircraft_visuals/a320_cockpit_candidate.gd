extends "res://aircraft_visuals/a320_source089/airliner_mechanics.gd"
## Normal-route source086 adapter; external visual/source guards still decide admission.
const CONTRACTS086 = preload("res://aircraft_visuals/a320_source089/contracts/a320.gd")

static func geometry_contract(profile: Dictionary) -> Dictionary:
    return CONTRACTS086.geometry_contract(profile)

static func doors() -> Array[Dictionary]:
    return CONTRACTS086.doors()

static func wheel_stations() -> Array[Dictionary]:
    return CONTRACTS086.wheel_stations()

static func colliders() -> Array[Dictionary]:
    return CONTRACTS086.colliders()

func _source_reference086(_profile_in: Dictionary) -> String:
    return "a320_200"

func _source_doors086() -> Array[Dictionary]:
    return CONTRACTS086.doors()
