extends RefCounted
## Bake rigid mesh positions and covector normals correctly before batching.
## Tangents are directions; handedness changes under a reflected basis.
static func surface(mesh:Mesh,si:int,xf:Transform3D)->ArrayMesh:
	assert(absf(xf.basis.determinant())>1e-10,"Cannot bake singular geometry")
	if mesh is ArrayMesh:
		assert(mesh.get_blend_shape_count()==0,"Rigid mesh baking cannot transform blend shapes")
		assert(mesh.surface_get_primitive_type(si)==Mesh.PRIMITIVE_TRIANGLES,"Rigid triangle geometry only")
	var a:=mesh.surface_get_arrays(si)
	for channel in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
		assert(a[channel]==null or a[channel].is_empty(),"Unsupported custom/skinned mesh attributes")
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=PackedVector3Array() if a[Mesh.ARRAY_NORMAL]==null else a[Mesh.ARRAY_NORMAL]
	var t:PackedFloat32Array=PackedFloat32Array() if a[Mesh.ARRAY_TANGENT]==null else a[Mesh.ARRAY_TANGENT]
	var normal_basis:=xf.basis.inverse().transposed()
	var reflected:bool=xf.basis.determinant()<0
	for i in v.size():
		v[i]=xf*v[i]
		if i<n.size():n[i]=(normal_basis*n[i]).normalized()
		if t.size()==v.size()*4:
			var tangent:=xf.basis*Vector3(t[i*4],t[i*4+1],t[i*4+2])
			if i<n.size():tangent-=n[i]*n[i].dot(tangent)
			# Keep the intermediate mesh valid even on zero-area UV triangles.
			if tangent.length_squared()<1e-10:
				var axis:=Vector3.RIGHT
				if absf(n[i].y)<=absf(n[i].x) and absf(n[i].y)<=absf(n[i].z):axis=Vector3.UP
				elif absf(n[i].z)<=absf(n[i].x) and absf(n[i].z)<=absf(n[i].y):axis=Vector3.BACK
				tangent=axis-n[i]*n[i].dot(axis)
			tangent=tangent.normalized()
			t[i*4]=tangent.x;t[i*4+1]=tangent.y;t[i*4+2]=tangent.z
			if reflected:t[i*4+3]=-t[i*4+3]
	a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_NORMAL]=n
	if not t.is_empty():a[Mesh.ARRAY_TANGENT]=t
	# SurfaceTool cannot safely append a mixture of indexed/nonindexed inputs.
	# Give every baked surface the same indexed layout before any reflection.
	var ids:PackedInt32Array=PackedInt32Array() if a[Mesh.ARRAY_INDEX]==null else a[Mesh.ARRAY_INDEX]
	if ids.is_empty():
		ids.resize(v.size())
		for i in v.size():ids[i]=i
	if reflected:
		for i in range(0,ids.size(),3):var swap:=ids[i+1];ids[i+1]=ids[i+2];ids[i+2]=swap
	a[Mesh.ARRAY_INDEX]=ids

	var out:=ArrayMesh.new();out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);out.surface_set_material(0,mesh.surface_get_material(si));return out
