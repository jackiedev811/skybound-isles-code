class_name AircraftFrames
extends RefCounted
## Physics position/orientation are COM-based; authored meshes retain their own
## documented drawing datum. A longitudinal rebase never moves relative parts.
static func rebase_longitudinal(source:Dictionary,cg_z:float)->Dictionary:
	return rebase(source,Vector3(0,0,cg_z))

static func rebase(source:Dictionary,cg:Vector3)->Dictionary:
	assert(cg.is_finite() and absf(cg.z)<float(source.length)*.45)
	var cg_z:=cg.z
	var p:Dictionary=source.duplicate(true)
	var originals:Dictionary={}
	if cg.y!=0:
		for key:String in ["gear_height"]:
			if p.has(key):originals[key]=p[key];p[key]=float(p[key])+cg.y
		for key:String in ["wing_y","engine_y","prop_y"]:
			if p.has(key):originals[key]=p[key];p[key]=float(p[key])-cg.y
	for key:String in ["gear_main_z","gear_nose_z","float_support_main_z","float_support_nose_z","wing_z","nose_z","tail_z","cargo_start_z","cargo_end_z"]:
		if p.has(key):originals[key]=p[key];p[key]=float(p[key])-cg_z
	for key:String in ["cockpit_eye","cargo_loading_point","rotor_mast_position"]:
		if p.get(key) is Vector3:originals[key]=p[key];p[key]=Vector3(p[key])-cg
	for key:String in ["cabin_bounds","cabin_eye_bounds"]:
		if p.get(key) is AABB:
			originals[key]=p[key];var bounds:AABB=p[key];bounds.position-=cg;p[key]=bounds
	for key:String in ["engine_z","prop_z"]:
		if p.has(key):
			originals[key]=p[key].duplicate() if p[key] is Array else p[key]
			if p[key] is Array:
				for i in p[key].size():p[key][i]=float(p[key][i])-cg_z
			else:p[key]=float(p[key])-cg_z
	for key:String in ["rotor_masts","engine_positions","propeller_positions"]:
		if p.get(key) is Array:
			originals[key]=p[key].duplicate(true)
			for i in p[key].size():
				if p[key][i] is Vector3:p[key][i]=Vector3(p[key][i])-cg
	for key:String in ["wheel_support_points","rotor_assemblies","engine_nozzles"]:
		if p.get(key) is Array:
			originals[key]=p[key].duplicate(true)
			for entry:Dictionary in p[key]:
				for point_key:String in ["position","pivot"]:
					if entry.get(point_key) is Vector3:entry[point_key]=Vector3(entry[point_key])-cg
	if p.get("collision_components") is Array:
		originals.collision_components=p.collision_components.duplicate(true)
		for part:Dictionary in p.collision_components:
			for key:String in ["a","b","center","pivot"]:
				if part.get(key) is Vector3:part[key]=Vector3(part[key])-cg
			# local_a/b remain relative to their moving hinge and are NOT shifted.
	for key:String in ["refuel_boom","refuel_receiver"]:
		if p.get(key) is Dictionary:
			originals[key]=p[key].duplicate(true)
			for point_key:String in ["pivot","position"]:
				if p[key].get(point_key) is Vector3:p[key][point_key]=Vector3(p[key][point_key])-cg
	if p.get("navigation_light_anchors") is Array:
		originals.navigation_light_anchors=p.navigation_light_anchors.duplicate(true)
		for anchor:Dictionary in p.navigation_light_anchors:
			if anchor.get("position") is Vector3:anchor.position=Vector3(anchor.position)-cg
	p.physics_cg_offset=cg
	p.visual_datum_fields=originals
	p.airframe_datum_offset=-cg
	p.physics_origin="center_of_mass"
	p.inertia_reference="COM; game radius-of-gyration estimates, not measured aircraft inertia"
	return p

static func visual_profile(physics_profile:Dictionary)->Dictionary:
	var p:Dictionary=physics_profile.duplicate(true)
	p.merge(physics_profile.get("visual_datum_fields",{}),true)
	p.erase("visual_datum_fields")
	return p

static func visual_transform(model:Object)->Transform3D:
	var basis:=Basis(model.orientation)
	var cg:Vector3=model.profile.get("physics_cg_offset",Vector3.ZERO)
	return Transform3D(basis,Vector3(model.position)-basis*cg)

static func physical_point(physics_profile:Dictionary,authored_point:Vector3)->Vector3:
	return authored_point-Vector3(physics_profile.get("physics_cg_offset",Vector3.ZERO))
