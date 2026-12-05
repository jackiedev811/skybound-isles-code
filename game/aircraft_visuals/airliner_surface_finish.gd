extends RefCounted
## Original per-airliner PBR binding; poses are baked once before static batching.
const UV=preload("res://aircraft_visuals/aircraft_surface_materials.gd")
const ROOT="res://assets/aircraft/airliner_photo_v1"
static func prepare(m:Dictionary,kind:String)->void:
	for key in ["paint","accent","white","metal","rubber","dark","panel","seat","floor"]:
		var color:Color={"paint":Color("e7eae9"),"accent":Color("1d4760") if kind=="e175" else Color("166379") if kind=="a320" else Color("8a2728"),"white":Color("e1e4e2"),"metal":Color("9da8af"),"rubber":Color("202326"),"dark":Color("20292e"),"panel":Color("343e43"),"seat":Color("344c59"),"floor":Color("525659")}[key]
		m[key]=UV.plain(color,.92 if key in ["rubber","seat","floor"] else .72 if key in ["dark","panel"] else .27 if key=="metal" else .28,.90 if key=="metal" else 0.0)
	m["seal"]=UV.plain(Color("252e33"),.72)
	var glass:=UV.plain(Color(.08,.12,.145,.36),.12,.02)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.cull_mode=BaseMaterial3D.CULL_DISABLED;glass.metallic_specular=.72
	glass.clearcoat_enabled=true;glass.clearcoat=.55;glass.clearcoat_roughness=.10;m["glass"]=glass
static func config(kind:String)->Dictionary:
	if kind=="e175":return {"nose":-13.0,"length":31.68,"rx":1.505,"ry":1.675,"wing":Rect2(-13,-3.8,26,11),"fin":Rect2(9.5,1,8.5,6),"tail":Rect2(-5.1,12,10.2,7),"engine_length":3.10,"engine_radius":.85,"engines":[Vector3(-4.1,-1.23,-.85),Vector3(4.1,-1.23,-.85)]}
	if kind=="a320":return {"nose":-17.0,"length":37.57,"rx":1.975,"ry":2.07,"wing":Rect2(-17.1,-5.5,34.2,12),"fin":Rect2(10,1,10,7.2),"tail":Rect2(-6.4,12,12.8,9),"engine_length":3.70,"engine_radius":1.07,"engines":[Vector3(-5.75,-1.73,-3.96),Vector3(5.75,-1.73,-3.96)]}
	return {"nose":-35.0,"length":76.25,"rx":3.25,"ry":3.25,"wing":Rect2(-34.3,-11,68.6,32),"fin":Rect2(23,1.8,18,12.2),"tail":Rect2(-12,12,24,29),"engine_length":5.4,"engine_radius":1.57,"engines":[Vector3(-21.18,-1.1,3.56),Vector3(-11.93,-2.25,-5.05),Vector3(11.93,-2.25,-5.05),Vector3(21.18,-1.1,3.56)]}
static func apply(actor:Node3D,kind:String)->void:
	var cfg:=config(kind);var bank:Dictionary={}
	for atlas in ["fuselage","wing_upper","wing_lower","tail","fin","nacelle"]:bank[atlas]=UV.material(ROOT,kind+"_"+atlas,{"normal_scale":.30,"name":kind+" "+atlas+" original finish"})
	bank.fuselage.cull_mode=BaseMaterial3D.CULL_BACK
	for id:String in actor._parts:
		_walk(actor._parts[id],actor,kind,id,cfg,bank)
	if kind=="e175":
		for node:Node3D in actor._e175_door_nodes.values():_walk(node,actor,kind,"fuselage",cfg,bank)
	_cockpit_liner(actor)
	actor.set_meta("airliner_photo_finish",{"family":kind,"revision":1,"maps":18,"paint_metallic":0.0,"rest_frame_uv":true,"photo_pixels_embedded":false})
static func _walk(node:Node,actor:Node3D,kind:String,role:String,cfg:Dictionary,bank:Dictionary)->void:
	for child:Node in node.get_children():
		if not child is MeshInstance3D:_walk(child,actor,kind,role,cfg,bank);continue
		var mesh_node:MeshInstance3D=child
		if mesh_node.material_override!=actor._materials.paint and mesh_node.material_override!=actor._materials.accent:continue
		var rest:Transform3D=actor._root.global_transform.affine_inverse()*mesh_node.global_transform
		var options:Dictionary={"rest_transform":rest};var projection:="xz";var atlas:=""
		if role=="fuselage":
			projection="cylinder_z";atlas="fuselage";options.merge({"domain":Rect2(cfg.nose,0,cfg.length,1),"radius_x":cfg.rx,"radius_y":cfg.ry})
		elif role.begins_with("wing_"):
			# Tip fences/winglets are kept on the civil accent, not smeared with wing art.
			if mesh_node.material_override==actor._materials.accent:continue
			options.domain=cfg.wing;atlas="wing_upper"
			_split_wing(mesh_node,rest,options,bank);continue
		elif role=="tail_horizontal":options.domain=cfg.tail;atlas="tail"
		elif role=="tail_vertical":projection="yz";options.domain=cfg.fin;atlas="fin"
		elif role.begins_with("engine_"):
			# Cowl is an annular surface. Pylons retain clean paint rather than cowl UVs.
			if mesh_node.mesh.get_faces().size()<100:continue
			var i:=int(role.trim_prefix("engine_"));var center:Vector3=cfg.engines[i]
			projection="cylinder_z";atlas="nacelle";options.merge({"domain":Rect2(center.z-float(cfg.engine_length)*.5,0,cfg.engine_length,1),"center_x":center.x,"center_y":center.y,"radius_x":cfg.engine_radius,"radius_y":cfg.engine_radius})
		if atlas.is_empty():continue
		mesh_node.mesh=UV.remap_mesh(mesh_node.mesh,projection,options);mesh_node.material_override=bank[atlas];mesh_node.set_meta("airliner_uv_role",atlas)
