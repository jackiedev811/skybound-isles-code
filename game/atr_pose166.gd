extends RefCounted
## Saved-source166 visible assemblies only. No flight/ground-force calculation.
## Public-reference main airstair motion, explicitly authored secondary fold.
static func v(a:Variant)->Vector3:
	return a if a is Vector3 else Vector3(float(a[0]),float(a[1]),float(a[2]))

static func around_z(p:Vector3,angle:float)->Transform3D:
	var basis:=Basis(Vector3.BACK,angle)
	return Transform3D(basis,p-basis*p)

static func around(p:Vector3,axis:Vector3,angle:float)->Transform3D:
	var basis:=Basis(axis.normalized(),angle)
	return Transform3D(basis,p-basis*p)

static func line_map(a0:Vector3,b0:Vector3,a1:Vector3,b1:Vector3)->Transform3D:
	var old:=b0-a0
	var changed:=b1-a1
	assert(absf(old.length()-changed.length())<0.00001,"Rigid visual torque-link length changed")
	var u:=old.normalized()
	var w:=changed.normalized()
	var axis:=u.cross(w)
	var cosine:=clampf(u.dot(w),-1.0,1.0)
	var sine:=axis.length()
	var rotation:=Basis.IDENTITY
	if sine>0.000000000001:
		rotation=Basis(axis/sine,atan2(sine,cosine))
	elif cosine<0.0:
		var seed:=Vector3.RIGHT if absf(u.x)<0.8 else Vector3.BACK
		rotation=Basis(u.cross(seed).normalized(),PI)
	return Transform3D(rotation,a1-rotation*a0)

static func gear(installation:Dictionary,compression:float,steering:float=0.0,extension:float=1.0)->Dictionary:
	assert(is_finite(compression) and is_finite(steering) and is_finite(extension))
	var lo:=float(installation.compression_range_m[0])
	var hi:=float(installation.compression_range_m[1])
	var c:=clampf(compression,lo,hi)
	var steer:=steering if bool(installation.steering_enabled) else 0.0
	var parts:Dictionary=installation.parts
	var steer_tf:=around(v(installation.steering_pivot_game_xyz),v(installation.steering_axis_game_xyz),steer)
	var lower_tf:=Transform3D(Basis.IDENTITY,v(installation.compression_axis_game_xyz)*c)*steer_tf
	var a0:=v(installation.torque_upper_game_xyz)
	var e0:=v(installation.torque_elbow_game_xyz)
	var b0:=v(installation.torque_lower_game_xyz)
	var direction:=b0+Vector3.UP*c-a0
	var separation:=direction.length()
	var la:=float(installation.torque_link_lengths_m[0])
	var lb:=float(installation.torque_link_lengths_m[1])
	assert(separation>absf(la-lb)+0.0000000001 and separation<la+lb-0.0000000001,"Visual torque-link closure is singular")
	var u:=direction/separation
	var side:=v(installation.torque_elbow_side_game_xyz)
	var outward:=(side-u*side.dot(u)).normalized()
	var along:=(la*la-lb*lb+separation*separation)/(2.0*separation)
	var height:=sqrt(maxf(0.0,la*la-along*along))
	var e_unsteered:=a0+u*along+outward*height
	var a:=steer_tf*a0
	var e:=steer_tf*e_unsteered
	var b:=lower_tf*b0
	var poses:Dictionary={str(parts.fixed):Transform3D.IDENTITY,str(parts.lower):lower_tf,str(parts.torque_a):line_map(a0,e0,a,e),str(parts.torque_b):line_map(e0,b0,e,b)}
	if parts.has("steering_collar"):poses[str(parts.steering_collar)]=steer_tf
	var fold_angle:=0.0
	if installation.has("cover_fold166"):
		var fold:Dictionary=installation.cover_fold166
		var q:=clampf((float(fold.motion_begin_extension)-extension)/float(fold.motion_begin_extension),0.0,1.0)
		q=q*q*(3.0-2.0*q)
		fold_angle=float(fold.stowed_relative_angle_rad)*q
		poses[str(parts.cover)]=lower_tf*around(v(fold.hinge_game_xyz),v(fold.axis_game_xyz),fold_angle)
	if c==0.0 and steer==0.0:
		for group:String in poses:
			if not (group==str(parts.get("cover","")) and fold_angle!=0.0):poses[group]=Transform3D.IDENTITY
	return {"parts":poses,"compression_requested_m":compression,"compression_applied_m":c,"out_of_range":compression<lo or compression>hi,"steering_applied_rad":steer,"cover_fold_angle_rad":fold_angle,"torque_points_game_xyz":[a,e,b],"torque_length_errors_m":[(e-a).length()-la,(b-e).length()-lb]}

