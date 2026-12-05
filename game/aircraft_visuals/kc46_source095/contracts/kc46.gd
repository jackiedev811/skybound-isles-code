extends RefCounted
## Batch086: geometry-free extraction of the frozen original static contract.
## Numeric literals, typed constructors, return types and absent keys are preserved.

const RealJetContracts = preload("e175_base.gd")
const KC_SOURCE="https://www.boeing.com/defense/tankers-and-transports/kc-46-pegasus"
const B767_SOURCE="https://www.boeing.com/content/dam/boeing/v2/airports/acaps/767_REV_K.pdf"

static func geometry_contract(_p:Dictionary)->Dictionary:
	return {"reference_id":"kc46a","reference_variant":"KC46A Pegasus, boom-equipped tanker","reference_source_urls":[KC_SOURCE,B767_SOURCE,"https://www.boeing.com/content/dam/boeing/v2/airports/arff/arff7672c.pdf"],"reference_geometry_revision":2,
	"length":48.51,"overall_length":50.5,"wingspan":47.5,"height":16.1,"fuselage_radius":2.489,"fuselage_height":5.41,"gear_height":4.70,"gear_track":4.65,"gear_nose_z":-16.95,"gear_main_z":2.74,"engine_count":2,"wing_area":283.3,"dry_thrust_n":551600.0,
	"refuel_boom":{"pivot":Vector3(0,-1.90,17.1),"length_m":11.9,"deployed_angle_rad":0.315},
	"cockpit_eye":Vector3(-0.53,0.84,-19.24),"geometry_datum":{"nose_z":-21.5,"tail_z":27.01,"origin_above_ground_m":4.70,"note":"767-200 source-scaled datum; actual KC46 local CG and boom stations not published in these sources"},
	"cargo_access":{"kind":"cabin_door","has_rear_ramp":false,"supports_airdrop":false},"personnel_access":{"kind":"cabin_door","side":"left"},
	"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-23.73,0.77,10.5),"material":"red","diameter_m":0.11},{"component":"wing_right","position":Vector3(23.73,0.77,10.5),"material":"green","diameter_m":0.11},{"component":"fuselage","position":Vector3(0,2.74,-2.8),"material":"red","diameter_m":0.13},{"component":"tail_vertical","position":Vector3(0,11.38,25.5),"material":"white","diameter_m":0.08}],
	"detail_estimates":["48.51m fuselage length from USAF and767-200 drawing is distinct from KC46 overall50.5m","Gear/wing/tail local stations derived from767-200 reference; KC46-specific applicability is approximate","Boom hinge/length/18degree deployment are authored gameplay geometry, not a claimed certified refueling envelope","Four15.1in landscape-display layout follows supplier documentation; symbols and controls are simplified","Eye uses Boeing767 APM4.4 static datum:2.26m aft nose,0.53m off center,5.54m above ground; derivative fit, not KC46 certification","Six pane corners and forebody profile are original visual fits to Boeing767 APM2.2.1, not exact manufacturer CAD"],"collision_components":_kc_shapes()}

static func _kc_shapes()->Array[Dictionary]:
	var out:Array[Dictionary]=[
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-14.9),"b":Vector3(0,0,14.0),"radius":2.45},
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.58,-20.65),"b":Vector3(0,-0.14,-15.5),"radius":0.90},
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0.20,14.7),"b":Vector3(0,0.72,25.8),"radius":1.0},
	{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,2.1,15.0),"b":Vector3(0,11.15,25.1),"radius":0.25},
	{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-9.1,1.62,24.9),"b":Vector3(9.1,1.62,24.9),"radius":0.26},
	{"id":"tanker_boom","group":"tanker_boom","shape":"capsule","a":Vector3(0,-1.9,17.1),"b":Vector3(0,-1.9,29.0),"radius":0.15}]
	for side in [-1.0,1.0]:
		for f in [0.1,0.45,0.82]:
			var inner:=Vector3(side*7.92,-0.429,-1.963+7.423*f)
			out.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*1.74,-0.90,-6.2+10.9*f),"b":inner,"radius":0.26})
			out.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":inner,"b":Vector3(side*23.5,0.75,8.9+2.29*f),"radius":0.26})
		out.append({"id":"engine_0" if side<0 else "engine_1","group":"engine","shape":"capsule","a":Vector3(side*7.92,-1.73,-5.70),"b":Vector3(side*7.92,-1.73,-0.30),"radius":1.35})
		for axle in [-0.67,0.67]:
			for pair in [-0.35,0.35]:out.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*4.65+pair,-4.09,2.74+axle),"radius":0.61,"role":"wheel"})
	for pair in [-0.25,0.25]:out.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(pair,-4.26,-16.95),"radius":0.44,"role":"wheel"})
	return out

static func e175_door_apertures()->Array[Dictionary]:
	return RealJetContracts.e175_door_apertures()

