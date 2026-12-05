extends RefCounted
## Optional explicit-UV seam repair. Caller must opt in and disable texture repeat.
## Preserves positions/envelope, winding, normals, colors, UV2 and surface materials.
## Fan-cap center angle is undefined; the existing UV interpolant is split exactly
## rather than assigning a new angle. No cylindrical normal detail is invented there.
static func split_and_clamp(mesh:Mesh)->ArrayMesh:
	var out:=ArrayMesh.new()
	for si in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(si);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		var colors:PackedColorArray=a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR]!=null else PackedColorArray();var uv2:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2]!=null else PackedVector2Array()
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var count:int=ids.size() if not ids.is_empty() else v.size()
		for i in range(0,count,3):
			var poly:Array=[];var lo:=100.0;var hi:=-100.0
			for j in 3:
				var k:int=ids[i+j] if not ids.is_empty() else i+j
				var point:Dictionary={"p":v[k],"n":n[k],"uv":uv[k]}
				if not colors.is_empty():point["c"]=colors[k]
				if not uv2.is_empty():point["uv2"]=uv2[k]
				poly.append(point);lo=minf(lo,uv[k].y);hi=maxf(hi,uv[k].y)
			if lo>=.999999:_emit(st,poly,-1.0)
			elif hi>1.000001:
				_emit(st,_clip(poly,false),0.0);_emit(st,_clip(poly,true),-1.0)
			else:_emit(st,poly,0.0)
		st.generate_tangents();st.index();st.commit(out);out.surface_set_material(si,mesh.surface_get_material(si))
	return out
static func _clip(poly:Array,above:bool)->Array:
	var out:Array=[]
	for i in poly.size():
		var a:Dictionary=poly[i];var b:Dictionary=poly[(i+1)%poly.size()];var av:float=a.uv.y-1.0;var bv:float=b.uv.y-1.0;var ain:=av>=0 if above else av<=0;var bin:=bv>=0 if above else bv<=0
		if ain:out.append(a)
		if ain!=bin:
			var t:float=(1.0-a.uv.y)/(b.uv.y-a.uv.y);var p:Dictionary={"p":a.p.lerp(b.p,t),"n":a.n.lerp(b.n,t).normalized(),"uv":a.uv.lerp(b.uv,t)}
			if a.has("c"):p["c"]=a.c.lerp(b.c,t)
			if a.has("uv2"):p["uv2"]=a.uv2.lerp(b.uv2,t)
			out.append(p)
	return out
static func _emit(st:SurfaceTool,poly:Array,offset:float)->void:
	for i in range(1,poly.size()-1):
		for point:Dictionary in [poly[0],poly[i],poly[i+1]]:
			var uv:Vector2=point.uv;uv=Vector2(clampf(uv.x,0,1),clampf(uv.y+offset,0,1));st.set_uv(uv);st.set_normal(point.n)
			if point.has("c"):st.set_color(point.c)
			if point.has("uv2"):st.set_uv2(point.uv2)
			st.add_vertex(point.p)
