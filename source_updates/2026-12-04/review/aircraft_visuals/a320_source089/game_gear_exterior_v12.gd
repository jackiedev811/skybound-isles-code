extends RefCounted
## Civilian A320 game art. The authoritative motion, collision, wheel phase and
## save identities stay in the existing simulation. This emits exterior poses.

const PATH := "res://assets/original/a320_bay_exterior_game_art/"
const PIN := "17eee97025d102a830fef5438f88acf5ebdc1f3df13d48c3084e3af7019a1e26"
const PORTABLE = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const META := "a320_game_gear_art_v12"

static func _vec(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

static func _visible(states:Dictionary,key:String)->bool:
	var row:Dictionary=states.get(key,{})
	return not bool(row.get("detached",false)) and float(row.get("health",1.0))>0.0

static func damage(ac:Node3D,states:Dictionary)->void:
	if not ac.has_meta(META):return
	var d:Dictionary=ac.get_meta(META)
	if d.is_empty():return
	for side in ["left","right"]:
		var item:Dictionary=d.legs[side]
		var wing_ok:bool=_visible(states,"wing_"+side)
		var hull_ok:bool=_visible(states,"fuselage")
		item.holder.visible=wing_ok and hull_ok and _visible(states,"gear_"+side)
		item.door.visible=hull_ok
		item.native.hide()

static func _mesh(row:Dictionary)->ArrayMesh:
	var path:String=PATH+row.name
	if not PORTABLE.verify_identity(path,row.sha256).is_empty():return null
	var mesh:=load(path) as ArrayMesh
	if mesh==null or mesh.get_surface_count()!=1:return null
	if mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()!=int(row.vertices):return null
	return mesh

static func _copy(node:MeshInstance3D,mesh:Mesh,owner:Node3D)->MeshInstance3D:
	var visual:=MeshInstance3D.new()
	visual.mesh=mesh
	visual.layers=node.layers
	visual.cast_shadow=node.cast_shadow
	for i in mesh.get_surface_count():
		var mat:=node.get_active_material(i)
		if mat!=null:visual.set_surface_override_material(i,mat)
	owner.add_child(visual)
	return visual

static func _setup(ac:Node3D)->Dictionary:
	if not PORTABLE.verify_identity(PATH+"identity.json",PIN).is_empty():return {}
	var spec=JSON.parse_string(FileAccess.get_file_as_string(PATH+"identity.json"))
	if not spec is Dictionary or spec.version!="game_art.v12" or not ac.get("source086_ready"):return {}
	if not ac._verify_imported_identity086().is_empty():return {}
	var source:Dictionary=ac.get("source086_groups")
	var native_root:Node3D=ac.get("_root")
	if native_root==null or source.get("fuselage")==null:return {}
	var planned:Dictionary={}
	for side in ["left","right"]:
		var key:String="gear_"+side
		var native:Node3D=source.get(key)
		if native==null or not native.has_meta("gear_origin") or not native.get_meta("gear_origin") is Vector3:return {}
		var pieces:Dictionary={}
		for entry in spec.sides[side].pieces:
			var mesh:=_mesh(entry)
			if mesh==null:return {}
			pieces[str(entry.slot)]=mesh
		if pieces.size()!=5:return {}
		var cover:=_mesh(spec.sides[side].door)
		if cover==null:return {}
		var metal:=native.find_child(key+"_A320_metal",true,false) as MeshInstance3D
		if metal==null or metal.mesh.get_surface_count()!=1 or not metal.transform.is_equal_approx(Transform3D.IDENTITY):return {}
		var copies:Array=[]
		var tasks:Array[Node]=[native]
		while not tasks.is_empty():
			var item:Node=tasks.pop_back()
			tasks.append_array(item.get_children())
			if not item is MeshInstance3D or item.mesh.get_surface_count()==0:continue
			if item==metal or str(item.name)==key+"_A320_paint":continue
			copies.append(item)
		if copies.size()<4:return {}
		planned[side]={"metal":metal,"native":native,"copies":copies,"parts":pieces,"cover":cover}
	var outside:=Node3D.new()
	outside.name="A320CivilGearBayRender"
	native_root.add_child(outside)
	var legs:Dictionary={}
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color(.74,.76,.77)
	paint.roughness=.67
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	for side in ["left","right"]:
		var p:Dictionary=planned[side]
		var holder:=Node3D.new()
		holder.name="A320MainGearRender_"+side
		outside.add_child(holder)
		var static_copies:Array=[]
		for part:MeshInstance3D in p.copies:
			static_copies.append([part,_copy(part,part.mesh,holder)])
		var origin:=_copy(p.metal,p.parts["0"],holder)
		origin.name="UnmodifiedAxleMetal"
		var moving:Array=[]
		for slot in ["3","4","5","6"]:
			var piece:=_copy(p.metal,p.parts[slot],holder)
			piece.name="ArtLink"+slot
			moving.append(piece)
		var door:=MeshInstance3D.new()
		door.name="A320BayDoorRender_"+side
		door.mesh=p.cover
		door.set_surface_override_material(0,paint)
		outside.add_child(door)
		legs[side]={"holder":holder,"native":p.native,"door":door,"copies":static_copies,"moving":moving,"stock_metal":p.metal,"stock_axle_copy":origin}
	return {"legs":legs,"spec":spec}

static func _bracket(table:Array,e:float)->int:
	var lo:=0
	var hi:=table.size()-1
	while hi-lo>1:
		var c:=(lo+hi)/2
		if e>float(table[c][0]):lo=c
		else:hi=c
	return lo

static func _pose(ac:Node3D,d:Dictionary,commanded:float)->bool:
	var tt:Array=d.spec.clock
	var i:=_bracket(tt,commanded)
	var e:=lerpf(tt[i][1],tt[i+1][1],inverse_lerp(tt[i][0],tt[i+1][0],commanded))
	var fold:=clampf((.88-e)/.76,0.,1.)
	var open:=clampf(minf((1.-e)/.12,e/.12),0.,1.)
	for side in ["left","right"]:
		var l:Dictionary=d.legs[side]
		var ss:float=-1.0 if side=="left" else 1.0
		var native:Node3D=l.native
		var native_frame:Transform3D=ac._root_transform086(native)
		var parent_frame:Transform3D=ac._root_transform086(native.get_parent())
		var rest:Transform3D=parent_frame*Transform3D(native.basis,native.get_meta("gear_origin"))
		# The old ground visual uses the existing suspension/compression
		# transform when locked down. Blend only the rendered translation
		# near downlock, retaining exactly the original contact stance at 1.0.
		var lock_blend:=smoothstep(.96,1.0,commanded)
		rest.origin=rest.origin.lerp(native_frame.origin,lock_blend)
		var spec:Dictionary=d.spec.sides[side]
		var pivot:=_vec(spec.pivot)
		var rot:=Basis(Vector3(.05,0.,-ss).normalized(),deg_to_rad(80.5)*fold)
		l.holder.transform=Transform3D(rot,pivot-rot*pivot)*rest
		var dp:=_vec(spec.door_pivot)
		var door_rot:=Basis(Vector3.BACK,-ss*deg_to_rad(85.0)*open)
		l.door.transform=Transform3D(door_rot,dp-door_rot*dp)
		var inverse_native:=native_frame.affine_inverse()
		# The imported mesh lives below SavedSourceInversePivot. Its
		# vertices are aircraft-space data, not holder-space geometry.
		var source_offset:Transform3D=inverse_native*ac._root_transform086(l.stock_metal)
		l.stock_axle_copy.transform=source_offset
		for pair in l.copies:
			# Keep exact stock wheel silhouette, spin, and contact height.
			pair[1].transform=inverse_native*ac._root_transform086(pair[0])
		var stages:Array=spec.poses
		i=_bracket(stages,e)
		var time:=inverse_lerp(stages[i][0],stages[i+1][0],e)
		var from:Array=stages[i][1]
		var to:Array=stages[i+1][1]
		var ri:=rot.inverse()
		for k in 4:
			var a:=_vec(spec.ends[k][0])
			var b:=_vec(spec.ends[k][1])
			var c:=pivot+ri*(_vec(from[k][0]).lerp(_vec(to[k][0]),time)-pivot)
			var end:=pivot+ri*(_vec(from[k][1]).lerp(_vec(to[k][1]),time)-pivot)
			var axis:=(b-a).normalized()
			var ratio:float=(end-c).length()/(b-a).length()
			if not is_finite(ratio) or ratio<.12 or ratio>2.4:return false
			var extra:=ratio-1.
			var scale:=Basis(Vector3.RIGHT+axis*axis.x*extra,Vector3.UP+axis*axis.y*extra,Vector3.BACK+axis*axis.z*extra)
			var basis:=Basis(Quaternion(axis,(end-c).normalized()))*scale
			l.moving[k].transform=source_offset*Transform3D(basis,c-basis*a)
	return true

static func update(ac:Node3D,extension:float,states:Dictionary)->void:
	if ac.get("_reference_id")!="a320_200" or not ac.get("source086_ready") or not is_finite(extension):return
	if not ac.has_meta(META):ac.set_meta(META,_setup(ac))
	var d:Dictionary=ac.get_meta(META)
	if d.is_empty():return
	var ok:=_pose(ac,d,clampf(extension,0.,1.))
	if ok:damage(ac,states)
