class_name FamilyAircraft
extends Node3D
## Original component-addressable meshes for rotorcraft, fast jet, ramp transport,
## boom tanker and passenger jet. All dimensions are authored metres, -Z forward.
var _profile:Dictionary={}
var _family:=""
var _root:Node3D
var _interior:Node3D
var _glazing:Node3D
var _details:Node3D
var _parts:Dictionary={}
var _materials:Dictionary={}
var _base_transforms:Dictionary={}
var _rotors:Array[Node3D]=[]
var _blades:Array[Node3D]=[]
var _propellers:Array[Node3D]=[]
var _gear:Array[Node3D]=[]
var _flaps:Array[Node3D]=[]
var _payload:Array[Node3D]=[]
var _passengers:Array[Node3D]=[]
var _instruments:Dictionary={}
var _telemetry:Dictionary={}
var _door:Node3D
var _ramp:Node3D
var _boom:Node3D
var _stick:Node3D
var _collective:Node3D
var _door_requested:=false
var _door_fraction:=0.0
var _gear_fraction:=1.0
var _mode:="exterior"
var _time:=0.0
var _instrument_clock:=0.0
var _length:=1.0
var _span:=1.0
var _radius:=1.0
var _eye:=Vector3.ZERO
var _stats:Dictionary={}
var _display_viewport:SubViewport
var _display_canvas:Node2D
var _font:Font=preload("res://fonts/SkyboundUI.otf")

func build(profile:Dictionary)->void:
	if is_instance_valid(_root):remove_child(_root);_root.queue_free()
	_profile=profile.duplicate(true)
	_family=str(profile.get("family","airliner"))
	_length=float(profile.length);_span=float(profile.wingspan);_radius=float(profile.fuselage_radius)
	_display_viewport=null;_display_canvas=null
	_parts.clear();_base_transforms.clear();_rotors.clear();_blades.clear();_propellers.clear();_gear.clear();_flaps.clear();_payload.clear();_passengers.clear();_instruments.clear();_telemetry.clear()
	_door=null;_ramp=null;_boom=null;_stick=null;_collective=null;_door_fraction=0;_door_requested=false;_gear_fraction=1
	_root=Node3D.new();_root.name="Original"+_family.capitalize();add_child(_root)
	_interior=Node3D.new();_interior.name="OccupiedInterior";_root.add_child(_interior)
	_glazing=Node3D.new();_glazing.name="ExteriorGlazing";_root.add_child(_glazing)
	_details=Node3D.new();_details.name="NearDetails";_root.add_child(_details)
	_make_materials(profile.get("color",Color.WHITE))
	_build_airframe_geometry()
	_build_lights()
	_merge_static_meshes(_root)
	var tangent_stats:Dictionary=preload("res://aircraft_visuals/aircraft_tangent_frames.gd").repair_tree(_root)
	if not tangent_stats.missing_tangents.is_empty():push_error("Normal-mapped aircraft surface lacks tangents: "+str(tangent_stats.missing_tangents))
	for key in _parts:_base_transforms[key]=_parts[key].transform
	set_view_mode(_mode)
	set_cargo_load(0)
	_stats={"family":_family,"mesh_count":_count_meshes(_root),"triangles":_count_triangles(_root),"component_ids":_parts.keys(),"original_geometry":true,"has_open_cockpit":true,"has_rotor":not _rotors.is_empty(),"has_operational_ramp":_family=="transport","has_boom":_family=="tanker","passenger_seats":80 if _family=="airliner" else 0}

func _build_airframe_geometry()->void:
	# Real-reference modules override this hook while retaining shared lifecycle,
	# component addressing, controls, live instruments and immutable material batching.
	match _family:
		"helicopter":_build_helicopter()
		"fighter":_build_fighter()
		"transport":_build_transport()
		"tanker":_build_tanker()
		_:_build_airliner()

func _make_materials(accent:Color)->void:
	_materials.clear()
	for entry in [["paint",Color("d8dedc"),0.42,0.18],["accent",accent,0.46,0.12],["dark",Color("19252e"),0.68,0.1],["panel",Color("273540"),0.87,0.0],["rubber",Color("15191b"),0.95,0.0],["metal",Color("88999e"),0.3,0.68],["seat",Color("304955"),0.95,0.0],["floor",Color("4f5757"),0.94,0.0],["cargo",Color("a49165"),0.94,0.0],["screen",Color("123741"),0.6,0.0],["white",Color("e1e4dc"),0.66,0.0],["red",Color("ee493b"),0.5,0.0],["green",Color("5dd3a4"),0.5,0.0],["glass",Color(0.16,0.34,0.41,0.28),0.15,0.1]]:
		var m:=StandardMaterial3D.new();m.albedo_color=entry[1];m.roughness=entry[2];m.metallic=entry[3];m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if entry[0]=="paint":
			m.albedo_color=Color("8999a5") if _family=="fighter" else Color("b5c0c4") if _family=="tanker" else Color("bdc3b0") if _family=="transport" else Color("d4dcd9")
		if entry[0] in ["paint","accent","white"]:m.metallic=0.025;m.roughness=0.63
		if entry[0]=="glass":m.albedo_color=Color(0.10,0.22,0.28,0.56 if _family=="helicopter" else 0.60 if _family=="fighter" else 0.78);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if entry[0] in ["screen","red","green"]:m.emission_enabled=true;m.emission=entry[1]*0.3;m.emission_energy_multiplier=0.6
		var texture_name:="paint" if entry[0] in ["paint","accent","white"] else "powder_coat" if entry[0] in ["dark","panel"] else "fabric" if entry[0]=="seat" else "rubber" if entry[0] in ["rubber","floor"] else ""
		if not texture_name.is_empty():
			m.albedo_texture=load("res://assets/materials/"+texture_name+".png")
			m.normal_enabled=true;m.normal_texture=load("res://assets/materials/"+texture_name+"_normal.png");m.normal_scale=0.20 if texture_name=="paint" else 0.32;m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*(14.0 if texture_name=="paint" else 5.0)
		_materials[entry[0]]=m

func _component(id:String)->Node3D:
	var node:=Node3D.new();node.name=id;_root.add_child(node);_parts[id]=node;return node
func _mesh(parent:Node3D,mesh:Mesh,pos:Vector3,scale3:Vector3,material:String,rot:=Vector3.ZERO)->MeshInstance3D:
	var node:=MeshInstance3D.new();node.mesh=mesh;node.position=pos;node.scale=scale3;node.rotation=rot;node.material_override=_materials[material];parent.add_child(node);return node
func _box(parent:Node3D,pos:Vector3,size:Vector3,mat:String,rot:=Vector3.ZERO)->MeshInstance3D:
	var mesh:=BoxMesh.new();mesh.size=Vector3.ONE;return _mesh(parent,mesh,pos,size,mat,rot)
func _sphere(parent:Node3D,pos:Vector3,size:Vector3,mat:String)->MeshInstance3D:
	var mesh:=SphereMesh.new();mesh.radius=0.5;mesh.height=1.0;mesh.radial_segments=8 if maxf(size.x,maxf(size.y,size.z))<0.25 else 20;mesh.rings=4 if maxf(size.x,maxf(size.y,size.z))<0.25 else 12;return _mesh(parent,mesh,pos,size,mat)
