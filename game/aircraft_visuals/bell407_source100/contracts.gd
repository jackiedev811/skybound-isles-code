extends RefCounted
const SOURCE="https://cdn.prod.website-files.com/6978d5f2a9c9b84d0424a948/6a28b87ee2c01e60cce94427_bell-407gxi-product-specifications.pdf"

static func geometry_contract(_p:Dictionary)->Dictionary:
	return {"reference_id":"bell407gxi","reference_variant":"Bell407GXi, high skid gear","reference_source_urls":[SOURCE],"reference_geometry_revision":2,
	"length":10.57,"overall_length":12.61,"wingspan":10.66,"rotor_radius":5.33,"height":3.30,"tail_rotor_diameter":1.65,"fuselage_radius":0.82,
	"gear_height":1.60,"gear_track":1.32,"gear_main_z":0.70,"gear_nose_z":-1.80,"fixed_gear":true,"ground_compliance_m":0.025,"engine_count":1,
	"rotor_mast_position":Vector3(0,1.33,0),"rotor_mast_tilt_degrees":5.0,"main_rotor_blades":4,"tail_rotor_blades":2,
	"cockpit_eye":Vector3(0.40,0.30,-1.10),"display_diagonal_m":0.264,"display_active_size":Vector2(0.2112,0.1584),"display_size_basis":"Manufacturer 10.4 inch diagonal; 4:3 active aspect estimated from primary cockpit photo","geometry_datum":{"nose_z":-3.29,"tail_z":7.28,"origin_above_ground_m":1.60,"note":"Rotor mast center is longitudinal datum; cabin stations scaled from Bell three-view, not certified CG"},
	"cargo_access":{"kind":"cabin_door","has_rear_ramp":false,"supports_airdrop":false},"personnel_access":{"kind":"cabin_door","side":"left"},
	"navigation_light_anchors":[{"component":"fuselage","position":Vector3(-0.82,-0.28,-1.62),"material":"red","diameter_m":0.055},{"component":"fuselage","position":Vector3(0.82,-0.28,-1.62),"material":"green","diameter_m":0.055},{"component":"tail_vertical","position":Vector3(0,1.68,6.9),"material":"white","diameter_m":0.05}],
	"detail_estimates":["Body cross-sections, windshield stations, engine cowling and cockpit eye source-scaled from manufacturer three-view","Avionics are a simplified dual-display G1000H-sized layout, not replicated Garmin software","Skid ground support uses three equivalent support points with full left/right collision capsules"],
	"collision_components":_collision_shapes()}
static func _collision_shapes()->Array[Dictionary]:
	var shapes:Array[Dictionary]=[
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.18,-1.90),"b":Vector3(0,-0.13,0.90),"radius":0.77},
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.47,-2.99),"b":Vector3(0,-0.22,-1.8),"radius":0.26},
	{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,0.21,1.4),"b":Vector3(0,0.39,7.1),"radius":0.14},
	{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,-0.34,6.72),"b":Vector3(0,1.61,6.95),"radius":0.08},
	{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-1.07,0.35,5.1),"b":Vector3(1.07,0.35,5.1),"radius":0.09},
	{"id":"engine_0","group":"engine","shape":"capsule","a":Vector3(0,0.68,0.1),"b":Vector3(0,0.57,1.80),"radius":0.30},
	{"id":"rotor_tail","group":"rotor_tail","shape":"capsule","a":Vector3(-0.20,-0.255,6.63),"b":Vector3(-0.20,1.395,6.63),"radius":0.035},
	{"id":"gear_left","group":"gear","shape":"capsule","a":Vector3(-1.265,-1.545,-2.06),"b":Vector3(-1.265,-1.545,0.99),"radius":0.055,"role":"wheel"},
	{"id":"gear_right","group":"gear","shape":"capsule","a":Vector3(1.265,-1.545,-2.06),"b":Vector3(1.265,-1.545,0.99),"radius":0.055,"role":"wheel"}]
	var mast:=Vector3(0,1.33,0);var tilt:=Basis(Vector3.RIGHT,deg_to_rad(-5.0))
	# Four source-preconed radial blades, not two flat diameter proxies.
	# Backend applies azimuth around the tilted mast axis once.
	for i in 4:
		var yaw:=Basis(Vector3.UP,float(i)*PI/2)
		shapes.append({"id":"rotor_main","group":"rotor_main","shape":"capsule","a":mast+tilt*yaw*Vector3(0.62,0,0),"b":mast+tilt*yaw*Vector3(5.33,0.164,0),"radius":0.20,"blade_index":i,"role":"body"})
	return shapes
