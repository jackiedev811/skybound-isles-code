extends RefCounted
## Batch086: geometry-free extraction of the frozen original static contract.
## Numeric literals, typed constructors, return types and absent keys are preserved.

const SOURCE:="https://www.boeing.com/content/dam/boeing/v2/airports/acaps/747-8_Rev_E.pdf"
const ENGINE_SOURCE:="https://www.geaerospace.com/sites/default/files/2022-01/GEnx-Datasheet.pdf"

static func geometry_contract(_p:Dictionary)->Dictionary:
	if str(_p.get("reference_id","b747_8i"))!="b747_8i":return {}
	return {"reference_id":"b747_8i","independent_airframe_id":"b747","reference_variant":"747-8 Intercontinental passenger, GEnx-2B67, extended upper deck and raked tips","reference_source_urls":[SOURCE,ENGINE_SOURCE],"reference_geometry_revision":1,"reference_physics_revision":1,
	"length":76.25,"overall_length":76.25,"wingspan":68.40,"physical_wingspan":68.40,"height":19.40,"horizontal_tail_span":21.99,"fuselage_radius":3.25,"fuselage_height":6.5,"cabin_width":6.10,"gear_height":5.5,"gear_track":5.495,"gear_nose_z":-27.26,"gear_main_z":2.40,"engine_count":4,"engine_positions":[Vector3(-21.18,-1.10,3.56),Vector3(-11.93,-2.25,-5.05),Vector3(11.93,-2.25,-5.05),Vector3(21.18,-1.1,3.56)],
	"wing_area":554.0,"wing_area_basis":"published_conventional_value_primary_confirmation_pending","dry_thrust_n":1183229.0,"operating_empty_mass_kg":220128.0,"usable_fuel_capacity_kg":191603.0,"maximum_takeoff_mass_kg":447695.0,"mass":411731.0,"fuel_capacity_kg":191603.0,"mass_semantics":"APM reference OEW plus full fuel, no payload","cockpit_display_count":6,"control_type":"dual_yoke","main_gear_units":4,"main_gear_bogies":4,"main_gear_wheels":16,"nose_gear_wheels":2,
	"nose_z":-35.0,"tail_z":41.25,"geometry_datum":{"nose_z":-35.0,"tail_z":41.25,"origin_above_ground_m":5.5,"note":"Visual datum selected for nominal ground clearance, not an OEM loaded CG"},"cockpit_eye":Vector3(-.6,3.45,-29.0),"cabin_eye_bounds":AABB(Vector3(-.97,1.43,-23.5),Vector3(.30,.12,51.5)),
	"cargo_access":{"kind":"lower_hold_door","has_rear_ramp":false,"supports_airdrop":false,"side":"right","default_hold":"forward_hold","hold_ids":["forward_hold","aft_hold"]},"personnel_access":{"kind":"cabin_door","side":"left"},"door_apertures":doors(),
	"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-34.15,2.0,20.1),"material":"red"},{"component":"wing_right","position":Vector3(34.15,2.0,20.1),"material":"green"},{"component":"fuselage","position":Vector3(0,4.68,-11),"material":"red"},{"component":"fuselage","position":Vector3(0,.4,41.1),"material":"white"}],
	"detail_estimates":["Boeing January2026 RevE2.2.2: precise length76.25, span68.40, engine stations/lateral offsets and ground gear layout","Extended passenger upper-deck contour reconstructed from source three-view; no freighter nose cargo door","Airfoil section, door travels, local cockpit panel dimensions and nominal datum are authored estimates","Six displays and paired yokes are type-layout representations with simplified game telemetry, not type-certified avionics"],"wheel_support_points":wheel_stations(),"collision_components":colliders()}

static func wheel_stations()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for side in [-1.0,1.0]:
		out.append({"id":"gear_wing_left" if side<0 else "gear_wing_right","position":Vector3(side*5.495,-5.5,1.5),"braked":true,"steering":false})
		out.append({"id":"gear_body_left" if side<0 else "gear_body_right","position":Vector3(side*1.915,-5.5,4.1),"braked":true,"steering":true,"max_steer_angle":.23,"steering_sign":-1.0,"steering_basis":"Authored reverse body-bogie steering approximation; not OEM linkage schedule"})
	out.append({"id":"gear_nose","position":Vector3(0,-5.5,-27.26),"braked":false,"steering":true,"max_steer_angle":.50})
	return out

static func doors()->Array[Dictionary]:
	var ds:Array[Dictionary]=[]
	for side in [-1.0,1.0]:
		for i in 5:ds.append({"id":"cabin_%s_%d"%["left" if side<0 else "right",i],"kind":"cabin","side":side,"z":[-25.5,-11.7,.20,11.9,26.5][i],"sill":-.30,"width":1.05,"height":1.93})
	for side in [-1.0,1.0]:ds.append({"id":"upper_deck_left" if side<0 else "upper_deck_right","kind":"cabin","side":side,"z":-12.0,"sill":2.16,"width":1.05,"height":1.93})
	ds.append({"id":"forward_hold","kind":"hold","side":1.0,"z":-21.45,"sill":-2.85,"width":2.79,"height":1.68})
	ds.append({"id":"aft_hold","kind":"hold","side":1.0,"z":16.2,"sill":-2.42,"width":2.79,"height":1.68})
	return ds

