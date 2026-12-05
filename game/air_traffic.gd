class_name AirTraffic
extends Node3D
## Original offline game traffic and advisory tower. This is not real ATC.
## Explicit update() owns every clock: pausing the caller freezes all movement.
## Six reusable aircraft, no timers, no spawned per-frame nodes or signal loops.

signal radio_message(message: String)

const MAX_AIRCRAFT := 6
const SAVE_VERSION := 1
const STATES := ["PARKED", "TAXI_OUT", "HOLD_SHORT", "LINE_UP", "TAKEOFF", "CLIMB", "CROSSWIND", "DOWNWIND", "BASE", "APPROACH", "LANDING", "ROLLOUT", "TAXI_IN", "GO_AROUND"]
const RUNWAY_STATES := ["LINE_UP", "TAKEOFF", "APPROACH", "LANDING", "ROLLOUT", "TAXI_IN"]
const GROUND_STATES := ["PARKED", "TAXI_OUT", "HOLD_SHORT", "LINE_UP", "TAKEOFF", "ROLLOUT", "TAXI_IN"]
const LABELS := {"PARKED":"Parked", "TAXI_OUT":"Taxi out", "HOLD_SHORT":"Hold short", "LINE_UP":"Backtrack / line up", "TAKEOFF":"Takeoff", "CLIMB":"Climb out", "CROSSWIND":"Crosswind", "DOWNWIND":"Downwind", "BASE":"Base turn", "APPROACH":"Final approach", "LANDING":"Flare", "ROLLOUT":"Landing roll", "TAXI_IN":"Taxi in", "GO_AROUND":"Go around"}

var enabled := true
var actors: Array[Dictionary] = []
var _world: Object
var _airports: Array = []
var _fleet: Array = []
var _runways: Array[Dictionary] = []
var _circuit_sides: Array[float] = []
var _clock := 0.0
var _visual_clock := 0.0
var _player_airport := -1
var _player_intent := ""
var _clearance := "none"
var _clearance_until := 0.0
var _message := "ATC / 塔台 · request departure or approach"
var _message_code := "ready"
var _was_grounded := true
var _emergency := false
var _material: StandardMaterial3D

func build(world: Object, fleet: Array, traffic_enabled: bool = true) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	actors.clear()
	_world = world
	_airports = world.airports.duplicate(true) if is_instance_valid(world) else []
	_fleet = fleet
	enabled = traffic_enabled
	_circuit_sides.clear()
	for airport: int in range(_airports.size()):
		_circuit_sides.append(_choose_circuit_side(airport))
	if enabled and not _fleet.is_empty():
		for slot: int in range(mini(MAX_AIRCRAFT, _airports.size() * 2)):
			# Smaller conventional aircraft fit every runway and apron.
			var profile: Dictionary = _fleet[slot % mini(2, _fleet.size())]
			var visual := _make_visual(profile)
			visual.name = "Traffic_%02d" % (slot + 1)
			add_child(visual)
			actors.append({"node":visual, "profile":profile, "airport":int(slot / 2),
				"callsign":"SKY %03d" % (211 + slot), "slot":slot})
	reset()

func reset() -> void:
	_clock = 0.0
	_visual_clock = 0.0
	_player_airport = -1
	_player_intent = ""
	_clearance = "none"
	_clearance_until = 0.0
	_was_grounded = true
	_emergency = false
	_message_code = "ready"
	_message = "ATC / 塔台 · request departure or approach"
	_runways.clear()
	for _a: Dictionary in _airports:
		_runways.append({"owner":"", "cooldown":0.0})
	for actor: Dictionary in actors:
		var index: int = int(actor.airport)
		actor.state = "PARKED" if int(actor.slot) % 2 == 0 else "DOWNWIND"
		actor.collision_disabled=false
		actor.leg = 0
		actor.age = 0.0
		actor.cycles = 0
		actor.wait = 12.0 + float(index) * 8.0
		actor.speed = 0.0 if actor.state == "PARKED" else _cruise_speed(actor)
		actor.position = _ground_point(actor, Vector3(105, 0, 78)) if actor.state == "PARKED" else _point(index, Vector3(_circuit_sides[index] * 240.0, 320.0, -150.0))
		if actor.state == "DOWNWIND":
			actor.position.y = maxf(actor.position.y, _terrain(actor.position) + 110.0)
		actor.heading = float(_airports[index].heading) + (PI if actor.state == "DOWNWIND" else 0.0)
		actor.pitch = 0.0
		actor.bank = 0.0
		_sync_visual(actor, 0.0)

