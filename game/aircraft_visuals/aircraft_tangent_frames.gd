extends RefCounted
## Safe tangent frames after rigid mesh batching. This numerical repair is
## independent of material or geometry defects visible as dark surface patches.
## Does not change positions, normals, UVs, indices, colors or material assignments.
static func repair(mesh:Mesh)->ArrayMesh:
	var out:=ArrayMesh.new()
	if mesh is ArrayMesh:assert(mesh.get_blend_shape_count()==0,"Rigid airframe meshes only")
	for si in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(si);var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var old:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
		assert(old.size()==normals.size()*4,"Cannot repair an absent tangent array")
		var fixed:=PackedFloat32Array();fixed.resize(old.size())
		for j in normals.size():
			assert(normals[j].is_finite() and normals[j].length_squared()>.25,"Normal itself needs a separate geometry correction")
			var n:=normals[j].normalized();var t:=Vector3(old[j*4],old[j*4+1],old[j*4+2])
			if not t.is_finite():t=Vector3.ZERO
			t-=n*n.dot(t)
			if t.length_squared()<.00000001:
				# Least-aligned cardinal axis is stable even when UV area is zero.
				var axis:=Vector3.RIGHT
				if absf(n.y)<=absf(n.x) and absf(n.y)<=absf(n.z):axis=Vector3.UP
				elif absf(n.z)<=absf(n.x) and absf(n.z)<=absf(n.y):axis=Vector3.BACK
				t=axis-n*n.dot(axis)
			t=t.normalized();fixed[j*4]=t.x;fixed[j*4+1]=t.y;fixed[j*4+2]=t.z
			fixed[j*4+3]=-1.0 if is_finite(old[j*4+3]) and old[j*4+3]<0 else 1.0
		a[Mesh.ARRAY_TANGENT]=fixed
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		out.surface_set_material(si,mesh.surface_get_material(si))
	return out

static func repair_tree(root:Node)->Dictionary:
	var stats:Dictionary={"meshes":0,"surfaces":0,"missing_tangents":[]}
	var stack:Array[Node]=[root]
	while not stack.is_empty():
		var node:Node=stack.pop_back()
		for child in node.get_children():stack.append(child)
		if not node is MeshInstance3D or node.mesh==null:continue
		var mat:Material=node.material_override
		if not mat is StandardMaterial3D or not mat.normal_enabled or mat.uv1_triplanar:continue
		var complete:bool=true
		for si in node.mesh.get_surface_count():
			var arrays:Array=node.mesh.surface_get_arrays(si)
			if arrays[Mesh.ARRAY_TANGENT]==null or arrays[Mesh.ARRAY_TANGENT].size()!=arrays[Mesh.ARRAY_NORMAL].size()*4:complete=false
		if not complete:
			stats.missing_tangents.append(str(node.get_path()));continue
		node.mesh=repair(node.mesh);stats.meshes+=1;stats.surfaces+=node.mesh.get_surface_count()
	return stats