func _cylinder(parent:Node3D,pos:Vector3,size:Vector3,mat:String,rot:=Vector3.ZERO)->MeshInstance3D:
	var mesh:=CylinderMesh.new();mesh.top_radius=0.5;mesh.bottom_radius=0.5;mesh.height=1.0;mesh.radial_segments=20;return _mesh(parent,mesh,pos,size,mat,rot)
func _strut(parent:Node3D,a:Vector3,b:Vector3,radius:float,mat:String)->void:
	var mesh:=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius;mesh.height=a.distance_to(b);mesh.radial_segments=10
	var node:=_mesh(parent,mesh,(a+b)*0.5,Vector3.ONE,mat)
	var y:=(b-a).normalized();var x:=Vector3.RIGHT
	if absf(y.dot(x))>0.9:x=Vector3.FORWARD
	x=x.cross(y).normalized();node.basis=Basis(x,y,x.cross(y).normalized())
func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	var normal:=(b-a).cross(c-a).normalized()
	for v in [a,c,b,a,d,c]:st.set_normal(normal);st.add_vertex(v)
func _surface(parent:Node3D,st:SurfaceTool,mat:String)->MeshInstance3D:
	st.index();var mesh:=st.commit();return _mesh(parent,mesh,Vector3.ZERO,Vector3.ONE,mat)
func _panel(parent:Node3D,points:Array[Vector3],thickness:Vector3,mat:String)->void:
	if (points[1]-points[0]).cross(points[2]-points[0]).dot(thickness)<0.0:
		points=points.duplicate();points.reverse()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,points.size()-1):
		var normal:=(points[i]-points[0]).cross(points[i+1]-points[0]).normalized()
		for v in [points[0],points[i+1],points[i]]:st.set_normal(normal);st.add_vertex(v+thickness*0.5)
		for v in [points[0],points[i],points[i+1]]:st.set_normal(-normal);st.add_vertex(v-thickness*0.5)
	for i in points.size():_quad(st,points[i]+thickness*0.5,points[i]-thickness*0.5,points[(i+1)%points.size()]-thickness*0.5,points[(i+1)%points.size()]+thickness*0.5)
	_surface(parent,st,mat)

func _loft_value(sections:Array,z:float)->Vector2:
	# Monotone cubic Hermite interpolation; derivative continuity eliminates
	# artificial ring bands while preserving the authored station envelope.
	z=clampf(z,float(sections[0].x),float(sections.back().x))
	for i in sections.size()-1:
		var a:Vector3=sections[i];var b:Vector3=sections[i+1]
		if z>b.x:continue
		var width:=b.x-a.x;var t:=clampf((z-a.x)/width,0.0,1.0)
		var result:=Vector2.ZERO
		for axis in [1,2]:
			var secant:float=(b[axis]-a[axis])/width
			var prior:float=secant if i==0 else (a[axis]-sections[i-1][axis])/(a.x-sections[i-1].x)
			var following:float=secant if i+2>=sections.size() else (sections[i+2][axis]-b[axis])/(sections[i+2].x-b.x)
			var m0:float=0.0 if prior*secant<=0.0 else 2.0*prior*secant/(prior+secant)
			var m1:float=0.0 if following*secant<=0.0 else 2.0*following*secant/(following+secant)
			result[axis-1]=(2*t*t*t-3*t*t+1)*a[axis]+(t*t*t-2*t*t+t)*width*m0+(-2*t*t*t+3*t*t)*b[axis]+(t*t*t-t*t)*width*m1
		return result
	return Vector2(sections.back().y,sections.back().z)

func _loft_point(sections:Array,z:float,angle:float,rx:float,ry:float)->Vector3:
	var section:=_loft_value(sections,z)
	var y:=cos(angle)*section.x*ry+section.y
	if _family=="fighter" and z> -_length*0.29 and z< -_length*0.075:
		var t:=inverse_lerp(-_length*0.29,-_length*0.075,z)
		y+=_radius*0.67*pow(maxf(0.0,sin(PI*t)),1.20)*pow(maxf(0.0,cos(angle)),0.65)
	return Vector3(sin(angle)*section.x*rx,y,z)

func _loft_normal(sections:Array,z:float,angle:float,rx:float,ry:float)->Vector3:
	var da:=_loft_point(sections,z,angle+0.001,rx,ry)-_loft_point(sections,z,angle-0.001,rx,ry)
	var dz:=_loft_point(sections,minf(z+0.001*_length,sections.back().x),angle,rx,ry)-_loft_point(sections,maxf(z-0.001*_length,sections[0].x),angle,rx,ry)
	return dz.cross(da).normalized()

func _window_open(z:float,angle:float,cockpit:Vector2)->bool:
	var up:=cos(angle)
	if _family=="fighter":return z>= -_length*0.282 and z<= -_length*0.083 and up>0.18
	if _family=="helicopter":return z>= -_length*0.375 and z<= -_length*0.195 and up> -0.16
	# Small, flush glazed upper nose panes, rather than a separate greenhouse.
	return z>=cockpit.x and z<=cockpit.y and up>0.36 and up<0.98

func _has_door_aperture(z:float,angle:float)->bool:
	return _family!="fighter" and z> -_length*0.03 and z<_length*0.10 and sin(angle)< -0.80
func _loft_cut_stations()->Array[float]:return []
func _loft_radial_segments()->int:return 56

func _loft(parent:Node3D,sections:Array,rx:float,ry:float,cockpit:Vector2,rear_open:=false)->void:
	var body:=SurfaceTool.new();body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe:=SurfaceTool.new();stripe.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass:=SurfaceTool.new();glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[float]=[]
	var begin:float=sections[0].x;var end:float=sections.back().x
	for i in 97:rings.append(lerpf(begin,end,float(i)/96.0))
	for station in sections:rings.append(float(station.x))
	for boundary in [cockpit.x,cockpit.y,-_length*0.282,-_length*0.083,-_length*0.375,-_length*0.195,-_length*0.03,_length*0.10,_length*0.30,_length*0.365]:
		if boundary>begin and boundary<end:rings.append(boundary)
	for station in _loft_cut_stations():
		if station>begin and station<end:rings.append(station)
	rings.sort()
	var n:=_loft_radial_segments()
	for i in rings.size()-1:
		var za:float=rings[i];var zb:float=rings[i+1]
		if zb-za<0.000001:continue
		for j in n:
			var aa:=TAU*float(j)/n;var ab:=TAU*float(j+1)/n;var am:=(aa+ab)*0.5;var zm:=(za+zb)*0.5
			var opening:=_window_open(zm,am,cockpit)
			var rear_hole:=rear_open and zm>_length*0.30 and zm<_length*0.365 and cos(am)<0.65
			var door_hole:=_has_door_aperture(zm,am)
			if rear_hole or door_hole:continue
			var target:=glass if opening else stripe if cos(am)< -0.05 and cos(am)> -0.22 else body
			var vertices:Array[Vector3]=[_loft_point(sections,za,aa,rx,ry),_loft_point(sections,za,ab,rx,ry),_loft_point(sections,zb,ab,rx,ry),_loft_point(sections,zb,aa,rx,ry)]
			var normals:Array[Vector3]=[_loft_normal(sections,za,aa,rx,ry),_loft_normal(sections,za,ab,rx,ry),_loft_normal(sections,zb,ab,rx,ry),_loft_normal(sections,zb,aa,rx,ry)]
			for index in [0,1,2,0,2,3]:target.set_normal(normals[index]);target.add_vertex(vertices[index])
			if opening:
				# Perimeter strips lie on the same curved skin as the glazing.
				var w:=_radius*(0.009 if _family=="fighter" else 0.014)
				if not _window_open(zm,am-TAU/n,cockpit):_strut(_interior,vertices[0],vertices[3],w,"dark")
				if not _window_open(zm,am+TAU/n,cockpit):_strut(_interior,vertices[1],vertices[2],w,"dark")
				if not _window_open(za-0.0001,am,cockpit):_strut(_interior,vertices[0],vertices[1],w,"dark")
				if not _window_open(zb+0.0001,am,cockpit):_strut(_interior,vertices[3],vertices[2],w,"dark")
	_surface(parent,body,"paint");_surface(parent,stripe,"accent");_surface(_glazing,glass,"glass")

