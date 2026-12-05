extends RefCounted
## Deterministic authored mission state machine. Input comes from the live simulation,
## never UI button presses. All distances, masses and times use SI units.
const Catalog = preload("res://missions/mission_catalog.gd")
var definitions: Array = []
var capabilities: Array = []
var region_id := 0
var mission: Dictionary = {}
var phase := "idle"
var stage_index := 0
var stage_seconds := 0.0
var elapsed := 0.0
var hold_seconds := 0.0
var comfort_penalty := 0.0
var reason := ""
var reward_claimed := false
var event_totals: Dictionary = {}
var seen_events: Dictionary = {}
var effects: Array = []
var completed: Dictionary = {}
var baselines: Dictionary = {}
var baseline_ready := false

func configure(airports: Array, region: int, supported: Array, mission_sites: Array = []) -> void:
	region_id = region
	capabilities = supported.duplicate()
	definitions = Catalog.build(airports, region, mission_sites)

func available_missions() -> Array:
	var result: Array = []
	for definition: Dictionary in definitions:
		var entry := definition.duplicate(true)
		var missing: Array = []
		for capability: String in entry.get("requires", []):
			if not capabilities.has(capability): missing.append(capability)
		if not str(entry.get("site_lock", "")).is_empty(): missing.append(str(entry.site_lock))
		entry["locked_reason"] = "需要功能：" + ", ".join(missing) if not missing.is_empty() else ""
		if not str(entry.get("region_lock", "")).is_empty(): entry["locked_reason"] = str(entry.region_lock)
		result.append(entry)
	return result

func start(id: String) -> bool:
	for entry: Dictionary in available_missions():
		if entry.id == id and str(entry.locked_reason).is_empty():
			mission = entry.duplicate(true)
			phase = "active"
			stage_index = 0
			stage_seconds = 0.0
			elapsed = 0.0
			hold_seconds = 0.0
			comfort_penalty = 0.0
			reason = ""
			reward_claimed = false
			event_totals.clear()
			baselines.clear()
			baseline_ready = false
			seen_events.clear()
			effects.clear()
			_enter_stage()
			return true
	return false

func abort() -> void:
	if phase == "active":
		phase = "aborted"
		reason = "任务已中止，可重新开始"
		effects.clear()

func retry() -> bool:
	return start(str(mission.get("id", "")))

func step(dt: float, snapshot: Dictionary, events: Array = [], paused := false) -> void:
	if phase != "active" or paused or dt <= 0.0 or not is_finite(dt): return
	if not baseline_ready:
		baselines["cargo_delivered_kg"] = float(snapshot.get("cargo_delivered_kg", 0.0))
		baselines["transferred_total_kg"] = float(snapshot.get("transferred_total_kg", 0.0))
		baseline_ready = true
	elapsed += dt
	stage_seconds += dt
	if bool(snapshot.get("target_crashed", false)) and (str(mission.get("id", "")).ends_with("_tanker") or str(mission.get("id", "")).ends_with("_identify")):
		_fail("目标飞机失去飞行能力，任务失败")
		return
	if bool(snapshot.get("crashed", false)):
		_fail("飞机失去安全飞行能力")
		return
	if elapsed > float(mission.get("time_limit_s", 3600.0)):
		_fail("任务时限已到")
		return
	if mission.get("comfort", false):
		var load := absf(float(snapshot.get("g_load", 1.0)) - 1.0)
		var bank := absf(float(snapshot.get("bank_rad", 0.0)))
		comfort_penalty += maxf(0.0, load - 0.3) * dt + maxf(0.0, bank - 0.65) * dt
	var stage: Dictionary = mission.stages[stage_index]
	# Only events observed during the current stage count. Duplicate delivery is safe.
	for event: Dictionary in events:
		var id := str(event.get("id", ""))
		if id.is_empty() or seen_events.has(id): continue
		if not str(stage.get("site_id", "")).is_empty() and str(event.get("site_id", "")) != str(stage.site_id): continue
		if seen_events.size() >= 4096:
			_fail("事件数量异常，任务已安全中止")
			return
		seen_events[id] = true
		var kind := str(event.get("type", ""))
		var amount := maxf(0.0, float(event.get("amount", 1.0)))
		if not is_finite(amount): continue
		event_totals[kind] = float(event_totals.get(kind, 0.0)) + amount
	if _matches(stage.get("conditions", []), snapshot): hold_seconds += dt
	else: hold_seconds = 0.0
	if hold_seconds + 0.000001 >= float(stage.get("hold_s", 0.1)):
		stage_index += 1
		stage_seconds = 0.0
		hold_seconds = 0.0
		event_totals.clear()
		if stage_index >= mission.stages.size():
			phase = "completed"
			reason = "任务完成"
			if not completed.has(mission.id):
				completed[mission.id] = true
				reward_claimed = true
				effects.append({"type":"reward", "mission_id":mission.id, "points":maxi(0, int(mission.get("reward", 100)) - int(comfort_penalty))})
		else: _enter_stage()

