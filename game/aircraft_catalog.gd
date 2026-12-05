class_name AircraftCatalog
extends RefCounted
## Stable IDs are save identities. Legacy indices 0..11 are deliberately preserved.
const LegacyAircraft = preload("res://aircraft.gd")
const Independent = preload("res://independent_airframes.gd")
const Frames = preload("res://aircraft_frames.gd")
const References = preload("res://aircraft_references.gd")
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")

static func profiles() -> Array[Dictionary]:
	var result: Array[Dictionary] = LegacyAircraft.profiles()
	for p in result:
		p["engine_count"] = 4 if str(p.get("base_id",p.id)) in ["atlas","mammoth"] else 2
		p["family"] = "propeller"
		p["backend"] = "legacy_propeller"
		p["control_schema"] = "fixed_wing"
		p["capabilities"] = ["cargo", "ramp", "cabin", "flaps", "gear", "autopilot"]
		if p.vtol: p.capabilities.append("nacelle_transition")
		p["minimum_runway_m"] = 420.0 if p.id.begins_with("kestrel") else 1100.0
		p["collision_components"] = component_shapes(p)
	var new_families: Array[Dictionary] = [
		{"id":"osprey_h6", "name":"Osprey H6", "class":"UTILITY HELICOPTER", "description":"Four-blade main rotor, anti-torque tail rotor, cyclic and collective. A governed rotorcraft for confined-area lift.", "family":"helicopter", "backend":"rotorcraft", "control_schema":"rotorcraft", "color":Color("e6a144"), "length":12.8, "wingspan":12.0, "fuselage_radius":1.02, "mass":2550.0, "cargo":700.0, "max_speed":72.0, "stall_speed":0.0, "thrust":12.0, "pitch_rate":0.7, "roll_rate":0.85, "yaw_rate":0.55, "gear_height":1.70, "gear_track":1.25, "gear_main_z":0.8, "gear_nose_z":-1.4, "engine_count":1, "fuel_capacity_kg":430.0, "fuel_endurance_s":6900.0, "rotor_radius":6.0, "rotor_rpm_design":390.0, "ground_compliance_m":0.025, "rotor_inertia":1750.0, "shaft_power_w":650000.0, "limit_load":3.0, "wing_area":1.0, "cl_max":1.0, "floatplane":false, "vtol":false, "minimum_runway_m":0.0, "capabilities":["cargo","cabin","rotor","collective","cyclic","pedals","hover_hold","autopilot"]},
		{"id":"tempest_f7", "name":"Tempest F7", "class":"SINGLE-SEAT FIGHTER", "description":"Original swept-delta jet. Fast roll response, afterburner, fuel-hungry acceleration and a 7.5g structural envelope.", "family":"fighter", "backend":"jet", "control_schema":"fixed_wing", "color":Color("8b9cac"), "length":15.1, "wingspan":10.4, "fuselage_radius":0.82, "mass":8600.0, "cargo":0.0, "max_speed":335.0, "stall_speed":56.0, "thrust":9.0, "pitch_rate":1.1, "roll_rate":2.4, "yaw_rate":0.6, "gear_height":1.85, "gear_track":1.65, "gear_main_z":0.45, "gear_nose_z":-3.8, "engine_count":1, "fuel_capacity_kg":2400.0, "fuel_endurance_s":3800.0, "dry_thrust_n":61000.0, "afterburner_thrust_n":92000.0, "jet_spool_up_s":2.5, "jet_spool_down_s":1.4, "limit_load":7.5, "cl_max":1.3, "cd0":0.021, "cm_elevator":0.35, "cl_aileron":0.14, "floatplane":false, "vtol":false, "minimum_runway_m":1400.0, "capabilities":["gear","flaps","autopilot","afterburner","intercept"]},
		{"id":"nomad_c92", "name":"Nomad C92", "class":"TACTICAL TRANSPORT", "description":"Twin turboprop, high straight wing, tall T-tail and a wide rear loading ramp. Cargo mass alters takeoff and approach performance.", "family":"transport", "backend":"transport", "control_schema":"fixed_wing", "color":Color("b8be9c"), "length":24.0, "wingspan":28.0, "fuselage_radius":1.68, "mass":15800.0, "cargo":7800.0, "max_speed":148.0, "stall_speed":37.0, "thrust":7.8, "pitch_rate":0.5, "roll_rate":0.65, "yaw_rate":0.32, "gear_height":2.4, "gear_track":2.5, "gear_main_z":1.0, "gear_nose_z":-6.0, "engine_count":2, "fuel_capacity_kg":3200.0, "fuel_endurance_s":9000.0, "limit_load":3.2, "cl_max":2.0, "cd0":0.036, "floatplane":false, "vtol":false, "minimum_runway_m":1200.0, "capabilities":["cargo","ramp","airdrop","cabin","gear","flaps","autopilot"]},
		{"id":"aster_k80", "name":"Aster K80", "class":"AERIAL REFUELING TANKER", "description":"Long-range twin jet with an actuated flying boom and separate transferable fuel. Stable formation and contact geometry govern transfer.", "family":"tanker", "backend":"tanker", "control_schema":"fixed_wing", "color":Color("a0adb3"), "length":34.0, "wingspan":33.5, "fuselage_radius":1.9, "mass":29000.0, "cargo":0.0, "max_speed":235.0, "stall_speed":55.0, "thrust":5.5, "pitch_rate":0.4, "roll_rate":0.48, "yaw_rate":0.22, "gear_height":3.0, "gear_track":3.3, "gear_main_z":1.6, "gear_nose_z":-9.0, "engine_count":2, "fuel_capacity_kg":7000.0, "transfer_capacity_kg":9500.0, "transfer_rate_kg_s":22.0, "fuel_endurance_s":13000.0, "dry_thrust_n":145000.0, "jet_spool_up_s":5.5, "jet_spool_down_s":3.0, "limit_load":2.5, "cl_max":1.6, "cd0":0.025, "floatplane":false, "vtol":false, "minimum_runway_m":2400.0, "capabilities":["cabin","gear","flaps","autopilot","tanker","transfer_boom"]},
		{"id":"aurora_j90", "name":"Aurora J90", "class":"REGIONAL AIRLINER", "description":"Twin turbofan civil jet, swept low wing and an 80-seat cabin. Passenger weight, operating phases and smooth handling matter.", "family":"airliner", "backend":"airliner", "control_schema":"fixed_wing", "color":Color("59c5d1"), "length":29.8, "wingspan":27.2, "fuselage_radius":1.72, "mass":22400.0, "cargo":1800.0, "passenger_capacity":80, "passenger_mass_kg":90.0, "max_speed":230.0, "stall_speed":49.0, "thrust":5.0, "pitch_rate":0.45, "roll_rate":0.54, "yaw_rate":0.25, "gear_height":2.7, "gear_track":2.7, "gear_main_z":1.15, "gear_nose_z":-8.0, "engine_count":2, "fuel_capacity_kg":5100.0, "fuel_endurance_s":11500.0, "dry_thrust_n":115000.0, "jet_spool_up_s":4.8, "jet_spool_down_s":2.8, "limit_load":2.5, "cl_max":1.7, "cd0":0.024, "floatplane":false, "vtol":false, "minimum_runway_m":2000.0, "capabilities":["cargo","cabin","passengers","gear","flaps","autopilot","comfort"]}
	]
	for p in new_families:
		if p.id=="tempest_f7":
			p["refuel_receiver"]={"connector":"boom","position":Vector3(0,float(p.fuselage_radius)*0.8+0.025,0.0),"capture_radius_m":0.65,"max_flow_kg_s":25.0}
			p.capabilities.append("air_refuel_receiver")
		p["geometry_version"] = 1
		p["collision_components"] = component_shapes(p)
		result.append(p)
	for p in result:
		var helicopter := str(p.family)=="helicopter"
		p["control_schema"]={"power_label":"COLLECTIVE" if helicopter else "THROTTLE","has_flaps":not helicopter,"retractable_gear":not helicopter,"has_cabin":"cabin" in p.capabilities,"supports_autopilot":true,"supported_role_commands":role_commands(str(p.family)),"axes":"cyclic/pedals" if helicopter else "aileron/elevator/rudder"}
	for i in result.size():
		result[i]=References.apply_active(result[i])
		result[i]["structural_dependencies"]=structural_dependencies(result[i])
	for raw:Dictionary in Independent.profiles(result):
		var p:Dictionary=References.candidate_profile(raw)
		if p.has("candidate_error"):p=References.contract_failure(raw,str(p.candidate_error)) if Portable152.is_candidate_mode() else raw
		p=References.apply_active(p)
		p.structural_dependencies=structural_dependencies(p)
		result.append(p)
	return result

