extends "res://aircraft_visuals/kc46_source095/e175_mechanics.gd"
class_name RealTankerAircraft
## KC46 source095 candidate. Source acceptance selects the Main route; visual review is a separate admission record.
const CONTRACTS086 = preload("res://aircraft_visuals/kc46_source095/contracts/kc46.gd")

static func geometry_contract(profile: Dictionary) -> Dictionary:
    return CONTRACTS086.geometry_contract(profile)

static func e175_door_apertures() -> Array[Dictionary]:
    return CONTRACTS086.e175_door_apertures()

func _source_reference086(_profile_in: Dictionary) -> String:
    return "kc46a"

var _kc_yokes: Array[Node3D] = []

func _configure_mechanics086() -> void:
    super._configure_mechanics086()
    _kc_yokes.assign(_mechanism_nodes086("_kc_yokes"))

func animate(dt:float,spool:float,gear_down:bool,flaps:int,nacelle:float=0.0)->void:
    if not source086_ready:return
    super.animate(dt,spool,gear_down,flaps,nacelle)
    if is_instance_valid(_door):_door.position=Vector3(-2.43-0.65*_door_fraction,0.43,_service_station-0.9*_door_fraction)
    if is_instance_valid(_boom):_boom.rotation.x=float(_profile.refuel_boom.deployed_angle_rad)*float(_telemetry.get("boom_extension",0.0))
    for yoke in _kc_yokes:yoke.rotation=_stick.rotation

func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-0.23,0,0)),_eye)

func cabin_bounds()->AABB:return AABB(Vector3(-0.40,1.05,-13.5),Vector3(0.80,0.15,27.0))

func cabin_entry()->Vector3:return Vector3(0,1.1,-13.0)

func door_exit()->Vector3:return Vector3(-3.8,-3.05,_service_station)

func cargo_loading_point()->Vector3:return Vector3(-5.0,-4.70,_service_station)

