extends RefCounted
## Reviewed static Fieldhand body only. Original wheels/cargo/support remain owned by GroundOperations.
const Body=preload("res://environment_v08/fieldhand/fieldhand_body_lod0.scn")
const STATIC_NAMES=["navy details","steel details","orange details","cream details","glass details","dark details","white details","red details"]
static func attach(truck:Node3D)->bool:
 if truck.has_node("Authored Fieldhand static body"):
  push_error("Duplicate Fieldhand visual attachment refused");return false
 var original:Array[MeshInstance3D]=[]
 for child in truck.get_children():
  if child is MeshInstance3D and str(child.name) in STATIC_NAMES:original.append(child)
 if original.size()!=STATIC_NAMES.size():
  push_error("Fieldhand static-body whitelist drift; retaining original visuals");return false
 var body:Node3D=Body.instantiate()
 if not body.transform.is_equal_approx(Transform3D.IDENTITY):
  body.free();push_error("Fieldhand body root transform drift; retaining original visuals");return false
 body.name="Authored Fieldhand static body"
 truck.add_child(body)
 for mesh in original:mesh.visible=false
 return true