func _standard_body(transport:=false)->void:
	var l:=_length;var r:=_radius
	var sections:Array=[Vector3(-l*0.50,0.025,-r*0.2),Vector3(-l*0.46,0.42,-r*0.12),Vector3(-l*0.40,0.78,0),Vector3(-l*0.34,0.95,0),Vector3(-l*0.26,1.0,0),Vector3(-l*0.10,1.0,0),Vector3(0,1.0,0),Vector3(l*0.10,1.0,0),Vector3(l*0.26,1.0,0),Vector3(l*0.32,0.90,0.1*r),Vector3(l*0.40,0.70,0.2*r),Vector3(l*0.48,0.17,0.5*r),Vector3(l*0.50,0.02,0.55*r)]
	_loft(_component("fuselage"),sections,r,r,Vector2(-l*0.43,-l*0.315),transport)
	_eye=Vector3(-r*0.30,r*0.84,-l*0.28)
	_build_cockpit(false)
	_build_side_door()
	_box(_interior,Vector3(0,-r*0.58,0),Vector3(r*1.72,0.10,l*0.64),"floor")
	for x in [-1.0,1.0]:
		if x>0:
			_box(_interior,Vector3(x*r*0.84,-r*0.18,0),Vector3(0.08,r*0.76,l*0.62),"white")
		else:
			for span in [Vector2(-0.31,-0.03),Vector2(0.10,0.31)]:
				_box(_interior,Vector3(x*r*0.84,-r*0.18,l*(span.x+span.y)*0.5),Vector3(0.08,r*0.76,l*(span.y-span.x)),"white")
		_box(_interior,Vector3(x*r*0.67,r*0.71,0),Vector3(r*0.34,0.18,l*0.61),"paint")

func _wing_point(g:Dictionary,side:float,t:float,u:float,upper:float)->Vector3:
	var chord:float=float(g.chord)*lerpf(1.0,float(g.taper),t)
	var thick:=5.0*0.105*chord*(0.2969*sqrt(u)-0.126*u-0.3516*u*u+0.2843*u*u*u-0.1036*pow(u,4))
	return Vector3(side*lerpf(_radius*0.7,float(g.span)*0.5,t),float(g.y)+float(g.rise)*t+sin(PI*u)*chord*0.015+upper*thick,float(g.z)+float(g.sweep)*t+(u-0.3)*chord)

func _wing(parent:Node3D,side:float,span:float,y:float,root_z:float,chord:float,sweep:float,taper:float,dihedral:float)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g:={"span":span,"y":y,"z":root_z,"chord":chord,"sweep":sweep,"taper":taper,"rise":dihedral}
	var stations:=16;var samples:=28
	for i in stations:
		for j in samples:
			for upper in [1.0,-1.0]:
				var vertices:Array[Vector3]=[];var normals:Array[Vector3]=[]
				for pair in [Vector2(float(i)/stations,float(j)/samples),Vector2(float(i+1)/stations,float(j)/samples),Vector2(float(i+1)/stations,float(j+1)/samples),Vector2(float(i)/stations,float(j+1)/samples)]:
					var t:float=pair.x;var u:float=(1.0-cos(pair.y*PI))*0.5
					vertices.append(_wing_point(g,side,t,u,upper))
					var dt:=_wing_point(g,side,minf(1.0,t+0.001),u,upper)-_wing_point(g,side,maxf(0.0,t-0.001),u,upper)
					var du:=_wing_point(g,side,t,minf(1.0,u+0.001),upper)-_wing_point(g,side,t,maxf(0.0,u-0.001),upper)
					normals.append((du.cross(dt)*side*upper).normalized())
				var order:=[0,1,2,0,2,3] if side*upper>0 else [0,2,1,0,3,2]
				for index in order:st.set_normal(normals[index]);st.add_vertex(vertices[index])
	# Close the aerodynamic tip so it is a shell, not two disjoint slabs.
	for j in samples:
		var u0:=float(j)/samples;var u1:=float(j+1)/samples
		var a:=_wing_point(g,side,1,u0,1);var b:=_wing_point(g,side,1,u0,-1);var c:=_wing_point(g,side,1,u1,-1);var d:=_wing_point(g,side,1,u1,1)
		if side>0:_quad(st,a,b,c,d)
		else:_quad(st,d,c,b,a)
	_surface(parent,st,"paint")
	# Root blend fairing is a low smooth intersection, original geometry.
	_sphere(parent,Vector3(side*_radius*0.85,y-0.04,root_z+chord*0.06),Vector3(_radius*0.84,_radius*0.37,chord*1.04),"paint")
	var flap:=Node3D.new();flap.name="TrailingFlap";flap.position=Vector3(side*span*0.24,y,root_z+sweep*0.4+chord*0.49);parent.add_child(flap);_flaps.append(flap)
	_box(flap,Vector3(0,0,chord*0.055),Vector3(span*0.21,0.045,chord*0.16),"paint")
	# Chord-following engraved control-surface boundaries and hinge stations.
	for fraction in [0.64,0.88]:
		var previous:=_wing_point(g,side,0.16,fraction,1)+Vector3(0,0.006,0)
		for step in 14:
			var t:=lerpf(0.16,0.92,float(step+1)/14.0)
			var next:=_wing_point(g,side,t,fraction,1)+Vector3(0,0.006,0)
			_strut(parent,previous,next,0.009,"dark");previous=next
	for t in [0.24,0.46,0.72]:
		var at:=_wing_point(g,side,t,0.82,-1)
		_sphere(parent,at+Vector3(0,-0.045,0),Vector3(chord*0.05,0.13,chord*0.18),"paint")

