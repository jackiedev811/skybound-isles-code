extends RefCounted
## PC12 source pose graph, ported from the saved-source pc12_pose076.py contract.
## Geometry remains in full game datum. Matrices compose parent before local.
## This contains no flight physics, admission override or legacy gear translation.

static func v3(values:Array)->Vector3:
	return Vector3(float(values[0]),float(values[1]),float(values[2]))

static func around(pivot:Array,axis:Array,angle:float)->Transform3D:
	var p:=v3(pivot)
	var basis:=Basis(v3(axis).normalized(),angle)
	return Transform3D(basis,p-basis*p)

static func _vector_valid(value:Variant,axis:bool=false)->bool:
	if not value is Array or value.size()!=3:return false
	for item in value:
		if not (item is float or item is int) or not is_finite(float(item)):return false
	return not axis or v3(value).length_squared()>0.000001

static func validate(manifest:Dictionary)->String:
	var parents:Dictionary={}
	var motion_ids:Dictionary={}
	for group:String in manifest.exports:
		parents[group]=manifest.exports[group].get("parent")
	for motion:Dictionary in manifest.flight_motions:
		if not _vector_valid(motion.get("pivot")) or not _vector_valid(motion.get("axis"),true):return "invalid_motion_hinge"
		if not motion.has("id") or motion_ids.has(str(motion.id)):return "duplicate_or_missing_motion_id"
		motion_ids[str(motion.id)]=true
		if motion.get("mode")=="control" and (not motion.has("channel") or not motion.has("negative_degrees") or not motion.has("positive_degrees")):return "incomplete_control_motion"
		if motion.get("mode")=="flap":
			if not _vector_valid(motion.get("translation_full")):return "invalid_flap_translation"
			if not motion.get("degrees") is Array or motion.degrees.size()!=4 or float(motion.degrees.back())<=0:return "invalid_flap_angles"
		if not manifest.exports.has(str(motion.get("group",""))):return "unknown_motion_group"
		if str(motion.get("mode","")) not in ["control","flap","propeller"]:return "unknown_motion_mode"
		var key:String=motion.id
		parents[key]=motion.get("parent")
		if key!=str(motion.group):parents[str(motion.group)]=key
	for motion:Dictionary in manifest.access_motions:
		if not _vector_valid(motion.get("pivot")) or not _vector_valid(motion.get("axis"),true):return "invalid_access_hinge"
		if not motion.has("id") or motion_ids.has(str(motion.id)):return "duplicate_or_missing_motion_id"
		motion_ids[str(motion.id)]=true
		if motion.get("mode")=="access" and not motion.has("radians_open"):return "incomplete_access_motion"
		if motion.get("mode")=="tread" and not motion.has("parent_open_radians"):return "incomplete_tread_motion"
		if not manifest.exports.has(str(motion.get("group",""))):return "unknown_access_group"
		if str(motion.get("mode","")) not in ["access","tread"]:return "unknown_access_mode"
		parents[str(motion.id)]=motion.get("parent")
	for group:String in parents:
		var seen:Dictionary={}
		var cursor:Variant=group
		while cursor!=null:
			if not parents.has(str(cursor)):return "unknown_pose_parent:"+str(cursor)
			if seen.has(str(cursor)):return "pose_parent_cycle:"+str(cursor)
			seen[str(cursor)]=true
			cursor=parents[str(cursor)]
	var wheel_ids:Dictionary={}
	for mechanism:Dictionary in manifest.gear.mechanisms:
		for field:String in ["group","wheel_group","suspension_group"]:
			if not parents.has(str(mechanism.get(field,""))):return "unknown_gear_group:"+field
		if not _vector_valid(mechanism.get("pivot_game_xyz")) or not _vector_valid(mechanism.get("axis_game_xyz"),true):return "invalid_gear_hinge"
		if not _vector_valid(mechanism.get("wheel_center_down_game_xyz")) or not _vector_valid(mechanism.get("wheel_spin_axis_game_xyz"),true):return "invalid_wheel_hinge"
		if not mechanism.has("up_angle_deg") or float(mechanism.get("wheel_radius_m",0))<=0:return "incomplete_gear_motion"
		if mechanism.has("steering_group") and (not _vector_valid(mechanism.get("steering_pivot_game_xyz")) or not _vector_valid(mechanism.get("steering_axis_game_xyz"),true)):return "invalid_steering_hinge"
		for field:String in ["group","wheel_group","steering_group","suspension_group"]:
			if mechanism.has(field) and not parents.has(str(mechanism[field])):return "unknown_gear_group:"+field
		if not mechanism.get("suspension") is Dictionary:return "missing_suspension_metadata"
		var suspension:Dictionary=mechanism.suspension
		if suspension.get("schema","")!="pc12_visual_suspension.v1" or suspension.get("mode","")!="telescoping_lower_assembly":return "unknown_suspension_schema"
		if not _vector_valid(suspension.get("axis_game_xyz"),true):return "invalid_suspension_axis"
		var motion_group:=str(suspension.get("motion_group",mechanism.suspension_group))
		if motion_group!=str(mechanism.suspension_group) and motion_group!=str(mechanism.get("steering_group","")):return "invalid_suspension_motion_group"
		if str(suspension.get("wheel_id",""))!=str(manifest.exports[str(mechanism.group)].component):return "wrong_suspension_wheel_id"
		if wheel_ids.has(str(suspension.wheel_id)):return "duplicate_suspension_wheel_id"
		wheel_ids[str(suspension.wheel_id)]=true
		for field:String in ["datum_compression_m","max_travel_m","retract_release_start","retract_release_end"]:
			if not suspension.has(field) or not is_finite(float(suspension[field])):return "invalid_suspension_range"
		if float(suspension.datum_compression_m)!=0 or float(suspension.max_travel_m)<=0 or float(suspension.retract_release_end)<=float(suspension.retract_release_start):return "invalid_suspension_range"
		if float(mechanism.get("gear_retract_phase_end",1))<=float(mechanism.get("gear_retract_phase_start",0)):return "invalid_gear_phase"
	if not manifest.gear.get("suspension_links") is Array or manifest.gear.suspension_links.size()!=2:return "invalid_suspension_link_count"
	for link:Dictionary in manifest.gear.suspension_links:
		if str(link.get("solver",""))!="fixed_length_two_link_rest_bend_plane":return "unknown_suspension_link_solver"
		for field:String in ["anchor_upper","anchor_lower","knee_rest"]:
			if not _vector_valid(link.get(field)):return "invalid_suspension_link_anchor"
		for field:String in ["upper_group","lower_group","upper_owner","lower_owner"]:
			if not parents.has(str(link.get(field,""))):return "unknown_suspension_link_group"
		if not is_equal_approx(float(link.get("upper_length_m",0)),v3(link.anchor_upper).distance_to(v3(link.knee_rest))) or not is_equal_approx(float(link.get("lower_length_m",0)),v3(link.knee_rest).distance_to(v3(link.anchor_lower))):return "invalid_suspension_link_length"
		if float(link.upper_length_m)<=0 or float(link.lower_length_m)<=0:return "zero_suspension_link_length"
		var direction:Vector3=v3(link.anchor_lower)-v3(link.anchor_upper)
		var knee:Vector3=v3(link.knee_rest)-v3(link.anchor_upper)
		if direction.length_squared()<0.00000001 or direction.cross(knee).length_squared()<0.0000000001:return "degenerate_suspension_bend_plane"
	for door:Dictionary in manifest.gear.doors:
		if not _vector_valid(door.get("pivot_game_xyz")) or not _vector_valid(door.get("axis_game_xyz"),true) or not door.has("up_angle_deg"):return "invalid_gear_door_hinge"
		if not parents.has(str(door.group)):return "unknown_gear_door"
		if float(door.get("close_phase_end",1))<=float(door.get("close_phase_start",0)):return "invalid_door_phase"
	for link:Dictionary in manifest.flight_links:
		if not _vector_valid(link.get("start")) or not _vector_valid(link.get("end")):return "invalid_link_endpoints"
		if not parents.has(str(link.group)):return "unknown_link_group"
		if v3(link.start).distance_to(v3(link.end))<0.000001:return "zero_length_link"
		for field:String in ["start_owner","end_owner"]:
			if link.get(field)!=null and not parents.has(str(link[field])):return "unknown_link_owner"
	for control:Dictionary in manifest.cockpit_controls:
		if not parents.has(str(control.get("group",""))) or not _vector_valid(control.get("pivot_game_xyz")):return "invalid_cockpit_control"
	return ""

