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

# Explicit bounded239 derivative. Original admitted source assets remain unchanged.
const AILERON239 = preload("res://runtime/a320_aileron239.gd")
var _aileron239: RefCounted
const ELEVATOR239 = preload("res://runtime/a320_elevator239.gd")
var _elevator239: RefCounted
const RUDDER239 = preload("res://runtime/a320_rudder239.gd")
var _rudder239: RefCounted

func build(profile: Dictionary) -> void:
    wheel_driver = null
    _aileron239 = null
    _elevator239 = null
    _rudder239 = null
    super.build(profile)
    if not source086_ready: return
    var driver: RefCounted = AILERON239.new()
    var global_rests: Dictionary = {}
    for group: String in AILERON239.GROUPS:
        if not is_instance_valid(source086_groups.get(group)):
            _reject_aileron239("aileron239_missing_group:" + group); return
        global_rests[group] = _root_transform086(source086_groups[group])
    var error: String = driver.install(source086_groups, _source086_meshes, _source086_rest, global_rests)
    if not error.is_empty():
        _reject_aileron239("aileron239:" + error); return
    _aileron239 = driver
    var elevator: RefCounted = ELEVATOR239.new()
    var elevator_rests: Dictionary = {}
    for group: String in ELEVATOR239.GROUPS:
        if not is_instance_valid(source086_groups.get(group)):
            _reject_aileron239("elevator239_missing_group:" + group); return
        elevator_rests[group] = _root_transform086(source086_groups[group])
    error = elevator.install(source086_groups, _source086_meshes, _source086_rest, elevator_rests)
    if not error.is_empty():
        _reject_aileron239("elevator239:" + error); return
    _elevator239 = elevator
    var rudder: RefCounted = RUDDER239.new()
    var rudder_rests: Dictionary = {}
    for group: String in RUDDER239.GROUPS:
        if not is_instance_valid(source086_groups.get(group)):
            _reject_aileron239("rudder239_missing_group:" + group); return
        rudder_rests[group] = _root_transform086(source086_groups[group])
    error = rudder.install(source086_groups, _source086_meshes, _source086_rest, rudder_rests)
    if not error.is_empty():
        _reject_aileron239("rudder239:" + error); return
    _rudder239 = rudder
    var wheel_result=install_wheel_candidate()
    if not wheel_result.ok:
        _reject_aileron239("wheel:"+str(wheel_result.error));return
    _stats["geometry_authority"] = "admitted source086 plus explicit game-authored two-aileron239 and paired-elevator239 and rudder239 derivatives plus explicit index-only A320 wheel-roll derivative"

func _reject_aileron239(error: String) -> void:
    source086_ready = false
    source086_error = error
    _aileron239 = null
    _elevator239 = null
    _rudder239 = null
    if is_instance_valid(_root): _root.visible = false
    _stats["aileron239_rejection"] = error

func update_instruments(data: Dictionary) -> void:
    if _rudder239 != null: _rudder239.capture(data)
    if _elevator239 != null: _elevator239.capture(data)
    super.update_instruments(_aileron239.capture(data) if _aileron239 != null else data)

func animate(dt: float, spool: float, gear_down: bool, flaps: int, nacelle: float = 0.0) -> void:
    if not source086_ready: return
    super.animate(dt, spool, gear_down, flaps, nacelle)
    if _aileron239 != null: _aileron239.apply()
    if _elevator239 != null: _elevator239.apply()
    if _rudder239 != null: _rudder239.apply()

func _verify_control_identity_base() -> String:
    if _aileron239 != null and _aileron239.installed:
        var error: String = _aileron239.verify_records(_source086_meshes.filter(func(row: Dictionary) -> bool: return not str(row.group) in ELEVATOR239.GROUPS and not str(row.group) in RUDDER239.GROUPS))
        if not error.is_empty(): return error
        if _elevator239 == null or not _elevator239.installed: return "elevator239_not_installed"
        error = _elevator239.verify_records(_source086_meshes.filter(func(row: Dictionary) -> bool: return not str(row.group) in AILERON239.GROUPS and not str(row.group) in RUDDER239.GROUPS))
        if not error.is_empty(): return error
        if _rudder239 == null or not _rudder239.installed: return "rudder239_not_installed"
        return _rudder239.verify_records(_source086_meshes.filter(func(row: Dictionary) -> bool: return not str(row.group) in AILERON239.GROUPS and not str(row.group) in ELEVATOR239.GROUPS))
    return super._verify_imported_identity086()