static func by_id(id: String) -> Dictionary:
	for p in profiles():
		if p.id == id: return p
	return {}

static func profile_error152(profile:Dictionary)->String:
	if profile.has("portable_contract_error"):return str(profile.portable_contract_error) if not str(profile.portable_contract_error).is_empty() else "portable_contract_error"
	if not Portable152.is_candidate_mode():return ""
	var startup_error:String=Portable152.startup_error()
	if not startup_error.is_empty():return startup_error
	if profile.has("candidate_error"):return str(profile.candidate_error)
	var slot:Dictionary=References.for_slot(str(profile.get("id","")))
	if slot.is_empty():return "portable_slot_missing"
	var path:String=str(profile.get("reference_builder_path",""))
	if path.is_empty() or path!=References.builder_path(slot):return "portable_builder_mismatch"
	if str(profile.get("reference_id",""))!=str(slot.get("reference_id","")):return "portable_reference_mismatch"
	if str(profile.get("geometry_status",""))!="reference_modeled":return "portable_profile_not_accepted"
	return References.activation_error(slot)

static func construction_error152(profile:Dictionary,actor:Node3D)->String:
	if not Portable152.is_candidate_mode():return ""
	if not is_instance_valid(actor) or actor.is_queued_for_deletion():return "portable_actor_missing"
	var expected_path:String=str(profile.get("reference_builder_path",""))
	var actor_script:Script=actor.get_script() as Script
	if actor_script==null or actor_script.resource_path!=expected_path:return "portable_actor_builder_mismatch"
	var states:Dictionary={
		"res://aircraft_visuals/real_turboprop_aircraft.gd":"source082",
		"res://aircraft_visuals/real_cargo_aircraft.gd":"source084",
		"res://aircraft_visuals/c130_refinement.gd":"source084",
		"res://aircraft_visuals/c27j_aircraft.gd":"source084",
		"res://aircraft_visuals/real_fighter_aircraft.gd":"source078",
		"res://aircraft_visuals/f35a_aircraft.gd":"source078",
		"res://aircraft_visuals/f22a_aircraft.gd":"source080",
		"res://aircraft_visuals/su27s_aircraft.gd":"source080",
		"res://aircraft_visuals/rafale_c_aircraft.gd":"source080",
		"res://aircraft_visuals/real_tanker_aircraft.gd":"source086",
		"res://aircraft_visuals/e175_aircraft.gd":"source086",
		"res://aircraft_visuals/a320_cockpit_candidate.gd":"source086",
		"res://aircraft_visuals/b7478_aircraft.gd":"source086",
		"res://aircraft_visuals/pc12_ngx_aircraft.gd":"source076",
		"res://aircraft_visuals/ch47f_aircraft.gd":"source108",
		"res://aircraft_visuals/v22_aircraft.gd":"source123",
		"res://aircraft_visuals/real_rotorcraft_aircraft.gd":"source135",
		"res://aircraft_visuals/uh60m_aircraft.gd":"source150"}
	if expected_path=="res://aircraft_visuals/c172s_aircraft.gd":
		var manifest:Variant=actor.get("_master_manifest")
		var materials:Variant=actor.get("_source_materials")
		if not manifest is Dictionary or str(manifest.get("schema",""))!="c172_master_runtime.v1":return "portable_c172_manifest"
		var recipes:Variant=manifest.get("materials",{})
		if not recipes is Dictionary or not materials is Dictionary or materials.is_empty() or materials.size()!=recipes.size():return "portable_c172_materials"
	else:
		if not states.has(expected_path):return "portable_construction_state_unknown"
		var ready_name:String=str(states[expected_path])+"_ready"
		var error_name:String=str(states[expected_path])+"_error"
		var has_ready:bool=false
		var has_error:bool=false
		for property:Dictionary in actor.get_property_list():
			if str(property.name)==ready_name and int(property.type)==TYPE_BOOL:has_ready=true
			if str(property.name)==error_name and int(property.type)==TYPE_STRING:has_error=true
		if not has_ready or not has_error:return "portable_construction_state_missing"
		var error:String=str(actor.get(error_name))
		if not error.is_empty():return error
		if not bool(actor.get(ready_name)):return "portable_construction_not_ready:"+ready_name
	if actor.get_child_count()==0:return "portable_construction_empty"
	return ""

