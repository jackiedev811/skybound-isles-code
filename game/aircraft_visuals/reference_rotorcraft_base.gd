extends "res://family_aircraft.gd"
## Shared construction primitives only; each real type authors its own airframe,
## crew spaces, rotor assemblies, contacts and animation contract.
var _assembly_nodes:Dictionary={}
var _crew_controls:Array[Node3D]=[]
var _collective_controls:Array[Node3D]=[]
var _access_nodes:Array[Node3D]=[]
var _wheel_steering_nodes:Dictionary={}
func _section_body(parent:Node3D,sections:Array,openings:Array=[],rear_open:bool=false)->void:
	# Vector4: longitudinal z, half-width, half-height, vertical centre.
	var rings:Array[float]=[];var angles:Array[float]=[]
	for s:Vector4 in sections:rings.append(s.x)
	for i in 121:rings.append(lerpf(sections[0].x,sections.back().x,float(i)/120))
	for opening:Dictionary in openings:
		rings.append(opening.z0);rings.append(opening.z1)
	for j in 73:angles.append(TAU*float(j)/72)
	for opening:Dictionary in openings:angles.append(opening.a0);angles.append(opening.a1)
	rings.sort();angles.sort()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size()-1:
		if rings[i+1]-rings[i]<0.00001:continue
		for j in angles.size()-1:
			if angles[j+1]-angles[j]<0.00001:continue
			var z:float=(rings[i]+rings[i+1])*.5;var angle:float=(angles[j]+angles[j+1])*.5;var hole:=false
			for opening:Dictionary in openings:
				if z>opening.z0 and z<opening.z1 and angle>opening.a0 and angle<opening.a1:hole=true
			if hole:continue
			var a:=_section_point(sections,rings[i],angles[j]);var b:=_section_point(sections,rings[i],angles[j+1]);var c:=_section_point(sections,rings[i+1],angles[j+1]);var d:=_section_point(sections,rings[i+1],angles[j])
			var vertices:Array[Vector3]=[a,b,c,d]
			var normals:Array[Vector3]=[_section_normal(sections,rings[i],angles[j]),_section_normal(sections,rings[i],angles[j+1]),_section_normal(sections,rings[i+1],angles[j+1]),_section_normal(sections,rings[i+1],angles[j])]
			for k in [0,1,2,0,2,3]:st.set_normal(normals[k]);st.add_vertex(vertices[k])
	# Close a real finite forward section. Previously auxiliary pylons/engines
	# had open forward holes even though the authored shape has no intake there.
	var first:Vector4=sections[0]
	if first.y>0.001 and first.z>0.001 and not str(parent.name).begins_with("engine_"):
		var center:=Vector3(0,first.w,first.x)
		for j in 72:
			for v in [center,_section_point(sections,first.x,TAU*float(j+1)/72),_section_point(sections,first.x,TAU*float(j)/72)]:
				st.set_normal(Vector3.FORWARD);st.add_vertex(v)
	_surface(parent,st,"paint")
	if not rear_open:
		var z:float=sections.back().x;var center:=Vector3(0,sections.back().w,z)
		for j in 48:_panel(parent,[center,_section_point(sections,z,TAU*j/48.0),_section_point(sections,z,TAU*(j+1)/48.0)],Vector3(0,0,.015),"paint")
func _section_normal(sections:Array,z:float,angle:float)->Vector3:
	var dz:=_section_point(sections,minf(z+.002,sections.back().x),angle)-_section_point(sections,maxf(z-.002,sections[0].x),angle)
	var da:=_section_point(sections,z,angle+.001)-_section_point(sections,z,angle-.001)
	var normal:=dz.cross(da).normalized()
	if normal.length_squared()<.1:normal=Vector3(sin(angle),cos(angle),0).normalized()
	return normal
func _section_point(sections:Array,z:float,angle:float)->Vector3:
	var a:Vector4=sections[0];var b:Vector4=sections[1]
	for i in sections.size()-1:
		if z>=sections[i].x and z<=sections[i+1].x:a=sections[i];b=sections[i+1];break
	var t:=clampf((z-a.x)/maxf(.00001,b.x-a.x),0,1);var width:=lerpf(a.y,b.y,t);var height:=lerpf(a.z,b.z,t);var cy:=lerpf(a.w,b.w,t)
	return Vector3(signf(sin(angle))*pow(absf(sin(angle)),.67)*width,cy+signf(cos(angle))*pow(absf(cos(angle)),.67)*height,z)
func _pane(parent:Node3D,points:Array[Vector3],frame:float=.027)->void:
	_panel(parent,points,Vector3(0,0,.008),"glass")
	for i in points.size():_strut(_interior,points[i],points[(i+1)%points.size()],frame,"dark")
