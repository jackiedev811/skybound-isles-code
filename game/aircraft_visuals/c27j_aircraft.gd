extends "res://aircraft_visuals/cargo_source084/aircraft.gd"
## Normal public builder; saved-source geometry and original public contract.
static func geometry_contract(p: Dictionary) -> Dictionary:
    return preload("res://aircraft_visuals/cargo_source084/contracts.gd").c27_geometry_contract(p)
static func reference_id(p: Dictionary) -> String:
    return preload("res://aircraft_visuals/cargo_source084/contracts.gd").reference_id(p)
func _source_reference084(_p: Dictionary) -> String:
    return "c27j"
