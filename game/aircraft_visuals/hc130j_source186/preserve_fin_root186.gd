@tool
extends "res://aircraft_visuals/hc130j_source186/import_generated_lods186.gd"
## Approved finite derived policy. Preserve all source and base packed storage.
const OLD_ROLES184 := ["C130_fin", "C130_paint", "C130_white"]
const EXPECTED_NEW_LODS186 := {"C130_hull": [461, 229, 135], "HC130J_fin_root186": [39]}
var policy_rows184: Array[Dictionary] = []
var policy_failure184: String = ""
var policy_seen184: Dictionary = {}

func _post_import(scene: Node) -> Object:
    policy_rows184.clear()
    policy_failure184 = ""
    policy_seen184.clear()
    var repaired: Object = super._post_import(scene)
    if repaired == null: return null
    if str(scene.name) != "EXPORT186_HC_FINITE_NOT_SAVED":
        push_error("C130_FIN_ROOT_POLICY184 unexpected root label")
        return null
    _visit_policy184(scene)
    for role: String in ["C130_fin", "C130_paint", "C130_white", "C130_hull", "HC130J_fin_root186"]:
        if policy_seen184.get(role, 0) != 1: policy_failure184 = "Unexpected role count: " + role
    if not policy_failure184.is_empty():
        push_error("C130_FIN_ROOT_POLICY184 rejected: " + policy_failure184)
        return null
    scene.name = "hc130j_tail_vertical084"
    scene.set_meta("hc130j_fin_root_lod_policy186", {"policy":"new_two_band_roles_full_base_no_automatic_lods.v1", "source":get_source_file(), "rows":policy_rows184, "old_three_mesh_names_restored":true, "root_display_name_restored":true})
    print("C130_FIN_ROOT_POLICY184 ", get_source_file().get_file(), " ", JSON.stringify(policy_rows184))
    return scene

func _visit_policy184(node: Node) -> void:
    if node is MeshInstance3D:
        var instance: MeshInstance3D = node
        var mesh: ArrayMesh = instance.mesh as ArrayMesh
        if mesh == null or mesh.get_surface_count() != 1:
            policy_failure184 = "Expected five separate one-surface material buckets"
            return
        var material: Material = mesh.surface_get_material(0)
        if material == null:
            policy_failure184 = "Missing material"
            return
        var role: String = material.resource_name
        policy_seen184[role] = int(policy_seen184.get(role, 0)) + 1
        if EXPECTED_NEW_LODS186.has(role):
            var result: ArrayMesh = _clear_policy184(mesh, role)
            if result != null: instance.mesh = result
        elif role in OLD_ROLES184:
            var old_label: String = "EXPORT186_HC_FINITE_NOT_SAVED_tail_vertical_" + role
            if mesh.resource_name != old_label:
                policy_failure184 = "Unexpected protected mesh label: " + mesh.resource_name
                return
            mesh.resource_name = "hc130j_tail_vertical084_tail_vertical_" + role
        else:
            policy_failure184 = "Unexpected material bucket: " + role
    for child: Node in node.get_children(): _visit_policy184(child)

func _clear_policy184(mesh: ArrayMesh, role: String, shadow: bool = false) -> ArrayMesh:
    var before: Array = mesh.get("_surfaces")
    if before.size() != 1:
        policy_failure184 = "Unexpected surface storage"
        return null
    var surfaces: Array = before.duplicate(true)
    var original: Dictionary = before[0]
    var lods: Array = original.get("lods", [])
    if not EXPECTED_NEW_LODS186.has(role) or lods.size() != 2 * EXPECTED_NEW_LODS186[role].size():
        policy_failure184 = "Expected measured role-specific automatic LOD count"
        return null
    var triangles: Array[int] = []
    var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var width: int = 2 if vertices.size() <= 65536 else 4
    for level in range(0, lods.size(), 2):
        var indices: PackedByteArray = lods[level + 1]
        triangles.append(indices.size() / (width * 3))
    if triangles != EXPECTED_NEW_LODS186[role]:
        policy_failure184 = "Unexpected measured LOD counts"
        return null
    surfaces[0]["lods"] = []
    var result: ArrayMesh = mesh.duplicate(false) as ArrayMesh
    result.set("_surfaces", surfaces)
    if not shadow and mesh.shadow_mesh != null:
        result.shadow_mesh = _clear_policy184(mesh.shadow_mesh, role, true)
        if result.shadow_mesh == null: return null
    var after: Array = result.get("_surfaces")
    if after.size() != 1:
        policy_failure184 = "In-memory surface count changed"
        return null
    for key: Variant in original:
        if key != "lods" and (not after[0].has(key) or original[key] != after[0][key]):
            policy_failure184 = "Base storage field changed: " + str(key)
            return null
    if not after[0].get("lods", []).is_empty():
        policy_failure184 = "LOD clearing failed"
        return null
    policy_rows184.append({"role":role,"shadow":shadow,"removed_automatic_lod_levels":lods.size()/2,"triangles_before":triangles,"lod_levels_after":0,"all_non_lod_surface_fields_exact":true})
    return result