func update(delta: float, player: Object, active: bool = true) -> void:
	if not active or not enabled or not is_instance_valid(_world) or delta <= 0.0 or not is_finite(delta):
		return
	# Bound a frame's work. The caller should use its fixed physics step;
	# foregrounding the app never fast-forwards a missed multi-second frame.
	var remaining: float = minf(delta, 0.25)
	while remaining > 0.00001:
		var step: float = minf(remaining, 0.05)
		_clock += step
		_update_player(player)
		for actor: Dictionary in actors:
			_update_actor(actor, step, player)
		remaining -= step
	_visual_clock += minf(delta, 0.25)
	var animate_step := _visual_clock if _visual_clock >= 1.0 / 20.0 else 0.0
	if animate_step > 0.0:
		_visual_clock = 0.0
	for actor: Dictionary in actors:
		_sync_visual(actor, animate_step)

func request_clearance(player: Object, airport_index: int = -1) -> Dictionary:
	if not enabled or _airports.is_empty():
		return _reply("disabled", "ATC / 塔台 · traffic advisory is off", -1)
	if not is_instance_valid(player):
		return _reply("unavailable", "ATC · aircraft data unavailable", -1)
	if bool(player.crashed):
		return _reply("unavailable", "ATC / 塔台 · aircraft disabled; restart flight", -1)
	var airport := airport_index if airport_index >= 0 and airport_index < _airports.size() else _nearest_airport(player.position)
	if _flat_distance(player.position, _airports[airport].position) > 5200.0:
		return _reply("out_of_range", "%s tower / 塔台 · outside 5.2 km advisory area" % _airports[airport].code, airport)
	var intent := "departure" if bool(player.grounded) else "arrival"
	if _player_airport != airport or _player_intent != intent:
		_release_player_reservation()
	_emergency = false
	_player_airport = airport
	_player_intent = "departure" if bool(player.grounded) else "arrival"
	_clearance = "requested"
	return _evaluate_request(player)

func request_emergency(player: Object) -> Dictionary:
	# Emergency priority never overrides an occupied runway. It selects the
	# nearest airport and retains the ordinary gear/alignment/altitude checks.
	var result := request_clearance(player)
	_emergency = true
	if result.code != "cleared":
		_clearance_until = _clock + 120.0
	if result.code == "cleared":
		return _reply("emergency_cleared", "PRIORITY / 紧急 · " + str(result.message), int(result.airport))
	return _reply("emergency_" + str(result.code), "PRIORITY / 紧急 · " + str(result.message), int(result.airport))

func status(player: Object) -> Dictionary:
	var airport: int = _player_airport
	if airport < 0 and is_instance_valid(player) and not _airports.is_empty():
		airport = _nearest_airport(player.position)
	var conflict := false
	var nearest_traffic := INF
	if is_instance_valid(player):
		for actor: Dictionary in actors:
			if actor.state in ["PARKED", "HOLD_SHORT"]:
				continue
			var separation := _flat_distance(player.position, actor.position)
			if absf(float(player.position.y) - float(actor.position.y)) < 90.0:
				nearest_traffic = minf(nearest_traffic, separation)
				conflict = conflict or (separation < 280.0 and not bool(player.grounded))
	return {"code":_message_code, "message":_message, "airport":airport,
		"airport_code":str(_airports[airport].code) if airport >= 0 else "",
		"clearance":_clearance, "runway_busy":_runway_busy(airport, "PLAYER", player) if airport >= 0 else false,
		"traffic_count":actors.size(), "conflict":conflict, "emergency":_emergency,
		"nearest_traffic_m":nearest_traffic if is_finite(nearest_traffic) else -1.0}

func traffic_report(player: Object) -> Dictionary:
	if not is_instance_valid(player) or not enabled:
		return _reply("disabled", "附近交通报告不可用", -1)
	var nearby: Array[Dictionary] = []
	for actor: Dictionary in actors:
		if actor.state == "PARKED":
			continue
		var offset: Vector3 = Vector3(actor.position) - Vector3(player.position)
		var distance := Vector2(offset.x, offset.z).length()
		if distance > 5200.0:
			continue
		nearby.append({"callsign":actor.callsign, "state":actor.state, "position":actor.position,
			"distance_m":distance, "bearing_deg":fposmod(rad_to_deg(atan2(offset.x, -offset.z)), 360.0),
			"relative_altitude_m":offset.y})
	nearby.sort_custom(func(first: Dictionary, second: Dictionary) -> bool: return float(first.distance_m) < float(second.distance_m))
	var phase_names := {"TAXI_OUT":"滑出", "HOLD_SHORT":"跑道外等待", "LINE_UP":"沿跑道滑行", "TAKEOFF":"起飞滑跑", "CLIMB":"爬升", "CROSSWIND":"侧风航段", "DOWNWIND":"顺风航段", "BASE":"转向五边", "APPROACH":"进近", "LANDING":"拉平", "ROLLOUT":"着陆滑跑", "TAXI_IN":"滑入", "GO_AROUND":"复飞"}
	var reports := PackedStringArray()
	for index: int in range(mini(3, nearby.size())):
		var contact: Dictionary = nearby[index]
		var height := float(contact.relative_altitude_m)
		var vertical := "大致同高" if absf(height) < 30.0 else ("高出" if height > 0.0 else "低于") + "%d 米" % int(absf(height))
		reports.append("%s，方位 %03d°，%.1f 公里，%s，%s" % [contact.callsign, int(round(float(contact.bearing_deg))) % 360, float(contact.distance_m) / 1000.0, vertical, phase_names.get(contact.state, contact.state)])
	var message := "交通报告：5.2 公里内暂无活动飞机" if reports.is_empty() else "附近交通：" + "；".join(reports)
	var reply := _reply("traffic", message, _nearest_airport(player.position))
	reply["contacts"] = nearby
	reply["count"] = nearby.size()
	return reply

