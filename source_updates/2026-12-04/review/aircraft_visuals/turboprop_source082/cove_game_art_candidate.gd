extends RefCounted
## Private game visibility and streamed art candidate. Purely surface appearance.
const ROOT := "res://assets/original/atr_cove_game_art/"
const PORTABLE = preload("res://aircraft_visuals/portable_resource_contract152.gd")

static func _v(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

static func _make(actor:Node3D,ref:String)->Dictionary:
	if not PORTABLE.verify_identity(ROOT+"identity.json","570cef1d0b065f31151362220ad594bbf48f63bfddb2bea721ec04c8f6a9ecc1").is_empty():
		return {}
	var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"identity.json"))
	if not spec is Dictionary or not spec.has(ref):
		return {}
	var groups:Dictionary=actor.source082_groups
	var materials:Dictionary=actor.source082_materials
	if not materials.get("ATR_wing_uv") is StandardMaterial3D:
		return {}
	var skin:=materials["ATR_wing_uv"].duplicate() as StandardMaterial3D
	skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	var shade:=StandardMaterial3D.new()
	shade.albedo_color=Color(.27,.29,.31)
	shade.roughness=.72
	var pending:Array=[]
	var installed:Dictionary={}
	for side in ["left","right"]:
		var panel=groups.get("flap_"+side)
		if not panel is Node3D:
			return {}
		var owner:=panel.get_parent() as Node3D
		if owner==null or owner!=actor.get("_parts").get("wing_"+side):
			return {}
		var rp:Transform3D=actor.get("_source082_rest")[panel.get_meta("source_export_group")]
		if not rp.is_finite():
			return {}
		var spec_side:Dictionary=spec[ref][side]
		var packed:Array=[]
		for file in spec_side.meshes:
			var path:String=ROOT+file.filename
			if not PORTABLE.verify_identity(path,file.sha256).is_empty():
				return {}
			var part:=load(path) as ArrayMesh
			if part==null or part.get_blend_shape_count()!=1 or part.get_surface_count()!=1:
				return {}
			if part.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()!=int(file.triangles)*3:
				return {}
			packed.append(part)
		pending.append([side,owner,panel,rp,packed,spec_side])
		if packed.size()!=6 or spec_side.collars.size()!=4:
			return {}
	for row in pending:
		var side:String=row[0]
		var owner:Node3D=row[1]
		var tag:=Node3D.new()
		tag.name="AftWingTrimArt"
		tag.set_meta("game_visual_only",true)
		owner.add_child(tag)
		var covers:Array=[]
		for mesh in row[4]:
			var skin_node:=MeshInstance3D.new()
			skin_node.mesh=mesh
			skin_node.set_surface_override_material(0,skin)
			skin_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tag.add_child(skin_node)
			covers.append(skin_node)
		var detail:Array=[]
		for it in row[5].collars:
			var tube:=CylinderMesh.new()
			tube.top_radius=float(it.radius)
			tube.bottom_radius=float(it.radius)
			tube.height=1.0
			tube.rings=0
			tube.radial_segments=12
			tube.cap_top=false
			tube.cap_bottom=false
			tube.material=shade
			var collar:=MeshInstance3D.new()
			collar.mesh=tube
			tag.add_child(collar)
			detail.append([collar,_v(it.fixed),_v(it.rear)])
		installed[side]={"flap":row[2],"rest":row[3],"coves":covers,"collars":detail,"settle_deg":float(row[5].settle_deg)}
	return installed

static func update(actor:Node3D,reference:String,extension:float)->void:
	if reference not in ["atr42_600","atr72_600f"] or not actor.get("source082_ready"):
		return
	if not actor.has_meta("atr_dynamic_cove_art"):
		actor.set_meta("atr_dynamic_cove_art",_make(actor,reference))
	var data:Dictionary=actor.get_meta("atr_dynamic_cove_art")
	# Use committed facade transforms; do not make mechanics authoritative here.
	for side in data:
		var item:Dictionary=data[side]
		var rest:Transform3D=item.rest
		var active:Transform3D=item.flap.transform
		var pose:Transform3D=active*rest.affine_inverse()
		var deg:=absf(rad_to_deg((rest.basis.inverse()*active.basis).get_euler().x))
		var t:=clampf(deg/item.settle_deg,0.0,1.0)
		for cove in item.coves:cove.set_blend_shape_value(0,t*t*(3.0-2.0*t))
		for rec in item.collars:
			var a:Vector3=rec[1]
			var b:Vector3=pose*rec[2]
			var diff:=b-a
			if diff.length()<.03 or not diff.is_finite():
				continue
			var y:=diff.normalized()
			var x:=Vector3.UP.cross(y).normalized()
			rec[0].transform=Transform3D(Basis(x,diff,x.cross(y)),(a+b)*.5)