func _tail(t_tail:=false)->void:
	var l:=_length;var r:=_radius;var s:=_span
	var vertical:=_component("tail_vertical")
	_panel(vertical,[Vector3(0,r*0.6,l*0.28),Vector3(0,r*2.70,l*0.36),Vector3(0,r*2.70,l*0.44),Vector3(0,r*0.5,l*0.46)],Vector3(r*0.14,0,0),"accent")
	var horizontal:=_component("tail_horizontal")
	var y:=r*(2.55 if t_tail else 0.60)
	for side in [-1.0,1.0]:
		_panel(horizontal,[Vector3(side*r*0.08,y,l*0.31),Vector3(side*s*0.19,y+0.12,l*0.38),Vector3(side*s*0.19,y+0.12,l*0.43),Vector3(side*r*0.08,y,l*0.44)],Vector3(0,r*0.10,0),"paint")

func _jet_engine(index:int,x:float,y:float,z:float,diameter:float,long:float)->void:
	var part:=_component("engine_%d"%index)
	_cylinder(part,Vector3(x,y,z),Vector3(diameter,long,diameter),"paint",Vector3(PI/2,0,0))
	_cylinder(part,Vector3(x,y,z-long*0.505),Vector3(diameter*0.88,0.04,diameter*0.88),"dark",Vector3(PI/2,0,0))
	_cylinder(part,Vector3(x,y,z+long*0.49),Vector3(diameter*0.63,0.12,diameter*0.63),"metal",Vector3(PI/2,0,0))
	_cylinder(part,Vector3(x,y,z+long*0.55),Vector3(diameter*0.49,0.03,diameter*0.49),"dark",Vector3(PI/2,0,0))
	_sphere(part,Vector3(x,y,z-long*0.52),Vector3(diameter*0.23,diameter*0.23,diameter*0.27),"metal")
	for blade in 14:
		var angle:=TAU*float(blade)/14.0
		_box(part,Vector3(x+sin(angle)*diameter*0.26,y+cos(angle)*diameter*0.26,z-long*0.512),Vector3(diameter*0.26,0.022,0.025),"metal",Vector3(0,0,-angle+0.45))
	if absf(x)>0.1:_box(part,Vector3(x,y+diameter*0.62,z+0.2),Vector3(0.16,diameter*0.60,long*0.62),"paint")

func _build_gear()->void:
	var h:=float(_profile.gear_height)
	var r:=_radius
	for i in 3:
		var side:float=-1.0 if i==0 else 1.0 if i==1 else 0.0
		var node:=_component("gear_left" if i==0 else "gear_right" if i==1 else "gear_nose")
		node.position=Vector3(side*float(_profile.gear_track),-r*0.42,float(_profile.gear_nose_z) if i==2 else float(_profile.gear_main_z));node.set_meta("gear_origin",node.position);_gear.append(node)
		var wheel_r:=0.32 if _family=="fighter" else 0.43 if i<2 else 0.32
		var leg:=h-r*0.42-wheel_r
		_cylinder(node,Vector3(0,-leg*0.5,0),Vector3(0.15,leg,0.15),"metal")
		_cylinder(node,Vector3(0,-leg*0.24,0),Vector3(0.23,leg*0.45,0.23),"paint")
		_strut(node,Vector3(0.08,-leg*0.25,0),Vector3(0.28,-leg*0.57,0.05),0.038,"metal")
		_strut(node,Vector3(0.28,-leg*0.57,0.05),Vector3(0.08,-leg*0.86,0.0),0.038,"metal")
		_box(node,Vector3(-0.16,-leg*0.34,0.10),Vector3(0.05,leg*0.75,0.62),"paint",Vector3(0,0,side*0.16))
		_strut(node,Vector3(0,-leg*0.75,0),Vector3(-side*0.6,0,0.45),0.05,"metal")
		for axle in (2 if _family=="tanker" and i<2 else 1):
			for pair in [-1.0,1.0]:
				_cylinder(node,Vector3(pair*0.15,-leg,float(axle)*0.70),Vector3(wheel_r*2,0.23,wheel_r*2),"rubber",Vector3(0,0,PI/2))
				_cylinder(node,Vector3(pair*0.27,-leg,float(axle)*0.70),Vector3(wheel_r*1.05,0.03,wheel_r*1.05),"metal",Vector3(0,0,PI/2))
				_cylinder(node,Vector3(pair*0.29,-leg,float(axle)*0.70),Vector3(wheel_r*0.48,0.045,wheel_r*0.48),"dark",Vector3(0,0,PI/2))
				for bolt in 8:
					var angle:=TAU*float(bolt)/8.0
					_sphere(node,Vector3(pair*0.293,-leg+sin(angle)*wheel_r*0.38,float(axle)*0.70+cos(angle)*wheel_r*0.38),Vector3.ONE*0.028,"metal")

func _build_cockpit(single:bool)->void:
	var r:=_radius;var l:=_length
	var panel_z:=_eye.z-r*1.60
	var panel_y:=_eye.y-r*(0.68 if single else 0.55)
	var panel_half:=r*(0.71 if single else 0.80)
	var outline:Array[Vector3]=[Vector3(-panel_half,panel_y-r*0.34,panel_z),Vector3(panel_half,panel_y-r*0.34,panel_z),Vector3(panel_half,panel_y+r*0.14,panel_z),Vector3(panel_half*0.76,panel_y+r*0.34,panel_z),Vector3(-panel_half*0.76,panel_y+r*0.34,panel_z),Vector3(-panel_half,panel_y+r*0.14,panel_z)]
	_panel(_interior,outline,Vector3(0,0,r*0.16),"panel")
	var shield:=SurfaceTool.new();shield.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in 24:
		var xa:=lerpf(-panel_half,panel_half,float(segment)/24.0);var xb:=lerpf(-panel_half,panel_half,float(segment+1)/24.0)
		var ya:=panel_y+r*0.33-r*0.23*pow(absf(xa/panel_half),4)
		var yb:=panel_y+r*0.33-r*0.23*pow(absf(xb/panel_half),4)
		_quad(shield,Vector3(xa,ya,panel_z-r*0.17),Vector3(xa,ya,panel_z+r*0.13),Vector3(xb,yb,panel_z+r*0.13),Vector3(xb,yb,panel_z-r*0.17))
		_quad(shield,Vector3(xa,ya,panel_z+r*0.13),Vector3(xa,ya-r*0.025,panel_z+r*0.13),Vector3(xb,yb-r*0.025,panel_z+r*0.13),Vector3(xb,yb,panel_z+r*0.13))
	_surface(_interior,shield,"dark")
	_display_viewport=SubViewport.new();_display_viewport.name="FamilyLiveAvionics";_display_viewport.size=Vector2i(1536,512);_display_viewport.disable_3d=true;_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_display_viewport)
	_display_canvas=preload("res://aircraft_visuals/family_instrument_display.gd").new();_display_viewport.add_child(_display_canvas)
	for i in 3:
		var x:float=(float(i)-1.0)*r*(0.44 if single else 0.48)
		_box(_interior,Vector3(x,panel_y,panel_z+r*0.095),Vector3(r*(0.43 if single else 0.46),r*0.51,0.025),"dark")
		var screen:=MeshInstance3D.new();screen.name=["LivePrimaryFlightDisplay","LiveHeadingNavigationDisplay","LiveEngineSystemDisplay"][i]
		var quad:=QuadMesh.new();quad.size=Vector2.ONE*r*(0.38 if single else 0.42);screen.mesh=quad;screen.position=Vector3(x,panel_y,panel_z+r*0.115)
		var material:=StandardMaterial3D.new();material.albedo_texture=_display_viewport.get_texture();material.uv1_scale=Vector3(1.0/3.0,1,1);material.uv1_offset=Vector3(float(i)/3.0,0,0);material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;screen.material_override=material;screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;_interior.add_child(screen)
		for side in [-1.0,1.0]:
			for yy in [-0.23,0.23]:_cylinder(_interior,Vector3(x+side*r*0.218,panel_y+yy*r,panel_z+r*0.123),Vector3(r*0.018,r*0.009,r*0.018),"metal",Vector3(PI/2,0,0))
		for knob in [-1.0,1.0]:_cylinder(_interior,Vector3(x+knob*r*0.20,panel_y-r*0.255,panel_z+r*0.143),Vector3(r*0.05,r*0.04,r*0.05),"dark",Vector3(PI/2,0,0))
		for button in 5:_box(_interior,Vector3(x+(float(button)-2.0)*r*0.055,panel_y-r*0.256,panel_z+r*0.127),Vector3(r*0.035,r*0.015,r*0.013),"metal")
	for side in ([0.0] if single else [-0.5,0.5]):
		var x:float=side*r
		_box(_interior,Vector3(x,-r*0.3,_eye.z+r*0.65),Vector3(r*0.56,r*0.22,r*0.70),"seat")
		_box(_interior,Vector3(x,r*0.10,_eye.z+r*0.99),Vector3(r*0.58,r*0.94,r*0.15),"seat",Vector3(-0.10,0,0))
		_box(_interior,Vector3(x,r*0.62,_eye.z+r*1.03),Vector3(r*0.41,r*0.24,r*0.19),"dark")
		var stick:=Node3D.new();stick.position=Vector3(x,-r*0.35,_eye.z-r*0.65);_interior.add_child(stick)
		_cylinder(stick,Vector3(0,r*0.25,0),Vector3(0.04,r*0.5,0.04),"metal")
		_box(stick,Vector3(0,r*0.48,0),Vector3(r*0.16,0.09,0.075),"dark")
		if _stick==null:_stick=stick
	_box(_interior,Vector3(r*0.1,-r*0.2,_eye.z+r*0.15),Vector3(r*0.20,r*0.3,r*1.2),"panel")
	_label(_interior,str(_profile.name).to_upper(),Vector3(0,panel_y+r*0.32,panel_z+r*0.12),r*0.00024,Color("b7c6c9"))

