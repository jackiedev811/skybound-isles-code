extends RefCounted
## Batch086: geometry-free extraction of the frozen original static contract.
## Numeric literals, typed constructors, return types and absent keys are preserved.

const E175_SOURCE:="https://data.ntsb.gov/Docket/Document/docBLOB?FileExtension=pdf&FileName=DCA20IA014+Attachment+2+-+Embraer+175+Airport+Planning+Manual-Rel.pdf&ID=13691419"

static func geometry_contract(profile:Dictionary)->Dictionary:
	var reference:=str(profile.get("reference_id","e175_original" if str(profile.get("id",""))=="aurora_j90" else ""))
	if reference!="e175_original":return {}
	return {
		"reference_id":"e175_original","reference_variant":"E175 STD, original winglets (pre-SB170-57-0058/02)",
		"reference_source_urls":[E175_SOURCE],"reference_geometry_revision":2,
		"length":31.68,"overall_length":31.68,"wingspan":26.0,"height":9.86,"horizontal_tail_span":10.0,
		"fuselage_radius":1.505,"fuselage_height":3.35,"cabin_width":2.74,
		"gear_height":3.0,"gear_track":2.60,"gear_nose_z":-8.87,"gear_main_z":2.53,"engine_count":2,
		"wing_area":72.72,"dry_thrust_n":126400.0,"cockpit_display_nominal_inches":Vector2(8,10),"cockpit_display_count":5,
		"cargo_access":{"kind":"lower_hold_door","has_rear_ramp":false,"supports_airdrop":false,"side":"right","default_hold":"forward_hold","hold_ids":["forward_hold","aft_hold"]},"door_apertures":e175_door_apertures(),"personnel_access":{"kind":"cabin_door","side":"left"},
		"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-12.62,0.10,4.50),"material":"red","diameter_m":0.08},{"component":"wing_right","position":Vector3(12.62,0.10,4.50),"material":"green","diameter_m":0.08},{"component":"fuselage","position":Vector3(0,1.70,3.7),"material":"red","diameter_m":0.10},{"component":"tail_horizontal","position":Vector3(0,1.30,16.7),"material":"white","diameter_m":0.08}],
		"geometry_datum":{"nose_z":-13.0,"tail_z":18.68,"origin_above_ground_m":3.0,"note":"Source-scaled visual datum, not a certified mass-balance CG"},
		"cockpit_eye":Vector3(-0.50,1.07,-8.92),"cabin_eye_bounds":AABB(Vector3(-0.20,1.16,-6.1),Vector3(0.40,0.16,16.2)),
		"detail_estimates":["Cross-section ground datum and local cockpit eye are estimated from the source three-view","Seats represent a generic80-seat layout; no operator branding","Airfoil section, dynamic-control gaps and cockpit instruments are simplified game representations","Door Z stations use source forward edges; cabin sizes are structural openings, hold sizes are lined operational clearances","Door sills and floor use a source-consistent zero-pitch nominal fit, not a load-specific OEM station; hatch travel remains authored"],
		"collision_components":_e175_collision_shapes()
	}

static func e175_door_apertures()->Array[Dictionary]:
	return [
		{"id":"forward_passenger","name":"ForwardPassengerDoor","side":-1.0,"forward_edge_m":4.71,"width_m":0.85,"height_m":1.89,"sill_y":-0.41,"sill_rise_m":0.0,"basis":"structural_opening","kind":"cabin"},
		{"id":"forward_service","name":"ForwardServiceDoor","side":1.0,"forward_edge_m":4.27,"width_m":0.76,"height_m":1.40,"sill_y":-0.41,"sill_rise_m":0.0,"basis":"structural_opening","kind":"cabin"},
		{"id":"aft_passenger","name":"AftPassengerDoor","side":-1.0,"forward_edge_m":23.04,"width_m":0.77,"height_m":1.89,"sill_y":-0.41,"sill_rise_m":0.0,"basis":"structural_opening","kind":"cabin"},
		{"id":"aft_service","name":"AftServiceDoor","side":1.0,"forward_edge_m":23.04,"width_m":0.76,"height_m":1.47,"sill_y":-0.41,"sill_rise_m":0.0,"basis":"structural_opening","kind":"cabin"},
		{"id":"forward_hold","name":"ForwardLowerHoldDoor","side":1.0,"forward_edge_m":7.66,"width_m":1.10,"height_m":0.90,"sill_y":-1.50,"sill_rise_m":0.0,"basis":"lined_operational_clearance","kind":"hold"},
		{"id":"aft_hold","name":"AftLowerHoldDoor","side":1.0,"forward_edge_m":20.00,"width_m":0.99,"height_m":0.87,"sill_y":-1.50,"sill_rise_m":0.09,"basis":"lined_operational_clearance","kind":"hold"}
	]

static func _aperture_center(d:Dictionary)->float:return -13.0+float(d.forward_edge_m)+float(d.width_m)*0.5

static func _aperture_sill(d:Dictionary,z:float)->float:
	return float(d.sill_y)+float(d.sill_rise_m)*clampf((z-(-13.0+float(d.forward_edge_m)))/float(d.width_m),0,1)

static func _e175_collision_shapes()->Array[Dictionary]:
	var shapes:Array[Dictionary]=[
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-8.3),"b":Vector3(0,0,10.0),"radius":1.46},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.28,-12.25),"b":Vector3(0,-0.15,-9.0),"radius":0.66},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0.15,10.4),"b":Vector3(0,0.58,17.9),"radius":0.72},
		{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,1.45,13.4),"b":Vector3(0,6.72,16.7),"radius":0.19},
		{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-4.9,1.45,16.2),"b":Vector3(4.9,1.45,16.2),"radius":0.22}
	]
	for side in [-1.0,1.0]:
		for chordwise in [-0.8,0.3,1.2]:shapes.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*1.1,-0.73,-0.2+chordwise),"b":Vector3(side*12.7,0.10,5.1+chordwise*0.36),"radius":0.19})
		shapes.append({"id":"engine_0" if side<0 else "engine_1","group":"engine","shape":"capsule","a":Vector3(side*4.1,-1.23,-2.4),"b":Vector3(side*4.1,-1.23,0.7),"radius":0.77})
		shapes.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*2.6,-2.57,2.53),"radius":0.43})
	shapes.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-2.68,-8.87),"radius":0.32})
	return shapes