static func colliders()->Array[Dictionary]:
	var a:Array[Dictionary]=[{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.45,10.0),"b":Vector3(0,.75,27.0),"radius":2.25},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-26),"b":Vector3(0,0,9.0),"radius":3.1},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,2,-27),"b":Vector3(0,2,-9),"radius":2.5},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-.3,-34),"b":Vector3(0,0,-26),"radius":1.0},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.2,26),"b":Vector3(0,.55,40.4),"radius":1.0},{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,2.8,25),"b":Vector3(0,13.6,38.8),"radius":.40},{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-10.99,2.9,38),"b":Vector3(10.99,2.9,38),"radius":.4}]
	for side in [-1.0,1.0]:
		for dz in [0.,2.,4.]:a.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*2.9,-1.3,-10+dz),"b":Vector3(side*33.7,1.8,18+dz*.5),"radius":.45})
		for x in [1.915,5.495]:a.append({"id":("gear_wing_" if x>2 else "gear_body_")+("left" if side<0 else "right"),"group":"gear","shape":"capsule","a":Vector3(side*x,-4.85,.7 if x>2 else 3.3),"b":Vector3(side*x,-4.85,2.3 if x>2 else 4.9),"radius":.67})
	for i in 4:
		var pos:Vector3=[Vector3(-21.18,-1.1,3.56),Vector3(-11.93,-2.25,-5.05),Vector3(11.93,-2.25,-5.05),Vector3(21.18,-1.1,3.56)][i];a.append({"id":"engine_%d"%i,"group":"engine","shape":"capsule","a":pos+Vector3(0,0,-2.7),"b":pos+Vector3(0,0,2.7),"radius":1.50})
	a.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-5.0,-27.26),"radius":.50});a.append_array(_photo_forebody_contacts());return a

static func _photo_forebody_contacts()->Array[Dictionary]:
	return [
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0051,-0.3361,-31.9566),"b":Vector3(0.0051,-0.3361,-33.7194),"radius":1.2897},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0051,-0.3361,-31.9566),"b":Vector3(-0.0051,-0.3361,-33.7194),"radius":1.2897},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0087,-0.3504,-33.7810),"b":Vector3(0.1026,-0.8355,-32.4493),"radius":1.2285},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0087,-0.3504,-33.7810),"b":Vector3(-0.1026,-0.8355,-32.4493),"radius":1.2285},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0006,-0.2650,-32.6958),"b":Vector3(0.2245,0.2247,-31.8590),"radius":1.7747},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0006,-0.2650,-32.6958),"b":Vector3(-0.2245,0.2247,-31.8590),"radius":1.7747},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.7653,-0.0882,-31.2669),"b":Vector3(0.0819,-0.2915,-32.7163),"radius":1.7427},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.7653,-0.0882,-31.2669),"b":Vector3(-0.0819,-0.2915,-32.7163),"radius":1.7427},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.4686,-1.1650,-30.9389),"b":Vector3(0.2242,-0.4564,-32.9210),"radius":1.5391},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.4686,-1.1650,-30.9389),"b":Vector3(-0.2242,-0.4564,-32.9210),"radius":1.5391},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0676,-0.0514,-31.0496),"b":Vector3(0.0117,1.7077,-28.9235),"radius":2.5167},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0676,-0.0514,-31.0496),"b":Vector3(-0.0117,1.7077,-28.9235),"radius":2.5167},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0684,-0.1181,-31.1007),"b":Vector3(0.6406,0.2358,-29.6663),"radius":2.4413},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0684,-0.1181,-31.1007),"b":Vector3(-0.6406,0.2358,-29.6663),"radius":2.4413},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0050,-0.1409,-31.1866),"b":Vector3(0.3313,-0.4657,-29.6717),"radius":2.4547},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0050,-0.1409,-31.1866),"b":Vector3(-0.3313,-0.4657,-29.6717),"radius":2.4547},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0008,0.2643,-29.2122),"b":Vector3(0.3725,0.3633,-27.4831),"radius":3.0829},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0008,0.2643,-29.2122),"b":Vector3(-0.3725,0.3633,-27.4831),"radius":3.0829},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0000,0.0562,-28.9556),"b":Vector3(0.1023,-0.1426,-27.3729),"radius":3.1086},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0000,0.0562,-28.9556),"b":Vector3(-0.1023,-0.1426,-27.3729),"radius":3.1086},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.2618,0.0034,-26.3993),"b":Vector3(0.0801,0.8019,-26.5297),"radius":3.1594},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.2618,0.0034,-26.3993),"b":Vector3(-0.0801,0.8019,-26.5297),"radius":3.1594},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0287,-0.0362,-27.2244),"b":Vector3(0.0397,-0.0600,-25.9021),"radius":3.2191},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0287,-0.0362,-27.2244),"b":Vector3(-0.0397,-0.0600,-25.9021),"radius":3.2191},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0972,0.8326,-30.4767),"b":Vector3(0.0000,2.5690,-28.0245),"radius":2.2973},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0972,0.8326,-30.4767),"b":Vector3(-0.0000,2.5690,-28.0245),"radius":2.2973},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.4972,1.7310,-28.8386),"b":Vector3(0.5831,2.0051,-27.3036),"radius":2.2328},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.4972,1.7310,-28.8386),"b":Vector3(-0.5831,2.0051,-27.3036),"radius":2.2328},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.2377,2.9572,-27.1585),"b":Vector3(0.2383,2.9547,-25.5869),"radius":1.8435},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.2377,2.9572,-27.1585),"b":Vector3(-0.2383,2.9547,-25.5869),"radius":1.8435},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0226,1.6499,-27.0386),"b":Vector3(0.0706,1.5641,-23.7258),"radius":2.8297},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0226,1.6499,-27.0386),"b":Vector3(-0.0706,1.5641,-23.7258),"radius":2.8297}
	]

