extends "res://family_aircraft.gd"
const CIVIL_TOPOLOGY=preload("res://aircraft_visuals/civil_loft_topology.gd")
const CIVIL_FINISH=preload("res://aircraft_visuals/civil_surface_finish.gd")
var _civil_finish:Dictionary={}
## Shared original mesh construction only. Each subclass supplies independently
## authored source-qualified stations, wing planform, tail, systems and cabin.
## Metres, -Z forward; geometry origin is midpoint of nose-tail envelope.
var spec:Dictionary={}
var stations:Array[Vector4]=[]
var doors:Array[Node3D]=[]
var yokes:Array[Node3D]=[]
var handles:Array[Node3D]=[]
var screen_count:=0
func aircraft_spec()->Dictionary:return {}
func build(profile:Dictionary)->void:
	spec=aircraft_spec();stations.assign(spec.stations);doors.clear();yokes.clear();handles.clear();screen_count=0
	var p:=profile.duplicate(true);p.merge(spec.contract,true);p["family"]="propeller"
	super.build(p)
	_stats.merge({"reference_id":p.reference_id,"public_dimensions_m":Vector3(_span,p.height,_length),"cockpit_display_count":screen_count,"propeller_count":1,"blades_per_propeller":p.propeller_blades,"fixed_gear":p.fixed_gear,"passenger_seats":2 if p.reference_id=="c172s" else 6,"wheel_count":3,"has_operational_ramp":false,"original_geometry":true,"reference_derived_not_cad":true,"independent_geometry_family":p.reference_id,"local_stations_authored":true},true)
func _build_airframe_geometry()->void:
	_eye=spec.contract.cockpit_eye
	_build_shell();_build_wings_tail();_build_powerplant();_build_landing_gear();_build_opening_doors();_build_specific_cockpit();_build_specific_cabin();_civil_add_details()
func _section(z: float) -> Vector3:
	z=clampf(z,stations[0].x,stations.back().x)
	for i in stations.size()-1:
		var a:=stations[i];var b:=stations[i+1]
		if z>b.x:continue
		var w:=b.x-a.x;var t:=(z-a.x)/w;var value:=Vector3.ZERO
		for axis in [1,2,3]:
			var slope:float=(b[axis]-a[axis])/w
			var prior:float=slope if i==0 else (a[axis]-stations[i-1][axis])/(a.x-stations[i-1].x)
			var following:float=slope if i+2>=stations.size() else (stations[i+2][axis]-b[axis])/(stations[i+2].x-b.x)
			var m0:=0.0 if prior*slope<=0.0 else 2.0*prior*slope/(prior+slope)
			var m1:=0.0 if following*slope<=0.0 else 2.0*following*slope/(following+slope)
			value[axis-1]=(2*t*t*t-3*t*t+1)*a[axis]+(t*t*t-2*t*t+t)*w*m0+(-2*t*t*t+3*t*t)*b[axis]+(t*t*t-t*t)*w*m1
		return value
	return Vector3(stations.back().y,stations.back().z,stations.back().w)

func _skin(z:float,angle:float)->Vector3:
	var s:=_section(z);var e:float=spec.get("cross_section_exponent",1.0)
	var point:=Vector3(signf(sin(angle))*pow(absf(sin(angle)),e)*s.x,signf(cos(angle))*pow(absf(cos(angle)),e)*s.y+s.z,z)
	if not spec.contract.fixed_gear and z> -5.10 and z< -3.12:point=_pc12_cockpit_shell(point,s)
	return point
func _pc12_cockpit_shell(point:Vector3,section:Vector3)->Vector3:
	# NGX-specific framed windshield and direct-vision side panes. This is not
	# the newer PRO's frameless arrangement and is not a curved hull glass mask.
	if point.y<=section.z-.12:return point
	var dx:=point.x;var dy:=point.y-section.z;var limit:=100.0
	if dy>.00001:limit=minf(limit,(.90-section.z)/dy)
	if absf(dx)>.00001:limit=minf(limit,.80/absf(dx))
	var denom:=1.50*dy+.3846154*absf(dx)
	if denom>.00001:limit=minf(limit,(maxf(point.z,-4.48)+4.48-1.50*(section.z-.60))/denom)
	var fitted:=Vector3(dx*maxf(.01,limit),section.z+dy*maxf(.01,limit),point.z)
	var blend:=smoothstep(-5.10,-4.48,point.z)*(1-smoothstep(-3.33,-3.12,point.z))*smoothstep(section.z-.12,section.z,point.y)
	var sill:=lerpf(.60,.42,smoothstep(-4.12,-3.94,point.z))
	if absf(dx)>.00001 and denom>.00001 and fitted.y<sill-.02:
		var side_limit:=.80/absf(dx);var front_limit:=(maxf(point.z,-4.48)+4.48-1.50*(section.z-.60))/denom
		var h:=maxf(.12-absf(side_limit-front_limit),0)/.12;var rounded_limit:=minf(side_limit,front_limit)-h*h*.12*.25
		var rounded:=Vector3(dx*rounded_limit,section.z+dy*rounded_limit,point.z)
		fitted=fitted.lerp(rounded,1-smoothstep(sill-.14,sill-.02,fitted.y))
	blend*=smoothstep(.10,sill-.025,fitted.y)
	return point.lerp(fitted,blend)
func _pc12_pane_point(x:float,y:float)->Vector3:
	return Vector3(x,y,-4.48+1.50*(y-.60)+.3846154*absf(x))
func _pc12_glass(point:Vector3)->bool:
	var z:float=-4.48+1.50*(point.y-.60)+.3846154*absf(point.x)
	var front:bool=absf(point.z-z)<.0008 and absf(point.x)>.025 and absf(point.x)<.60 and point.y>.60 and point.y<.84
	var side:bool=absf(absf(point.x)-.80)<.0008 and ((point.z> -3.94 and point.z< -3.62) or (point.z> -3.59 and point.z< -3.40)) and point.y>.42 and point.y<.81
	return front or side

func _y_angle(z:float,y:float)->float:
	if y>=_skin(z,0).y-.000001:return 0.0
	if y<=_skin(z,PI).y+.000001:return PI
	if not spec.contract.fixed_gear and z> -5.10 and z< -3.12:
		var low:=0.0;var high:=PI
		for i in 24:
			var middle:float=(low+high)*.5
			if _skin(z,middle).y>y:low=middle
			else:high=middle
		return (low+high)*.5
	var s:=_section(z);var q:=clampf((y-s.z)/s.y,-1,1)
	return acos(signf(q)*pow(absf(q),1.0/float(spec.get("cross_section_exponent",1.0))))