func a320_aileron_diagnostics239() -> Dictionary:
    return _aileron239.diagnostics() if _aileron239 != null else {"installed":false,"error":source086_error,"source_ready":source086_ready}

func a320_elevator_diagnostics239() -> Dictionary:
    return _elevator239.diagnostics() if _elevator239 != null else {"installed":false,"error":source086_error,"source_ready":source086_ready}

func a320_rudder_diagnostics239() -> Dictionary:
    return _rudder239.diagnostics() if _rudder239 != null else {"installed":false,"error":source086_error,"source_ready":source086_ready}

var wheel_driver:RefCounted
const DRIVER=preload('res://runtime/a320_wheel_driver.gd')
func wheel_geometry_id()->String:return WHEEL_GEOMETRY_ID
func install_wheel_candidate()->Dictionary:
 if wheel_driver!=null:return {'ok':false,'error':'already_installed'}
 var error=_wheel_code_identity()
 if not error.is_empty():return {'ok':false,'error':error}
 var partition=JSON.parse_string(FileAccess.get_file_as_string('res://runtime/a320_wheel_partition.json'))
 var pins=JSON.parse_string(FileAccess.get_file_as_string('res://runtime/a320_wheel_sources.json'))
 var driver=DRIVER.new();var result=driver.install_pinned(self,partition,pins)
 if result.ok:wheel_driver=driver
 return result
func _wheel_code_identity()->String:
 for path in CODE_PINS:
  if FileAccess.get_sha256(path)!=CODE_PINS[path]:return 'wheel_code_or_contract_changed:'+path
 return ''
func _verify_imported_identity086()->String:
 if wheel_driver==null:return _verify_control_identity_base()
 var error=_wheel_code_identity()
 if not error.is_empty():return error
 error=wheel_driver.verify()
 if not error.is_empty():return 'wheel_candidate:'+error
 # Every excluded wheel record is covered by the pinned wheel verifier above.
 # All existing control-surface and untouched source checks remain in force.
 var records=_source086_meshes.filter(func(row:Dictionary)->bool:return not str(row.group) in ['gear_left','gear_right','gear_nose'])
 if _aileron239==null or _elevator239==null or _rudder239==null:return 'existing_derivative_missing'
 if not _aileron239.installed or not _elevator239.installed or not _rudder239.installed:return 'existing_derivative_not_installed'
 error=_aileron239.verify_records(records.filter(func(row:Dictionary)->bool:return not str(row.group) in ELEVATOR239.GROUPS and not str(row.group) in RUDDER239.GROUPS))
 if not error.is_empty():return error
 error=_elevator239.verify_records(records.filter(func(row:Dictionary)->bool:return not str(row.group) in AILERON239.GROUPS and not str(row.group) in RUDDER239.GROUPS))
 if not error.is_empty():return error
 return _rudder239.verify_records(records.filter(func(row:Dictionary)->bool:return not str(row.group) in AILERON239.GROUPS and not str(row.group) in ELEVATOR239.GROUPS))

const WHEEL_GEOMETRY_ID="6c7ec7dda69999cae1cb87f440c33065bf53f101fa5f99a2780002307f96030d"
const CODE_PINS={
 "res://runtime/a320_wheel_driver.gd": "e6f89037057b6816fadf37a57cb100830c25d96ca4911e64306b3649f5ed6218",
 "res://runtime/a320_wheel_partition.gd": "844494b84935c5bb539f8137b759f23c6ee26147ba9395d5571cd4766616f58c",
 "res://runtime/a320_wheel_compact.gd": "e4cb3aab6584df99c9e4d711db50877430e108158b6e0fcc67665307f812c4b8",
 "res://runtime/a320_wheel_identity.gd": "e12ae2d2750f4ed1b2af023bd5a2be8979edceb45046144ef0aa69cf4dcc4295",
 "res://runtime/a320_wheel_schema.gd": "86c896d744de4c8feb5602242405c9a5f947c152cde82f3c4513e3abdc6204c8",
 "res://runtime/a320_wheel_partition.json": "4e58115f485d457fbc488fcbd7dc6196e8b88a56108e452f140e2d08efcd2c25",
 "res://runtime/a320_wheel_sources.json": "25ee19c8749de0833b67e4979e189813647ffeec428ae38a4f749314004a87e1"
}
func a320_wheel_diagnostics()->Dictionary:
 return wheel_driver.diagnostics() if wheel_driver!=null else {"installed":false}


func update_component_damage(states:Dictionary)->void:
    super.update_component_damage(states)
    preload("res://aircraft_visuals/a320_source089/game_gear_exterior_v12.gd").damage(self,states)
