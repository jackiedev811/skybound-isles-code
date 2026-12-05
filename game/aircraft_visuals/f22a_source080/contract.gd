extends RefCounted
## Exact pre-source F22 geometry, articulated collision and interaction contract.
const SOURCE="https://www.lockheedmartin.com/content/dam/lockheed-martin/aero/documents/f22/F-22-Product-Card.pdf"
const COCKPIT_SOURCE="https://www.nationalmuseum.af.mil/Upcoming/Photos/igphoto/2000412735/"
const TOP_SOURCE="https://www.af.mil/News/Art/igphoto/2000790798/"
const SEAT_SOURCE="https://www.jble.af.mil/News/Photos/igphoto/2000363094/"
const NOSE=-10.8
const TAIL=8.1
const CANOPY_FRONT=-7.7
const CANOPY_REAR=-3.8
const GROUND=-2.10
const NOZZLE_LIMIT=PI/9.0

static func geometry_contract(_p:Dictionary)->Dictionary:
	return {"reference_id":"f22a","reference_variant":"F-22A Raptor clean external configuration","reference_geometry_revision":1,"reference_source_urls":[SOURCE,COCKPIT_SOURCE,TOP_SOURCE,SEAT_SOURCE],"length":18.90,"overall_length":18.90,"wingspan":13.56,"height":5.08,"horizontal_tail_span":8.84,"wing_area":78.04,"source_reference_area_m2":78.04,"wing_area_basis":"Lockheed F22 Product Card published reference area; authored aerodynamic coefficients","fuselage_radius":1.16,"gear_height":2.10,"gear_track":1.72,"gear_main_z":.80,"gear_nose_z":-6.10,"engine_count":2,"vtol":false,"floatplane":false,"cockpit_eye":Vector3(0,1.13,-5.72),"nose_z":NOSE,"tail_z":TAIL,"geometry_datum":{"nose_z":NOSE,"tail_z":TAIL,"origin_above_ground_m":2.10,"note":"Authored visual/collision datum, not certified CG"},"engine_nozzles":[{"engine_index":0,"pivot":Vector3(-1.12,-.08,6.60),"axis":Vector3.RIGHT,"max_angle_rad":NOZZLE_LIMIT},{"engine_index":1,"pivot":Vector3(1.12,-.08,6.60),"axis":Vector3.RIGHT,"max_angle_rad":NOZZLE_LIMIT}],"thrust_vectoring":true,"nozzle_limit_basis":"20deg authored game animation/control cap; not an asserted OEM actuator limit","refuel_receiver":{"connector":"boom","position":Vector3(0,.65,-3.32),"capture_radius_m":.65,"max_flow_kg_s":22.0},"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-6.76,.10,3.91),"material":"red","diameter_m":.045},{"component":"wing_right","position":Vector3(6.76,.10,3.91),"material":"green","diameter_m":.045},{"component":"tail_horizontal","position":Vector3(0,.12,7.95),"material":"white","diameter_m":.035}],"detail_estimates":["Manufacturer dimension set18.90/13.56/5.08/78.04 retained; USAF62ft1in rounding differs from manufacturer62ft","Local sections, thickness, cockpit, gear fits and collision coverage are original photo-informed estimates","Dual recessed splitter inlets, twin rectangular pitch-vectoring nozzles, twin canted fins and continuous canopy aperture are independent F22 geometry","Museum EMD91-4003 display arrangement informs original game flightdeck; no operational avionics or weapons capability claimed","Nozzle angle comes from authoritative nozzle_pitch_rad telemetry; optional backend must couple thrust direction and moment","Clean unarmed exterior; all stores bays closed"],"collision_components":collision_shapes()}

static func collision_shapes()->Array[Dictionary]:
	var c:Array[Dictionary]=[{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-10.45),"b":Vector3(0,.1,-8.9),"radius":.19},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.08,-8.85),"b":Vector3(0,.10,-4.3),"radius":.63},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.1,-4.2),"b":Vector3(0,.02,5.3),"radius":.73},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.88,-6.5),"b":Vector3(0,.91,-4.55),"radius":.48}]
	for side in [-1.0,1.0]:
		var ei:=0 if side<0 else 1
		c.append({"id":"engine_%d"%ei,"group":"engine","shape":"capsule","a":Vector3(side*1.12,-.1,-3.3),"b":Vector3(side*1.12,-.08,6.28),"radius":.48})
		for nozzle_x in [-.51,.51]:c.append({"id":"engine_%d"%ei,"group":"engine","shape":"capsule","a":Vector3(side*1.12+nozzle_x,-.08,6.60),"b":Vector3(side*1.12+nozzle_x,-.08,7.97),"radius":.17,"articulation":"nozzle","pivot":Vector3(side*1.12,-.08,6.60),"axis":Vector3.RIGHT,"local_a":Vector3(nozzle_x,0,0),"local_b":Vector3(nozzle_x,0,1.37),"angle_key":"nozzle_pitch_rad","angle_max":1.0})
		for t in [0.0,.42,.84]:c.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*1.8,.03,-2.8+t*6.7),"b":Vector3(side*6.67,.10,1.9+t*2.15),"radius":.11})
		c.append({"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(side*1.3,.04,5.5),"b":Vector3(side*4.3,.06,7.05),"radius":.14})
		c.append({"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(side*1.48,.59,3.85),"b":Vector3(side*2.60,2.85,5.47),"radius":.13})
		c.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*1.72,GROUND+.43,.80),"radius":.43,"role":"wheel"})
	c.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,GROUND+.31,-6.10),"radius":.31,"role":"wheel"})
	return c

