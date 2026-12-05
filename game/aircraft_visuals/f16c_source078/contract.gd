extends RefCounted
## Verbatim stage077 physical contract. Source078 changes visual meshes only.
const F16_SOURCE="https://ntrs.nasa.gov/api/citations/19930022544/downloads/19930022544.pdf"
static func geometry_contract(_p:Dictionary)->Dictionary:
	return {"reference_id":"f16c","reference_variant":"F16C Block25, clean small-inlet airframe","reference_source_urls":[F16_SOURCE,"https://www.nationalmuseum.af.mil/Upcoming/Photos/igphoto/2000543869/"],"reference_geometry_revision":1,
	"length":15.06,"overall_length":15.06,"wingspan":9.96,"height":5.03,"physical_wingspan":9.46,"fuselage_radius":0.72,"gear_height":1.64,"gear_track":1.185,"gear_main_z":0.35,"gear_nose_z":-3.74,"engine_count":1,"wing_area":27.87,
	"cockpit_eye":Vector3(0,0.91,-3.34),"geometry_datum":{"nose_z":-8.50,"tail_z":6.56,"origin_above_ground_m":1.64,"note":"Source-scaled visual station datum; not certified CG"},
	"refuel_receiver":{"connector":"boom","position":Vector3(0,0.602,-0.12),"capture_radius_m":0.65,"max_flow_kg_s":22.0},
	"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-4.92,0.0,2.54),"material":"red","diameter_m":0.045},{"component":"wing_right","position":Vector3(4.92,0.0,2.54),"material":"green","diameter_m":0.045},{"component":"tail_vertical","position":Vector3(0,3.36,5.35),"material":"white","diameter_m":0.05}],
	"detail_estimates":["Conventional F16C wind-tunnel drawing used only for planform, independently scaled to public full-size dimensions","Nose, inlet, canopy stations and gear datum are photo/drawing-based authored estimates","Simplified two-MFD/HUD cockpit with right sidestick and left throttle; not exact operational avionics","Receptacle station is a source-based authored estimate; capture radius is a gameplay tolerance"],"collision_components":_f16_shapes()}
static func _f16_shapes()->Array[Dictionary]:
	var out:Array[Dictionary]=[
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-5.7),"b":Vector3(0,0,4.9),"radius":0.57},
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.03,-8.32),"b":Vector3(0,-0.03,-6.0),"radius":0.15},
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0.69,-4.48),"b":Vector3(0,0.69,-2.87),"radius":0.46},
	{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.42,-3.6),"b":Vector3(0,-0.33,0.4),"radius":0.45},
	{"id":"engine_0","group":"engine","shape":"capsule","a":Vector3(0,0,4.0),"b":Vector3(0,0,6.21),"radius":0.48},
	{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,0.75,2.8),"b":Vector3(0,3.28,5.12),"radius":0.10}]
	for side in [-1.0,1.0]:
		for offset in [0.1,0.8,1.6]:out.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*0.9,-0.1,-0.7+offset),"b":Vector3(side*4.68,-0.02,1.46+offset*0.63),"radius":0.09})
		out.append({"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(side*0.65,-0.1,4.82),"b":Vector3(side*2.78,-0.21,5.91),"radius":0.10})
		out.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*1.185,-1.30,0.35),"radius":0.34,"role":"wheel"})
	out.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-1.365,-3.74),"radius":0.275,"role":"wheel"})
	return out