static func _split_wing(node:MeshInstance3D,rest:Transform3D,options:Dictionary,bank:Dictionary)->void:
	var upper:=SurfaceTool.new();upper.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lower:=SurfaceTool.new();lower.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts:=[0,0]
	for s in node.mesh.get_surface_count():
		var arrays:=node.mesh.surface_get_arrays(s);var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var n:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var size:=idx.size() if not idx.is_empty() else v.size()
		for i in range(0,size,3):
			var first:int=idx[i] if not idx.is_empty() else i;var is_upper:=(rest.basis*n[first]).y>0.0;var st:=upper if is_upper else lower;counts[0 if is_upper else 1]+=3
			for j in 3:
				var k:int=idx[i+j] if not idx.is_empty() else i+j;st.set_normal(n[k]);st.add_vertex(v[k])
	for pair in [[upper,"wing_upper",counts[0]],[lower,"wing_lower",counts[1]]]:
		var st:SurfaceTool=pair[0];if int(pair[2])==0:continue
		st.index();var m:=MeshInstance3D.new();m.name=str(pair[1]);m.transform=node.transform;m.mesh=UV.remap_mesh(st.commit(),"xz",options);m.material_override=bank[pair[1]];node.get_parent().add_child(m)
	node.get_parent().remove_child(node);node.free()
static func rounded_tire()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile:Array[Vector2]=[Vector2(-.5,.35),Vector2(-.44,.43),Vector2(-.31,.485),Vector2(-.16,.499),Vector2(.16,.499),Vector2(.31,.485),Vector2(.44,.43),Vector2(.5,.35)]
	for i in profile.size()-1:
		var prev:Vector2=profile[maxi(0,i-1)];var next:Vector2=profile[mini(profile.size()-1,i+1)];var prev2:Vector2=profile[i];var next2:Vector2=profile[mini(profile.size()-1,i+2)]
		for j in 40:
			for q:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var p:Vector2=profile[i+q.y];var a:=TAU*float(j+q.x)/40;var slope:=next-prev if q.y==0 else next2-prev2
				st.set_normal(Vector3(cos(a)*slope.x,-slope.y,sin(a)*slope.x).normalized());st.set_uv(Vector2(float(j+q.x)/40,float(i+q.y)/(profile.size()-1)));st.add_vertex(Vector3(cos(a)*p.y,p.x,sin(a)*p.y))
	st.index();return st.commit()

static func _cockpit_liner(actor:Node3D)->void:
	var material:=UV.plain(Color("9fa8aa"),.88);material.cull_mode=BaseMaterial3D.CULL_BACK;material.resource_name="Dedicated inward cockpit liner"
	var stack:Array[Node]=[actor._parts.fuselage]
	while not stack.is_empty():
		var current:Node=stack.pop_back()
		for c in current.get_children():
			if c is Node3D and not c is MeshInstance3D:stack.append(c)
		var pending:Array[MeshInstance3D]=[]
		for child in current.get_children():
			if not child is MeshInstance3D or not child.material_override.has_meta("aircraft_uv_contract"):continue
			if not str(child.material_override.get_meta("aircraft_uv_contract").atlas).ends_with("_fuselage"):continue
			var mesh_node:MeshInstance3D=child;var rest:Transform3D=actor._root.global_transform.affine_inverse()*mesh_node.global_transform;var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var count:=0
			for sf in mesh_node.mesh.get_surface_count():
				var arrays:=mesh_node.mesh.surface_get_arrays(sf);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				for i in range(0,indices.size(),3):
					var centroid:Vector3=rest*((vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3)
					if centroid.z>actor.cockpit_transform().origin.z+1.65:continue
					for j in [0,2,1]:
						var idx:=indices[i+j];st.set_normal(-normals[idx]);st.add_vertex(vertices[idx]);count+=1
			if count>0:
				st.index();var liner:=MeshInstance3D.new();liner.name="InwardCockpitLiner";liner.transform=actor._interior.global_transform.affine_inverse()*mesh_node.global_transform;liner.mesh=st.commit();liner.material_override=material;pending.append(liner)
		for liner in pending:actor._interior.add_child(liner)