func _build_side_door()->void:
	var r:=_radius
	_door=Node3D.new();_door.name="CurvedCabinServiceDoor";_door.position=Vector3(0,0,_length*0.035);_root.add_child(_door)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in 20:
		var aa:=lerpf(PI+asin(0.80),TAU-asin(0.80),float(segment)/20.0)
		var ab:=lerpf(PI+asin(0.80),TAU-asin(0.80),float(segment+1)/20.0)
		var a:=Vector3(sin(aa)*r,cos(aa)*r,-_length*0.065)
		var b:=Vector3(sin(ab)*r,cos(ab)*r,-_length*0.065)
		var c:=b+Vector3(0,0,_length*0.13);var d:=a+Vector3(0,0,_length*0.13)
		var vertices:Array[Vector3]=[a,b,c,d]
		for index in [0,1,2,0,2,3]:
			var v:=vertices[index];st.set_normal(Vector3(v.x,v.y,0).normalized());st.add_vertex(v)
	_surface(_door,st,"paint")
	_box(_door,Vector3(-r*0.98,r*0.23,0),Vector3(0.026,r*0.30,_length*0.040),"glass")
	_box(_door,Vector3(-r*1.007,-r*0.08,-_length*0.033),Vector3(0.032,0.045,0.20),"metal")

func _build_helicopter()->void:
	var l:=_length;var r:=_radius
	var body:=_component("fuselage")
	_loft(body,[Vector3(-l*0.39,0.05,-r*0.2),Vector3(-l*0.34,0.60,-r*0.05),Vector3(-l*0.26,0.96,0),Vector3(-l*0.13,1.0,0),Vector3(0,1.0,0),Vector3(l*0.10,0.84,0),Vector3(l*0.15,0.3,0.28*r)],r,r,Vector2(-l*0.37,-l*0.20))
	_eye=Vector3(-0.32,0.53,-l*0.145)
	_build_cockpit(false)
	_build_side_door()
	_box(_interior,Vector3(0,-r*0.6,-l*0.07),Vector3(r*1.64,0.10,l*0.43),"floor")
	_box(_interior,Vector3(0,0,l*0.10),Vector3(r*1.35,r*1.22,0.08),"panel")
	for side in [-1.0,1.0]:
		for z in [0.0,l*0.07]:_box(_interior,Vector3(side*r*0.58,-r*0.19,z),Vector3(0.45,0.44,0.55),"seat")
	var tail:=_component("tail_vertical")
	var tailmesh:=CylinderMesh.new();tailmesh.top_radius=0.13;tailmesh.bottom_radius=0.36;tailmesh.height=l*0.36;tailmesh.radial_segments=18
	_mesh(tail,tailmesh,Vector3(0,r*0.4,l*0.30),Vector3.ONE,"paint",Vector3(PI/2,0,0))
	_panel(tail,[Vector3(0,0.3,l*0.44),Vector3(0,2.25,l*0.45),Vector3(0,2.25,l*0.49),Vector3(0,0.3,l*0.49)],Vector3(0.10,0,0),"accent")
	var stab:=_component("tail_horizontal")
	_box(stab,Vector3(0,0.35,l*0.36),Vector3(2.6,0.10,0.65),"paint")
	var engine:=_component("engine_0")
	_sphere(engine,Vector3(0,1.04,0.0),Vector3(1.40,0.75,2.4),"accent")
	_cylinder(engine,Vector3(0,1.14,1.15),Vector3(0.47,0.7,0.47),"metal",Vector3(PI/2,0,0))
	_cylinder(engine,Vector3(0,1.14,1.51),Vector3(0.35,0.04,0.35),"dark",Vector3(PI/2,0,0))
	var rotor:=_component("rotor_main");rotor.position=Vector3(0,r*1.68,-l*0.06)
	_cylinder(rotor,Vector3(0,-0.28,0),Vector3(0.16,0.56,0.16),"metal")
	_sphere(rotor,Vector3.ZERO,Vector3(0.60,0.26,0.60),"metal")
	var hub:=Node3D.new();hub.name="MainRotorRotation";rotor.add_child(hub);_rotors.append(hub)
	for i in 4:
		var blade:=Node3D.new();blade.rotation.y=TAU*float(i)/4.0;hub.add_child(blade);_blades.append(blade)
		_panel(blade,[Vector3(0.38,0,-0.15),Vector3(_span*0.49,0,-0.07),Vector3(_span*0.49,0,0.22),Vector3(0.38,0,0.25)],Vector3(0,0.055,0),"dark")
		_box(blade,Vector3(_span*0.475,0.002,0.07),Vector3(0.30,0.065,0.28),"accent")
	var tr:=_component("rotor_tail");tr.position=Vector3(-0.35,r*0.95,l*0.44)
	var tailhub:=Node3D.new();tailhub.name="TailRotorRotation";tr.add_child(tailhub);_rotors.append(tailhub)
	for i in 4:_box(tailhub,Vector3(0,0,0),Vector3(0.06,1.7,0.10),"dark",Vector3(TAU*float(i)/4.0,0,0))
	for side in [-1.0,1.0]:
		var skid:=_component("gear_left" if side<0 else "gear_right")
		_strut(skid,Vector3(side*1.25,-1.62,-2.0),Vector3(side*1.25,-1.62,1.3),0.08,"metal")
		_strut(skid,Vector3(side*1.25,-1.62,-2.0),Vector3(side*1.25,-1.42,-2.4),0.08,"metal")
		for z in [-1.4,0.8]:_strut(skid,Vector3(side*0.64,-0.4,z),Vector3(side*1.25,-1.62,z),0.06,"metal")
	_collective=Node3D.new();_collective.position=Vector3(-0.65,-0.16,_eye.z+0.5);_interior.add_child(_collective)
	_strut(_collective,Vector3.ZERO,Vector3(0,0.13,-0.45),0.025,"dark")
	_label(_details,"OSPREY  H6",Vector3(-r*1.01,0.22,0.65),0.002,Color("202d35"),Vector3(0,-PI/2,0))

