extends "res://aircraft_visuals/kc46_source095/aircraft.gd"
## Exact original RealJet animation/access operations, with source-owned owners.
const E175_OPERATIONS086 = preload("res://aircraft_visuals/kc46_source095/contracts/e175_base.gd")
var _cargo_hold_door: Node3D
var _cargo_hold_doors: Array[Node3D] = []
var _e175_apertures: Array[Dictionary] = []
var _e175_door_nodes: Dictionary = {}
var _extra_yokes: Array[Node3D] = []
var _throttle_handles: Array[Node3D] = []
var _service_station := -8.29

func _configure_mechanics086() -> void:
    _cargo_hold_doors.assign(_mechanism_nodes086("_cargo_hold_doors"))
    _cargo_hold_door = _cargo_hold_doors[0] if not _cargo_hold_doors.is_empty() else null
    _extra_yokes.assign(_mechanism_nodes086("_extra_yokes"))
    _throttle_handles.assign(_mechanism_nodes086("_throttle_handles"))
    _e175_door_nodes.clear()
    for key: String in _source086_baseline.mechanism_members.get("_e175_door_nodes", {}):
        _e175_door_nodes[key] = source086_groups[_source086_baseline.mechanism_members._e175_door_nodes[key]]
    _e175_apertures.clear()
    if _reference_id == "e175_original": _e175_apertures.assign(E175_OPERATIONS086.e175_door_apertures())
    _service_station = -15.73 if _reference_id == "kc46a" else E175_OPERATIONS086._aperture_center(E175_OPERATIONS086.e175_door_apertures()[0])

func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,nacelle:float=0.0)->void:
    if not source086_ready:return
    super.animate(dt,engine_spool,gear_down,flaps,nacelle)
    if is_instance_valid(_door):
        _door.position=Vector3(-1.47-_door_fraction*0.58,0.535,_service_station-_door_fraction*0.93)
    for yoke in _extra_yokes:yoke.rotation=_stick.rotation if is_instance_valid(_stick) else Vector3.ZERO
    for hatch in _cargo_hold_doors:hatch.rotation.z=_door_fraction*2.30
    for lever in _throttle_handles:lever.rotation.x=lerpf(-0.30,0.40,float(_telemetry.get("throttle",engine_spool)))
    for flap in _flaps:
        if flap.has_meta("hinge_basis"):flap.basis=Basis(flap.get_meta("hinge_basis"))*Basis(Vector3.RIGHT,float(_telemetry.get("flap_extension",float(flaps)))*0.145)

func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-0.25,0,0)),_eye)

func cabin_bounds()->AABB:return AABB(Vector3(-0.20,1.16,-6.1),Vector3(0.40,0.16,16.2))

func cabin_entry()->Vector3:return Vector3(0,1.24,-5.8)

func door_exit()->Vector3:return Vector3(-2.55,-float(_profile.gear_height)+1.65,_service_station)

func cargo_loading_points()->Dictionary:
    return {"forward_hold":Vector3(3.9,-float(_profile.gear_height),E175_OPERATIONS086._aperture_center(E175_OPERATIONS086.e175_door_apertures()[4])),"aft_hold":Vector3(3.9,-float(_profile.gear_height),E175_OPERATIONS086._aperture_center(E175_OPERATIONS086.e175_door_apertures()[5]))}

func cargo_loading_point()->Vector3:return cargo_loading_points().forward_hold

