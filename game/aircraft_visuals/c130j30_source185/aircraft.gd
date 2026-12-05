extends "res://aircraft_visuals/c130_source184/aircraft.gd"
## One saved-source resource override. All original084 admission and rig behavior retained.
const Portable185 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const ID_PATH185 := "res://aircraft_visuals/c130j30_source185/IDENTITY185.json"
const ID_SHA185 := "37f2d68d205d8dd916d2ed9081816ca0def2b2f5b3e55e6d51efb4e44f5592aa"
var _override185: Dictionary = {}
func _prepare_source084() -> String:
    var error: String = super._prepare_source084()
    if not error.is_empty() or _reference_id != "c130j_30": return error
    if FileAccess.get_sha256(ID_PATH185) != ID_SHA185: return "tail185_identity_pin"
    var identity: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ID_PATH185))
    if FileAccess.get_sha256(_source084_directory + "manifest.json") != str(identity.original_manifest_sha256): return "tail185_original_manifest_pin"
    if FileAccess.get_sha256(str(identity.manifest_path)) != str(identity.manifest_sha256): return "tail185_manifest_pin"
    var candidate: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(identity.manifest_path)))
    var allowed: Array = ["exports","source_objects","resource_override185"]
    for key: String in source084_manifest:
        if key not in allowed and candidate.get(key) != source084_manifest[key]: return "tail185_unrelated_manifest:" + key
    if candidate.size() != source084_manifest.size()+1: return "tail185_manifest_fields"
    if candidate.exports.size() != 71: return "tail185_group_count"
    for group: String in source084_manifest.exports:
        if group != "tail_vertical" and candidate.exports.get(group) != source084_manifest.exports[group]: return "tail185_unchanged_group:"+group
    if candidate.exports.tail_vertical != identity.export_record: return "tail185_export_record"
    if candidate.source_objects.size() != source084_manifest.source_objects.size()+1: return "tail185_source_owner_count"
    for name: String in source084_manifest.source_objects:
        if candidate.source_objects.get(name) != source084_manifest.source_objects[name]: return "tail185_old_source_owner:"+name
    for name: String in identity.additional_source_object:
        if candidate.source_objects.get(name) != identity.additional_source_object[name]: return "tail185_added_source_owner:"+name
    if candidate.resource_override185 != identity.resource_override185: return "tail185_provenance"
    error = Portable185.verify_identity(str(identity.asset_path),str(identity.asset_sha256))
    if not error.is_empty(): return "tail185_asset:"+error
    for pair: Array in [[str(identity.asset_path)+".import",str(identity.descriptor_sha256)],[str(identity.scene_path),str(identity.scene_sha256)],[str(identity.import_script_path),str(identity.import_script_sha256)],[str(identity.base_import_helper_path),str(identity.base_import_helper_sha256)]]:
        if FileAccess.get_sha256(pair[0]) != pair[1]: return "tail185_native_pin:"+pair[0]
    var packed: PackedScene = ResourceLoader.load(str(identity.asset_path),"PackedScene") as PackedScene
    if packed == null: return "tail185_native_load"
    var instance: Node3D = packed.instantiate() as Node3D
    if instance == null: return "tail185_native_root"
    error = _check_imported084(instance,candidate.exports.tail_vertical,"tail_vertical")
    if not error.is_empty():
        instance.free()
        return "tail185_native_shape:"+error
    _source084_instances.tail_vertical.free()
    _source084_instances.tail_vertical = instance
    source084_manifest = candidate
    _override185 = identity
    return ""
func build(profile: Dictionary) -> void:
    _override185.clear()
    super.build(profile)
    if source084_ready and _reference_id == "c130j_30":
        _stats["resource_override185"] = {"group":"tail_vertical","source_sha256":_override185.resource_override185.source.source_blend_sha256,"manifest":_override185.manifest_path,"native_sha256":_override185.scene_sha256}
        _stats["geometry_authority"] = "saved084 inherited70 groups; saved185 J30 tail_vertical imported through185"
func source_diagnostics084() -> Dictionary:
    var result: Dictionary = super.source_diagnostics084()
    if _reference_id == "c130j_30" and not _override185.is_empty():
        result["manifest"] = _override185.manifest_path
        result["resource_override185"] = _stats.get("resource_override185",{})
    return result
