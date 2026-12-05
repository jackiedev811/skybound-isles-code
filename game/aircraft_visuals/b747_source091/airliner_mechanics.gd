extends "res://aircraft_visuals/b747_source091/aircraft.gd"
## Exact original independent-airliner nongeometry mechanics.
var _doors: Array[Dictionary] = []
var _door_meshes: Array[Node3D] = []
var _controls: Array[Node3D] = []
var _throttles: Array[Node3D] = []
var _hull_rx := 1.0
var _deck_floor := -0.5

func _configure_mechanics086() -> void:
    _door_meshes.assign(_mechanism_nodes086("_door_meshes"))
    _controls.assign(_mechanism_nodes086("_controls"))
    _throttles.assign(_mechanism_nodes086("_throttles"))
    _hull_rx = 1.975 if _reference_id == "a320_200" else 3.25
    _deck_floor = -0.62 if _reference_id == "a320_200" else -0.30
    _doors = _source_doors086()

func _source_doors086() -> Array[Dictionary]:
    return []

func animate(dt:float,spool:float,gear_down:bool,flaps:int,nacelle:float=0.0)->void:
    if not source086_ready:return
    super.animate(dt,spool,gear_down,flaps,nacelle)
    var compression:Dictionary=_telemetry.get("wheel_compressions_by_id",{})
    var steering:Dictionary=_telemetry.get("wheel_steering_by_id",{})
    for leg in _gear:
        var id:=str(leg.get_meta("support_id",""))
        leg.position.y+=maxf(0.0,float(compression.get(id,0.0)))
        leg.rotation.y=float(steering.get(id,0.0))
    for i in _doors.size():
        var d:=_doors[i];var n:=_door_meshes[i];n.transform=n.get_meta("closed_transform")
        if bool(d.get("fixed",false)):continue
        var f:=float(_telemetry.get("cargo_door_fraction",_door_fraction)) if str(d.kind)=="hold" else _door_fraction
        if str(d.kind)=="hold":n.rotation.z=float(d.side)*f*float(n.get_meta("full_open_angle",2.5))
        else:n.position+=Vector3(float(d.side)*f*.65,0,-f*float(d.width)*.95)
    for c in _controls:
        var input:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO);c.rotation=Vector3(input.y*.2,0,-input.x*.25)
    for t in _throttles:t.rotation.x=lerpf(-.3,.4,float(_telemetry.get("throttle",spool)))
    for f in _flaps:f.basis=Basis(f.get_meta("hinge_basis"))*Basis(Vector3.RIGHT,float(_telemetry.get("flap_extension",flaps))*.145)

func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-.17,0,0)),_eye)

func cabin_bounds()->AABB:return _profile.get("cabin_eye_bounds",AABB(Vector3(-.2,_deck_floor+1.6,-5),Vector3(.4,.1,10)))

func cabin_entry()->Vector3:return cabin_bounds().position+Vector3(.2,.03,.5)

func door_exit()->Vector3:
    for d in _doors:
        if d.kind=="cabin" and float(d.side)<0:return Vector3(-_hull_rx-1.5,-float(_profile.gear_height)+1.65,float(d.z))
    return Vector3.ZERO

func cargo_loading_points()->Dictionary:
    var points:Dictionary={}
    for d in _doors:
        if d.kind=="hold":points[d.id]=Vector3(float(d.side)*(_hull_rx+2),-float(_profile.gear_height),float(d.z))
    return points

func cargo_loading_point()->Vector3:return cargo_loading_points().get("forward_hold",Vector3.ZERO)

func get_geometry_stats()->Dictionary:
    var out:=super.get_geometry_stats();out["passenger_seats"]=174 if str(_profile.reference_id)=="a320_200" else 356;out["cockpit_display_count"]=6;out["control_type"]=_profile.control_type;out["main_gear_bogies"]=_profile.main_gear_bogies;return out