func _feature_y(feature:Dictionary,z:float,upper:bool,interval_z:float)->float:
	if feature.get("kind","")=="windscreen" and not spec.contract.fixed_gear:return .84 if upper else .42
	if feature.get("kind","")=="window" and not spec.contract.fixed_gear:
		var radius:=.052;var edge:=minf(z-float(feature.z0),float(feature.z1)-z)
		var corner:=radius-sqrt(maxf(0,radius*radius-pow(radius-clampf(edge,0,radius),2)))
		return float(feature.y1)-corner if upper else float(feature.y0)+corner
	# The NGX forward windshield starts at the cowling crown. A constant
	# low sill cut through the nose sides and exposed the engine shell inside.
	if not upper and feature.get("kind","")=="windscreen" and not spec.contract.fixed_gear and z<float(spec.header_z):
		var nose:=_section(float(feature.z0))
		return lerpf(nose.y+nose.z-0.018,float(feature.y0),clampf(inverse_lerp(float(feature.z0),float(spec.header_z),z),0,1))
	if upper and feature.get("kind","")=="windscreen" and interval_z<float(spec.header_z):
		var s:=_section(z);return s.y+s.z
	return float(feature.y1 if upper else feature.y0)
func _civil_boundary_angle(b:Dictionary,z:float,mid:float)->float:
	if b.get("civil_roof",false):return _civil_ray_angle(clampf((z+4.48-1.50*(.90-.60))/.3846154,0,.80),.90,z)
	var angle:=_y_angle(z,_boundary(b,z,mid))
	if not spec.contract.fixed_gear and b.get("kind","")!="top" and z>=-4.58001 and z<=-3.36999:angle=maxf(angle,_civil_boundary_angle({"civil_roof":true},z,mid))
	return angle
func _civil_planar_normal(points:Array[Vector3],side:float)->Vector3:
	if spec.contract.fixed_gear:return Vector3.ZERO
	var front:=true;var upper:=true;var lateral:=true
	for p in points:
		if p.z< -4.48 or p.z> -3.12:return Vector3.ZERO
		front=front and absf(p.z+4.48-1.50*(p.y-.60)-.3846154*absf(p.x))<.00015
		upper=upper and absf(p.y-.90)<.00015
		lateral=lateral and absf(absf(p.x)-.80)<.00015
	if upper:return Vector3.UP
	if front:return Vector3(.3846154*side,1.50,-1).normalized()
	if lateral:return Vector3(side,0,0)
	return Vector3.ZERO

func _civil_ray_angle(x:float,y:float,z:float)->float:
	var sec:=_section(z);var e:float=spec.get("cross_section_exponent",1.0)
	return atan2(pow(absf(x)/maxf(.00001,sec.x),1/e),signf(y-sec.z)*pow(absf(y-sec.z)/maxf(.00001,sec.y),1/e))
func _civil_ring_grid(z:float)->Array[float]:
	var values:Array[float]=[]
	for i in 33:values.append(PI*float(i)/32)
	for yy in [float(spec.stripe_y)-.035,float(spec.stripe_y)+.035]:values.append(_y_angle(z,yy))
	for f in spec.features:
		if z>=float(f.z0)-.00001 and z<=float(f.z1)+.00001:
			for upper in [true,false]:values.append(_y_angle(z,_boundary({"feature":f,"upper":upper},z,z)))
	if not spec.contract.fixed_gear:
		if z>=-4.58001 and z<=-3.36999:
			for key in ["front_low","front_high","front_inner","front_outer","front_side_crease","side_low","side_high"]:values.append(_y_angle(z,_boundary({"civil_pane":key},z,z)))
		if z> -4.48 and z< -3.12:
			values.append(_civil_ray_angle(.80,.90,z));values.append(_civil_ray_angle(clampf((z+4.48-1.50*(.90-.60))/.3846154,0,.80),.90,z))
	return CIVIL_TOPOLOGY.sorted_unique(values)

func _build_shell()->void:
	var fuselage:=_component("fuselage");var engine:=_component("engine_0")
	_glazing.reparent(fuselage);_interior.reparent(fuselage)
	var buckets:Dictionary={}
	for key in ["body","stripe","glass","engine","engine_stripe"]:
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);buckets[key]=st
	var rings:Array[float]=[]
	for s in stations:rings.append(s.x)
	var start:float=stations[0].x;var finish:float=stations.back().x
	for i in ceili((finish-start)/0.10)+1:rings.append(minf(finish,start+float(i)*0.10))
	rings.append(float(spec.header_z));rings.append(float(spec.engine_end))
	if not spec.contract.fixed_gear:
		for z in [-5.10,-4.48,-3.94,-3.62,-3.59,-3.40,-3.33,-3.12]:rings.append(z)
		for x in [.025,.60,.80]:
			for y in [.42,.60,.81,.84,float(spec.stripe_y)-.035,float(spec.stripe_y)+.035]:
				var zz:=_pc12_pane_point(x,y).z
				if zz> -4.58 and zz< -3.37:rings.append(zz)
		rings.append(_pc12_pane_point(.80,.81).z)
	for f in spec.features:
		rings.append(float(f.z0));rings.append(float(f.z1))
		if f.kind=="window" and not spec.contract.fixed_gear:
			for edge in [.016,.032,.052]:rings.append(float(f.z0)+edge);rings.append(float(f.z1)-edge)
	rings.sort()
	var ring_grids:Dictionary={}
	for z in rings:ring_grids[z]=_civil_ring_grid(z)
	for i in rings.size()-1:
		var za:=rings[i];var zb:=rings[i+1];var zm:=(za+zb)*0.5
		if zb-za<0.00001:continue
		var active:Array=[]
		for f in spec.features:
			if zm>float(f.z0) and zm<float(f.z1):active.append(f)
		var boundaries:Array=[{"kind":"top"},{"kind":"bottom"},{"y":float(spec.stripe_y)-0.035},{"y":float(spec.stripe_y)+0.035}]
		for f in active:boundaries.append({"feature":f,"upper":false});boundaries.append({"feature":f,"upper":true})
		if not spec.contract.fixed_gear and zm> -4.58 and zm< -3.37:
			for key in ["front_low","front_high","front_inner","front_outer","front_side_crease","side_low","side_high"]:boundaries.append({"civil_pane":key})
			boundaries.append({"civil_roof":true})
		boundaries.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
			var aa:=_civil_boundary_angle(a,zm,zm);var bb:=_civil_boundary_angle(b,zm,zm)
			if absf(aa-bb)>.000001:return aa<bb
			return _civil_boundary_angle(a,za,zm)+_civil_boundary_angle(a,zb,zm)<_civil_boundary_angle(b,za,zm)+_civil_boundary_angle(b,zb,zm))
		for k in boundaries.size()-1:
			var aa:=_civil_boundary_angle(boundaries[k],za,zm);var ab:=_civil_boundary_angle(boundaries[k+1],za,zm)
			var ba:=_civil_boundary_angle(boundaries[k],zb,zm);var bb:=_civil_boundary_angle(boundaries[k+1],zb,zm)
			for side in [-1.0,1.0]:
				for triangle:Array in CIVIL_TOPOLOGY.strip(za,zb,aa,ab,ba,bb,ring_grids[za],ring_grids[zb]):
					var az:float=(triangle[0].x+triangle[1].x+triangle[2].x)/3;var am:float=(triangle[0].y+triangle[1].y+triangle[2].y)/3*side;var p:=_skin(az,am);var kind:=""
					for f in active:
						if float(f.get("side",0))!=0 and float(f.side)!=side:continue
						if p.y>_feature_y(f,az,false,zm)+.00001 and p.y<_feature_y(f,az,true,zm)-.00001:
							if f.kind=="door":kind="door";break
							if f.kind=="windscreen" and not spec.contract.fixed_gear:
								if _pc12_glass(p):kind="glass"
							elif f.kind=="windscreen" or absf(sin(am))>.55:kind="glass"
					if kind=="door":continue
					var is_engine:bool=az<float(spec.engine_end);var stripe:bool=absf(p.y-float(spec.stripe_y))<.035
					var target:SurfaceTool=buckets.glass if kind=="glass" else buckets.engine_stripe if is_engine and stripe else buckets.engine if is_engine else buckets.stripe if stripe else buckets.body
					var points:Array[Vector3]=[]
					for q:Vector2 in triangle:points.append(_skin(q.x,q.y*side))
					var flat_normal:=_civil_planar_normal(points,side)
					for index in ([0,1,2] if side>0 else [0,2,1]):
						var q:Vector2=triangle[index];q.y*=side
						var tangent:=_skin(q.x,q.y+.002)-_skin(q.x,q.y-.002);var axial:=_skin(minf(finish,q.x+.002),q.y)-_skin(maxf(start,q.x-.002),q.y)
						target.set_normal(flat_normal if flat_normal!=Vector3.ZERO else axial.cross(tangent).normalized());target.add_vertex(_skin(q.x,q.y))
	_surface(fuselage,buckets.body,"paint");_surface(fuselage,buckets.stripe,"accent");_surface(_glazing,buckets.glass,"glass")
	_surface(engine,buckets.engine,"paint");_surface(engine,buckets.engine_stripe,"accent")
	# A few intentional posts, never a per-tessellation-cell rod lattice.
	if bool(spec.get("center_post",true)):
		if not spec.contract.fixed_gear:_strut(_interior,_pc12_pane_point(0,.60),_pc12_pane_point(0,.84),.009,"civil_seal")
		else:
			var top:=_section(float(spec.header_z));_strut(_interior,Vector3(0,spec.windshield_sill_y,spec.windshield_start),Vector3(0,top.y+top.z-.015,spec.header_z),.012,"dark")
