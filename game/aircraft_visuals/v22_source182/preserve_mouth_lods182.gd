@tool
extends "res://aircraft_visuals/v22_source182/import_generated_lods182.gd"
## Approved finite derived-data policy. No source/base re-encoding or geometry edits.
const POLICY_ROLES182 := ["V22_PAINT", "V22_Charcoal_seals_blades"]
var policy_rows182: Array[Dictionary] = []
var policy_failure182: String = ""
var policy_seen182: Dictionary = {}

func _post_import(scene: Node) -> Object:
    policy_rows182.clear()
    policy_failure182 = ""
    policy_seen182.clear()
    var repaired: Object = super._post_import(scene)
    if repaired == null: return null
    _visit_policy182(scene)
    if not policy_failure182.is_empty() or policy_seen182.get("V22_PAINT", 0) != 1 or policy_seen182.get("V22_Charcoal_seals_blades", 0) != 1:
        push_error("V22_MOUTH_POLICY182 rejected: " + policy_failure182)
        return null
    scene.set_meta("v22_mouth_lod_policy182", {"policy":"full_base_paint_charcoal_no_automatic_lods.v1", "source":get_source_file(), "rows":policy_rows182, "nav_untouched":true})
    print("V22_MOUTH_POLICY182 ", get_source_file().get_file(), " ", JSON.stringify(policy_rows182))
    return scene

func _visit_policy182(node: Node) -> void:
    if node is MeshInstance3D:
        var instance: MeshInstance3D = node
        var mesh: ArrayMesh = instance.mesh as ArrayMesh
        if mesh == null or mesh.get_surface_count() != 1:
            policy_failure182 = "Expected three separate one-surface material buckets"
            return
        var material: Material = mesh.surface_get_material(0)
        if material == null:
            policy_failure182 = "Missing material"
            return
        var role: String = material.resource_name
        if role in POLICY_ROLES182:
            policy_seen182[role] = int(policy_seen182.get(role, 0)) + 1
            var result: ArrayMesh = _clear_policy182(mesh, role)
            if result != null: instance.mesh = result
        elif not role.begins_with("V22_Original_Nav_"):
            policy_failure182 = "Unexpected material bucket: " + role
    for child: Node in node.get_children(): _visit_policy182(child)

func _clear_policy182(mesh: ArrayMesh, role: String, shadow: bool = false) -> ArrayMesh:
    var before: Array = mesh.get("_surfaces")
    if before.size() != 1:
        policy_failure182 = "Unexpected surface storage"
        return null
    var surfaces: Array = before.duplicate(true)
    var original: Dictionary = before[0]
    var lods: Array = original.get("lods", [])
    if lods.size() % 2 != 0:
        policy_failure182 = "Unexpected LOD container"
        return null
    surfaces[0]["lods"] = []
    var result: ArrayMesh = mesh.duplicate(false) as ArrayMesh
    result.set("_surfaces", surfaces)
    if not shadow and mesh.shadow_mesh != null:
        result.shadow_mesh = _clear_policy182(mesh.shadow_mesh, role, true)
        if result.shadow_mesh == null: return null
    var after: Array = result.get("_surfaces")
    if after.size() != 1:
        policy_failure182 = "Reopened in-memory surface count changed"
        return null
    for key: Variant in original:
        if key != "lods" and (not after[0].has(key) or original[key] != after[0][key]):
            policy_failure182 = "Base storage field changed: " + str(key)
            return null
    if not after[0].get("lods", []).is_empty():
        policy_failure182 = "LOD clearing failed"
        return null
    policy_rows182.append({"role":role,"shadow":shadow,"removed_automatic_lod_levels":lods.size()/2,"all_non_lod_surface_fields_exact":true})
    return result