static func evaluate(manifest:Dictionary,state:Dictionary)->Dictionary:
	var nodes:Dictionary={}
	for group:String in manifest.exports:
		nodes[group]={"parent":manifest.exports[group].get("parent"),"local":Transform3D.IDENTITY}
	for motion:Dictionary in manifest.flight_motions:
		var angle:=0.0
		var translation:=Vector3.ZERO
		var translation64:Array=[0.0,0.0,0.0]
		match str(motion.mode):
			"control":
				var value:=clampf(float(state.get(str(motion.channel),0)), -1,1)
				angle=deg_to_rad(value*float(motion.positive_degrees) if value>=0 else -value*float(motion.negative_degrees))
			"flap":
				var values:Array=motion.degrees
				var value:=clampf(float(state.get("flap_extension",0)),0,values.size()-1)
				var lower:=mini(int(value),values.size()-2)
				var theta:=lerpf(float(values[lower]),float(values[lower+1]),value-lower)
				angle=deg_to_rad(theta)
				for axis in 3:translation64[axis]=float(motion.translation_full[axis])*(theta/float(values.back()))
				translation=v3(motion.translation_full)*(theta/float(values.back()))
			"propeller":angle=deg_to_rad(float(state.get("propeller_degrees",0)))
		var local:=around(motion.pivot,motion.axis,angle)
		local.origin+=translation
		var key:String=motion.id
		nodes[key]={"parent":motion.get("parent"),"local":local,
			"point_map64":{"pivot":motion.pivot,"axis":motion.axis,"angle":angle,"translation":translation64}}
		if key!=str(motion.group):nodes[str(motion.group)]={"parent":key,"local":Transform3D.IDENTITY}
	var retract:=1.0-clampf(float(state.get("gear_extension",1)),0,1)
	for gear:Dictionary in manifest.gear.mechanisms:
		var start:=float(gear.get("gear_retract_phase_start",0))
		var end:=float(gear.get("gear_retract_phase_end",1))
		var fraction:=clampf((retract-start)/(end-start),0,1)
		var gear_angle:=deg_to_rad(float(gear.up_angle_deg)*fraction)
		nodes[str(gear.group)].local=around(gear.pivot_game_xyz,gear.axis_game_xyz,gear_angle)
		nodes[str(gear.group)]["point_map64"]={"pivot":gear.pivot_game_xyz,"axis":gear.axis_game_xyz,"angle":gear_angle,"translation":[0.0,0.0,0.0]}
		if gear.has("steering_group"):
			var steer:=clampf(float(state.get("steering_radians",0)),-0.50,0.50)*(1.0-smoothstep(0.0,0.12,retract))
			nodes[str(gear.steering_group)].local=around(gear.steering_pivot_game_xyz,gear.steering_axis_game_xyz,-steer)
			nodes[str(gear.steering_group)]["point_map64"]={"pivot":gear.steering_pivot_game_xyz,"axis":gear.steering_axis_game_xyz,"angle":-steer,"translation":[0.0,0.0,0.0]}
		var suspension:Dictionary=gear.suspension
		var compressions:Dictionary=state.get("wheel_compressions_by_id",{})
		var compression:=clampf(float(compressions.get(str(suspension.wheel_id),suspension.datum_compression_m)),0,float(suspension.max_travel_m))
		var travel:float=(compression-float(suspension.datum_compression_m))*(1.0-smoothstep(float(suspension.retract_release_start),float(suspension.retract_release_end),retract))
		var motion_group:String=str(suspension.get("motion_group",gear.suspension_group))
		# Translation prepends to the selected owner while preserving its steering.
		# The nose lower fork/slider/wheel then inherit compression exactly once.
		var local:Transform3D=nodes[motion_group].local
		local.origin+=v3(suspension.axis_game_xyz).normalized()*travel
		nodes[motion_group].local=local
		if not nodes[motion_group].has("point_map64"):
			nodes[motion_group]["point_map64"]={"pivot":[0.0,0.0,0.0],"axis":[0.0,1.0,0.0],"angle":0.0,"translation":[0.0,0.0,0.0]}
		var suspension_axis64:Array=_normalize64(suspension.axis_game_xyz)
		for dimension in 3:nodes[motion_group].point_map64.translation[dimension]+=float(suspension_axis64[dimension])*travel
		if gear.has("wheel_group"):
			var spins:Dictionary=state.get("wheel_spin_degrees_by_group",{})
			var spin:=float(spins.get(str(gear.wheel_group),state.get("wheel_spin_degrees",0)))
			nodes[str(gear.wheel_group)].local=around(gear.wheel_center_down_game_xyz,gear.wheel_spin_axis_game_xyz,deg_to_rad(spin))
	for door:Dictionary in manifest.gear.doors:
		var fraction:=smoothstep(float(door.get("close_phase_start",0)),float(door.get("close_phase_end",1)),retract)
		nodes[str(door.group)].local=around(door.pivot_game_xyz,door.axis_game_xyz,deg_to_rad(float(door.up_angle_deg)*fraction))
	var access:=clampf(float(state.get("access_open",0)),0,1)
	for motion:Dictionary in manifest.access_motions:
		var angle:=access*float(motion.radians_open) if motion.mode=="access" else -access*float(motion.parent_open_radians)
		nodes[str(motion.id)]={"parent":motion.get("parent"),"local":around(motion.pivot,motion.axis,angle)}
	for control:Dictionary in manifest.cockpit_controls:
		var group:String=control.group
		if group.begins_with("yoke"):
			# Preserve the SOURCE X*Z order, not Godot's default Euler YXZ order.
			var basis:=Basis(Vector3.RIGHT,float(state.get("pitch",0))*0.18)*Basis(Vector3.BACK,-float(state.get("roll",0))*0.34)
			var pivot:=v3(control.pivot_game_xyz)
			nodes[group].local=Transform3D(basis,pivot-basis*pivot)
		elif group=="throttle":
			nodes[group].local=around(control.pivot_game_xyz,[1,0,0],-0.25+0.5*float(state.get("engine_spool",0.5)))
	var cache:Dictionary={}
	var result:Dictionary={}
	for group:String in manifest.exports:result[group]=_world(group,nodes,cache)
	for link:Dictionary in manifest.flight_links:
		result[str(link.group)]=_stable_link_transform(link,nodes)
	for link:Dictionary in manifest.gear.suspension_links:
		var a:Array=_point64(link.upper_owner,link.anchor_upper,nodes)
		var b:Array=_point64(link.lower_owner,link.anchor_lower,nodes)
		var knee_reference:Array=_point64(link.upper_owner,link.knee_rest,nodes)
		var direction:=_subtract64(b,a)
		var distance:=sqrt(_dot64(direction,direction))
		var axis:=_normalize64(direction)
		var knee_offset:=_subtract64(knee_reference,a)
		var along_reference:=_dot64(knee_offset,axis)
		var bend:Array=[]
		for dimension in 3:bend.append(float(knee_offset[dimension])-float(axis[dimension])*along_reference)
		bend=_normalize64(bend)
		var first:=float(link.upper_length_m)
		var second:=float(link.lower_length_m)
		var along:float=(first*first-second*second+distance*distance)/(2.0*distance)
		var height:=sqrt(maxf(0,first*first-along*along))
		var knee:Array=[]
		for dimension in 3:knee.append(float(a[dimension])+float(axis[dimension])*along+float(bend[dimension])*height)
		result[str(link.upper_group)]=_rigid_link_transform64(link.anchor_upper,link.knee_rest,a,knee)
		result[str(link.lower_group)]=_rigid_link_transform64(link.knee_rest,link.anchor_lower,knee,b)
	return result

