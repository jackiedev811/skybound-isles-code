extends RefCounted
## Exterior game art only. The admitted original visual flap transform drives a short sleeve.

const ASSET := "res://assets/original/cargo_master084/a400m/game_visual_collar_refs.json"
const PORTABLE = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const PIN := "cb1521012f1897e45442ba5e893e54b588262c076bcb95b293d8287047b3d664"

static func v3(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

static func _bind(ac:Node3D)->Array:
	if not PORTABLE.verify_identity(ASSET,PIN).is_empty():
		return []
	var spec=JSON.parse_string(FileAccess.get_file_as_string(ASSET))
	if not spec is Dictionary or spec.size()!=2:
		return []
	var groups:Dictionary=ac.get("source084_groups")
	var rests:Dictionary=ac.get("_source084_rest")
	var patch:Array=[]
	for side in ["left","right"]:
		if not spec.get(side) is Array or spec[side].size()!=4:
			return []
		var wing:Node3D=groups.get("wing_"+side)
		if wing==null:return []
		for p in spec[side]:
			if str(p.panel) not in ["flap_"+side+"_0","flap_"+side+"_1"]:
				return []
			var panel:Node3D=groups.get(p.panel)
			var rest:Transform3D=rests.get(p.panel,Transform3D.IDENTITY)
			if panel==null or not rest.is_finite():
				return []
			var owner:=panel.get_parent() as Node3D
			if owner==null or (owner!=wing and owner!=wing.get_parent()):
				return []
			# Convert authored aircraft-local points to the native damage owner's local space.
			var to_owner:Transform3D=ac._root_transform084(owner).affine_inverse()
			patch.append([side,panel,owner,rest,to_owner*v3(p.fixed_cent),to_owner*v3(p.moving_cent),float(p.radius)])
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(.33,.35,.37)
	mat.roughness=.78
	var shared:Dictionary={}
	var result:Array=[]
	for i in patch.size():
		var p:Array=patch[i]
		var r:float=p[6]
		if not shared.has(r):
			var cyl:=CylinderMesh.new()
			cyl.top_radius=r
			cyl.bottom_radius=r
			cyl.height=1.
			cyl.rings=0
			cyl.radial_segments=12
			cyl.cap_bottom=false
			cyl.cap_top=false
			cyl.material=mat
			shared[r]=cyl
		var sleeve:=MeshInstance3D.new()
		sleeve.name="ExteriorFlapSeamArt%02d"%i
		sleeve.mesh=shared[r]
		p[2].add_child(sleeve)
		result.append([sleeve,p[1],p[3],p[4],p[5],p[0]])
	return result

static func update(ac:Node3D,reference:String)->void:
	if reference!="a400m" or not ac.get("source084_ready") or not str(ac.get("source084_error")).is_empty():return
	if not ac.has_meta("a400m_native_seam_art"):
		ac.set_meta("a400m_native_seam_art",_bind(ac))
	var active:Array=ac.get_meta("a400m_native_seam_art")
	for item in active:
		var panel:Node3D=item[1]
		var rest:Transform3D=item[2]
		var a:Vector3=item[3]
		var b:Vector3=(panel.transform*rest.affine_inverse())*item[4]
		var diff:=b-a
		if not diff.is_finite() or diff.length()<.06:
			continue
		var y:=diff.normalized()
		var x:=Vector3.UP.cross(y).normalized()
		item[0].transform=Transform3D(Basis(x,diff,x.cross(y)),(a+b)*.5)