func contacts() -> Array:
	var result: Array = []
	for actor: Dictionary in actors:
		result.append({"callsign":actor.callsign, "position":actor.position, "heading":actor.heading,
			"state":actor.state, "label":LABELS[actor.state], "airport":actor.airport,
			"speed":actor.speed, "airborne":not actor.state in GROUND_STATES})
	return result

func save_state() -> Dictionary:
	var saved: Array = []
	for actor: Dictionary in actors:
		var p: Vector3 = actor.position
		saved.append({"state":actor.state, "leg":actor.leg, "age":actor.age, "wait":actor.wait,
			"cycles":actor.cycles, "speed":actor.speed, "position":[p.x,p.y,p.z],
			"heading":actor.heading, "pitch":actor.pitch, "bank":actor.bank,"collision_disabled":bool(actor.get("collision_disabled",false))})
	return {"version":SAVE_VERSION, "region":int(_world.region_index) if is_instance_valid(_world) else -1,
		"clock":_clock, "actors":saved, "runways":_runways.duplicate(true)}

func load_state(data: Dictionary) -> bool:
	# Restore ambient traffic only. A fresh player spawn must request a fresh
	# clearance rather than inheriting a landing/departure slot from a save.
	if int(data.get("version", -1)) != SAVE_VERSION or not is_instance_valid(_world):
		return false
	if int(data.get("region", -1)) != int(_world.region_index):
		return false
	var saved = data.get("actors", [])
	if not saved is Array or saved.size() != actors.size():
		return false
	var saved_runways = data.get("runways", [])
	if not saved_runways is Array or saved_runways.size() != _airports.size():
		return false
	for airport: int in range(saved_runways.size()):
		if not saved_runways[airport] is Dictionary:
			return false
		var r: Dictionary = saved_runways[airport]
		if not r.get("owner") is String or not (r.get("cooldown") is float or r.get("cooldown") is int):
			return false
		if not is_finite(float(r.cooldown)) or float(r.cooldown) < 0.0:
			return false
		if r.owner != "" and r.owner != "PLAYER":
			var valid_owner := false
			for actor: Dictionary in actors:
				valid_owner = valid_owner or (actor.callsign == r.owner and int(actor.airport) == airport)
			if not valid_owner:
				return false
	if not (data.get("clock") is float or data.get("clock") is int) or not is_finite(float(data.clock)):
		return false
	for i: int in range(saved.size()):
		if not saved[i] is Dictionary or not _valid_saved_actor(saved[i]):
			return false
		var state: String = saved[i].state
		var airport: int = int(actors[i].airport)
		if not bool(saved[i].get("collision_disabled",false)) and state in ["LINE_UP", "TAKEOFF", "APPROACH", "LANDING", "ROLLOUT"] and saved_runways[airport].owner != actors[i].callsign:
			return false
	reset()
	_clock = clampf(float(data.get("clock", 0.0)), 0.0, 1.0e8)
	for i: int in range(saved.size()):
		var actor: Dictionary = actors[i]
		var s: Dictionary = saved[i]
		actor.collision_disabled=bool(s.get("collision_disabled",false))
		for key: String in ["state", "leg", "age", "wait", "cycles", "speed", "heading", "pitch", "bank"]:
			actor[key] = s[key]
		actor.position = Vector3(float(s.position[0]), float(s.position[1]), float(s.position[2]))
		_sync_visual(actor, 0.0)
	for airport: int in range(saved_runways.size()):
		_runways[airport].owner = "" if saved_runways[airport].owner == "PLAYER" else saved_runways[airport].owner
		_runways[airport].cooldown = float(saved_runways[airport].cooldown)
	return true

