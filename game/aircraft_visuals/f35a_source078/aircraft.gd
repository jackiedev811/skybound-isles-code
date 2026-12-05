extends "res://aircraft_visuals/fighter_source078/aircraft.gd"
const CONTRACT078 = preload("res://aircraft_visuals/f35a_source078/contract.gd")
const IDENTITY078 = preload("res://aircraft_visuals/f35a_source078/identity.gd")

static func geometry_contract(profile: Dictionary) -> Dictionary:
	return CONTRACT078.geometry_contract(profile)

func source_configuration078() -> Dictionary:
	return {"aircraft_id": "f35a", "directory": "res://assets/original/f35a_master078/",
		"identity": IDENTITY078.DATA, "contract": CONTRACT078.geometry_contract({})}

func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-.20,0,0)),_eye)
func cabin_bounds()->AABB:return AABB(_eye-Vector3(.08,.04,.08),Vector3(.16,.08,.16))
func cabin_entry()->Vector3:return _eye
func door_exit()->Vector3:return Vector3(-1.65,-float(_profile.gear_height)+1.65,-4.25)
