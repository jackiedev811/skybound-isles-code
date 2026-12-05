extends RefCounted
# Exact pre080 static geometry/collision contract.
const SPEC_SOURCE="https://www.dassault-aviation.com/en/defense/rafale/specifications-and-performance-data/"
const DESIGN_SOURCE="https://www.dassault-aviation.com/en/defense/rafale/design-and-optimise/"
const COCKPIT_SOURCE="https://www.dassault-aviation.com/en/defense/rafale/synthesise-and-facilitate/"
const AREA_SOURCE="https://publicaciones.defensa.gob.es/media/downloadable/files/links/r/a/raa_842.pdf"
const PRESS_SOURCE="https://www.dassault-aviation.com/wp-content/blogs.dir/2/files/2023/06/RAFALE-Press-Release-Paris-Air-Show-2023.pdf"
static func geometry_contract(_p:Dictionary)->Dictionary:
	return {"reference_id":"rafale_c","reference_variant":"Rafale C single-seat land-based, clean external fit","reference_geometry_revision":1,"reference_source_urls":[SPEC_SOURCE,DESIGN_SOURCE,COCKPIT_SOURCE,PRESS_SOURCE,AREA_SOURCE],"length":15.30,"overall_length":15.30,"wingspan":10.90,"height":5.30,"fuselage_radius":.94,"gear_height":1.65,"gear_track":1.44,"gear_main_z":1.18,"gear_nose_z":-4.18,"engine_count":2,"vtol":false,"floatplane":false,"wing_area":45.7,"source_reference_area_m2":45.7,"wing_area_basis":"Provisional institutional reference area, not verified manufacturer area; game coefficients estimated","cockpit_eye":Vector3(0,1.00,-3.92),"geometry_datum":{"nose_z":-8.4,"tail_z":6.9,"origin_above_ground_m":1.65,"note":"Authored geometry/gear datum; not certified CG"},"pitch_control_components":["canard_left","canard_right"],"control_geometry":{"canard_left":{"pivot":Vector3(-.86,.47,-2.63),"axis":Vector3.RIGHT,"pitch_sign":1,"roll_sign":1},"canard_right":{"pivot":Vector3(.86,.47,-2.63),"axis":Vector3.RIGHT,"pitch_sign":1,"roll_sign":-1}},"navigation_light_anchors":[{"component":"wing_left","position":Vector3(-5.41,.04,2.84),"material":"red","diameter_m":.04},{"component":"wing_right","position":Vector3(5.41,.04,2.84),"material":"green","diameter_m":.04},{"component":"tail_vertical","position":Vector3(0,3.60,5.31),"material":"white","diameter_m":.035}],"detail_estimates":["Dassault nominal dimensions; station shapes, control hinge and gear locations are original photo-informed fits","C twin-wheel nose gear and single mains; no naval launch bar","Canard/elevon mixing amplitudes and mass datum are game estimates","HUD, central HLD and lateral screens with original flight telemetry; no tactical avionics fidelity","Fixed starboard drogue probe is visual only; no boom receiver compatibility"],"collision_components":collision_shapes()}
static func collision_shapes()->Array[Dictionary]:
	var out:Array[Dictionary]=[{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-.03,-8.12),"b":Vector3(0,0,-5.35),"radius":.27},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-5.25),"b":Vector3(0,0,4.92),"radius":.65},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,.66,-4.87),"b":Vector3(0,.87,-3.03),"radius":.45},{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,.65,2.30),"b":Vector3(0,3.48,4.95),"radius":.12}]
	for side in [-1.0,1.0]:
		var id:="left" if side<0 else "right"
		out.append({"id":"engine_0" if side<0 else "engine_1","group":"engine","shape":"capsule","a":Vector3(side*.63,-.12,2.3),"b":Vector3(side*.63,-.12,6.48),"radius":.49})
		for chord in [0.0,.60,1.15]:out.append({"id":"wing_"+id,"group":"wing","shape":"capsule","a":Vector3(side*1.08,.03,-1.5+chord*3.2),"b":Vector3(side*5.31,.02,2.82+chord*.48),"radius":.095})
		for k in 7:
			var u:=k/6.0;var pivot:=Vector3(side*.86,.47,-2.63)
			var start:=Vector3(side*.86,.47,lerpf(-3.68,-2.02,u));var finish:=Vector3(side*lerpf(2.65,2.43,u),.49,lerpf(-1.99,-1.61,u))
			out.append({"id":"canard_"+id,"group":"control","shape":"capsule","a":start,"b":finish,"radius":.15,"articulation":"control_surface","pivot":pivot,"axis":Vector3.RIGHT,"local_a":start-pivot,"local_b":finish-pivot,"angle_key":"control_surfaces","angle_weights":Vector3(-side*.09,.28,0),"angle_max":1.0})
		out.append({"id":"gear_"+id,"group":"gear","shape":"sphere","center":Vector3(side*1.44,-1.28,1.18),"radius":.37,"role":"wheel"})
	out.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-1.39,-4.18),"radius":.26,"role":"wheel"})
	return out