func _valid_saved_actor(data: Dictionary) -> bool:
	if not str(data.get("state", "")) in STATES:
		return false
	var p = data.get("position", [])
	if not p is Array or p.size() != 3:
		return false
	for value in p:
		if not (value is float or value is int) or not is_finite(float(value)) or absf(float(value)) > 20000.0:
			return false
	for key: String in ["leg", "age", "wait", "cycles", "speed", "heading", "pitch", "bank"]:
		if not data.get(key) is float and not data.get(key) is int:
			return false
		if not is_finite(float(data[key])):
			return false
	return int(data.leg) >= 0 and int(data.leg) <= 3 and float(data.age) >= 0.0 and float(data.wait) >= 0.0 and float(data.speed) >= 0.0 and float(data.speed) <= 160.0

func _evaluate_request(player: Object) -> Dictionary:
	var index := _player_airport
	var a: Dictionary = _airports[index]
	var local: Vector3 = _local(index, player.position)
	var heading_error := absf(wrapf(float(player.heading) - float(a.heading), -PI, PI))
	if _player_intent == "departure":
		if not bool(player.grounded):
			_clearance = "none"
			return _reply("airborne", "%s tower · airborne; request approach when inbound" % a.code, index)
		if absf(local.x) > float(a.width) * 0.5 + 8.0 or absf(local.z) > float(a.length) * 0.5:
			_clearance = "taxi"
			return _reply("taxi", "%s tower / 塔台 · taxi to runway via connector; request again when lined up" % a.code, index)
		if heading_error > deg_to_rad(25.0) or local.z < -float(a.length) * 0.20:
			_clearance = "line_up"
			return _reply("line_up", "%s tower · backtrack toward green threshold; line up heading %03d°" % [a.code, _heading_degrees(index)], index)
	else:
		if bool(player.grounded):
			_clearance = "none"
			return _reply("grounded", "%s tower · on ground; request departure" % a.code, index)
		var from_threshold := local.z - float(a.length) * 0.5
		var center_tolerance := clampf(from_threshold * 0.12, 80.0, 380.0)
		if from_threshold < -70.0 or from_threshold > 3400.0 or absf(local.x) > center_tolerance or heading_error > deg_to_rad(30.0):
			_clearance = "join_final"
			return _reply("join_final", "%s tower / 塔台 · join green-gate final, heading %03d°, then request" % [a.code, _heading_degrees(index)], index)
		if local.y > maxf(90.0, from_threshold * 0.14 + 100.0) or local.y < 1.0:
			_clearance = "unstable"
			return _reply("unstable", "%s tower · approach altitude unsuitable; follow green gates and request again" % a.code, index)
		if not bool(player.gear_down):
			_clearance = "gear"
			return _reply("gear", "%s tower / 塔台 · lower landing gear before clearance" % a.code, index)
	if _runway_busy(index, "PLAYER", player):
		_clearance = "hold"
		return _reply("hold", "%s tower / 塔台 · %s · %s" % [a.code, "HOLD POSITION / 等待" if _player_intent == "departure" else "GO AROUND / 复飞", _busy_reason(index)], index)
	_runways[index].owner = "PLAYER"
	_clearance_until = _clock + 95.0
	_clearance = "departure" if _player_intent == "departure" else "landing"
	return _reply("cleared", "%s tower / 塔台 · %s · heading %03d°" % [a.code, "CLEARED TAKEOFF / 允许起飞" if _player_intent == "departure" else "CLEARED LANDING / 允许着陆", _heading_degrees(index)], index)

func _update_player(player: Object) -> void:
	if not is_instance_valid(player):
		return
	if _player_airport < 0:
		_was_grounded = bool(player.grounded)
		return
	var index := _player_airport
	var local: Vector3 = _local(index, player.position)
	if bool(player.crashed):
		_release_player_reservation()
		_clearance = "none"
		_player_intent = ""
	elif _clearance == "departure":
		if not bool(player.grounded) and (local.y > 45.0 or absf(local.z) > float(_airports[index].length) * 0.5 + 180.0):
			_release_player_reservation()
			_clearance = "departed"
			_reply("departed", "%s tower · departure complete, enjoy your flight / 起飞完成" % _airports[index].code, index)
	elif _clearance == "landing":
		if bool(player.grounded) and not _was_grounded:
			_clearance = "vacate"
			_reply("vacate", "%s tower · landing received; vacate via apron connector / 脱离跑道" % _airports[index].code, index)
	elif _clearance == "vacate":
		if not _player_on_runway(index, player):
			_release_player_reservation()
			_clearance = "complete"
			_reply("complete", "%s tower · runway clear, taxi to apron / 跑道已清空" % _airports[index].code, index)
	elif _clearance == "hold" and not _runway_busy(index, "PLAYER", player):
		_evaluate_request(player)
	if _clearance in ["departure", "landing"] and _clock > _clearance_until:
		_release_player_reservation()
		_clearance = "expired"
		_reply("expired", "%s tower · clearance expired; request again / 请重新请求" % _airports[index].code, index)
	if _clearance == "landing" and (absf(local.x) > 550.0 or local.z < -float(_airports[index].length) * 0.5 - 150.0 or local.z > float(_airports[index].length) * 0.5 + 4000.0):
		_release_player_reservation()
		_clearance = "cancelled"
		_reply("cancelled", "%s tower · approach left; clearance cancelled / 许可取消" % _airports[index].code, index)
	if _clearance in ["departed", "complete", "expired", "cancelled", "none"]:
		_emergency = false
	if _emergency and (_flat_distance(player.position, _airports[index].position) > 5200.0 or _clock > _clearance_until):
		_emergency = false
	_was_grounded = bool(player.grounded)