func _boundary(b:Dictionary,z:float,mid:float)->float:
	var s:=_section(z);var y:float=b.get("y",0.0)
	if b.get("kind","")=="top":return _skin(z,0).y
	if b.get("kind","")=="bottom":return _skin(z,PI).y
	if b.has("feature"):y=_feature_y(b.feature,z,bool(b.upper),mid)
	if b.has("civil_pane"):
		match str(b.civil_pane):
			"front_low":y=.60
			"front_high":y=.84
			"front_inner":y=(z+4.48-.3846154*.025)/1.50+.60
			"front_outer":y=(z+4.48-.3846154*.60)/1.50+.60
			"front_side_crease":y=(z+4.48-.3846154*.80)/1.50+.60
			"side_low":y=.42
			"side_high":y=.81
	return clampf(y,_skin(z,PI).y,_skin(z,0).y)
func _wing_point(g:Dictionary,side:float,t:float,u:float,upper:float)->Vector3:
	var taper_t:=smoothstep(0.52,1.0,t) if spec.contract.reference_id=="c172s" else t
	var chord:float=float(g.chord)*lerpf(1.0,float(g.taper),taper_t)
	var thick:=5.0*0.115*chord*(0.2969*sqrt(u)-0.126*u-0.3516*u*u+0.2843*u*u*u-0.1036*pow(u,4))
	return Vector3(side*lerpf(_radius*0.7,float(g.span)*0.5,t),float(g.y)+float(g.rise)*t+upper*thick,float(g.z)+float(g.sweep)*t+(u-0.3)*chord)
