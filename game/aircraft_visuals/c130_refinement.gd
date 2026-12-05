extends "res://aircraft_visuals/hc130j_source186/aircraft.gd"
## Normal public builder; saved-source geometry and original public contract.
static func geometry_contract(p: Dictionary) -> Dictionary:
    return preload("res://aircraft_visuals/cargo_source084/contracts.gd").cargo_geometry_contract(p)
static func reference_id(p: Dictionary) -> String:
    return preload("res://aircraft_visuals/cargo_source084/contracts.gd").reference_id(p)
