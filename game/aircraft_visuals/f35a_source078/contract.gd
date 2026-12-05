extends RefCounted
## Verbatim stage077 physical contract. Source078 changes visual meshes only.
const USAF_SOURCE:="https://www.af.mil/About-Us/Fact-Sheets/Display/Article/478441/f-35a-lightning-ii/"
const FAST_FACTS_SOURCE:="https://www.lockheedmartin.com/content/dam/lockheed-martin/aero/documents/F-35/F35FastFacts5_2020.pdf"
const COCKPIT_SOURCE:="https://www.lockheedmartin.com/content/dam/lockheed-martin/eo/documents/webt/F-35_Mission_Systems_Design_Development_and_Verification.pdf"
const CARD_SOURCE:="https://www.lockheedmartin.org/content/dam/lockheed-martin/aero/f35/documents/F-35A%20Product%20Card.pdf"
static func geometry_contract(_p:Dictionary)->Dictionary:
	return {"reference_id":"f35a","reference_variant":"F-35A conventional takeoff and landing, clean external configuration","reference_source_urls":[FAST_FACTS_SOURCE,USAF_SOURCE,CARD_SOURCE,COCKPIT_SOURCE],"reference_geometry_revision":3,
	"length":15.7,"overall_length":15.7,"wingspan":10.7,"height":4.38,"horizontal_tail_span":6.86,"wing_area":42.7,"source_reference_area_m2":42.7,"wing_area_basis":"Lockheed2020_published_reference_area_game_coefficients","fuselage_radius":1.05,"gear_height":1.65,"gear_track":1.48,"gear_main_z":.70,"gear_nose_z":-4.20,"engine_count":1,"vtol":false,"floatplane":false,
	"panoramic_display_active_size_m":Vector2(.508,.2032),"panoramic_display_basis":"Lockheed Mission Systems technical paper Figure18 20by8 inches; generic game content, not operational avionics",
	"cockpit_eye":Vector3(0,1.04,-4.25),"geometry_datum":{"nose_z":-8.4,"tail_z":7.3,"origin_above_ground_m":1.65,"note":"Authored visual/gear datum; not certified CG or loading envelope"},
	"refuel_receiver":{"connector":"boom","position":Vector3(0,1.050,-1.75),"capture_radius_m":.65,"max_flow_kg_s":22.0},
	"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-5.32,.10,2.62),"material":"red","diameter_m":.04},{"component":"wing_right","position":Vector3(5.32,.10,2.62),"material":"green","diameter_m":.04},{"component":"tail_horizontal","position":Vector3(-2.05,.01,7.20),"material":"white","diameter_m":.04}],
	"detail_estimates":["External envelope follows USAF public CTOL dimensions; section stations and planform details are original photo-informed estimates","Twin side DSI-shaped intakes, canted fins and fixed single aft nozzle distinguish F35A from F16 and F35B","Gear track/wheelbase, COM datum, receptor station and collider coverage are authored fits","One panoramic display and right sidestick/left throttle represent F35 cockpit layout; game telemetry is not operational avionics; no physical HUD","No lift fan, STOVL conversion or F35B propulsion behavior","Aft white position lamp on port tailplane is an authored approximate external placement; exact type station not photograph-verified"],"collision_components":collision_shapes()}
static func collision_shapes()->Array[Dictionary]:
	var out:Array[Dictionary]=[
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-.02,-7.95),"b":Vector3(0,0,-5.60),"radius":.28},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-5.50),"b":Vector3(0,0,4.65),"radius":.78},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.77,-4.95),"b":Vector3(0,.87,-3.45),"radius":.46},
		{"id":"engine_0","group":"engine","shape":"capsule","a":Vector3(0,0,3.70),"b":Vector3(0,0,6.68),"radius":.61}]
	# Photo-fitted canopy coverage; the previous aft capsule end protruded above
	# the new closed shell into a correctly aligned boom approach.
	out.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,1.0,-3.5),"b":Vector3(0,1.0,-3.0),"radius":.26,"role":"photo_canopy_aft"})
	for side in [-1.0,1.0]:
		out.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(side*.22,.78,-4.95),"b":Vector3(side*.22,.78,-3.2),"radius":.46,"role":"photo_canopy_side"})
	# Tapered contour contacts: the original lateral aft endpoints are also
	# tightened to the single-engine section; other original contacts stay fixed.
	out.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-2.8),"b":Vector3(0,0,3.0),"radius":1.11,"role":"photo_contour_midbody"})
	out.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,3.7),"b":Vector3(0,0,5.5),"radius":.89,"role":"photo_contour_aft"})
	for side in [-1.0,1.0]:
		out.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(side*.82,.05,-3.1),"b":Vector3(side*.86,.05,1.2),"radius":.85,"role":"photo_contour_forward_shoulder"})
		out.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(side*.68,.02,1.2),"b":Vector3(side*.32,.02,4.8),"radius":.82,"role":"photo_contour_aft_shoulder"})
		out.append({"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(side*1.25,-.06,-3.65),"b":Vector3(side*.80,-.06,3.60),"radius":.55})
		for chord in [0.0,.65,1.3]:out.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*1.1,.02,-1.3+chord*1.5),"b":Vector3(side*5.22,.10,1.95+chord),"radius":.12})
		out.append({"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(side*.95,-.05,4.8),"b":Vector3(side*3.32,-.07,6.54),"radius":.12})
		out.append({"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(side*1.12,.50,3.65),"b":Vector3(side*2.15,2.61,5.68),"radius":.12})
		out.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*1.48,-1.28,.70),"radius":.37,"role":"wheel"})
	out.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-1.37,-4.20),"radius":.28,"role":"wheel"})
	return out