static func _rigid_link_transform64(rest_a:Array,rest_b:Array,a:Array,b:Array)->Transform3D:
	var rest:=_frame_columns64(_subtract64(rest_b,rest_a))
	var moving:=_frame_columns64(_subtract64(b,a))
	var rows:Array=[]
	var origin:Array=[]
	for row in 3:
		var values:Array=[]
		for column in 3:values.append(float(moving[0][row])*float(rest[0][column])+float(moving[1][row])*float(rest[1][column])+float(moving[2][row])*float(rest[2][column]))
		rows.append(values)
		origin.append(float(a[row])-_dot64(values,rest_a))
	return Transform3D(Basis(Vector3(rows[0][0],rows[1][0],rows[2][0]),Vector3(rows[0][1],rows[1][1],rows[2][1]),Vector3(rows[0][2],rows[1][2],rows[2][2])),v3(origin))

static func _world(key:Variant,nodes:Dictionary,cache:Dictionary)->Transform3D:
	if key==null:return Transform3D.IDENTITY
	var id:=str(key)
	if cache.has(id):return cache[id]
	var transform:Transform3D=_world(nodes[id].parent,nodes,cache)*nodes[id].local
	cache[id]=transform
	return transform

# Source links are short (~0.27 m) but their full-datum endpoints are up to
# 5.3 m off-axis. Computing each endpoint as float32 R*p+(pivot-R*pivot), then
# subtracting them, magnifies one-ULP cancellation into the link frame. Keep
# those temporary scalar calculations in GDScript float64 and round only the
# final rendered Transform3D. This is the same endpoint/frame mapping, not a
# new hinge, tolerance, geometry adjustment or stored source mutation.
static func _subtract64(a:Array,b:Array)->Array:
	return [float(a[0])-float(b[0]),float(a[1])-float(b[1]),float(a[2])-float(b[2])]