func _build_fighter()->void:
	var l:=_length;var r:=_radius
	_loft(_component("fuselage"),[Vector3(-l*0.5,0.01,-0.12),Vector3(-l*0.40,0.34,-0.1),Vector3(-l*0.30,0.75,0),Vector3(-l*0.22,1.0,0),Vector3(-l*0.12,1.1,0),Vector3(0,1.0,0),Vector3(l*0.16,0.87,0),Vector3(l*0.31,0.65,0),Vector3(l*0.43,0.55,0)],r,r*0.80,Vector2(-l*0.29,-l*0.11))
	_eye=Vector3(0,r*1.02,-l*0.16)
	_build_cockpit(true)
	for side in [-1.0,1.0]:
		var wing:=_component("wing_left" if side<0 else "wing_right")
		_wing(wing,side,_span,-0.1,-l*0.04,l*0.33,l*0.15,0.20,0.08)
		_box(wing,Vector3(side*1.05,-0.20,-l*0.09),Vector3(0.50,0.65,1.6),"dark",Vector3(0,side*0.15,0))
		_box(wing,Vector3(side*1.12,-0.55,-l*0.09),Vector3(0.60,0.10,1.7),"paint")
		_box(wing,Vector3(side*_span*0.47,-0.02,l*0.22),Vector3(0.12,0.16,1.45),"metal")
	_tail(false)
	_jet_engine(0,0,0,l*0.30,r*1.12,l*0.23)
	_build_gear()
	# Physical receptacle marker uses the exact backend-authored compatible connection point.
	var equipment:Dictionary=_profile.get("refuel_receiver",{})
	if equipment.has("position"):
		var port:Vector3=equipment.position
		_cylinder(_parts.fuselage,port-Vector3(0,0.0125,0),Vector3(0.40,0.025,0.40),"metal")
		_cylinder(_parts.fuselage,port+Vector3(0,0.001,0),Vector3(0.26,0.006,0.26),"dark")
	_label(_details,"F7",Vector3(0,1.5,l*0.4),0.004,Color("ecf0ef"),Vector3(0,PI/2,0))

func _build_transport()->void:
	_standard_body(true)
	var l:=_length;var r:=_radius
	for side in [-1.0,1.0]:
		var wing:=_component("wing_left" if side<0 else "wing_right")
		_wing(wing,side,_span,r*0.85,-l*0.035,l*0.18,0.6,0.68,0.42)
		var i:=0 if side<0 else 1
		var engine:=_component("engine_%d"%i);var x:float=side*_span*0.23;var y:=r*0.42;var z:=-l*0.10
		_sphere(engine,Vector3(x,y,z),Vector3(1.2,1.25,3.3),"paint")
		var prop:=Node3D.new();prop.position=Vector3(x,y,z-1.72);engine.add_child(prop);_propellers.append(prop)
		_sphere(prop,Vector3.ZERO,Vector3(0.52,0.52,0.78),"accent")
		_build_propeller_blades(prop,2.0,6)
	_tail(true)
	_build_gear()
	_ramp=Node3D.new();_ramp.name="RearCargoRamp";_ramp.position=Vector3(0,-r*0.56,l*0.30);_root.add_child(_ramp)
	_box(_ramp,Vector3(0,0,l*0.055),Vector3(r*1.62,0.13,l*0.11),"floor")
	for x in [-0.60,0.60]:_box(_ramp,Vector3(x*r,0.08,l*0.055),Vector3(0.10,0.045,l*0.11),"metal")
	for row in 5:
		for side in [-1.0,1.0]:
			var crate:=Node3D.new();crate.position=Vector3(side*r*0.49,-r*0.29,-l*0.15+row*l*0.08);_interior.add_child(crate);_payload.append(crate)
			_box(crate,Vector3.ZERO,Vector3(r*0.58,r*0.58,l*0.06),"cargo")
			_box(crate,Vector3(0,r*0.3,0),Vector3(0.035,0.025,l*0.06),"dark")
	for z in range(-4,7):_box(_interior,Vector3(0,-r*0.52,float(z)),Vector3(r*1.62,0.025,0.035),"metal")

func _build_propeller_blades(parent:Node3D,radius:float,count:int)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in count:
		var blade_angle:=TAU*float(blade)/float(count)
		for segment in 12:
			for edge in 10:
				var points:Array[Vector3]=[]
				for uv in [Vector2(float(segment)/12.0,float(edge)/10.0),Vector2(float(segment+1)/12.0,float(edge)/10.0),Vector2(float(segment+1)/12.0,float(edge+1)/10.0),Vector2(float(segment)/12.0,float(edge+1)/10.0)]:
					var t:float=uv.x;var a:float=uv.y*TAU
					var width:=radius*(0.02+0.12*sin(PI*pow(t,0.7)))
					var twist:=lerpf(0.6,0.18,t)
					var xx:=cos(a)*width*0.5;var zz:=sin(a)*radius*0.015
					var v:=Vector3(xx*cos(twist)+radius*0.075*t*t,radius*lerpf(0.13,1.0,t),zz+xx*sin(twist))
					points.append(v.rotated(Vector3.FORWARD,blade_angle))
				_quad(st,points[0],points[1],points[2],points[3])
	_surface(parent,st,"dark")