func _matches(conditions: Array, snapshot: Dictionary) -> bool:
	for condition: Dictionary in conditions:
		var key := str(condition.key)
		var actual: Variant
		if key.begins_with("event:"): actual = event_totals.get(key.trim_prefix("event:"), 0.0)
		elif key.begins_with("delta:"):
			var field := key.trim_prefix("delta:")
			if not snapshot.has(field): return false
			actual = float(snapshot[field]) - float(baselines.get(field, 0.0))
		elif snapshot.has(key): actual = snapshot[key]
		else: return false
		var wanted: Variant = condition.value
		match str(condition.get("op", "eq")):
			"eq":
				if actual != wanted: return false
			"ge":
				if not is_finite(float(actual)) or float(actual) < float(wanted): return false
			"le":
				if not is_finite(float(actual)) or float(actual) > float(wanted): return false
			_: return false
	return not conditions.is_empty()

func _enter_stage() -> void:
	for effect: Dictionary in mission.stages[stage_index].get("effects", []): effects.append(effect.duplicate(true))

func _fail(message: String) -> void:
	phase = "failed"
	reason = message
	effects.clear()

func drain_effects() -> Array:
	var result := effects.duplicate(true)
	effects.clear()
	return result

func status() -> Dictionary:
	var stage: Dictionary = mission.stages[stage_index] if phase == "active" else {}
	var display_objective := str(stage.get("text", reason))
	match phase:
		"failed": display_objective="任务失败："+reason
		"aborted": display_objective="任务已中止，可重新开始"
		"completed": display_objective="任务完成"
		"idle": display_objective="自由飞行"
	var airport_target: int = -1
	for condition: Dictionary in stage.get("conditions", []):
		if str(condition.key)=="airport_index" and str(condition.get("op", "eq"))=="eq": airport_target=int(condition.value)
	return {"id":mission.get("id", ""), "title":mission.get("title", "自由飞行"), "phase":phase, "stage":stage_index, "stage_count":mission.get("stages", []).size(),"airport_index":airport_target, "objective":display_objective, "elapsed_s":elapsed, "hold_s":hold_seconds, "required_hold_s":stage.get("hold_s", 0.0), "site_id":stage.get("site_id", ""), "site_position":stage.get("site_position", []), "comfort_penalty":comfort_penalty, "reason":reason}

func serialize() -> Dictionary:
	return {"version":1,"region_id":region_id,"id":mission.get("id", ""),"phase":phase,"stage":stage_index,"elapsed":elapsed,"stage_seconds":stage_seconds,"hold_seconds":hold_seconds,"comfort_penalty":comfort_penalty,"reason":reason,"reward_claimed":reward_claimed,"event_totals":event_totals.duplicate(true),"seen_events":seen_events.duplicate(true),"effects":effects.duplicate(true),"completed":completed.duplicate(true),"baselines":baselines.duplicate(true),"baseline_ready":baseline_ready}

func restore(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != 1 or int(data.get("region_id", -1)) != region_id: return false
	var id := str(data.get("id", ""))
	if id.is_empty(): return false
	var saved_phase := str(data.get("phase", ""))
	if not ["active", "completed", "failed", "aborted"].has(saved_phase): return false
	var selected: Dictionary = {}
	for entry: Dictionary in available_missions():
		if entry.id == id and str(entry.locked_reason).is_empty(): selected = entry
	if selected.is_empty(): return false
	var index := int(data.get("stage", -1))
	if index < 0 or index > selected.stages.size() or (saved_phase == "active" and index >= selected.stages.size()): return false
	for key: String in ["elapsed", "stage_seconds", "hold_seconds", "comfort_penalty"]:
		if not is_finite(float(data.get(key, -1.0))) or float(data.get(key, -1.0)) < 0.0: return false
	for key: String in ["event_totals", "seen_events", "completed", "baselines"]:
		if not data.get(key, {}) is Dictionary: return false
	if not data.get("effects", []) is Array: return false
	if data.get("seen_events", {}).size() > 4096: return false
	mission = selected.duplicate(true)
	phase = saved_phase
	stage_index = index
	elapsed = float(data.elapsed)
	stage_seconds = float(data.stage_seconds)
	hold_seconds = float(data.hold_seconds)
	comfort_penalty = float(data.comfort_penalty)
	reason = str(data.get("reason", ""))
	reward_claimed = bool(data.get("reward_claimed", false))
	event_totals = data.get("event_totals", {}).duplicate(true)
	seen_events = data.get("seen_events", {}).duplicate(true)
	effects = data.get("effects", []).duplicate(true)
	completed = data.get("completed", {}).duplicate(true)
	baselines = data.get("baselines", {}).duplicate(true)
	baseline_ready = bool(data.get("baseline_ready", false))
	return true