func _wing(parent:Node3D,side:float,span:float,y:float,root_z:float,chord:float,sweep:float,taper:float,dihedral:float) -> void:
	# Build an actual moving flap section; no fixed trailing-wing slab remains
	# behind the deflected flap and every edge follows the tapered airfoil.
	var g:={"span":span,"y":y,"z":root_z,"chord":chord,"sweep":sweep,"taper":taper,"rise":dihedral}
	var body:=SurfaceTool.new();body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moving:=SurfaceTool.new();moving.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flap:=Node3D.new();flap.name="AirfoilTrailingFlap";flap.position=(_wing_point(g,side,0.16,0.78,0)+_wing_point(g,side,0.60,0.78,0))*0.5;parent.add_child(flap);_flaps.append(flap)
	if not spec.contract.fixed_gear:
		flap.set_meta("hinge_axis",(_wing_point(g,side,0.60,0.78,0)-_wing_point(g,side,0.16,0.78,0)).normalized()*side)
	var ts:Array[float]=[0.0,0.08,0.16,0.28,0.40,0.50,0.60,0.72,0.86,1.0]
	var us:Array[float]=[0.78]
	for j in 29:us.append((1.0-cos(float(j)/28.0*PI))*0.5)
	us.sort()
	for i in ts.size()-1:
		for j in us.size()-1:
			var is_flap:bool=(ts[i]+ts[i+1])*0.5>0.16 and (ts[i]+ts[i+1])*0.5<0.60 and (us[j]+us[j+1])*0.5>0.78
			var target:=moving if is_flap else body
			for upper in [-1.0,1.0]:
				var points:Array[Vector3]=[];var normals:Array[Vector3]=[]
				for pair in [Vector2(ts[i],us[j]),Vector2(ts[i+1],us[j]),Vector2(ts[i+1],us[j+1]),Vector2(ts[i],us[j+1])]:
					var t:float=pair.x;var u:float=pair.y
					points.append(_wing_point(g,side,t,u,upper)-(flap.position if is_flap else Vector3.ZERO))
					var dt:=_wing_point(g,side,minf(1,t+0.001),u,upper)-_wing_point(g,side,maxf(0,t-0.001),u,upper)
					var du:=_wing_point(g,side,t,minf(1,u+0.001),upper)-_wing_point(g,side,t,maxf(0,u-0.001),upper)
					normals.append((du.cross(dt)*side*upper).normalized())
				for index in ([0,1,2,0,2,3] if side*upper>0 else [0,2,1,0,3,2]):target.set_normal(normals[index]);target.add_vertex(points[index])
	# Closed tips, moving-flap end ribs and hinge faces.
	for j in us.size()-1:
		_quad(body,_wing_point(g,side,1,us[j],1),_wing_point(g,side,1,us[j],-1),_wing_point(g,side,1,us[j+1],-1),_wing_point(g,side,1,us[j+1],1))
		if us[j]>=0.78:
			for t in [0.16,0.60]:
				var a:=_wing_point(g,side,t,us[j],1);var b:=_wing_point(g,side,t,us[j],-1);var c:=_wing_point(g,side,t,us[j+1],-1);var d:=_wing_point(g,side,t,us[j+1],1)
				_quad(body,a,b,c,d);_quad(moving,a-flap.position,b-flap.position,c-flap.position,d-flap.position)
	for i in ts.size()-1:
		if ts[i]>=0.16 and ts[i+1]<=0.60:
			var a:=_wing_point(g,side,ts[i],0.78,1);var b:=_wing_point(g,side,ts[i],0.78,-1);var c:=_wing_point(g,side,ts[i+1],0.78,-1);var d:=_wing_point(g,side,ts[i+1],0.78,1)
			_quad(body,a,b,c,d);_quad(moving,a-flap.position,b-flap.position,c-flap.position,d-flap.position)
	_surface(parent,body,"paint");_surface(flap,moving,"paint")
	if not spec.contract.fixed_gear:
		# Thin boot follows the existing airfoil rather than a rectangular slab.
		var boot:=SurfaceTool.new();boot.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 20:
			for upper in [-1.0,1.0]:
				var ta:=float(i)/20;var tb:=float(i+1)/20;var us_boot:Array[float]=[.001,.016,.040,.080]
				for j in us_boot.size()-1:
					var a:=_wing_point(g,side,ta,us_boot[j],upper)+Vector3(0,upper*.002,0);var b:=_wing_point(g,side,tb,us_boot[j],upper)+Vector3(0,upper*.002,0)
					var c:=_wing_point(g,side,tb,us_boot[j+1],upper)+Vector3(0,upper*.002,0);var d:=_wing_point(g,side,ta,us_boot[j+1],upper)+Vector3(0,upper*.002,0)
					_quad(boot,a,b,c,d)
		_surface(parent,boot,"civil_boot")
	if spec.contract.fixed_gear:
		# Continue the authored root airfoil into the center section. High wings do
		# not carry the former oversized ellipsoid fairing; existing outer wing and
		# flap vertices/hinges are untouched.
		var root_bridge:=SurfaceTool.new();root_bridge.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in us.size()-1:
			for upper in [-1.0,1.0]:
				var a:=_wing_point(g,side,0,us[j],upper);var d:=_wing_point(g,side,0,us[j+1],upper)
				var b:=Vector3(0,a.y,a.z);var c:=Vector3(0,d.y,d.z)
				if side*upper>0:_quad(root_bridge,a,b,c,d)
				else:_quad(root_bridge,a,d,c,b)
		_surface(parent,root_bridge,"civil_fairing")
	else:
		_sphere(parent,Vector3(side*_radius*0.85,y-0.04,root_z+chord*0.06),Vector3(_radius*0.84,_radius*0.37,chord*1.04),"paint")
	for ends in [Vector2(0.16,0.60),Vector2(0.68,0.96)]:
		var u:=0.78 if ends.x<0.2 else 0.82
		_strut(parent,_wing_point(g,side,ends.x,u,1)+Vector3(0,0.007,0),_wing_point(g,side,ends.y,u,1)+Vector3(0,0.007,0),0.006,"dark")

func _build_wings_tail()->void:
	var c:Dictionary=spec.contract
	for side in [-1.0,1.0]:
		var wing:=_component("wing_left" if side<0 else "wing_right")
		_wing(wing,side,_span,c.wing_y,c.wing_z,spec.wing_chord,spec.wing_sweep,spec.wing_taper,spec.wing_rise)
		if bool(c.fixed_gear):_strut(wing,Vector3(side*0.48,-0.31,-1.87),Vector3(side*3.25,c.wing_y+0.04,-1.70),0.032,"paint")
		else:_panel(wing,[Vector3(side*8.0,-0.21,-1.96),Vector3(side*8.12,0.18,-1.76),Vector3(side*8.12,0.16,-1.28),Vector3(side*8.0,-0.21,-1.00)],Vector3(0.025,0,0),"accent")
		_sphere(wing,Vector3(side*(_span*0.5-0.03),float(c.wing_y)+float(spec.wing_rise),float(c.wing_z)+float(spec.wing_sweep)),Vector3(0.045,0.035,0.06),"red" if side<0 else "green")
	var fin:=_component("tail_vertical");var fin_points:Array[Vector3]=[];fin_points.assign(spec.fin);_panel(fin,fin_points,Vector3(spec.fin_thickness,0,0),"accent")
	var tail:=_component("tail_horizontal")
	for side in [-1.0,1.0]:
		var half:float=c.horizontal_tail_span_m*0.5;var z:float=spec.tail_z;var y:float=spec.tail_y
		_panel(tail,[Vector3(side*0.06,y,z-spec.tail_chord*0.35),Vector3(side*half,y+0.025,z+spec.tail_sweep),Vector3(side*half,y+0.025,z+spec.tail_sweep+spec.tail_chord*0.50),Vector3(side*0.06,y,z+spec.tail_chord*0.65)],Vector3(0,0.055,0),"paint")
		_strut(tail,Vector3(side*0.1,y+0.03,z+spec.tail_chord*0.35),Vector3(side*(half-0.04),y+0.055,z+spec.tail_sweep+spec.tail_chord*0.30),0.006,"dark")
func _build_propeller_blades(parent:Node3D,radius:float,count:int)->void:
	if not spec.contract.fixed_gear:super._build_propeller_blades(parent,radius,count);return
	# The Skyhawk's straight fixed-pitch McCauley blades differ from the NGX's
	# swept composite Hartzell blades; this is original outline geometry.
	for side in [-1.0,1.0]:
		var pts:Array[Vector3]=[Vector3(-0.055,side*radius*0.12,0),Vector3(-0.082,side*radius*0.38,0),Vector3(-0.056,side*radius*0.94,0),Vector3(0.012,side*radius,0),Vector3(0.060,side*radius*0.95,0),Vector3(0.076,side*radius*0.40,0),Vector3(0.046,side*radius*0.12,0)]
		_panel(parent,pts,Vector3(0,0,0.014),"dark")
		_box(parent,Vector3(0,side*radius*0.957,0.010),Vector3(0.085,radius*0.035,0.005),"white")