static func _dot64(a:Array,b:Array)->float:
	return float(a[0])*float(b[0])+float(a[1])*float(b[1])+float(a[2])*float(b[2])

static func _cross64(a:Array,b:Array)->Array:
	return [float(a[1])*float(b[2])-float(a[2])*float(b[1]),
		float(a[2])*float(b[0])-float(a[0])*float(b[2]),
		float(a[0])*float(b[1])-float(a[1])*float(b[0])]

static func _normalize64(value:Array)->Array:
	var length:=sqrt(_dot64(value,value))
	return [float(value[0])/length,float(value[1])/length,float(value[2])/length]

static func _point64(key:Variant,point:Array,nodes:Dictionary)->Array:
	if key==null:return point.duplicate()
	var node:Dictionary=nodes[str(key)]
	var transformed:Array=[]
	if node.has("point_map64"):
		var map:Dictionary=node.point_map64
		var offset:=_subtract64(point,map.pivot)
		var axis:=_normalize64(map.axis)
		var cross:=_cross64(axis,offset)
		var dot:=_dot64(axis,offset)
		var sine:=sin(float(map.angle))
		var cosine:=cos(float(map.angle))
		for dimension in 3:
			transformed.append(float(map.pivot[dimension])+float(offset[dimension])*cosine+float(cross[dimension])*sine+float(axis[dimension])*dot*(1.0-cosine)+float(map.translation[dimension]))
	else:
		var local:Transform3D=node.local
		for dimension in 3:
			transformed.append(float(local.origin[dimension])+float(local.basis.x[dimension])*float(point[0])+float(local.basis.y[dimension])*float(point[1])+float(local.basis.z[dimension])*float(point[2]))
	return _point64(node.parent,transformed,nodes)

