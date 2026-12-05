class_name FlightDamageState
extends RefCounted
## Authoritative, bounded component damage. No random rewards or scene-node ownership.
## Visual state and flight effects are derived from the same component health.
const MAX_COMPONENTS := 64
const MAX_EVENTS := 32
const MAX_DEBRIS := 12
const DEBRIS_LIFETIME := 7.0
const HIT_COOLDOWN := 0.18
var profile_id := ""
var components: Dictionary = {}
var debris: Array[Dictionary] = []
var fatal := false
var revision := 0
var sequence := 0
var clock := 0.0
var _events: Array[Dictionary] = []
var _cooldowns: Dictionary = {}
var _structural_children: Dictionary = {}

func configure(definition: Dictionary) -> void:
	profile_id = str(definition.get("id", "aircraft"))
	components.clear()
	debris.clear()
	_events.clear()
	_cooldowns.clear()
	_structural_children.clear()
	fatal = false
	revision = 0
	sequence = 0
	clock = 0.0
	var declared: Array = definition.get("collision_components", [])
	for spec: Dictionary in declared:
		var id := str(spec.get("id", ""))
		if id.is_empty() or components.has(id) or components.size() >= MAX_COMPONENTS:
			continue
		var group := _group_for(id) if id.begins_with("rotor_") or id == "tanker_boom" else str(spec.get("group", _group_for(id)))
		var limits := _limits_for(group, id)
		components[id] = {"group": group, "health": 1.0, "deformation": 0.0, "detached": false, "effect": "intact", "damage_speed": float(spec.get("damage_speed", limits.x)), "destroy_speed": maxf(float(spec.get("destroy_speed", limits.y)), limits.x + 1.0), "detachable": bool(spec.get("detachable", id != "fuselage" and not id.begins_with("engine_"))), "weight": maxf(0.01, float(spec.get("damage_weight", 1.0)))}
	if components.is_empty():
		# Legacy fallback is explicit. Catalog geometry should replace this in integrated play.
		var fallback: Array[Dictionary] = []
		for id in ["fuselage", "wing_left", "wing_right", "tail_horizontal", "tail_vertical", "gear_left", "gear_right", "gear_nose"]:
			fallback.append({"id": id, "group": _group_for(id)})
		for i in int(definition.get("engine_count", 2)):
			fallback.append({"id": "engine_%d" % i, "group": "engine"})
		var copy := definition.duplicate(true)
		copy["collision_components"] = fallback
		configure(copy)
		return
	var dependencies:Variant=definition.get("structural_dependencies",{})
	if dependencies is Dictionary:
		for parent:Variant in dependencies:
			if not components.has(str(parent)) or not dependencies[parent] is Array:continue
			var children:Array[String]=[]
			for child:Variant in dependencies[parent]:
				if components.has(str(child)) and str(child)!=str(parent) and not children.has(str(child)):children.append(str(child))
			_structural_children[str(parent)]=children

func _group_for(id: String) -> String:
	if id.begins_with("wing_"): return "wing"
	if id.begins_with("engine_"): return "engine"
	if id.begins_with("gear_"): return "gear"
	if id.begins_with("rotor_"): return "rotor"
	if id.begins_with("tail_"): return "control"
	if id == "tanker_boom": return "equipment"
	return "fuselage"

func _limits_for(group: String, id: String) -> Vector2:
	if group == "gear": return Vector2(5.5, 13.0)
	if group == "rotor": return Vector2(0.8, 8.0)
	if group == "wing": return Vector2(2.0, 19.0)
	if group == "engine": return Vector2(2.5, 21.0)
	if group == "control": return Vector2(1.5, 15.0)
	if id == "tanker_boom": return Vector2(0.8, 8.0)
	return Vector2(2.0, 30.0)

func tick(dt: float) -> void:
	if not is_finite(dt) or dt <= 0.0: return
	var elapsed := minf(dt, 2.0)
	clock += elapsed
	for i in range(debris.size() - 1, -1, -1):
		var part: Dictionary = debris[i]
		part.age = float(part.age) + elapsed
		if float(part.age) >= float(part.lifetime):
			debris.remove_at(i)
			continue
		part.velocity += Vector3.DOWN * 9.80665 * elapsed
		part.position += Vector3(part.velocity) * elapsed
		part.spin += Vector3(part.angular_velocity) * elapsed
	for key: String in _cooldowns.keys():
		if clock - float(_cooldowns[key]) > HIT_COOLDOWN * 2.0:
			_cooldowns.erase(key)