func _build_powerplant()->void:
	var c:Dictionary=spec.contract;var engine:Node3D=_parts.engine_0
	var front:Vector4=stations[0];_cylinder(engine,Vector3(0,front.w,front.x+0.005),Vector3(front.y*2,0.02,front.z*2),"paint",Vector3(PI/2,0,0))
	var prop:=Node3D.new();prop.name="SingleEnginePropeller";prop.position=Vector3(0,spec.prop_y,spec.prop_z);engine.add_child(prop);_propellers.append(prop)
	_build_propeller_blades(prop,float(c.propeller_diameter)*0.5,int(c.propeller_blades))
	_mesh(engine,CIVIL_FINISH.spinner_mesh(),Vector3(0,spec.prop_y,spec.spinner_z),Vector3(spec.spinner_diameter,spec.spinner_diameter,spec.spinner_length),"civil_chrome")
	if bool(c.fixed_gear):
		for side in [-1.0,1.0]:_sphere(engine,Vector3(side*0.25,0.10,front.x-0.014),Vector3(0.18,0.12,0.025),"dark")
		_box(engine,Vector3(0,-0.25,spec.prop_z+0.29),Vector3(0.20,0.13,0.12),"dark")
	else:
		_box(engine,Vector3(0,-0.33,spec.prop_z+0.55),Vector3(0.47,0.23,0.14),"dark")
		for side in [-1.0,1.0]:_cylinder(engine,Vector3(side*0.43,-0.02,spec.prop_z+0.72),Vector3(0.22,0.48,0.22),"metal",Vector3(PI/2,0,side*0.18))
func _build_landing_gear()->void:
	var c:Dictionary=spec.contract
	for i in 3:
		var side:float=-1 if i==0 else 1 if i==1 else 0;var nose:=i==2
		var part:=_component("gear_nose" if nose else "gear_left" if i==0 else "gear_right")
		var node:=Node3D.new();node.name="Undercarriage";part.add_child(node);node.set_meta("gear_origin",Vector3.ZERO);_gear.append(node)
		var wheel:=Vector3(side*c.gear_track,-c.gear_height+(spec.nose_wheel_radius if nose else spec.main_wheel_radius),c.gear_nose_z if nose else c.gear_main_z)
		var mount:=Vector3(0 if nose else side*(0.36 if c.fixed_gear else c.gear_track-0.35),-0.32 if c.fixed_gear else -0.42 if nose else -0.69,wheel.z-(0.10 if nose else 0.15))
		node.position=mount;node.set_meta("gear_origin",mount)
		wheel-=mount;mount=Vector3.ZERO
		_strut(node,mount,wheel,0.038 if c.fixed_gear else 0.063,"metal")
		var wr:float=spec.nose_wheel_radius if nose else spec.main_wheel_radius
		_cylinder(node,wheel,Vector3(wr*2,0.15 if c.fixed_gear else 0.23,wr*2),"rubber",Vector3(0,0,PI/2))
		for sx in [-1.0,1.0]:_cylinder(node,wheel+Vector3(sx*(0.079 if c.fixed_gear else 0.119),0,0),Vector3(wr*1.1,0.018,wr*1.1),"metal",Vector3(0,0,PI/2))
		if not c.fixed_gear:
			_strut(node,mount+Vector3(0,0,0.38),wheel+Vector3(0,0.17,0),0.029,"metal")
			_box(part,Vector3(side*c.gear_track,-0.67,c.gear_nose_z if nose else c.gear_main_z),Vector3(0.38,0.06,0.62),"dark")
func _build_opening_doors()->void:
	for f:Dictionary in spec.features:
		if f.kind!="door":continue
		var side:float=f.side;var hinge:=Vector3(_side_x(f.y1,f.z0)*side,f.y1,f.z0)
		if f.hinge=="bottom":hinge=Vector3(_side_x(f.y0,(f.z0+f.z1)*0.5)*side,f.y0,(f.z0+f.z1)*0.5)
		var door:=Node3D.new();door.name="Door";door.position=hinge;door.set_meta("hinge_kind",f.hinge);door.set_meta("side",side);_parts.fuselage.add_child(door);doors.append(door)
		var solid:=SurfaceTool.new();solid.begin(Mesh.PRIMITIVE_TRIANGLES);var glass:=SurfaceTool.new();glass.begin(Mesh.PRIMITIVE_TRIANGLES)
		var window:Rect2=f.get("window_rect",Rect2())
		if f.get("glazed",false):window=Rect2(lerpf(f.z0,f.z1,2.0/12),lerpf(f.y0,f.y1,7.0/12),(f.z1-f.z0)*8.0/12,(f.y1-f.y0)*5.0/12)
		var zs:Array[float]=[];var ys:Array[float]=[]
		for i in 13:zs.append(lerpf(f.z0,f.z1,float(i)/12));ys.append(lerpf(f.y0,f.y1,float(i)/12))
		if window.has_area():zs.append(window.position.x);zs.append(window.end.x);ys.append(window.position.y);ys.append(window.end.y)
		zs.sort();ys.sort()
		for zi in zs.size()-1:
			for yi in ys.size()-1:
				var z0:=zs[zi];var z1:=zs[zi+1];var y0:=ys[yi];var y1:=ys[yi+1]
				if z1-z0<0.00001 or y1-y0<0.00001:continue
				var glazed:bool=window.has_area() and window.has_point(Vector2((z0+z1)*0.5,(y0+y1)*0.5))
				var pts:Array[Vector3]=[]
				for yz in [Vector2(y0,z0),Vector2(y1,z0),Vector2(y1,z1),Vector2(y0,z1)]:pts.append(Vector3(side*(_side_x(yz.x,yz.y)+0.006),yz.x,yz.y)-hinge)
				_quad(glass if glazed else solid,pts[0],pts[1],pts[2],pts[3])
		_surface(door,solid,"paint");_surface(door,glass,"glass")
		for ends in [[Vector2(f.y0,f.z0),Vector2(f.y1,f.z0)],[Vector2(f.y1,f.z0),Vector2(f.y1,f.z1)],[Vector2(f.y1,f.z1),Vector2(f.y0,f.z1)],[Vector2(f.y0,f.z1),Vector2(f.y0,f.z0)]]:
			var a:Vector2=ends[0];var b:Vector2=ends[1];_strut(_parts.fuselage,Vector3(side*_side_x(a.x,a.y),a.x,a.y),Vector3(side*_side_x(b.x,b.y),b.x,b.y),0.008,"dark")
		if f.hinge=="bottom":
			for j in 4:
				var tread:=Node3D.new();tread.name="FoldingAirstairTread";tread.position=Vector3(0.025,0.20+j*0.30,0);tread.set_meta("airstair_tread",true);door.add_child(tread)
				_box(tread,Vector3.ZERO,Vector3(0.22,0.035,(f.z1-f.z0)*0.82),"metal")