static func _frame_columns64(direction:Array)->Array:
	var axis:=_normalize64(direction)
	var guide:Array=[0.0,0.0,1.0] if absf(float(axis[2]))<0.9 else [1.0,0.0,0.0]
	var u:=_normalize64(_cross64(axis,guide))
	return [u,axis,_cross64(u,axis)]

static func _stable_link_transform(link:Dictionary,nodes:Dictionary)->Transform3D:
	var rest_a:Array=link.start
	var rest_b:Array=link.end
	var a:=_point64(link.get("start_owner"),rest_a,nodes)
	var b:=_point64(link.get("end_owner"),rest_b,nodes)
	var rest_direction:=_subtract64(rest_b,rest_a)
	var direction:=_subtract64(b,a)
	var scale:=sqrt(_dot64(direction,direction)/_dot64(rest_direction,rest_direction))
	var rest:=_frame_columns64(rest_direction)
	var moving:=_frame_columns64(direction)
	# F(a,b,scale) * inverse(F(rest_a,rest_b,1)). Rest columns are
	# orthonormal by construction, so transpose is its exact analytic inverse.
	# Compute B and a-B*rest_a without subtracting full float32 transforms.
	var rows:Array=[]
	var origin:Array=[]
	for row in 3:
		var values:Array=[]
		for column in 3:
			values.append(float(moving[0][row])*float(rest[0][column])+float(moving[1][row])*scale*float(rest[1][column])+float(moving[2][row])*float(rest[2][column]))
		rows.append(values)
		origin.append(float(a[row])-_dot64(values,rest_a))
	return Transform3D(Basis(Vector3(rows[0][0],rows[1][0],rows[2][0]),Vector3(rows[0][1],rows[1][1],rows[2][1]),Vector3(rows[0][2],rows[1][2],rows[2][2])),v3(origin))