func _reply(code: String, message: String, airport: int) -> Dictionary:
	_message_code = code
	if _message != message:
		radio_message.emit(message)
	_message = message
	return {"code":code, "message":message, "airport":airport, "clearance":_clearance,
		"runway_busy":airport >= 0 and _runways[airport].owner != "" and _runways[airport].owner != "PLAYER"}

func _release_player_reservation() -> void:
	for runway: Dictionary in _runways:
		if runway.owner == "PLAYER":
			runway.owner = ""
			runway.cooldown = _clock + 5.0

func _runway_busy(index: int, requester: String, player: Object) -> bool:
	if index < 0 or index >= _runways.size():
		return true
	var runway: Dictionary = _runways[index]
	if str(runway.owner) != "" and str(runway.owner) != requester:
		return true
	if float(runway.cooldown) > _clock and str(runway.owner) != requester:
		return true
	return requester != "PLAYER" and _player_on_runway(index, player)

func _player_on_runway(index: int, player: Object) -> bool:
	if not is_instance_valid(player):
		return false
	var local := _local(index, player.position)
	var a: Dictionary = _airports[index]
	return absf(local.x) < float(a.width) * 0.5 + 12.0 and absf(local.z) < float(a.length) * 0.5 + 70.0 and local.y < 22.0

func _busy_reason(index: int) -> String:
	var owner: String = _runways[index].owner
	if owner == "":
		return "runway separation interval"
	for actor: Dictionary in actors:
		if actor.callsign == owner:
			return "%s · %s" % [owner, LABELS[actor.state]]
	return "runway occupied"

func _claim(actor: Dictionary, player: Object) -> bool:
	var airport: int = int(actor.airport)
	if _runway_busy(airport, actor.callsign, player):
		return false
	# A waiting user gets the next suitable slot before another AI departure.
	if _player_airport == airport and (_clearance == "hold" or (_emergency and _clearance in ["join_final", "unstable", "gear"])):
		return false
	_runways[airport].owner = actor.callsign
	return true

func _release(actor: Dictionary) -> void:
	var runway: Dictionary = _runways[int(actor.airport)]
	if runway.owner == actor.callsign:
		runway.owner = ""
		runway.cooldown = _clock + 6.0

func _set_state(actor: Dictionary, next: String) -> void:
	actor.state = next
	actor.age = 0.0
	actor.leg = 0