func _side_x(y:float,z:float)->float:return absf(_skin(z,_y_angle(z,y)).x)
func _build_specific_cockpit()->void:
	var pc:bool=not spec.contract.fixed_gear;var z:float=spec.panel_z;var y:float=spec.panel_y;var width:float=spec.panel_width
	var outline:Array[Vector3]=[Vector3(-width/2,y-0.20,z),Vector3(width/2,y-0.20,z),Vector3(width/2,y+0.15,z),Vector3(width*0.34,y+0.24,z),Vector3(-width*0.34,y+0.24,z),Vector3(-width/2,y+0.15,z)]
	for i in outline.size():outline[i].x=clampf(outline[i].x,-_side_x(outline[i].y,z)*0.94,_side_x(outline[i].y,z)*0.94)
	_panel(_interior,outline,Vector3(0,0,0.065),"panel")
	_build_cowl_closeout(z,y+0.225,width)
	_display_viewport=SubViewport.new();_display_viewport.name="SingleEngineLiveAvionics";_display_viewport.size=Vector2i(1536,512);_display_viewport.disable_3d=true;_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_display_viewport)
	_display_canvas=preload("res://aircraft_visuals/single_engine_instruments.gd").new();_display_viewport.add_child(_display_canvas)
	var screens:Array=[Vector3(-0.44,0.01,0),Vector3(0.44,0.01,0),Vector3(0,0.115,1),Vector3(0,-0.11,2)] if pc else [Vector3(-0.255,0,0),Vector3(0.255,0,1)]
	for pos:Vector3 in screens:
		var size:=Vector2(0.265,0.205) if pc else Vector2(0.211,0.158)
		_box(_interior,Vector3(pos.x,y+pos.y,z+0.044),Vector3(size.x+0.042,size.y+0.04,0.022),"dark")
		var screen:=MeshInstance3D.new();screen.name="LiveSingleDisplay%d"%screen_count;screen_count+=1;var quad:=QuadMesh.new();quad.size=size;screen.mesh=quad;screen.position=Vector3(pos.x,y+pos.y,z+0.058)
		var mat:=StandardMaterial3D.new();mat.albedo_texture=_display_viewport.get_texture();mat.uv1_scale=Vector3(1.0/3,1,1);mat.uv1_offset=Vector3(pos.z/3,0,0);mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;screen.material_override=mat;_interior.add_child(screen)
		for side in [-1.0,1.0]:_cylinder(_interior,Vector3(pos.x+side*(size.x*0.5+0.013),y+pos.y-size.y*0.48,z+0.070),Vector3(0.021,0.023,0.021),"metal",Vector3(PI/2,0,0))
	if not pc:
		_box(_interior,Vector3(0,y+0.03,z+0.047),Vector3(0.11,0.22,0.025),"dark")
		for yy in [-0.04,0.025,0.09]:_box(_interior,Vector3(0,y+yy,z+0.064),Vector3(0.09,0.025,0.007),"screen")
	for side in [-1.0,1.0]:
		var x:float=side*(0.38 if pc else 0.25);_seat(Vector3(x,spec.floor_y+0.31,_eye.z+0.22),0.47 if pc else 0.42)
		var yoke:=Node3D.new();yoke.position=Vector3(x,y-0.13,_eye.z-0.28);_interior.add_child(yoke);yokes.append(yoke)
		_strut(yoke,Vector3(0,-0.17,-0.15),Vector3.ZERO,0.022,"metal")
		for hand in [-1.0,1.0]:_strut(yoke,Vector3.ZERO,Vector3(hand*0.12,0.025,0),0.018,"dark");_strut(yoke,Vector3(hand*0.12,0.025,0),Vector3(hand*0.13,0.12,0),0.022,"dark")
		for pedal in [-1.0,1.0]:_box(_interior,Vector3(x+pedal*0.075,spec.floor_y+0.10,z+0.13),Vector3(0.12,0.04,0.14),"metal",Vector3(-0.30,0,0))
	if pc:
		_box(_interior,Vector3(0,spec.floor_y+0.30,_eye.z-0.05),Vector3(0.22,0.55,0.68),"panel")
		var handle:=Node3D.new();handle.position=Vector3(0,y-0.14,_eye.z-0.02);_interior.add_child(handle);handles.append(handle);_strut(handle,Vector3.ZERO,Vector3(0,0.14,0),0.014,"metal");_sphere(handle,Vector3(0,0.15,0),Vector3(0.09,0.045,0.055),"dark")
	else:
		for i in 2:_cylinder(_interior,Vector3(-0.045+i*0.09,y-0.145,z+0.13),Vector3(0.047,0.09,0.047),"dark" if i==0 else "red",Vector3(PI/2,0,0))
func _build_cowl_closeout(panel_z:float,rear_y:float,width:float)->void:
	# The real cockpit has a closed instrument/glare deck and firewall between
	# the occupants and engine bay. Join the fitted panel to the existing cowl
	# crown; the exterior nose and authored pilot eye remain unchanged.
	var front_z:=float(spec.windshield_start)-0.015;var back_z:=panel_z+0.02
	var section:=_section(front_z);var half:=minf(width*0.41,_side_x(rear_y,back_z)*0.93)
	var deck:=SurfaceTool.new();deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	if spec.contract.fixed_gear:
		for i in 32:
			var xa:=lerpf(-half,half,float(i)/32);var xb:=lerpf(-half,half,float(i+1)/32)
			var ya:=_upper_skin_y(front_z,xa)-.007
			var yb:=_upper_skin_y(front_z,xb)-.007
			_quad(deck,Vector3(xa,rear_y,back_z),Vector3(xb,rear_y,back_z),Vector3(xb,yb,front_z),Vector3(xa,ya,front_z))
	else:
		for row in 12:
			var za:=lerpf(front_z,back_z,float(row)/12);var zb:=lerpf(front_z,back_z,float(row+1)/12)
			for i in 32:
				var xa:=lerpf(-half,half,float(i)/32);var xb:=lerpf(-half,half,float(i+1)/32);var points:Array[Vector3]=[]
				for xz in [Vector2(xa,za),Vector2(xb,za),Vector2(xb,zb),Vector2(xa,zb)]:
					var t:=inverse_lerp(front_z,back_z,xz.y);var forward_y:=_upper_skin_y(front_z,xz.x)-.014
					var y:=minf(lerpf(forward_y,rear_y,t),_upper_skin_y(xz.y,xz.x)-.014);points.append(Vector3(xz.x,y,xz.y))
				_quad(deck,points[3],points[2],points[1],points[0])
	_surface(_interior,deck,"dark")
	var firewall:Array[Vector3]=[]
	for i in 48:
		var angle:=TAU*float(i)/48;var point:=_skin(front_z,angle);point.x*=.98;point.y=section.z+(point.y-section.z)*.98;point.z=front_z-.008;firewall.append(point)
	_panel(_interior,firewall,Vector3(0,0,0.012),"panel")