static func create_aircraft(profile: Dictionary) -> Node3D:
	var error:String=profile_error152(profile)
	if not error.is_empty():
		push_error("Portable aircraft rejected: "+error)
		return null
	if Portable152.is_candidate_mode():
		var builder:Script=load(str(profile.reference_builder_path)) as Script
		if builder==null or not builder.can_instantiate():
			push_error("Portable aircraft rejected: builder_not_instantiable")
			return null
		var actor:Variant=builder.new()
		if not actor is Node3D:
			if actor is Node:actor.free()
			push_error("Portable aircraft rejected: builder_type_mismatch")
			return null
		return actor
	if profile.has("reference_builder_path") and str(profile.get("geometry_status","")) in ["review_pending","reference_modeled"]:
		var path:String=str(profile.reference_builder_path)
		var slot:Dictionary=References.for_slot(str(profile.id))
		if path==References.builder_path(slot) and ResourceLoader.exists(path):return load(path).new()
	if str(profile.get("family","propeller")) == "propeller": return LegacyAircraft.new()
	return load("res://family_aircraft.gd").new()

static func component_shapes(p: Dictionary) -> Array[Dictionary]:
	if str(p.get("family","propeller"))!="propeller": return _family_components(p)
	var l := float(p.length)
	var s := float(p.wingspan)
	var r := float(p.get("fuselage_radius",l*0.05))
	var h := float(p.gear_height)
	var rotor := str(p.get("family","")) == "helicopter"
	var pieces: Array[Dictionary] = [
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-l*0.30),"b":Vector3(0,0,l*(0.08 if rotor else 0.29)),"radius":r*0.88},
		{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,r*0.2,l*0.36),"b":Vector3(0,r*2.4,l*0.42),"radius":r*0.24},
		{"id":"gear_left","group":"gear","shape":"sphere","center":Vector3(-float(p.get("gear_track",r)), -h+0.28,float(p.get("gear_main_z",l*0.07))),"radius":0.28},
		{"id":"gear_right","group":"gear","shape":"sphere","center":Vector3(float(p.get("gear_track",r)), -h+0.28,float(p.get("gear_main_z",l*0.07))),"radius":0.28},
		{"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-h+0.24,float(p.get("gear_nose_z",-l*0.3))),"radius":0.24}
	]
	if rotor:
		pieces.append({"id":"rotor_main","group":"rotor_main","shape":"capsule","a":Vector3(-s*0.49,r*1.68,-l*0.06),"b":Vector3(s*0.49,r*1.68,-l*0.06),"radius":0.14})
		pieces.append({"id":"rotor_tail","group":"rotor_tail","shape":"sphere","center":Vector3(-0.35,r*0.95,l*0.44),"radius":0.85})
	else:
		for side in [-1.0,1.0]:
			var y := r*0.85 if str(p.get("family","")) in ["propeller","transport"] else -r*0.30
			pieces.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*r,y,0),"b":Vector3(side*s*0.46,y+0.3,l*(0.07 if str(p.get("family","")) != "transport" else 0.0)),"radius":maxf(0.2,l*0.028)})
		pieces.append({"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-s*0.16,r,l*0.36),"b":Vector3(s*0.16,r,l*0.36),"radius":l*0.027})
	for i in int(p.get("engine_count",2)):
		var side := -1.0 if i<int(p.get("engine_count",2))/2 else 1.0
		var slot := i%maxi(1,int(p.get("engine_count",2))/2)
		var x := side*s*(0.39 if bool(p.get("vtol",false)) else 0.178+float(slot)*0.171)
		pieces.append({"id":"engine_%d"%i,"group":"engine","shape":"sphere","center":Vector3(x,r*0.61,-l*0.10+absf(x)*0.055),"radius":r*0.55})
	if str(p.get("family","")) == "tanker":
		pieces.append({"id":"tanker_boom","group":"tanker_boom","shape":"capsule","a":Vector3(0,-r*0.8,l*0.30),"b":Vector3(0,-r*2.6,l*0.61),"radius":0.22})
	return pieces

static func role_commands(family:String)->Array[String]:
	match family:
		"helicopter":return ["collective","hover_hold"]
		"transport":return ["ramp","load_payload","airdrop"]
		"tanker":return ["transfer_boom","refuel_connect","refuel_disconnect"]
		"airliner":return ["board_passengers","unload_passengers"]
	return []

static func _family_components(p:Dictionary)->Array[Dictionary]:
	var l:=float(p.length);var s:=float(p.wingspan);var r:=float(p.fuselage_radius);var h:=float(p.gear_height);var family:=str(p.family)
	var pieces:Array[Dictionary]=[]
	pieces.append(_capsule("fuselage","fuselage",Vector3(0,0,-l*0.28),Vector3(0,0,l*(0.07 if family=="helicopter" else 0.27)),r*0.87))
	pieces.append(_capsule("fuselage","fuselage",Vector3(0,-r*0.1,-l*(0.32 if family=="helicopter" else 0.40)),Vector3(0,-r*0.12,-l*(0.38 if family=="helicopter" else 0.48)),r*0.23))
	if family=="helicopter":
		pieces.append(_capsule("rotor_main","rotor_main",Vector3(-s*0.49,r*1.68,-l*0.06),Vector3(s*0.49,r*1.68,-l*0.06),0.15))
		pieces.append(_capsule("rotor_main","rotor_main",Vector3(0,r*1.68,-l*0.06-s*0.49),Vector3(0,r*1.68,-l*0.06+s*0.49),0.15))
		pieces.append({"id":"rotor_tail","group":"rotor_tail","shape":"sphere","center":Vector3(-0.35,r*0.95,l*0.44),"radius":0.85})
		pieces.append(_capsule("tail_vertical","control",Vector3(0,r*0.4,l*0.12),Vector3(0,r*0.4,l*0.48),0.22))
		pieces.append(_capsule("tail_vertical","control",Vector3(0,0.3,l*0.46),Vector3(0,2.25,l*0.47),0.14))
		pieces.append(_capsule("tail_horizontal","control",Vector3(-1.3,0.35,l*0.36),Vector3(1.3,0.35,l*0.36),0.12))
		pieces.append(_capsule("engine_0","engine",Vector3(0,1.04,-0.75),Vector3(0,1.04,0.75),0.45))
		for side in [-1.0,1.0]:pieces.append(_capsule("gear_left" if side<0 else "gear_right","gear",Vector3(side*1.25,-1.62,-2.0),Vector3(side*1.25,-1.62,1.3),0.08,"wheel"))
		return pieces
	pieces.append(_capsule("fuselage","fuselage",Vector3(0,r*0.15,l*0.29),Vector3(0,r*0.45,l*0.46),r*0.36))
	var wing_y:float=-0.1 if family=="fighter" else r*0.85 if family=="transport" else -r*0.30
	var root_z:float=-l*0.04 if family=="fighter" else -l*0.035 if family=="transport" else -l*0.025
	var chord:float=l*(0.33 if family=="fighter" else 0.18 if family in ["tanker","transport"] else 0.17)
	var sweep:float=0.6 if family=="transport" else l*(0.13 if family=="airliner" else 0.15)
	var taper:float=0.20 if family=="fighter" else 0.68 if family=="transport" else 0.27 if family=="airliner" else 0.25
	var rise:float=0.08 if family=="fighter" else 0.42 if family=="transport" else 0.80 if family=="airliner" else 0.65
	for side in [-1.0,1.0]:
		var id:="wing_left" if side<0 else "wing_right"
		for station in [0.13,0.48,0.83]:
			var a:=Vector3(side*r*0.70,wing_y,root_z+(station-0.3)*chord)
			var b:=Vector3(side*s*0.49,wing_y+rise,root_z+sweep+(station-0.3)*chord*taper)
			pieces.append(_capsule(id,"wing",a,b,chord*0.035))
	var tail_y:=r*(2.55 if family=="transport" else 0.60)
	pieces.append(_capsule("tail_horizontal","control",Vector3(-s*0.18,tail_y,l*0.40),Vector3(s*0.18,tail_y,l*0.40),r*0.16))
	pieces.append(_capsule("tail_vertical","control",Vector3(0,r*0.7,l*0.39),Vector3(0,r*2.70,l*0.40),r*0.18))
	for i in 3:
		var side:float=-1.0 if i==0 else 1.0 if i==1 else 0.0
		var wheel_r:=0.32 if family=="fighter" or i==2 else 0.43
		pieces.append({"id":"gear_left" if i==0 else "gear_right" if i==1 else "gear_nose","group":"gear","shape":"sphere","center":Vector3(side*float(p.gear_track),-h+wheel_r,float(p.gear_nose_z) if i==2 else float(p.gear_main_z)),"radius":wheel_r})
	if family=="fighter":pieces.append(_capsule("fuselage","fuselage",Vector3(0,r*0.75,-l*0.23),Vector3(0,r*0.75,-l*0.11),r*0.62))
	if family=="fighter":pieces.append(_capsule("engine_0","engine",Vector3(0,0,l*0.19),Vector3(0,0,l*0.43),r*0.54))
	else:
		for side in [-1.0,1.0]:
			var x:float=side*s*(0.22 if family=="airliner" else 0.23)
			var y:float=r*(0.42 if family=="transport" else -0.93 if family=="airliner" else -0.95)
			var z:float=-l*(0.10 if family=="transport" else 0.05 if family=="airliner" else 0.025)
			var half:float=1.5 if family=="transport" else l*0.06
			pieces.append(_capsule("engine_0" if side<0 else "engine_1","engine",Vector3(x,y,z-half),Vector3(x,y,z+half),0.55 if family=="transport" else r*0.48))
	if family=="tanker":pieces.append(_capsule("tanker_boom","tanker_boom",Vector3(0,-r*0.8,l*0.30),Vector3(0,-r*2.6,l*0.61),0.16))
	if family=="fighter":
		# Original fighter has a flattened .8r-high hull; a full-width sphere
		# incorrectly protruded above its dorsal receptacle and blocked the boom.
		var precise:Array[Dictionary]=[]
		for item in pieces:
			if item.id!="fuselage":precise.append(item)
		precise.append(_capsule("fuselage","fuselage",Vector3(0,0,-l*0.20),Vector3(0,0,l*0.14),r*0.79))
		for side in [-1.0,1.0]:precise.append(_capsule("fuselage","fuselage",Vector3(side*r*0.34,0,-l*0.16),Vector3(side*r*0.34,0,l*0.13),r*0.65))
		precise.append(_capsule("fuselage","fuselage",Vector3(0,-r*0.08,-l*0.39),Vector3(0,-r*0.08,-l*0.23),r*0.36))
		precise.append(_capsule("fuselage","fuselage",Vector3(0,0,l*0.15),Vector3(0,0,l*0.39),r*0.49))
		# Discrete canopy spheres follow the raised bubble's varying upper envelope;
		# a constant-height capsule falsely extended over its descending aft shoulder.
		for station in [Vector2(-0.235,1.215),Vector2(-0.19,1.505),Vector2(-0.145,1.428),Vector2(-0.105,1.116)]:
			precise.append({"id":"fuselage","group":"fuselage","shape":"sphere","center":Vector3(0,(station.y-0.45)*r,station.x*l),"radius":r*0.45})
		return precise

	return pieces

static func _capsule(id:String,group:String,a:Vector3,b:Vector3,radius:float,role:String="body")->Dictionary:
	return {"id":id,"group":group,"shape":"capsule","a":a,"b":b,"radius":radius,"role":role}

static func review_profiles()->Array[Dictionary]:
	# Explicit QA-only profiles. Production profiles() never enables pending mesh.
	var result:Array[Dictionary]=[]
	for legacy:Dictionary in profiles():result.append(References.candidate_profile(legacy))
	return result

static func structural_dependencies(profile:Dictionary)->Dictionary:
	# Only wing-mounted powerplants use this relationship. Fighter/rotorcraft
	# body-mounted engines must never disappear merely because a wing is lost.
	if str(profile.get("family","")) not in ["propeller","transport","airliner","tanker"]:return {}
	var result:Dictionary={"wing_left":[],"wing_right":[]}
	for spec:Dictionary in profile.get("collision_components",[]):
		var id:String=str(spec.get("id",""))
		if not id.begins_with("engine_"):continue
		var position:Vector3=spec.get("pivot",spec.get("center",spec.get("a",Vector3.ZERO)))
		var parent:String="wing_left" if position.x<-.01 else "wing_right" if position.x>.01 else ""
		if not parent.is_empty() and not result[parent].has(id):result[parent].append(id)
	return result

static func visual_profile(profile:Dictionary)->Dictionary:return Frames.visual_profile(profile)
static func visual_transform(model:Object)->Transform3D:return Frames.visual_transform(model)