func apply_contact(contact: Dictionary, context: Dictionary = {}) -> Dictionary:
	var id := str(contact.get("component", ""))
	if not components.has(id): return {}
	var state: Dictionary = components[id]
	if bool(state.detached): return {}
	var normal_speed := maxf(0.0, float(contact.get("normal_speed", 0.0)))
	var tangent_speed := maxf(0.0, float(contact.get("tangent_speed", 0.0)))
	if not is_finite(normal_speed) or not is_finite(tangent_speed): return {}
	var support := bool(contact.get("support", false))
	# A normal wheel landing is not a fuselage impact. Suspension owns its motion.
	if support and normal_speed < float(state.damage_speed): return {}
	var equivalent_speed := normal_speed
	if not support:
		equivalent_speed = sqrt(normal_speed * normal_speed + pow(minf(20.0, tangent_speed * 0.10), 2.0))
	if str(state.group) == "rotor":
		var rpm := clampf(float(context.get("rotor_rpm_fraction", 0.0)), 0.0, 1.5)
		equivalent_speed = maxf(equivalent_speed, rpm * 22.0)
	var excess := maxf(0.0, equivalent_speed - float(state.damage_speed))
	if excess <= 0.0: return {}
	var key := id + "|" + str(contact.get("target_id", "terrain"))
	if _cooldowns.has(key) and clock - float(_cooldowns[key]) < HIT_COOLDOWN: return {}
	if _cooldowns.size() >= 128: _cooldowns.erase(_cooldowns.keys()[0])
	_cooldowns[key] = clock
	var material := str(contact.get("material", "solid"))
	var resistance := 0.22 if material == "foliage" else 0.60 if material in ["wood", "vegetation"] else 0.35 if material == "soil" else 1.0
	var ratio := excess / maxf(1.0, float(state.destroy_speed) - float(state.damage_speed))
	var loss := clampf(ratio * ratio * resistance, 0.0, 1.0)
	if loss <= 0.0001: return {}
	var previous := float(state.health)
	state.health = maxf(0.0, previous - loss)
	state.deformation = maxf(float(state.deformation), clampf((1.0 - float(state.health)) * 1.25, 0.0, 1.0))
	state.effect = "smoke" if str(state.group) == "engine" and float(state.health) < 0.55 else "buckled" if float(state.health) < 0.55 else "scraped"
	var detached := bool(state.detachable) and float(state.health) <= 0.12
	if detached:
		state.detached = true
		state.health = 0.0
		state.effect = "detached"
	fatal = fatal or (id == "fuselage" and float(state.health) <= 0.03)
	revision += 1
	sequence += 1
	var event := {"id": sequence, "kind": "detach" if detached else "impact", "component": id, "target_id": str(contact.get("target_id", "terrain")), "target_kind": str(contact.get("target_kind", "terrain")), "health_before": previous, "health_after": float(state.health), "deformation": float(state.deformation), "detached": detached, "normal_speed": normal_speed, "equivalent_speed": equivalent_speed, "normal": contact.get("normal", Vector3.UP), "point": contact.get("point", Vector3.ZERO), "impulse_ns": maxf(0.0, float(contact.get("impulse_ns", 0.0))), "time": clock}
	if _events.size() >= MAX_EVENTS: _events.pop_front()
	_events.append(event)
	if detached:
		if debris.size() >= MAX_DEBRIS: debris.pop_front()
		var velocity: Vector3 = context.get("velocity", Vector3.ZERO)
		var normal: Vector3 = contact.get("normal", Vector3.UP)
		debris.append({"id": sequence, "component": id, "position": contact.get("point", Vector3.ZERO), "velocity": velocity + normal * minf(8.0, normal_speed * 0.12), "spin": Vector3.ZERO, "angular_velocity": Vector3(0.7, -0.5, 1.1) * (1.0 if sequence % 2 == 0 else -1.0), "age": 0.0, "lifetime": DEBRIS_LIFETIME})
		_detach_dependents(id,contact,context)
	return event.duplicate(true)