func _upper_skin_y(z:float,x:float)->float:
	var low:=0.0;var high:=PI*.5
	for i in 24:
		var middle:float=(low+high)*.5
		if _skin(z,middle).x<absf(x):low=middle
		else:high=middle
	return _skin(z,(low+high)*.5).y
func _seat(pos:Vector3,width:float)->void:
	_box(_interior,pos,Vector3(width,0.12,0.42),"seat");_box(_interior,pos+Vector3(0,0.30,0.20),Vector3(width,0.58,0.08),"seat",Vector3(-0.08,0,0));_box(_interior,pos+Vector3(0,0.63,0.22),Vector3(width*0.65,0.15,0.10),"dark")
func _build_specific_cabin()->void:
	var front:float=spec.floor_z0;var back:float=spec.floor_z1
	# Interior floor follows the available body section, so neither cockpit
	# footwell nor taper can protrude through the outer skin.
	var deck:=SurfaceTool.new();deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 80:
		var z0:=lerpf(front,back,float(i)/80);var z1:=lerpf(front,back,float(i+1)/80)
		var s0:=_section(z0);var s1:=_section(z1)
		var y0:=maxf(float(spec.floor_y),s0.z-s0.y+0.075);var y1:=maxf(float(spec.floor_y),s1.z-s1.y+0.075)
		var w0:=minf(float(spec.floor_width)*0.5,_side_x(y0-0.035,z0)*0.94);var w1:=minf(float(spec.floor_width)*0.5,_side_x(y1-0.035,z1)*0.94)
		_quad(deck,Vector3(-w0,y0,z0),Vector3(w0,y0,z0),Vector3(w1,y1,z1),Vector3(-w1,y1,z1))
		_quad(deck,Vector3(w0,y0-0.035,z0),Vector3(-w0,y0-0.035,z0),Vector3(-w1,y1-0.035,z1),Vector3(w1,y1-0.035,z1))
	_surface(_interior,deck,"floor")
	for row:float in spec.seat_rows:
		for side in [-1.0,1.0]:_seat(Vector3(side*spec.seat_x,spec.floor_y+0.30,row),spec.seat_width)
	if not spec.contract.fixed_gear:
		for i in 2:
			var box:=Node3D.new();box.position=Vector3(0,spec.floor_y+0.22,2.55+i*0.43);_interior.add_child(box);_payload.append(box);_box(box,Vector3.ZERO,Vector3(0.65,0.43,0.39),"cargo")
func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,nacelle:float=0.0)->void:
	if bool(spec.contract.fixed_gear):_telemetry["gear_extension"]=1.0
	_telemetry["piston_engine"]=bool(spec.contract.fixed_gear)
	super.animate(dt,engine_spool,gear_down,flaps,nacelle)
	for i in _gear.size():
		var retract:=0.0 if spec.contract.fixed_gear else 1.0-_gear_fraction
		_gear[i].position=_gear[i].get_meta("gear_origin")+Vector3((-1 if i==1 else 1 if i==0 else 0)*retract*0.12,retract*(0.40 if i<2 else 1.25),0)
		_gear[i].rotation.z=retract*(1.50 if i==0 else -1.50 if i==1 else 0.0)
		_gear[i].rotation.y= -float(_telemetry.get("wheel_steering_by_id",{}).get("gear_nose",0.0))*_gear_fraction if i==2 else 0.0
	var angles:Array=spec.contract.flap_angle_degrees;var v:=clampf(float(_telemetry.get("flap_extension",flaps)),0,angles.size()-1);var lo:=mini(floori(v),angles.size()-2);var angle:=lerpf(float(angles[lo]),float(angles[lo+1]),v-lo)
	for flap in _flaps:
		if flap.has_meta("hinge_axis"):flap.basis=Basis(Vector3(flap.get_meta("hinge_axis")),deg_to_rad(angle))
		else:flap.rotation.x=deg_to_rad(angle)
		flap.set_meta("actual_flap_angle_degrees",angle)
	for door in doors:
		if door.get_meta("hinge_kind")=="front":door.rotation.y=float(door.get_meta("side"))*_door_fraction*1.65
		else:door.rotation.z= -_door_fraction*(1.70 if door.get_meta("hinge_kind")=="top" else -2.48)
		for tread in door.get_children():
			if tread is Node3D and tread.has_meta("airstair_tread"):tread.rotation.z=-door.rotation.z
	var controls:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO)
	for yoke in yokes:yoke.rotation=Vector3(controls.y*0.18,0,-controls.x*0.34)
	for handle in handles:handle.rotation.x=lerpf(-0.25,0.25,engine_spool)
	var rpm_fraction:=float(_telemetry.get("prop_rpm_fraction",engine_spool)) if bool(_telemetry.get("engine_on",true)) else 0.0
	var rpm:=float(_telemetry.get("prop_rpm_actual",rpm_fraction*float(spec.contract.prop_rpm)))
	for prop in _propellers:prop.rotation.z+=dt*(rpm*TAU/60.0-(8.0+engine_spool*65.0))
func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-0.13,0,0)),_eye)
func cabin_bounds()->AABB:
	if spec.contract.fixed_gear:return AABB(Vector3(-0.10,0.60,-1.15),Vector3(0.20,0.05,0.53))
	return AABB(Vector3(-0.10,spec.floor_y+1.10,spec.cabin_entry_z),Vector3(0.20,0.09,maxf(0.20,spec.floor_z1-spec.cabin_entry_z-0.3)))
func cabin_entry()->Vector3:return cabin_bounds().get_center() if spec.contract.fixed_gear else Vector3(0,spec.floor_y+1.10,spec.cabin_entry_z)
func door_exit()->Vector3:return Vector3(-_radius-0.7,-float(spec.contract.gear_height)+1.65,spec.personnel_z)
func cargo_loading_point()->Vector3:return Vector3(-_radius-0.65,-float(spec.contract.gear_height),spec.cargo_z)
func _build_lights()->void:pass

func _make_materials(accent:Color)->void:
	super._make_materials(accent)
	_civil_finish=CIVIL_FINISH.materials("c172" if spec.contract.fixed_gear else "pc12")
	CIVIL_FINISH.install(_materials,_civil_finish)
func _mesh(parent:Node3D,mesh:Mesh,pos:Vector3,scale3:Vector3,material:String,rot:=Vector3.ZERO)->MeshInstance3D:
	var node:=super._mesh(parent,mesh,pos,scale3,material,rot)
	CIVIL_FINISH.bind(node,_root,material,_civil_finish,stations,_length,_span,_radius)
	return node