func _update_actor(actor: Dictionary, delta: float, player: Object) -> void:
	if bool(actor.get("collision_disabled",false)):return
	actor.age += delta
	var index: int = int(actor.airport)
	var a: Dictionary = _airports[index]
	var half := float(a.length) * 0.5
	var side := _circuit_sides[index]
	var local: Vector3 = _local(index, actor.position)
	var cruise := _cruise_speed(actor)
	var gear := float(actor.profile.gear_height) + 0.30
	match str(actor.state):
		"PARKED":
			actor.speed = 0.0
			if float(actor.age) > float(actor.wait):
				_set_state(actor, "TAXI_OUT")
		"TAXI_OUT":
			var target := Vector3(105, 0, 120) if int(actor.leg) == 0 else Vector3(64, 0, 120)
			if _move_ground(actor, target, 5.0, delta, player):
				if int(actor.leg) == 0:
					actor.leg = 1
				else:
					_set_state(actor, "HOLD_SHORT")
		"HOLD_SHORT":
			actor.speed = 0.0
			if _claim(actor, player):
				_set_state(actor, "LINE_UP")
		"LINE_UP":
			# The scenery has two perpendicular connectors, not a parallel taxiway.
			# Reserve the entire runway while backtracking to the green threshold.
			var target := Vector3(0, 0, 120) if int(actor.leg) == 0 else Vector3(0, 0, half - 75.0)
			if int(actor.leg) < 2:
				if _move_ground(actor, target, 6.5, delta, player):
					actor.leg += 1
			else:
				actor.speed = 0.0
				actor.heading = rotate_toward(float(actor.heading), float(a.heading), delta * 0.65)
				if absf(wrapf(float(actor.heading) - float(a.heading), -PI, PI)) < 0.03:
					_set_state(actor, "TAKEOFF")
		"TAKEOFF":
			if _player_on_runway(index, player):
				actor.speed = move_toward(float(actor.speed), 0.0, 12.0 * delta)
			else:
				actor.speed = move_toward(float(actor.speed), cruise, 3.2 * delta)
			actor.heading = float(a.heading)
			actor.position += Basis(Vector3.UP, float(a.heading)) * Vector3(0, 0, -float(actor.speed) * delta)
			actor.position.y = _terrain(actor.position) + gear
			if float(actor.speed) > float(actor.profile.stall_speed) * 1.22:
				_set_state(actor, "CLIMB")
		"CLIMB", "GO_AROUND":
			var target := Vector3(0, 210.0, -half - 800.0)
			if _fly(actor, target, cruise, 8.0, delta):
				_release(actor)
				_set_state(actor, "CROSSWIND")
			elif local.z < -half - 180.0 or local.y > 55.0:
				_release(actor)
		"CROSSWIND":
			if _fly(actor, Vector3(side * 240.0, 280, -half - 650.0), cruise, 9.0, delta):
				_set_state(actor, "DOWNWIND")
		"DOWNWIND":
			if _fly(actor, Vector3(side * 240.0, 240, half + 2350.0), cruise, 9.0, delta):
				_set_state(actor, "BASE")
		"BASE":
			if _fly(actor, Vector3(0, 150, half + 2200.0), cruise * 0.88, 9.0, delta):
				if _claim(actor, player):
					_set_state(actor, "APPROACH")
				else:
					_set_state(actor, "GO_AROUND")
		"APPROACH":
			if _player_on_runway(index, player) or _runways[index].owner != actor.callsign:
				_release(actor)
				_set_state(actor, "GO_AROUND")
			else:
				var from_threshold := maxf(local.z - half + 100.0, 0.0)
				var glide_height := gear + from_threshold * 0.060
				_fly(actor, Vector3(0, glide_height, half - 85.0), float(actor.profile.stall_speed) * 1.35, 7.0, delta, true)
				if local.z < half + 95.0:
					if local.y > 34.0 or absf(local.x) > float(a.width) * 0.45:
						_release(actor)
						_set_state(actor, "GO_AROUND")
					else:
						_set_state(actor, "LANDING")
		"LANDING":
			if _player_on_runway(index, player):
				_release(actor)
				_set_state(actor, "GO_AROUND")
			else:
				_fly(actor, Vector3(0, gear, half - 125.0), float(actor.profile.stall_speed) * 1.20, 3.0, delta, true)
				if local.y <= gear + 0.3 or local.z <= half - 125.0:
					actor.position.y = float(a.position.y) + gear
					_set_state(actor, "ROLLOUT")
		"ROLLOUT":
			actor.heading = float(a.heading)
			actor.speed = move_toward(float(actor.speed), 6.0, 2.4 * delta)
			actor.position += Basis(Vector3.UP, float(a.heading)) * Vector3(0, 0, -float(actor.speed) * delta)
			actor.position.y = _terrain(actor.position) + gear
			actor.pitch = move_toward(float(actor.pitch), 0.0, delta * 0.6)
			if _local(index, actor.position).z <= -120.0:
				actor.position = _ground_point(actor, Vector3(0, 0, -120))
				_set_state(actor, "TAXI_IN")
		"TAXI_IN":
			var target := Vector3(105, 0, -120) if int(actor.leg) == 0 else Vector3(105, 0, 78)
			if local.x > float(a.width) * 0.5 + 22.0:
				_release(actor)
			if _move_ground(actor, target, 5.0, delta, player):
				if int(actor.leg) == 0:
					actor.leg = 1
				else:
					_release(actor)
					actor.cycles += 1
					actor.wait = 25.0 + float(actor.slot) * 3.0
					_set_state(actor, "PARKED")

