extends RefCounted
## Exact original static physical/collision interface; original SHA256 03c4e216046a373efe5f4aaf4410344e87d96b2b0f6e7108309a397f93ad9e36
const LENGTH:=17.47
const FIXED_SPAN:=13.9708
const ROTOR_RADIUS:=5.8039
const ROTOR_AXIS_SPAN:=13.9708
const GEAR_HEIGHT:=2.10
const NACELLE_Y:=1.75
const NACELLE_Z:=-1.45
const HUB_FORWARD:=2.525

static func geometry_contract(profile:Dictionary={}) -> Dictionary:
	var pieces:Array[Dictionary]=[
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0,-6.8),"b":Vector3(0,0,5.0),"radius":1.27,"role":"body"},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,-0.1,-8.4),"b":Vector3(0,0,-6.8),"radius":0.62,"role":"body"},
		{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-2.8,1.50,6.8),"b":Vector3(2.8,1.50,6.8),"radius":0.39,"role":"body"},
		{"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-1.80,-6.2),"radius":0.30,"role":"wheel"}]
	for side in [-1.0,1.0]:
		var suffix:="left" if side<0 else "right"
		pieces.append({"id":"wing_"+suffix,"group":"wing","shape":"capsule","a":Vector3(side*1.05,1.52,-1.5),"b":Vector3(side*FIXED_SPAN*0.5,1.75,-1.35),"radius":0.53,"role":"body"})
		pieces.append({"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(side*2.70,0.4,7.05),"b":Vector3(side*2.76,3.40,7.3),"radius":0.39,"role":"body"})
		pieces.append({"id":"gear_"+suffix,"group":"gear","shape":"sphere","center":Vector3(side*2.33934,-1.725,1.42),"radius":0.375,"role":"wheel"})
		var pivot:=Vector3(side*ROTOR_AXIS_SPAN*0.5,NACELLE_Y,NACELLE_Z)
		var id:="engine_0" if side<0 else "engine_1"
		pieces.append({"id":id,"group":"engine","shape":"capsule","a":pivot+Vector3(0,0,-2.45),"b":pivot+Vector3(0,0,1.38),"radius":0.58,"role":"body","articulation":"nacelle","pivot":pivot,"axis":Vector3.RIGHT,"angle_key":"nacelle_blend","angle_max":PI*0.5,"local_a":Vector3(0,0,-2.45),"local_b":Vector3(0,0,1.38)})
		for direction in [Vector3.RIGHT,Vector3.UP]:
			var a:Vector3=Vector3(0,0,-HUB_FORWARD)-direction*ROTOR_RADIUS
			var b:Vector3=Vector3(0,0,-HUB_FORWARD)+direction*ROTOR_RADIUS
			pieces.append({"id":id,"group":"engine","shape":"capsule","a":pivot+a,"b":pivot+b,"radius":0.06,"role":"body","articulation":"nacelle","pivot":pivot,"axis":Vector3.RIGHT,"angle_key":"nacelle_blend","angle_max":PI*0.5,"local_a":a,"local_b":b,"is_rotor_envelope":true})
	return {"reference_id":profile.get("reference_id","mv22b"),"length":LENGTH,"physical_wingspan":FIXED_SPAN,"physical_wingspan_basis":"Authored solid-wing mesh extent estimate; not a separately verified aircraft dimension","physical_wingspan_is_estimate":true,"rotor_axis_span":ROTOR_AXIS_SPAN,"overall_rotor_span":ROTOR_AXIS_SPAN+2*ROTOR_RADIUS,"rotor_radius":ROTOR_RADIUS,"source_hover_rotor_span":25.781,"height":6.7,"tail_height":5.5,"fuselage_radius":1.30,"gear_height":GEAR_HEIGHT,"gear_track":2.33934,"gear_main_z":1.42,"gear_nose_z":-6.20,"cockpit_eye":Vector3(-0.48,0.90,-5.30),"nose_to_origin":LENGTH*0.5,"datum":"Fuselage midpoint; nose z=-8.735, aft endpoint z=+8.735; +Y up/-Z forward","cargo_loading_point":Vector3(0,-GEAR_HEIGHT,11.2),"parked_nacelle_blend":1.0,"fixed_wing":true,"cabin_bounds":AABB(Vector3(-0.42,0.25,-4.5),Vector3(0.84,0.45,8.8)),"collision_components":pieces,"dimension_basis":"Bell-Boeing 2007 rotor-axis separation/rotor drawing; solid-wing mesh extent estimated; modern Boeing fuselage/height; hover envelope approximation differs by 0.20m; contour/gear/camera stations photo-estimated; see SOURCES.md"}