func _cylinder(parent:Node3D,pos:Vector3,size:Vector3,mat:String,rot:=Vector3.ZERO)->MeshInstance3D:
	if mat=="rubber":return _mesh(parent,CIVIL_FINISH.tire_mesh(),pos,size,mat,rot)
	return super._cylinder(parent,pos,size,mat,rot)
func _sphere(parent:Node3D,pos:Vector3,size:Vector3,mat:String)->MeshInstance3D:
	var mesh:=SphereMesh.new();mesh.radius=.5;mesh.height=1;mesh.radial_segments=32 if maxf(size.x,maxf(size.y,size.z))>.25 else 16;mesh.rings=18 if maxf(size.x,maxf(size.y,size.z))>.25 else 8
	return _mesh(parent,mesh,pos,size,mat)


func _civil_surface_point(y:float,z:float,side:float)->Vector3:
	return Vector3(side*(_side_x(y,z)+.007),y,z)
func _civil_add_details()->void:
	var pc:bool=not spec.contract.fixed_gear;var parent:Node3D=_parts.fuselage
	for f:Dictionary in spec.features:
		if pc and f.kind=="windscreen":continue
		if f.kind=="door":
			var side:float=f.side;var z:float=f.z1-.13;var y:float=f.y0+(f.y1-f.y0)*.46
			_box(parent,_civil_surface_point(y,z,side),Vector3(.022,.035,.12),"civil_chrome")
			continue
		for side in [-1.0,1.0]:
			if float(f.get("side",0))!=0 and float(f.side)!=side:continue
			var seal_radius:=.008 if f.kind=="windscreen" else .006
			# The NGX retains the characteristic dark surround and direct-vision
			# division. The newer PRO's frameless side window is not substituted.
			for z in [float(f.z0)+.008,float(f.z1)-.008]:
				for j in 10:
					var y0:=_feature_y(f,z,false,(f.z0+f.z1)*.5);var y1:=minf(_feature_y(f,z,true,(f.z0+f.z1)*.5),_section(z).y+_section(z).z-.008)
					var ya:=lerpf(y0,y1,float(j)/10);var yb:=lerpf(y0,y1,float(j+1)/10)
					_strut(parent,_civil_surface_point(ya,z,side),_civil_surface_point(yb,z,side),seal_radius,"civil_seal")
			for upper in [false,true]:
				for j in 24:
					var za:=lerpf(f.z0+.009,f.z1-.009,float(j)/24);var zb:=lerpf(f.z0+.009,f.z1-.009,float(j+1)/24)
					var ya:=_feature_y(f,za,upper,(f.z0+f.z1)*.5);var yb:=_feature_y(f,zb,upper,(f.z0+f.z1)*.5)
					if ya>=_section(za).y+_section(za).z-.012:continue
					_strut(parent,_civil_surface_point(ya,za,side),_civil_surface_point(yb,zb,side),seal_radius,"civil_seal")
	if pc:
		for side in [-1.0,1.0]:
			var front:Array[Vector3]=[_pc12_pane_point(side*.025,.60),_pc12_pane_point(side*.60,.60),_pc12_pane_point(side*.60,.84),_pc12_pane_point(side*.025,.84)]
			for j in front.size():_strut(parent,front[j],front[(j+1)%front.size()],.009,"civil_seal")
			var corner_z:float=_pc12_pane_point(.80,.81).z;var corner_y:float=(-3.94+4.48-.3846154*.80)/1.50+.60
			var side_front:Array[Vector3]=[Vector3(side*.804,.42,-3.94),Vector3(side*.804,.42,-3.62),Vector3(side*.804,.81,-3.62),Vector3(side*.804,.81,corner_z),Vector3(side*.804,corner_y,-3.94)]
			var side_aft:Array[Vector3]=[Vector3(side*.804,.42,-3.59),Vector3(side*.804,.42,-3.40),Vector3(side*.804,.81,-3.40),Vector3(side*.804,.81,-3.59)]
			for loop:Array in [side_front,side_aft]:
				for j in loop.size():_strut(parent,loop[j],loop[(j+1)%loop.size()],.008,"civil_seal")
	# A continuous cowling joint and subtle access latch rows replace the featureless nose.
	var engine:Node3D=_parts.engine_0
	for z in [float(spec.engine_end)-.025,float(spec.engine_end)-(.77 if pc else .48)]:
		for j in 48:
			var aa:=TAU*float(j)/48;var ab:=TAU*float(j+1)/48
			_strut(engine,_skin(z,aa)*Vector3(1.006,1.006,1),_skin(z,ab)*Vector3(1.006,1.006,1),.002,"civil_seal")
	for side in [-1.0,1.0]:
		for z in [spec.engine_end-.22,spec.engine_end-.50]:
			_box(engine,_civil_surface_point(.09,z,side),Vector3(.012,.04,.055),"civil_chrome")
	if not pc:
		# Photo-visible downturned piston exhaust and recessed landing-light lens.
		_cylinder(engine,Vector3(.24,-.32,-3.01),Vector3(.074,.25,.074),"metal",Vector3(.20,0,0))
		_cylinder(engine,Vector3(.24,-.447,-2.988),Vector3(.058,.005,.058),"civil_seal",Vector3(.20,0,0))
		_sphere(engine,Vector3(0,-.19,-3.787),Vector3(.20,.105,.036),"civil_chrome")
		for side in [-1.0,1.0]:_sphere(_parts["wing_left" if side<0 else "wing_right"],Vector3(side*.49,-.28,-1.85),Vector3(.15,.095,.25),"paint")

func _strut(parent:Node3D,a:Vector3,b:Vector3,radius:float,mat:String)->void:
	if a.distance_squared_to(b)<.00000001:return
	var mesh:=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius;mesh.height=a.distance_to(b);mesh.radial_segments=6 if radius<.03 else 12;mesh.rings=1
	var y:=(b-a).normalized();var x:=Vector3.RIGHT
	if absf(y.dot(x))>.9:x=Vector3.FORWARD
	x=x.cross(y).normalized()
	# Freeze projection after the support's complete rest orientation is known.
	_mesh(parent,mesh,(a+b)*.5,Vector3.ONE,mat,Basis(x,y,x.cross(y).normalized()).get_euler())

func _surface(parent:Node3D,st:SurfaceTool,mat:String)->MeshInstance3D:
	var node:=super._surface(parent,st,mat)
	if mat in ["paint","accent"] and str(node.get_meta("civil_surface_role",""))=="body" and (parent==_parts.get("fuselage") or "door" in str(parent.name).to_lower()):
		CIVIL_FINISH.inner_liner(node,_root,stations,_civil_finish.liner)
	return node