func _rotor_assembly(spec:Dictionary,chord:float,sweep:float=.0)->Node3D:
	var part:=_component(spec.id);part.position=spec.pivot;part.basis=spec.neutral_basis
	var hub:=Node3D.new();hub.name="PhaseAndDisc";part.add_child(hub);_assembly_nodes[spec.id]=hub
	_cylinder(part,Vector3(0,-.25,0),Vector3(.18,.5,.18),"metal")
	_sphere(hub,Vector3.ZERO,Vector3(.68,.28,.68),"metal")
	for i in int(spec.blade_count):
		var blade:=Node3D.new();blade.name="Blade%d"%i;blade.rotation.y=TAU*float(i)/float(spec.blade_count);hub.add_child(blade)
		_strut(blade,Vector3(.10,0,0),Vector3(.80,0,0),.07,"metal")
		var radius:float=spec.radius_m;var handed:float=spec.rotation_sign;var precone:float=float(spec.get("precone_m",.16))
		var tip:float=float(spec.get("tip_chord_ratio",.84));var full_radius:float=maxf(.80,radius*float(spec.get("root_full_fraction",.10)));var root_width:float=chord*.5*(.35 if spec.has("root_full_fraction") else 1.0)
		_panel(blade,[Vector3(.70,0,-root_width*handed),Vector3(full_radius,precone*.15625,-chord*.5*handed),Vector3(radius*.9,precone*.6875,-chord*.5*handed),Vector3(radius,precone,(-chord*.5*tip+sweep)*handed),Vector3(radius,precone,(chord*.5*tip+sweep)*handed),Vector3(radius*.9,precone*.6875,chord*.5*handed),Vector3(full_radius,precone*.15625,chord*.5*handed),Vector3(.70,0,root_width*handed)],Vector3(0,.035,0),"dark")
		_box(blade,Vector3(radius-.10,precone+.021,sweep*handed),Vector3(.18,.012,chord*.80),"white")
	return hub
func _wheel(parent:Node3D,center:Vector3,radius:float,width:float=.23)->void:
	_cylinder(parent,center,Vector3(radius*2,width,radius*2),"rubber",Vector3(0,0,PI/2))
	_cylinder(parent,center,Vector3(radius*.95,width+.012,radius*.95),"metal",Vector3(0,0,PI/2))
func _flightdeck(eye:Vector3,panel_z:float,screen_count:int,screen_size:Vector2,screen_positions:Array[float]=[])->void:
	_eye=eye;_crew_controls.clear();_collective_controls.clear()
	var width:float=screen_count*(screen_size.x+.055)
	if not screen_positions.is_empty():width=2.0*maxf(absf(screen_positions.front()),absf(screen_positions.back()))+screen_size.x
	_box(_interior,Vector3(0,eye.y-.48,panel_z),Vector3(width+.16,.55,.15),"panel")
	_box(_interior,Vector3(0,eye.y-.16,panel_z-.045),Vector3(width+.25,.055,.30),"dark")
	_display_viewport=SubViewport.new();_display_viewport.size=Vector2i(1536,512);_display_viewport.disable_3d=true;_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_display_viewport)
	_display_canvas=preload("res://aircraft_visuals/family_instrument_display.gd").new();_display_viewport.add_child(_display_canvas)
	for i in screen_count:
		var x:float=screen_positions[i] if not screen_positions.is_empty() else (float(i)-(screen_count-1)*.5)*(screen_size.x+.055)
		_box(_interior,Vector3(x,eye.y-.44,panel_z+.087),Vector3(screen_size.x+.035,screen_size.y+.05,.035),"dark")
		var screen:=MeshInstance3D.new();screen.name="LiveMFD%d"%i;var mesh:=QuadMesh.new();mesh.size=screen_size;screen.mesh=mesh;screen.position=Vector3(x,eye.y-.44,panel_z+.11)
		var mat:=StandardMaterial3D.new();mat.albedo_texture=_display_viewport.get_texture();mat.uv1_scale=Vector3(1.0/3,1,1);mat.uv1_offset=Vector3(float(i%3)/3,0,0);mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;screen.material_override=mat;_interior.add_child(screen)
		for j in 5:_box(_interior,Vector3(x+(j-2)*screen_size.x*.17,eye.y-.44-screen_size.y*.5-.017,panel_z+.113),Vector3(.022,.014,.015),"metal")
	_box(_interior,Vector3(0,eye.y-1.05,panel_z+.7),Vector3(.57,.24,1.10),"panel")
	for row in 5:
		for col in 4:_box(_interior,Vector3(-.11+col*.07,eye.y-.915,panel_z+.25+row*.13),Vector3(.038,.025,.046),"metal")
	for side in [-1.0,1.0]:
		var x:float=side*.16
		_box(_interior,Vector3(x,eye.y-.88,panel_z+.55),Vector3(.25,.12,.40),"dark",Vector3(-.35,0,0))
		var display:=MeshInstance3D.new();display.name="LiveCDU%d"%(0 if side<0 else 1);var quad:=QuadMesh.new();quad.size=Vector2(.15,.105);display.mesh=quad;display.position=Vector3(x,eye.y-.793,panel_z+.43);display.rotation.x=-.8
		var mat:=StandardMaterial3D.new();mat.albedo_texture=_display_viewport.get_texture();mat.uv1_scale=Vector3(1.0/3,1,1);mat.uv1_offset=Vector3(1.0/3,0,0);mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;display.material_override=mat;_interior.add_child(display)
		for row in 4:
			for col in 5:_box(_interior,Vector3(x-.08+col*.04,eye.y-.788+row*.008,panel_z+.57+row*.036),Vector3(.023,.008,.020),"metal")
	for side in [-1.0,1.0]:
		var x:float=side*absf(eye.x)
		_box(_interior,Vector3(x,eye.y-1.02,eye.z+.10),Vector3(.49,.13,.57),"seat");_box(_interior,Vector3(x,eye.y-.63,eye.z+.35),Vector3(.49,.8,.12),"seat")
		var stick:=Node3D.new();stick.position=Vector3(x,eye.y-1.07,eye.z-.45);_interior.add_child(stick);_crew_controls.append(stick)
		_strut(stick,Vector3.ZERO,Vector3(0,.49,-.04),.025,"metal");_box(stick,Vector3(0,.52,-.055),Vector3(.065,.14,.07),"dark")
		var lever:=Node3D.new();lever.position=Vector3(x-.24,eye.y-.96,eye.z+.18);_interior.add_child(lever);_collective_controls.append(lever);_strut(lever,Vector3.ZERO,Vector3(0,.13,-.51),.028,"dark")
		for delta in [-.12,.12]:_box(_interior,Vector3(x+delta,eye.y-1.18,panel_z+.38),Vector3(.15,.06,.20),"metal")
	_box(_interior,Vector3(0,eye.y+.32,eye.z-.10),Vector3(.58,.09,1.00),"panel")
	for row in 6:
		for col in 4:_box(_interior,Vector3(-.21+col*.14,eye.y+.265,eye.z-.49+row*.15),Vector3(.06,.035,.07),"metal")