func _detach_dependents(parent:String,contact:Dictionary,context:Dictionary)->void:
	var queue:Array[String]=[parent]
	var visited:Dictionary={}
	while not queue.is_empty() and visited.size()<MAX_COMPONENTS:
		var current:String=queue.pop_front()
		if visited.has(current):continue
		visited[current]=true
		for child:String in _structural_children.get(current,[]):
			queue.append(child)
			var state:Dictionary=components[child]
			if state.detached:continue
			var before:float=state.health
			state.detached=true;state.health=0.0;state.deformation=1.0;state.effect="detached"
			revision+=1;sequence+=1
			if _events.size()>=MAX_EVENTS:_events.pop_front()
			_events.append({"id":sequence,"kind":"detach","component":child,"parent_component":current,"cause":"structural_dependency","target_id":str(contact.get("target_id","terrain")),"health_before":before,"health_after":0.0,"deformation":1.0,"detached":true,"point":contact.get("point",Vector3.ZERO),"impulse_ns":0.0,"time":clock})
			if debris.size()>=MAX_DEBRIS:debris.pop_front()
			debris.append({"id":sequence,"component":child,"position":contact.get("point",Vector3.ZERO),"velocity":context.get("velocity",Vector3.ZERO),"spin":Vector3.ZERO,"angular_velocity":Vector3(.4,-.3,.8),"age":0.0,"lifetime":DEBRIS_LIFETIME})

func inject_failure(component_or_group:String,severity:float,backend:Object=null)->Array[Dictionary]:
	# One authoritative subtraction, then one backend application. Never also call
	# a generic engine multiplier for the same fault, or its power loss would square.
	var amount:=clampf(severity,0.0,1.0) if is_finite(severity) else 0.0
	var generated:Array[Dictionary]=[]
	if amount<=0.0:return generated
	for id:String in components:
		var state:Dictionary=components[id]
		if id!=component_or_group and str(state.group)!=component_or_group:continue
		if bool(state.detached):continue
		var previous:=float(state.health)
		state.health=maxf(0.0,previous-amount)
		if float(state.health)==previous:continue
		state.deformation=maxf(float(state.deformation),(1.0-float(state.health))*.65)
		state.effect="smoke" if str(state.group)=="engine" and float(state.health)<.55 else "buckled" if float(state.health)<.55 else "scraped"
		fatal=fatal or (id=="fuselage" and float(state.health)<=.03)
		revision+=1;sequence+=1
		var event:Dictionary={"id":sequence,"kind":"failure","component":id,"target_id":"system_failure","health_before":previous,"health_after":float(state.health),"deformation":float(state.deformation),"detached":false,"impulse_ns":0.0,"time":clock}
		if _events.size()>=MAX_EVENTS:_events.pop_front()
		_events.append(event);generated.append(event.duplicate(true))
	if backend!=null:apply_to_backend(backend)
	return generated

func limit_group_health(group:String,remaining:float)->void:
	# Native stress sets a ceiling on the aggregate. Proportional reduction keeps
	# an already damaged/detached side from being healed or losing health twice.
	var aggregate:=float(effects().get(group,1.0))
	var target:=clampf(remaining,0.0,aggregate)
	if aggregate<=0.0 or target>=aggregate:return
	var ratio:=target/aggregate
	for id:String in components:
		if str(components[id].group)==group:
			var loss:=float(components[id].health)*(1.0-ratio)
			if loss>0.0:inject_failure(id,loss)

func visual_states() -> Dictionary:
	var result := {}
	for id: String in components:
		var state: Dictionary = components[id]
		result[id] = {"health": float(state.health), "deformation": float(state.deformation), "detached": bool(state.detached), "effect": str(state.effect)}
	return result

func effects() -> Dictionary:
	var result := {}
	var sums := {"engine": 0.0, "wing": 0.0, "gear": 0.0, "control": 0.0}
	var weights := sums.duplicate()
	var extra_drag := 0.0
	for id: String in components:
		var state: Dictionary = components[id]
		var health := 0.0 if bool(state.detached) else float(state.health)
		result[id] = health
		var group := str(state.group)
		if sums.has(group):
			sums[group] += health * float(state.weight)
			weights[group] += float(state.weight)
		if group not in ["gear", "rotor"]:
			extra_drag += (1.0 - health) * (0.065 if group == "wing" else 0.030 if group == "fuselage" else 0.015)
	for group: String in sums:
		result[group] = float(sums[group]) / float(weights[group]) if float(weights[group]) > 0.0 else 1.0
	result.extra_drag = minf(0.50, extra_drag)
	return result