func _build_tanker()->void:
	_standard_body(false)
	var l:=_length;var r:=_radius
	for side in [-1.0,1.0]:
		_wing(_component("wing_left" if side<0 else "wing_right"),side,_span,-r*0.30,-l*0.02,l*0.18,l*0.15,0.25,0.65)
		_jet_engine(0 if side<0 else 1,side*_span*0.23,-r*0.95,-l*0.025,r*1.03,l*0.13)
	_tail(false);_build_gear()
	var boom_part:=_component("tanker_boom");boom_part.position=Vector3(0,-r*0.80,l*0.30)
	_boom=Node3D.new();_boom.name="ArticulatedTransferBoom";boom_part.add_child(_boom)
	_strut(_boom,Vector3.ZERO,Vector3(0,0,l*0.24),0.16,"metal")
	_strut(_boom,Vector3(0,0,l*0.20),Vector3(0,0,l*0.32),0.085,"dark")
	for side in [-1.0,1.0]:_panel(_boom,[Vector3(0,0,l*0.14),Vector3(side*2.2,0,l*0.17),Vector3(side*2.2,0,l*0.21),Vector3(0,0,l*0.22)],Vector3(0,0.05,0),"accent")
	_cylinder(_boom,Vector3(0,0,l*0.325),Vector3(0.20,0.35,0.20),"metal",Vector3(PI/2,0,0))
	for i in 5:
		for side in [-1.0,1.0]:_cylinder(_interior,Vector3(side*r*0.62,-r*0.16,-l*0.10+float(i)*l*0.08),Vector3(r*0.72,l*0.07,r*0.72),"metal",Vector3(PI/2,0,0))
	_box(_interior,Vector3(0,-r*0.08,l*0.26),Vector3(r*1.2,r*0.8,0.18),"panel")
	_label(_interior,"FUEL TRANSFER CONTROL",Vector3(0,r*0.24,l*0.26-0.11),0.0014,Color("8ce7c5"),Vector3(0,PI,0))

func _build_airliner()->void:
	_standard_body(false)
	var l:=_length;var r:=_radius
	for side in [-1.0,1.0]:
		var wing:=_component("wing_left" if side<0 else "wing_right")
		_wing(wing,side,_span,-r*0.31,-l*0.025,l*0.17,l*0.13,0.27,0.80)
		_panel(wing,[Vector3(side*_span*0.485,0.3,l*0.11),Vector3(side*_span*0.50,1.5,l*0.13),Vector3(side*_span*0.51,1.5,l*0.16),Vector3(side*_span*0.49,0.3,l*0.18)],Vector3(0.08,0,0),"accent")
		_jet_engine(0 if side<0 else 1,side*_span*0.22,-r*0.93,-l*0.05,r*0.98,l*0.12)
	_tail(false);_build_gear()
	for row in 20:
		var z:=-l*0.24+float(row)*l*0.028
		for side in [-1.0,1.0]:
			for seat in 2:
				var x:float=side*(r*0.28+float(seat)*r*0.36)
				_box(_interior,Vector3(x,-r*0.25,z),Vector3(r*0.31,r*0.19,l*0.018),"seat")
				_box(_interior,Vector3(x,r*0.07,z+l*0.012),Vector3(r*0.31,r*0.67,0.10),"seat",Vector3(-0.1,0,0))
				var occupant:=Node3D.new();occupant.position=Vector3(x,r*0.25,z);_interior.add_child(occupant);_passengers.append(occupant)
				_sphere(occupant,Vector3(0,r*0.18,0),Vector3(0.18,0.22,0.18),"cargo")
				_box(occupant,Vector3(0,-0.04,0),Vector3(0.25,0.35,0.18),"dark")
				occupant.visible=false
			var window:=Vector3(side*r*0.978,r*0.22,z)
			_sphere(_details,window,Vector3(0.028,r*0.30,l*0.013),"dark")
			_box(_details,Vector3(side*r*0.75,r*0.72,z),Vector3(0.015,0.025,0.025),"metal")
	_label(_details,"AURORA   AIRWAYS",Vector3(-r*1.01,r*0.40,-l*0.16),0.0025,Color("225761"),Vector3(0,-PI/2,0))
	_label(_interior,"EXIT",Vector3(-r*0.72,r*0.56,l*0.025),0.0012,Color("83e0b9"),Vector3(0,-PI/2,0))

func _build_lights()->void:
	# Real-reference builders either supply datum-local anchors or own all lights.
	# Never place fictional span/length-derived lights on a revised real airframe.
	if bool(_profile.get("owns_navigation_lights",false)):return
	if _profile.has("navigation_light_anchors"):
		for anchor:Dictionary in _profile.navigation_light_anchors:
			var component:=str(anchor.get("component","fuselage"))
			var parent:Node3D=_parts.get(component,_details)
			var point:Vector3=anchor.get("position",Vector3.ZERO)
			if parent!=_details:point=parent.transform.affine_inverse()*point
			var material:=str(anchor.get("material","white"))
			if not _materials.has(material):material="white"
			var diameter:=maxf(0.015,float(anchor.get("diameter_m",0.08)))
			_sphere(parent,point,Vector3.ONE*diameter,material)
		return
	if _profile.has("reference_id"):return
	for side in [-1.0,1.0]:
		_sphere(_details,Vector3(side*(_radius if _family=="helicopter" else _span*0.49),0.2,_length*0.08),Vector3(0.10,0.10,0.16),"red" if side<0 else "green")
	_sphere(_details,Vector3(0,_radius*1.06,0),Vector3(0.12,0.10,0.12),"red")

func _label(parent:Node3D,content:String,pos:Vector3,pixel_size:float,color:Color,rot:=Vector3.ZERO)->Label3D:
	var label:=Label3D.new();label.font=_font;label.text=content;label.font_size=36;label.pixel_size=pixel_size;label.modulate=color;label.outline_size=0;label.no_depth_test=false;label.position=pos;label.rotation=rot;parent.add_child(label);return label
func _count_meshes(node:Node)->int:
	var count:=1 if node is MeshInstance3D else 0
	for child in node.get_children():count+=_count_meshes(child)
	return count

func _count_triangles(node:Node)->int:
	var count:=0
	if node is MeshInstance3D:count=node.mesh.get_faces().size()/3
	for child in node.get_children():count+=_count_triangles(child)
	return count

func _merge_static_meshes(node:Node)->void:
	# Batch only siblings with the same material, preserving every animated and
	# damage-addressable parent, live display and viewport. No geometry is dropped.
	for child in node.get_children():
		if child is Node3D and not child is MeshInstance3D:_merge_static_meshes(child)
	var groups:Dictionary={}
	for child in node.get_children():
		if not child is MeshInstance3D or str(child.name).begins_with("Live"):continue
		var material:Material=child.material_override
		if material==null:continue
		# SurfaceTool silently loses faces or channels when append_from mixes
		# attribute layouts (for example a no-UV liner and a UV/tangent console).
		# Keep incompatible layouts separate instead of discarding either mesh.
		var layout:=-1;var compatible:=true
		for surface in child.mesh.get_surface_count():
			var arrays:Array=child.mesh.surface_get_arrays(surface);var current:=0
			for channel in Mesh.ARRAY_INDEX:
				if arrays[channel]!=null and arrays[channel].size()>0:current|=1<<channel
			if layout<0:layout=current
			elif layout!=current:compatible=false
		if not compatible or layout<0:continue
		var unsupported:bool=false
		for channel in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
			if layout & (1<<channel):unsupported=true
		if child.mesh is ArrayMesh and child.mesh.get_blend_shape_count()>0:unsupported=true
		if unsupported or absf(child.transform.basis.determinant())<1e-10:continue
		var key:=str(material.get_instance_id())+"/"+str(layout)
		if not groups.has(key):groups[key]={"material":material,"nodes":[]}
		groups[key].nodes.append(child)
	for group in groups.values():
		if group.nodes.size()<2:continue
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for child in group.nodes:
			for surface in child.mesh.get_surface_count():
				# append_from applies the ordinary basis to normals; nonuniform
				# scale needs the inverse transpose, with reflected winding handled.
				var baked:Mesh=preload("res://aircraft_visuals/aircraft_rigid_mesh_transform.gd").surface(child.mesh,surface,child.transform)
				st.append_from(baked,0,Transform3D.IDENTITY)
		st.index()
		var merged:=MeshInstance3D.new();merged.name="ComponentMaterialBatch";merged.mesh=st.commit();merged.material_override=group.material;node.add_child(merged)
		for child in group.nodes:node.remove_child(child);child.free()

