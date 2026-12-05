extends RefCounted
## Civil-only surface roles. All artwork is original and all UVs are baked in the
## airframe's rest coordinates; moving doors/flaps retain their own surface maps.
const PBR=preload("res://aircraft_visuals/aircraft_surface_materials.gd")
const ROOT="res://assets/original/civil_pbr/"
static func materials(family:String)->Dictionary:
	var result:Dictionary={}
	for role in ["body","wing","fin"]:result[role]=PBR.material(ROOT,family+"_"+role,{"name":family+" original "+role+" UV finish","normal_scale":.22,"source":"Original authored civil-aircraft artwork; source-informed details, no photo baking"})
	for role in ["engine","panel","fabric","metal","float","rubber"]:result[role]=PBR.material(ROOT,"civil_"+role,{"name":"Civil "+role+" physical UV finish","normal_scale":.15 if role!="rubber" else .3})
	result.fairing=PBR.plain(Color("19333f") if family=="pc12" else Color("eeeae1") if family=="c172" else Color("eef0ed") if family=="atr" else Color("edece5"),.30 if family=="pc12" else .43,0)
	result.liner=PBR.plain(Color("a8aaa6") if family in ["dhc6","atr"] else Color("c0bcb0"),.83,0)
	result.frame=PBR.plain(Color("303e42"),.44,0)
	result.seal=PBR.plain(Color("161e21"),.73,0)
	result.boot=PBR.plain(Color("282f30"),.71,0)
	result.sidewall=PBR.plain(Color("242729"),.86,0)
	result.chrome=PBR.plain(Color("ccd4d5"),.18,.90)
	result.grip=PBR.plain(Color("4b5150"),.91,0)
	var glass:=StandardMaterial3D.new();glass.resource_name=family+" clear layered glazing";glass.albedo_color=Color(.32,.44,.47,.30);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.roughness=.095;glass.metallic=.02;glass.cull_mode=BaseMaterial3D.CULL_DISABLED;glass.clearcoat_enabled=true;glass.clearcoat=.65;glass.clearcoat_roughness=.08;glass.no_depth_test=false
	result.glass=glass
	return result
static func install(base:Dictionary,finish:Dictionary)->void:
	base.glass=finish.glass;base.rubber=finish.rubber;base.metal=finish.metal;base.seat=finish.fabric;base.panel=finish.panel;base.dark=finish.panel
	for key in ["frame","seal","boot","sidewall","chrome","grip","liner","fairing"]:base["civil_"+key]=finish[key]
static func _relative(node:Node3D,root:Node3D)->Transform3D:
	var result:=node.transform;var parent:=node.get_parent()
	while parent!=null and parent!=root:
		if parent is Node3D:result=parent.transform*result
		parent=parent.get_parent()
	return result
static func bind(node:MeshInstance3D,root:Node3D,key:String,finish:Dictionary,sections:Array,length:float,span:float,radius:float)->void:
	if key.begins_with("civil_") or key in ["screen","red","green","glass"]:return
	var names:="";var parent:Node=node.get_parent()
	while parent!=null and parent!=root:names+="/"+str(parent.name).to_lower();parent=parent.get_parent()
	# Wing-root aerodynamic fairings are clean molded paint, not wing-walk
	# artwork stretched around a sphere.
	if key in ["paint","accent","white"] and "wing_" in names and node.mesh is SphereMesh:
		node.material_override=finish.fairing;return
	var rest:=_relative(node,root);var role:="";var projection:="xz";var options:Dictionary={"rest_transform":rest}
	if key in ["paint","accent","white"]:
		if "occupiedinterior" in names:role="panel";options.domain=Rect2(-1,-1,2,2)
		elif "tail_vertical" in names:role="fin";projection="yz";options.domain=Rect2(length*.25,0,length*.25,5.55 if length>20 else 3.99 if length>15 else 2.61 if length>10 else 1.48905)
		elif "tail_horizontal" in names:
			role="wing";options.domain=Rect2(-span*.2,length*.32,span*.4,3)
		elif "wing_" in names:
			role="wing";options.domain=Rect2(-span*.5,-5,span,8)
		elif "float" in names:role="float";projection="yz";options.domain=Rect2(-5.48,-2.41,9.88,1.14)
		elif "engine_" in names and length>15:
			role="engine";projection="yz";options.domain=Rect2(-5,-.2,4.6,1.9)
		elif "gear_" in names:role="engine";projection="yz";options.domain=Rect2(-2,-2,4,3)
		else:role="body";projection="cylinder_z";options.domain=Rect2(-length*.5,0,length,1);options.sections=sections
	elif key=="rubber":node.material_override=finish.rubber;return
	elif key=="seat":role="fabric";projection="xy";options.domain=Rect2(-.5,-.5,1,1)
	elif key in ["dark","panel"]:role="panel";projection="xy";options.domain=Rect2(-1,-1,2,2)
	elif key in ["metal"]:role="metal";projection="yz";options.domain=Rect2(-1,-1,2,2)
	elif key=="floor":role="panel";options.domain=Rect2(-1,-1,2,2)
	if role.is_empty():return
	node.mesh=PBR.remap_mesh(node.mesh,projection,options);node.material_override=finish[role]
	node.set_meta("civil_surface_role",role);node.set_meta("civil_uv_projection",projection)
