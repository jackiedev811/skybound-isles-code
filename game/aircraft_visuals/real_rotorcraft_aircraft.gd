class_name RealRotorcraftAircraft
extends "res://aircraft_visuals/bell407_source172/aircraft.gd"
## Bell saved-source172 visible rotors; inherited171 shell and170 shared contact geometry.
static func geometry_contract(profile: Dictionary) -> Dictionary:
	var contract := Skid170.configure_contract(CONTRACT100.geometry_contract(profile))
	contract.reference_geometry_revision = 172
	return contract