func _move_ground(actor: Dictionary, local_target: Vector3, speed: float, delta: float, player: Object) -> bool:
	var target := _ground_point(actor, local_target)
	var difference: Vector3 = target - Vector3(actor.position)
	difference.y = 0.0
	var distance := difference.length()
	# The two aircraft share a connector/apron, so yield to a nearby body.
	var blocked := is_instance_valid(player) and _flat_distance(actor.position, player.position) < 38.0 and absf(float(actor.position.y) - float(player.position.y)) < 12.0
	for other: Dictionary in actors:
		if other.callsign == actor.callsign or not other.state in GROUND_STATES:
			continue
		if _flat_distance(actor.position, other.position) < 32.0:
			var forward: Vector3 = difference.normalized()
			if (Vector3(other.position) - Vector3(actor.position)).dot(forward) > 0.0:
				blocked = true
	actor.speed = move_toward(float(actor.speed), 0.0 if blocked else speed, delta * 3.0)
	if blocked:
		return false
	if distance <= maxf(1.0, float(actor.speed) * delta):
		actor.position = target
		return true
	actor.heading = rotate_toward(float(actor.heading), atan2(-difference.x, -difference.z), delta * 0.9)
	actor.position += difference.normalized() * minf(distance, float(actor.speed) * delta)
	actor.position.y = _terrain(actor.position) + float(actor.profile.gear_height) + 0.3
	actor.pitch = 0.0
	actor.bank = 0.0
	return false

func _fly(actor: Dictionary, local_target: Vector3, desired_speed: float, climb_rate: float, delta: float, final_approach: bool = false) -> bool:
	var index: int = int(actor.airport)
	var target := _point(index, local_target)
	var difference: Vector3 = target - Vector3(actor.position)
	var horizontal := Vector2(difference.x, difference.z).length()
	var wanted_heading := atan2(-difference.x, -difference.z)
	if final_approach:
		# Progressive centerline interception avoids lateral teleporting.
		var local: Vector3 = _local(index, actor.position)
		wanted_heading = float(_airports[index].heading) + clampf(local.x * 0.006, -0.3, 0.3)
	var before: float = actor.heading
	actor.heading = rotate_toward(before, wanted_heading, delta * 0.55)
	actor.speed = move_toward(float(actor.speed), desired_speed, delta * 3.5)
	actor.position += Basis(Vector3.UP, float(actor.heading)) * Vector3(0, 0, -float(actor.speed) * delta)
	var desired_y := target.y
	# On circuits the terrain floor is sampled slightly ahead, too. Final
	# approach uses the world's protected runway corridor and a gear floor.
	var ground_margin := float(actor.profile.gear_height) + 0.30 if final_approach else 75.0
	var lookahead: Vector3 = actor.position + Basis(Vector3.UP, float(actor.heading)) * Vector3(0, 0, -float(actor.speed) * 7.0)
	desired_y = maxf(desired_y, maxf(_terrain(actor.position), _terrain(lookahead)) + ground_margin)
	var old_y: float = actor.position.y
	actor.position.y = move_toward(old_y, desired_y, climb_rate * delta)
	actor.position.y = maxf(actor.position.y, _terrain(actor.position) + (float(actor.profile.gear_height) + 0.3))
	actor.pitch = lerpf(float(actor.pitch), atan2(float(actor.position.y) - old_y, maxf(float(actor.speed) * delta, 0.1)), minf(1.0, delta * 3.0))
	var turn := wrapf(float(actor.heading) - before, -PI, PI) / maxf(delta, 0.001)
	actor.bank = lerpf(float(actor.bank), clampf(turn * 1.35, -0.4, 0.4), minf(1.0, delta * 3.0))
	return horizontal < (38.0 if actor.state == "BASE" else 85.0)

func _sync_visual(actor: Dictionary, delta: float) -> void:
	var node: Node3D = actor.node
	node.position = actor.position
	node.rotation = Vector3(actor.pitch, actor.heading, actor.bank)
	var gear: Node3D = node.get_node("LandingGear")
	gear.visible = actor.state in GROUND_STATES or actor.state in ["BASE", "APPROACH", "LANDING", "GO_AROUND"]

func _cruise_speed(actor: Dictionary) -> float:
	return maxf(48.0, float(actor.profile.stall_speed) * 1.65)

func _point(index: int, local: Vector3) -> Vector3:
	var a: Dictionary = _airports[index]
	return Vector3(a.position) + Basis(Vector3.UP, float(a.heading)) * local

func _local(index: int, position: Vector3) -> Vector3:
	var a: Dictionary = _airports[index]
	return Basis(Vector3.UP, float(a.heading)).inverse() * (position - Vector3(a.position))

func _ground_point(actor: Dictionary, local: Vector3) -> Vector3:
	var p := _point(int(actor.airport), local)
	p.y = _terrain(p) + float(actor.profile.gear_height) + 0.3
	return p

func _terrain(position: Vector3) -> float:
	return float(_world.height_at(position.x, position.z)) if is_instance_valid(_world) else 0.0

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _nearest_airport(position: Vector3) -> int:
	var nearest := -1
	var distance := INF
	for i: int in range(_airports.size()):
		var candidate := _flat_distance(position, _airports[i].position)
		if candidate < distance:
			distance = candidate
			nearest = i
	return nearest

