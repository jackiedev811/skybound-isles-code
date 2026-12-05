extends RefCounted
## Shared surface infrastructure only. No aircraft colors, camo or panel layouts.
## All UV coordinates are baked once in the component's rest frame, before batching.
## PNG contract: sRGB albedo, linear OpenGL +Y tangent normal, linear packed ORM.

static func material(root_path:String, atlas_name:String, options:Dictionary={})->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.resource_name=str(options.get("name",atlas_name+" UV PBR"))
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.albedo_color=options.get("color",Color.WHITE)
	m.albedo_texture=load(root_path.path_join(atlas_name+"_albedo.png")) as Texture2D
	m.normal_texture=load(root_path.path_join(atlas_name+"_normal.png")) as Texture2D
	m.normal_enabled=m.normal_texture!=null;m.normal_scale=float(options.get("normal_scale",.55))
	var orm:=load(root_path.path_join(atlas_name+"_orm.png")) as Texture2D
	m.roughness_texture=orm;m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN;m.roughness=1.0
	m.metallic_texture=orm;m.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE;m.metallic=1.0
	m.ao_enabled=bool(options.get("ao",false));m.ao_texture=orm;m.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar=false;m.uv1_world_triplanar=false
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.texture_repeat=bool(options.get("repeat",true))
	m.set_meta("aircraft_uv_contract",{"atlas":atlas_name,"color_space":"albedo:sRGB normal/ORM:linear","normal_space":"OpenGL tangent +Y","projection":"baked rest-frame UV","source":options.get("source","original project artwork")})
	return m

static func plain(color:Color, roughness:float=.6, metallic:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=roughness;m.metallic=metallic
	m.cull_mode=BaseMaterial3D.CULL_DISABLED;return m

static func _section(z:float,options:Dictionary)->Vector3:
	# Returns half-width, half-height, center_y. Vector4 stations=(z,rx,ry,cy).
	var sections:Array=options.get("sections",[])
	if sections.is_empty():return Vector3(float(options.get("radius_x",1.0)),float(options.get("radius_y",1.0)),float(options.get("center_y",0.0)))
	var first:Vector4=sections[0]
	if z<=first.x:return Vector3(first.y,first.z,first.w)
	for i in sections.size()-1:
		var a:Vector4=sections[i];var b:Vector4=sections[i+1]
		if z<=b.x:
			var s:=a.lerp(b,clampf(inverse_lerp(a.x,b.x,z),0,1));return Vector3(s.y,s.z,s.w)
	var last:Vector4=sections[-1];return Vector3(last.y,last.z,last.w)

static func _uv(point:Vector3,projection:String,options:Dictionary)->Vector2:
	var domain:Rect2=options.get("domain",Rect2(-1,-1,2,2))
	var raw:=Vector2(point.x,point.z)
	match projection:
		"yz":raw=Vector2(point.z,point.y)
		"xy":raw=Vector2(point.x,point.y)
		"cylinder_z":
			var section:=_section(point.z,options)
			var angle:=atan2((point.x-float(options.get("center_x",0.0)))/maxf(.00001,section.x),(point.y-section.z)/maxf(.00001,section.y))
			return Vector2((point.z-domain.position.x)/maxf(.00001,domain.size.x),(angle+PI)/TAU)
	return (raw-domain.position)/domain.size

static func remap_mesh(mesh:Mesh,projection:String,options:Dictionary={})->ArrayMesh:
	if mesh is ArrayMesh:assert(mesh.get_blend_shape_count()==0,"UV helper cannot remap morph targets")
	var output:=ArrayMesh.new()
	var rest:Transform3D=options.get("rest_transform",Transform3D.IDENTITY)
	for surface_index in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(surface_index)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var colors:PackedColorArray=a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR]!=null else PackedColorArray()
		var secondary:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2]!=null else PackedVector2Array()
		# This helper is for rigid generated airframe meshes, never skinned/morph geometry.
		for unsupported in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3]:
			assert(a[unsupported]==null or a[unsupported].is_empty(),"UV helper only supports rigid procedural meshes; custom/skinned attributes require a dedicated remapper")
		var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		var count:int=indices.size() if not indices.is_empty() else vertices.size()
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for triangle in range(0,count,3):
			var ids:Array[int]=[];var uvs:Array[Vector2]=[]
			for j in 3:
				var index:int=indices[triangle+j] if not indices.is_empty() else triangle+j
				ids.append(index);uvs.append(_uv(rest*vertices[index],projection,options))
			if projection=="cylinder_z":
				var lo:float=minf(uvs[0].y,minf(uvs[1].y,uvs[2].y));var hi:float=maxf(uvs[0].y,maxf(uvs[1].y,uvs[2].y))
				if hi-lo>.5:
					for j in 3:
						if uvs[j].y<.5:uvs[j].y+=1.0
			for j in 3:
				st.set_normal(normals[ids[j]]);st.set_uv(uvs[j])
				if not colors.is_empty():st.set_color(colors[ids[j]])
				if not secondary.is_empty():st.set_uv2(secondary[ids[j]])
				st.add_vertex(vertices[ids[j]])
		st.generate_tangents();st.index();st.commit(output)
		output.surface_set_material(surface_index,mesh.surface_get_material(surface_index))
	if projection=="cylinder_z" and bool(options.get("clamp_cylinder_seam",false)):
		return preload("res://aircraft_visuals/aircraft_cylinder_seams.gd").split_and_clamp(output)
	return output