func _animate_reference(dt:float,spool:float,flaps:int=0)->void:
	# Shared host updates telemetry only; new rotor nodes are never inserted in
	# its single-main/tail array, so tandem phase cannot be mistaken for a tail.
	super.animate(dt,spool,true,flaps)
	var controls:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO)
	for stick in _crew_controls:stick.rotation=Vector3(controls.y*.22,0,-controls.x*.25)
	for lever in _collective_controls:lever.rotation.x=-float(_telemetry.get("collective",0))*.5
	var compression:Dictionary=_telemetry.get("wheel_compressions_by_id",{})
	var steering:Dictionary=_telemetry.get("wheel_steering_by_id",{})
	for id in _wheel_steering_nodes:
		_parts[id].position.y=maxf(0.0,float(compression.get(id,0.0)))
		_wheel_steering_nodes[id].rotation.y=float(steering.get(id,0.0))
func _animate_assemblies(dt:float,specs:Array)->void:
	for spec:Dictionary in specs:
		var hub:Node3D=_assembly_nodes[spec.id]
		var rpm:float=float(_telemetry.get(spec.rpm_key,_telemetry.get("rotor_rpm",0)))
		var phase:float=float(_telemetry.get(spec.phase_key,hub.get_meta("phase",float(spec.get("phase_offset",0.0)))+dt*rpm*float(spec.rpm_design)*TAU/60*float(spec.rotation_sign)))
		hub.set_meta("phase",phase)
		var disc:Vector2=_telemetry.get(spec.get("disc_key","cyclic"),Vector2.ZERO)
		hub.basis=Basis.from_euler(Vector3(disc.y*.12,0,-disc.x*.12))*Basis(Vector3.UP,phase)
		var collective:float=float(_telemetry.get("collective",0.0))
		var collective_index:int=int(spec.get("collective_index",-1))
		var local_collectives:Array=_telemetry.get("rotor_collectives",[])
		if collective_index>=0 and collective_index<local_collectives.size():collective=float(local_collectives[collective_index])
		var pitch:float=.012+collective*float(_profile.get("rotor_collective_pitch_range_rad",.25))
		# Game-only feathering approximation: right pedal reduces positive anti-torque.
		if spec.id=="rotor_tail":pitch=.08-float(_telemetry.get("pedal",0.0))*.10
		# +Y phase sends a +X blade toward -Z: positive X pitch raises that
		# leading edge. Mirrored counter-rotation reverses pitch, not precone.
		for blade in hub.get_children():
			if str(blade.name).begins_with("Blade"):blade.rotation.x=pitch*float(spec.rotation_sign)

func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-.13,0,0)),_eye)
func _build_lights()->void:pass
func get_geometry_stats()->Dictionary:
	var result:Dictionary=super.get_geometry_stats()
	result.has_rotor=not _assembly_nodes.is_empty();result.rotor_assembly_ids=_assembly_nodes.keys()
	result.has_operational_ramp=bool(_profile.get("cargo_access",{}).get("has_rear_ramp",false))
	return result