func _heading_degrees(index: int) -> int:
	return int(round(fposmod(-rad_to_deg(float(_airports[index].heading)), 360.0))) % 360

func _choose_circuit_side(index: int) -> float:
	var best_side := -1.0
	var best_height := INF
	var half := float(_airports[index].length) * 0.5
	for side: float in [-1.0, 1.0]:
		var height := 0.0
		for step: int in range(17):
			var p := _point(index, Vector3(side * 240.0, 0, lerpf(-half - 650.0, half + 2350.0, float(step) / 16.0)))
			height = maxf(height, _terrain(p))
		if height < best_height:
			best_height = height
			best_side = side
	return best_side

func _make_visual(profile: Dictionary) -> Node3D:
	# Low-detail original aircraft: 2 surfaces and 3 nodes each. Vertex colors
	# keep fuselage, windows, livery, engines and nav lights in one draw call.
	var node := Node3D.new()
	var frame := MeshInstance3D.new()
	frame.name = "Airframe"
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var length := float(profile.length)
	var span := float(profile.wingspan)
	var body := length * 0.065
	var white := Color("e6e9de")
	var accent: Color = profile.color
	_add_box(vertices, normals, colors, Vector3(0, 0, length * 0.02), Vector3(body * 1.6, body * 1.7, length * 0.78), white)
	_add_box(vertices, normals, colors, Vector3(0, 0, -length * 0.40), Vector3(body * 1.1, body * 1.25, length * 0.13), accent)
	_add_box(vertices, normals, colors, Vector3(0, body * 0.50, -length * 0.30), Vector3(body * 1.63, body * 0.50, length * 0.14), Color("315a70"))
	_add_box(vertices, normals, colors, Vector3(0, body * 0.6, -length * 0.04), Vector3(span, 0.22, length * 0.16), white)
	_add_box(vertices, normals, colors, Vector3(0, body * 0.8, length * 0.35), Vector3(span * 0.34, 0.18, length * 0.10), accent)
	_add_box(vertices, normals, colors, Vector3(0, body * 1.55, length * 0.36), Vector3(0.22, body * 2.4, length * 0.16), accent)
	for side: float in [-1.0, 1.0]:
		_add_box(vertices, normals, colors, Vector3(side * span * 0.21, body * 0.28, -length * 0.07), Vector3(body * 0.65, body * 0.70, length * 0.25), accent)
		_add_box(vertices, normals, colors, Vector3(side * span * 0.21, body * 0.28, -length * 0.21), Vector3(0.10, span * 0.12, 0.12), Color("293741"))
		_add_box(vertices, normals, colors, Vector3(side * span * 0.49, body * 0.7, -length * 0.04), Vector3(0.30, 0.20, 0.40), Color("ee5853") if side < 0 else Color("69e5a3"))
	frame.mesh = _make_mesh(vertices, normals, colors)
	frame.material_override = _visual_material()
	node.add_child(frame)
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	var gear := MeshInstance3D.new()
	gear.name = "LandingGear"
	for position: Vector3 in [Vector3(-body, -float(profile.gear_height) + 0.28, length * 0.09), Vector3(body, -float(profile.gear_height) + 0.28, length * 0.09), Vector3(0, -float(profile.gear_height) + 0.28, -length * 0.26)]:
		_add_box(vertices, normals, colors, position, Vector3(0.38, 0.56, 0.65), Color("28363b"))
		_add_box(vertices, normals, colors, Vector3(position.x, (position.y - body * 0.4) * 0.5, position.z), Vector3(0.13, absf(position.y + body * 0.4), 0.13), Color("b2bebf"))
	gear.mesh = _make_mesh(vertices, normals, colors)
	gear.material_override = _visual_material()
	node.add_child(gear)
	return node

func _visual_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.roughness = 0.8
	return _material

func _make_mesh(vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _add_box(vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, center: Vector3, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	var corners: Array[Vector3] = [Vector3(-h.x,-h.y,-h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,h.y,-h.z),Vector3(-h.x,h.y,-h.z),Vector3(-h.x,-h.y,h.z),Vector3(h.x,-h.y,h.z),Vector3(h.x,h.y,h.z),Vector3(-h.x,h.y,h.z)]
	for face: Array in [[0,3,2,1],[5,6,7,4],[4,7,3,0],[1,2,6,5],[3,7,6,2],[4,0,1,5]]:
		var normal := (corners[face[1]] - corners[face[0]]).cross(corners[face[2]] - corners[face[0]]).normalized()
		for index: int in [face[0],face[2],face[1],face[0],face[3],face[2]]:
			vertices.append(corners[index] + center)
			normals.append(normal)
			colors.append(color)
