extends "res://aircraft_visuals/fighter_source078/aircraft.gd"
const CONTRACT078 = preload("res://aircraft_visuals/f16c_source078/contract.gd")
const IDENTITY078 = preload("res://aircraft_visuals/f16c_source078/identity.gd")

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return CONTRACT078.geometry_contract(profile)

func source_configuration078() -> Dictionary:
	return {"aircraft_id": "f16c", "directory": "res://assets/original/f16c_master078/",
		"identity": IDENTITY078.DATA, "contract": CONTRACT078.geometry_contract({})}

func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-0.20,0,0)),_eye)
func cabin_bounds()->AABB:return AABB(_eye-Vector3(0.08,0.04,0.08),Vector3(0.16,0.08,0.16))
func cabin_entry()->Vector3:return _eye
func door_exit()->Vector3:
	# Ground interaction anchor beside the single-seat cockpit, not an inherited
	# regional-airliner forward service-door station. No passenger cabin implied.
	return Vector3(-1.55,-float(_profile.gear_height)+1.65,-3.34)