static func tire_mesh()->ArrayMesh:
	# Rounded cross section retains precisely 0.5 outer radius and unit axle width.
	var profile:Array[Vector2]=[Vector2(.27,-.5),Vector2(.39,-.5),Vector2(.465,-.40),Vector2(.493,-.27),Vector2(.5,-.15),Vector2(.5,.15),Vector2(.493,.27),Vector2(.465,.40),Vector2(.39,.5),Vector2(.27,.5)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size()-1:
		for i in 48:
			var ids:Array=[Vector2i(j,i),Vector2i(j+1,i),Vector2i(j+1,i+1),Vector2i(j,i+1)]
			for k in [0,2,1,0,3,2]:
				var a:Vector2i=ids[k];var ring:Vector2=profile[a.x];var angle:=TAU*float(a.y)/48
				var tangent:Vector2=profile[mini(a.x+1,profile.size()-1)]-profile[maxi(a.x-1,0)];var nr:=tangent.y;var ny:=-tangent.x
				st.set_normal(Vector3(sin(angle)*nr,ny,cos(angle)*nr).normalized());st.set_uv(Vector2(ring.y+.5,float(a.y)/48));st.add_vertex(Vector3(sin(angle)*ring.x,ring.y,cos(angle)*ring.x))
	st.generate_tangents();st.index();return st.commit()

static func inner_liner(outer:MeshInstance3D,root:Node3D,sections:Array,material:Material)->void:
	# Reuse the solid shell's exact door/window topology, inset in its own
	# section rather than shrinking the whole aircraft about a world origin.
	var rest:=_relative(outer,root);var inv:=rest.affine_inverse();var liner_mesh:=ArrayMesh.new()
	for surface in outer.mesh.get_surface_count():
		var arrays:Array=outer.mesh.surface_get_arrays(surface).duplicate(true)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for i in vertices.size():
			var point:Vector3=rest*vertices[i];var cy:=0.0
			if not sections.is_empty():
				cy=sections.back().w
				for j in sections.size()-1:
					var a:Vector4=sections[j];var b:Vector4=sections[j+1]
					if point.z<=b.x:
						cy=lerpf(a.w,b.w,clampf(inverse_lerp(a.x,b.x,point.z),0,1));break
			point.x*=.986;point.y=cy+(point.y-cy)*.986;vertices[i]=inv*point;normals[i]=-normals[i]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		for i in range(0,indices.size(),3):
			var swap:int=indices[i+1];indices[i+1]=indices[i+2];indices[i+2]=swap
		arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_INDEX]=indices
		liner_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var liner:=MeshInstance3D.new();liner.name="InsetNeutralCabinLiner";liner.mesh=liner_mesh;liner.transform=outer.transform;liner.material_override=material;liner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;outer.get_parent().add_child(liner)

static func spinner_mesh()->ArrayMesh:
	# Original rounded-cone spinner profile from civil reference silhouettes.
	# Unit outer envelope is unchanged from the former ellipsoid: radius0.5,
	# length1.0. -Z is forward, with a pointed nose and broad rear bulkhead.
	var profile:Array[Vector2]=[Vector2(-.5,.002),Vector2(-.46,.08),Vector2(-.34,.21),Vector2(-.16,.35),Vector2(.06,.45),Vector2(.28,.492),Vector2(.5,.5)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size()-1:
		for i in 48:
			for q:Vector2i in [Vector2i(j,i),Vector2i(j+1,i+1),Vector2i(j+1,i),Vector2i(j,i),Vector2i(j,i+1),Vector2i(j+1,i+1)]:
				var p:Vector2=profile[q.x];var a:=TAU*float(q.y)/48
				var tangent:Vector2=profile[mini(q.x+1,profile.size()-1)]-profile[maxi(q.x-1,0)]
				st.set_normal(Vector3(sin(a)*tangent.x,cos(a)*tangent.x,-tangent.y).normalized());st.set_uv(Vector2(float(q.y)/48,p.x+.5));st.add_vertex(Vector3(sin(a)*p.y,cos(a)*p.y,p.x))
	for end in [0,profile.size()-1]:
		var edge:Vector2=profile[end];var normal:=Vector3(0,0,-1 if end==0 else 1)
		for i in 48:
			var aa:=TAU*float(i)/48;var ab:=TAU*float(i+1)/48
			for point:Vector3 in [Vector3(0,0,edge.x),Vector3(sin(aa)*edge.y,cos(aa)*edge.y,edge.x),Vector3(sin(ab)*edge.y,cos(ab)*edge.y,edge.x)]:
				st.set_normal(normal);st.set_uv(Vector2(point.x+.5,point.y+.5));st.add_vertex(point)
	st.generate_tangents();st.index();return st.commit()
