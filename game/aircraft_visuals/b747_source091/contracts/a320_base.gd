extends RefCounted
## Batch086: geometry-free extraction of the frozen original static contract.
## Numeric literals, typed constructors, return types and absent keys are preserved.

const SOURCE:="https://www.aircraft.airbus.com/sites/g/files/jlcbta126/files/2025-01/AC_A320_0624.pdf"
const ENGINE_SOURCE:="https://rosap.ntl.bts.gov/view/dot/12997/dot_12997_DS1.pdf"

static func geometry_contract(_p:Dictionary)->Dictionary:
	if str(_p.get("reference_id","a320_200"))!="a320_200":return {}
	return {"reference_id":"a320_200","independent_airframe_id":"a320","reference_variant":"A320-214, CFM56-5B4/P, original wingtip fences","reference_source_urls":[SOURCE,ENGINE_SOURCE,"https://www.gknaerospace.com/media/iwxh5uum/cfm56-5b-1st-stage-fan-blade-m.pdf","https://www.easa.europa.eu/en/downloads/16507/en"],"reference_geometry_revision":1,"reference_physics_revision":1,
	"length":37.57,"overall_length":37.57,"wingspan":34.10,"physical_wingspan":34.10,"height":11.76,"horizontal_tail_span":12.45,"fuselage_radius":1.975,"fuselage_height":4.14,"cabin_width":3.70,"gear_height":3.82,"gear_track":3.795,"gear_nose_z":-11.93,"gear_main_z":.71,"engine_count":2,"engine_positions":[Vector3(-5.75,-1.73,-3.96),Vector3(5.75,-1.73,-3.96)],
	"operating_empty_mass_kg":42600.0,"operating_empty_mass_status":"authored_representative_not_configuration_verified","usable_fuel_capacity_kg":19004.065,"fuel_capacity_kg":19004.065,"fuel_capacity_l":24209.0,"fuel_density_kg_l":.785,"mass":61604.065,"mass_semantics":"authored representative empty plus source CFM usable full fuel; no payload","wing_area":122.6,"wing_area_basis":"published_conventional_value_primary_confirmation_pending","dry_thrust_n":240202.0,"cockpit_display_count":6,"control_type":"dual_sidestick","main_gear_units":2,"main_gear_bogies":0,"main_gear_wheels":4,"nose_gear_wheels":2,
	"nose_z":-17.0,"tail_z":20.57,"geometry_datum":{"nose_z":-17.0,"tail_z":20.57,"origin_above_ground_m":3.82,"note":"Fixed nominal visual datum; CG/loading not OEM calibrated"},"cockpit_eye":Vector3(-.6,1.0,-13.0),"cabin_eye_bounds":AABB(Vector3(-.20,1.08,-10.7),Vector3(.4,.12,25.5)),
	"cargo_access":{"kind":"lower_hold_door","has_rear_ramp":false,"supports_airdrop":false,"side":"right","default_hold":"forward_hold","hold_ids":["forward_hold","aft_hold"]},"personnel_access":{"kind":"cabin_door","side":"left"},"door_apertures":doors(),
	"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-17.04,.43,4.55),"material":"red"},{"component":"wing_right","position":Vector3(17.04,.43,4.55),"material":"green"},{"component":"fuselage","position":Vector3(0,2.09,0),"material":"red"},{"component":"fuselage","position":Vector3(0,.45,20.5),"material":"white"}],
	"detail_estimates":["APM supplies overall dimensions, wheelbase/track, wing/tail planform and CFM56 engine placement","Door stations/sizes and loft/cockpit cross sections are three-view estimates pending detailed station review","Panel has six source-layout displays and dual sidesticks; screen symbology remains simplified shared game telemetry","Nominal ground datum and mass-balance are authored; not a training or certified dynamics model"],"wheel_support_points":wheel_stations(),"collision_components":colliders()}

static func wheel_stations()->Array[Dictionary]:
	return [{"id":"gear_left","position":Vector3(-3.795,-3.82,.71),"braked":true,"steering":false},{"id":"gear_right","position":Vector3(3.795,-3.82,.71),"braked":true,"steering":false},{"id":"gear_nose","position":Vector3(0,-3.82,-11.93),"braked":false,"steering":true,"max_steer_angle":.50}]

static func doors()->Array[Dictionary]:
	var ds:Array[Dictionary]=[]
	for side in [-1.0,1.0]:
		for pair in [Vector2(-12.1,1.83),Vector2(12.55,1.83)]:ds.append({"id":("forward_" if pair.x<0 else "aft_")+("passenger" if side<0 else "service"),"kind":"cabin","side":side,"z":pair.x,"sill":-.62,"width":.81,"height":pair.y})
	for side in [-1.0,1.0]:
		for z in [-2.45,-1.38]:ds.append({"id":"overwing_%s_%s"%[side,z],"kind":"emergency_exit","side":side,"z":z,"sill":.02,"width":.54,"height":.96,"fixed":true})
	for pair in [Vector2(-8.4,1.82),Vector2(8.80,1.82)]:ds.append({"id":"forward_hold" if pair.x<0 else "aft_hold","kind":"hold","side":1.0,"z":pair.x,"sill":-1.83,"width":pair.y,"height":1.22})
	return ds

static func colliders()->Array[Dictionary]:
	var a:Array[Dictionary]=[{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-11),"b":Vector3(0,0,13.3),"radius":1.9},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-.35,-16.5),"b":Vector3(0,0,-11),"radius":.6},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,13),"b":Vector3(0,.4,20),"radius":.65},{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,1.8,12),"b":Vector3(0,7.8,18.4),"radius":.24},{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-6.2,1.1,18.8),"b":Vector3(6.2,1.1,18.8),"radius":.24}]
	for side in [-1.0,1.0]:
		var wing_id:="wing_left" if side<0 else "wing_right"
		for dz in [0.0,1.0,2.0]:a.append({"id":wing_id,"group":"wing","shape":"capsule","a":Vector3(side*1.8,-1.0,-4+dz),"b":Vector3(side*16.8,.42,4.5+dz*.4),"radius":.25})
		a.append({"id":"engine_0" if side<0 else "engine_1","group":"engine","shape":"capsule","a":Vector3(side*5.75,-1.73,-5.81),"b":Vector3(side*5.75,-1.73,-2.1),"radius":1.0})
		a.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*3.795,-3.3,.71),"radius":.55})
	a.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-3.46,-11.93),"radius":.36});return a

