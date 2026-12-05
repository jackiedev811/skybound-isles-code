extends "res://flight_model.gd"
## Shared aerodynamic airframe. Family propulsion and operating systems extend it.
var component_effects: Dictionary = {}
var operating_message := ""
func configure(data: Dictionary, spawn: Vector3, start_heading: float = 0.0) -> void:
	super.configure(data,spawn,start_heading)
	component_effects.clear()
	operating_message = ""
func apply_component_effects(effects: Dictionary) -> void:
	component_effects = effects.duplicate(true)
	super.apply_component_effects(effects)
func set_role_command(_command: String, _value: Variant = true) -> bool:
	operating_message = "This airframe does not support that action"
	return false
func telemetry() -> Dictionary:
	var data := super.telemetry()
	data.merge({"family":str(profile.get("family","propeller")),"backend":str(profile.get("backend","fixed_wing")),"operating_message":operating_message,"minimum_runway_m":float(profile.get("minimum_runway_m",0.0))})
	return data
func serialize_state() -> Dictionary:
	var data := super.serialize_state()
	data["component_effects"] = component_effects.duplicate(true)
	return data
func restore_state(data: Dictionary) -> bool:
	var effects: Variant = data.get("component_effects",{})
	if not effects is Dictionary: return false
	for key in effects:
		if not _finite_number(effects[key]): return false
	if not super.restore_state(data): return false
	apply_component_effects(effects)
	return true