func apply_to_backend(backend: Object) -> void:
	var values := effects()
	if backend.has_method("apply_component_effects"):
		backend.apply_component_effects(values)
		return
	# Compatibility only. New family backends should consume the exact component map.
	var health: Dictionary = backend.get("component_health")
	for key in ["wing", "gear", "control"]:
		if health.has(key): health[key] = minf(float(health[key]), float(values[key]))
	var engines: Array = backend.get("engine_health")
	for i in engines.size():
		engines[i] = minf(float(engines[i]), float(values.get("engine_%d" % i, 1.0)))

func drain_events() -> Array[Dictionary]:
	var result := _events.duplicate(true)
	_events.clear()
	return result

func repair_all(backend: Object = null) -> void:
	for id: String in components:
		components[id].health = 1.0
		components[id].deformation = 0.0
		components[id].detached = false
		components[id].effect = "intact"
	debris.clear()
	_events.clear()
	_cooldowns.clear()
	fatal = false
	revision += 1
	if backend != null:
		var health:Dictionary=backend.get("component_health")
		for key:String in health:health[key]=1.0
		var engines:Array=backend.get("engine_health")
		engines.fill(1.0)
		apply_to_backend(backend)

func serialize_state() -> Dictionary:
	var pieces: Array[Dictionary] = []
	for part: Dictionary in debris:
		var copy := part.duplicate(true)
		for key in ["position", "velocity", "spin", "angular_velocity"]:
			var v: Vector3 = copy[key]
			copy[key] = [v.x, v.y, v.z]
		pieces.append(copy)
	return {"version": 1, "profile_id": profile_id, "components": visual_states(), "debris": pieces, "fatal": fatal, "revision": revision, "sequence": sequence, "clock": clock, "cooldowns": _cooldowns.duplicate()}

func restore_state(data: Dictionary) -> bool:
	if data.get("version") != 1 or str(data.get("profile_id", "")) != profile_id: return false
	if not data.get("components") is Dictionary or not data.get("debris") is Array: return false
	var states: Dictionary = data.components
	if states.size() != components.size() or data.debris.size() > MAX_DEBRIS: return false
	for id: String in components:
		if not states.get(id) is Dictionary: return false
		var state: Dictionary = states[id]
		for key in ["health", "deformation"]:
			if not _number(state.get(key)) or float(state[key]) < 0.0 or float(state[key]) > 1.0: return false
		if not state.get("detached") is bool or not state.get("effect") is String: return false
		if str(state.effect) not in ["intact","scraped","buckled","smoke","detached"]:return false
		if bool(state.detached) and float(state.health) != 0.0: return false
	for parent:String in _structural_children:
		if bool(states[parent].detached):
			for child:String in _structural_children[parent]:
				if not bool(states[child].detached):return false
	for key in ["revision", "sequence", "clock"]:
		if not _number(data.get(key)) or float(data[key]) < 0.0 or float(data[key]) > 1e12: return false
	if not data.get("fatal") is bool or not data.get("cooldowns") is Dictionary or data.cooldowns.size() > 128: return false
	for key: Variant in data.cooldowns:
		if not key is String or not _number(data.cooldowns[key]): return false
	var restored: Array[Dictionary] = []
	var ids := {}
	for source: Variant in data.debris:
		if not source is Dictionary: return false
		var part: Dictionary = source.duplicate(true)
		if not _number(part.get("id")) or int(part.id) < 1 or int(part.id) > int(data.sequence) or ids.has(int(part.id)): return false
		ids[int(part.id)] = true
		if not components.has(str(part.get("component", ""))): return false
		if not bool(states[str(part.component)].detached): return false
		for key in ["age", "lifetime"]:
			if not _number(part.get(key)): return false
		if float(part.age) < 0 or float(part.lifetime) <= 0 or float(part.lifetime) > DEBRIS_LIFETIME or float(part.age) >= float(part.lifetime): return false
		for key in ["position", "velocity", "spin", "angular_velocity"]:
			var a: Variant = part.get(key)
			if not a is Array or a.size() != 3: return false
			for v: Variant in a:
				if not _number(v) or absf(float(v)) > 1e7: return false
			part[key] = Vector3(float(a[0]),float(a[1]),float(a[2]))
		restored.append(part)
	# Atomic mutation only after all fields have been validated.
	for id: String in components:
		for key in ["health", "deformation", "detached", "effect"]: components[id][key] = states[id][key]
	debris = restored
	fatal = bool(data.fatal)
	revision = int(data.revision)
	sequence = int(data.sequence)
	clock = float(data.clock)
	_cooldowns = data.cooldowns.duplicate()
	_events.clear() # Restore state, never replay impact/debris/reward spawn events.
	return true

func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