func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,_nacelle:float=0.0)->void:
	_time+=dt
	_door_fraction=move_toward(_door_fraction,1.0 if _door_requested else 0.0,dt*0.45)
	if is_instance_valid(_door):_door.position.z=_length*0.035+_door_fraction*_length*0.14
	if is_instance_valid(_ramp):
		var fraction:=float(_telemetry.get("ramp_fraction",_door_fraction))
		# Closed ramp forms the rear pressure/load opening; open position reaches ground.
		var ramp_length:=_length*0.11
		var down_angle:=asin(clampf((float(_profile.gear_height)-_radius*0.56)/ramp_length,0.0,0.9))
		_ramp.rotation.x=lerpf(-1.04,down_angle,fraction)
	if is_instance_valid(_boom):_boom.rotation.x=lerpf(0.0,0.315,float(_telemetry.get("boom_extension",0.0)))
	var rotor_rpm:=float(_telemetry.get("rotor_rpm",engine_spool))
	for i in _rotors.size():
		if i==0:
			var azimuth:=float(_telemetry.get("rotor_azimuth",fmod(_rotors[i].rotation.y+dt*rotor_rpm*float(_profile.get("rotor_rpm_design",390.0))*TAU/60.0,TAU)))
			var disc:Vector2=_telemetry.get("cyclic",Vector2.ZERO)
			_rotors[i].basis=Basis.from_euler(Vector3(disc.y*0.12,0,-disc.x*0.12))*Basis(Vector3.UP,azimuth)
		else:_rotors[i].rotation.x=fmod(_rotors[i].rotation.x+dt*rotor_rpm*180.0,TAU)
	for blade in _blades:blade.rotation.x=-float(_telemetry.get("collective",0.0))*0.19
	for prop in _propellers:prop.rotation.z=fmod(prop.rotation.z+dt*(8.0+engine_spool*65.0),TAU)
	_gear_fraction=float(_telemetry.get("gear_extension",move_toward(_gear_fraction,1.0 if gear_down else 0.0,dt*0.42)))
	for node in _gear:
		node.visible=_gear_fraction>0.02
		node.position=node.get_meta("gear_origin")+Vector3(0,(1.0-_gear_fraction)*float(_profile.gear_height),0)
	for flap in _flaps:flap.rotation.x=float(_telemetry.get("flap_extension",float(flaps)))*0.145
	var controls:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO)
	if is_instance_valid(_stick):_stick.rotation=Vector3(controls.y*0.22,0,-controls.x*0.25)
	if is_instance_valid(_collective):_collective.rotation.x=-float(_telemetry.get("collective",0.0))*0.50
	_instrument_clock+=dt
	if _instrument_clock>0.12:
		_instrument_clock=0.0
		if is_instance_valid(_display_canvas):
			var data:=_telemetry.duplicate();data["family"]=_family;data["aircraft_name"]=str(_profile.name);data["passenger_capacity"]=int(_profile.get("passengers",_profile.get("passenger_capacity",data.get("passenger_capacity",80))))
			_display_canvas.update_data(data);_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	for i in _passengers.size():_passengers[i].visible=i<int(_telemetry.get("passenger_count",0))

func set_view_mode(mode:String)->void:
	_mode=mode
	if is_instance_valid(_glazing):_glazing.visible=mode=="exterior"
	if is_instance_valid(_interior):_interior.visible=true
func set_cockpit(inside:bool)->void:set_view_mode("cockpit" if inside else "exterior")
func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-0.12,0,0)),_eye)
func cockpit_camera_transform()->Transform3D:return cockpit_transform()
func cabin_bounds()->AABB:
	if _family=="fighter":return AABB(_eye-Vector3(0.10,0.05,0.10),Vector3(0.2,0.1,0.2))
	var aisle:=0.10 if _family=="airliner" else 0.18
	return AABB(Vector3(-_radius*aisle,_radius*0.25,-_length*0.22),Vector3(_radius*aisle*2.0,_radius*0.24,_length*(0.30 if _family=="helicopter" else 0.47)))
func cabin_entry()->Vector3:return cabin_bounds().get_center()
func door_exit()->Vector3:return Vector3(-_radius*1.7,-float(_profile.gear_height)+1.65,_length*0.04)
func set_ramp_open(open:bool)->void:_door_requested=open
func set_cargo_open(open:bool)->void:set_ramp_open(open)
func set_cargo_load(kg:float)->void:
	var count:=ceili(clampf(kg/maxf(1.0,float(_profile.get("cargo",1.0))),0.0,1.0)*float(_payload.size()))
	for i in _payload.size():_payload[i].visible=i<count
func update_instruments(data:Dictionary)->void:_telemetry=data.duplicate()
func update_damage(health:Dictionary)->void:
	for key in _parts:
		var group:="wing" if str(key).begins_with("wing_") else "engine" if str(key).begins_with("engine_") else "gear" if str(key).begins_with("gear_") else "control" if str(key).begins_with("tail_") else str(key)
		var value:=float(health.get(key,health.get(group,1.0)))
		_parts[key].visible=value>0.02 and (not str(key).begins_with("gear_") or _family=="helicopter" or _gear_fraction>0.025)
func update_component_damage(states:Dictionary)->void:
	for key in states:
		if not _parts.has(key):continue
		var state:Dictionary=states[key]
		var node:Node3D=_parts[key]
		node.visible=not bool(state.get("detached",false)) and float(state.get("health",1.0))>0.0 and (not str(key).begins_with("gear_") or _family=="helicopter" or _gear_fraction>0.025)
		var base:Transform3D=_base_transforms.get(key,Transform3D.IDENTITY)
		var deformation:=clampf(float(state.get("deformation",0.0)),0.0,1.0)
		node.basis=base.basis
		if deformation>0.0:
			var side:=-1.0 if str(key).ends_with("left") else 1.0
			node.rotate_object_local(Vector3.FORWARD,deformation*0.22*side)
			node.scale.y*=1.0-deformation*0.18
func set_visual_distance(distance:float)->void:
	if is_instance_valid(_details):_details.visible=distance<_length*5.0
	if is_instance_valid(_interior):_interior.visible=_mode!="exterior" or _door_fraction>0.02 or distance<_length
func get_geometry_stats()->Dictionary:
	var stats:=_stats.duplicate(true);stats["cockpit_eye"]=_eye;stats["cabin_eye_bounds"]=cabin_bounds();stats["cargo_door_open_fraction"]=_door_fraction;stats["ramp_angle_degrees"]=rad_to_deg(_ramp.rotation.x) if is_instance_valid(_ramp) else 0.0;return stats