static func airstair(rig:Dictionary,fraction:float)->Dictionary:
	if rig.get("schema")!="atr166.visible_airstair.v1":return {}
	var f:=clampf(fraction,0.0,1.0)
	var hinge:=v(rig.main_hinge_game_xyz)
	var main:=around_z(hinge,float(rig.main_open_angle_rad)*f)
	var angle:=lerpf(float(rig.support_closed_angle_rad),float(rig.support_open_angle_rad),f)
	var offset:=Vector3(float(rig.support_length_m)*cos(angle),float(rig.support_length_m)*sin(angle),0.0)-v(rig.support_closed_vector)
	var result:Dictionary={str(rig.main_group):main}
	result[str(rig.rail_group)]=main*Transform3D(Basis.IDENTITY,offset)
	for group:String in rig.support_groups:
		result[group]=main*around_z(v(rig.support_groups[group]),angle-float(rig.support_closed_angle_rad))
	result[str(rig.bridge_group)]=around_z(v(rig.bridge_hinge_game_xyz),float(rig.bridge_open_angle_rad)*f)
	return result

static func nose_bay(rig:Dictionary,extension:float)->Dictionary:
	assert(is_finite(extension))
	var e:=clampf(extension,0.0,1.0)
	var gate:=float(rig.get("nose_root_gate_extension",.95))
	var travel:=clampf((gate-e)/gate,0.0,1.0)
	var extra:=float(rig.get("fitted_extra_lift_m",rig.additional_lift_m))*travel
	var total:float=(float(rig.get("inherited_nominal_lift_m",.65))+float(rig.get("fitted_extra_lift_m",rig.additional_lift_m)))*travel
	var root:=Transform3D(Basis.IDENTITY,Vector3.UP*total)
	var q:=clampf(e/float(rig.covers_fully_open_at_extension),0.0,1.0)
	q=q*q*(3.0-2.0*q)
	var low:=float(rig.get("steering_zero_gain_at_extension",.80))
	var high:=float(rig.get("steering_full_gain_at_extension",.95))
	var steer:=clampf((e-low)/(high-low),0.0,1.0)
	steer=steer*steer*(3.0-2.0*steer)
	var covers:Dictionary={}
	for cover:Dictionary in rig.covers:
		covers[str(cover.group)]=around(v(cover.hinge_game_xyz),v(cover.axis_game_xyz),float(cover.open_angle_rad)*q)
	return {"extension":e,"nose_root_transform":root,"nose_root_translation_game_xyz":Vector3.UP*total,"extra_nose_translation_game_xyz":Vector3.UP*extra,"steering_gain":steer,"cover_transforms":covers,"covers_open_fraction":q}

static func retraction(rig:Dictionary,extension:float)->Dictionary:
	assert(is_finite(extension))
	var e:=clampf(extension,0.0,1.0)
	var roots:Dictionary={}
	var angles:Dictionary={}
	for main:Dictionary in rig.retraction.mains:
		var gate:=float(main.motion_begin_extension)
		var q:=clampf((gate-e)/gate,0.0,1.0)
		q=q*q*(3.0-2.0*q)
		var angle:float=float(main.stowed_angle_rad)*q
		roots[str(main.id)]=Transform3D.IDENTITY if q==0.0 else around(v(main.pivot_game_xyz),v(main.axis_game_xyz),angle)
		angles[str(main.id)]=angle
	var nose:=nose_bay(rig.nose_bay166,e)
	roots["gear_nose"]=nose.nose_root_transform
	if e>=.95:
		for root:Transform3D in roots.values():assert(root==Transform3D.IDENTITY,"Retraction changed active-contact geometry")
	return {"extension":e,"extension_requested":extension,"root_transforms":roots,"steering_gain":nose.steering_gain,"cover_transforms":nose.cover_transforms,"main_angles_rad":angles,"legacy_root_translation_replaced":true,"nose_pose":nose}
