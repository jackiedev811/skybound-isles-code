extends RefCounted
## Exact original Su27 geometry, collision, anchors and qualification text.
## Copied before the isolated080 wrapper; no procedural geometry dependency.
const VARIANT_SOURCE="https://www.icas.org/icas_archive/ICAS2002/PAPERS/R72.PDF"
const ENVELOPE_SOURCE="https://contentzone.eurocontrol.int/aircraftperformance/details.aspx?ICAO=SU27"
const PHOTO_SOURCE="https://www.dvidshub.net/image/1004626/vigilant-eagle-13"
static func geometry_contract(_p:Dictionary)->Dictionary:
	return {"reference_id":"su27s","reference_variant":"Su-27S / Su-27SK basic land-based single-seat, clean unarmed exterior","reference_source_urls":[VARIANT_SOURCE,ENVELOPE_SOURCE,PHOTO_SOURCE],"reference_geometry_revision":1,
	"length":21.9,"overall_length":21.9,"wingspan":14.7,"physical_wingspan":14.7,"height":5.9,"horizontal_tail_span":9.1,"wing_area":62.0,"source_reference_area_m2":62.0,"wing_area_basis":"estimated_reference_area_not_primary_verified","fuselage_radius":1.05,"gear_height":2.10,"gear_track":2.12,"gear_main_z":1.6,"gear_nose_z":-5.05,"engine_count":2,"vtol":false,"floatplane":false,
	"cockpit_eye":Vector3(0,1.20,-5.82),"geometry_datum":{"nose_z":-11.7,"tail_z":10.2,"origin_above_ground_m":2.10,"note":"Authored nominal overall envelope includes nose probe; primary pitot datum unresolved. Not certified CG"},
	"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-7.32,.045,3.78),"material":"red","diameter_m":.05},{"component":"wing_right","position":Vector3(7.32,.045,3.78),"material":"green","diameter_m":.05},{"component":"tail_vertical","position":Vector3(1.57,3.76,7.45),"material":"white","diameter_m":.04}],
	"detail_estimates":["Sukhoi-authored ICAS paper establishes S/SK basic single-seat identity; no UB canopy, canards, refueling probe or Su35 nozzle treatment","21.9m nominal overall envelope including nose probe is authored; institutional source rounds length to22m, span14.7m and height5.9m; primary pitot datum unresolved","62m2 reference area not primary verified; cross-sections, gear fits, collision, cockpit and control hinges are authored estimates","Single analog-dominant game cockpit with center stick and HUD, not operational avionics or manufacturer CAD","Clean external configuration; no weapons or stores and no aerial-refueling equipment"],"collision_components":collision_shapes()}
static func collision_shapes()->Array[Dictionary]:
	var shapes:Array[Dictionary]=[{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-11.45),"b":Vector3(0,0,-8.35),"radius":.16},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-8.1),"b":Vector3(0,0,8.95),"radius":.66},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.82,-7.0),"b":Vector3(0,1,-4.5),"radius":.50}]
	for side in [-1.0,1.0]:
		shapes.append({"id":"engine_0" if side<0 else "engine_1","group":"engine","shape":"capsule","a":Vector3(side*1.55,-.52,-3.1),"b":Vector3(side*1.55,-.40,8.70),"radius":.67})
		for offset in [0.0,1.0,2.0]:shapes.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*1.9,0,-1.8+offset*2),"b":Vector3(side*7.21,0,2.7+offset*.65),"radius":.12})
		shapes.append({"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(side*1.55,.60,4.4),"b":Vector3(side*1.65,3.66,7.60),"radius":.13})
		shapes.append({"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(side*1.4,-.25,6.3),"b":Vector3(side*4.48,-.22,8.4),"radius":.12})
		shapes.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*2.12,-1.62,1.6),"radius":.48,"role":"wheel"})
	shapes.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-1.74,-5.05),"radius":.36,"role":"wheel"})
	return shapes
