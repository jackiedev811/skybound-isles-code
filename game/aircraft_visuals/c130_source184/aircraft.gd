extends "res://aircraft_visuals/cargo_source084/aircraft.gd"
## One saved-source resource override. All original084 admission and rig behavior retained.
const Portable184 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const ID_PATH184 := "res://aircraft_visuals/c130_source184/IDENTITY184.json"
const ID_SHA184 := "496aaa136987f715183c24611bb2ab5ed64a651beb4da152df83cfa2888bc4aa"
var _override184: Dictionary = {}
func _prepare_source084() -> String:
    var error: String = super._prepare_source084()
    if not error.is_empty() or _reference_id != "c130j": return error
    if FileAccess.get_sha256(ID_PATH184) != ID_SHA184: return "tail184_identity_pin"
    var identity: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ID_PATH184))
    if FileAccess.get_sha256(_source084_directory + "manifest.json") != str(identity.original_manifest_sha256): return "tail184_original_manifest_pin"
    if FileAccess.get_sha256(str(identity.manifest_path)) != str(identity.manifest_sha256): return "tail184_manifest_pin"
    var candidate: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(identity.manifest_path)))
    var allowed: Array = ["exports","source_objects","resource_override184"]
    for key: String in source084_manifest:
        if key not in allowed and candidate.get(key) != source084_manifest[key]: return "tail184_unrelated_manifest:" + key
    if candidate.size() != source084_manifest.size()+1: return "tail184_manifest_fields"
    if candidate.exports.size() != 71: return "tail184_group_count"
    for group: String in source084_manifest.exports:
        if group != "tail_vertical" and candidate.exports.get(group) != source084_manifest.exports[group]: return "tail184_unchanged_group:"+group
    if candidate.exports.tail_vertical != identity.export_record: return "tail184_export_record"
    if candidate.source_objects.size() != source084_manifest.source_objects.size()+1: return "tail184_source_owner_count"
    for name: String in source084_manifest.source_objects:
        if candidate.source_objects.get(name) != source084_manifest.source_objects[name]: return "tail184_old_source_owner:"+name
    for name: String in identity.additional_source_object:
        if candidate.source_objects.get(name) != identity.additional_source_object[name]: return "tail184_added_source_owner:"+name
    if candidate.resource_override184 != identity.resource_override184: return "tail184_provenance"
    error = Portable184.verify_identity(str(identity.asset_path),str(identity.asset_sha256))
    if not error.is_empty(): return "tail184_asset:"+error
    for pair: Array in [[str(identity.asset_path)+".import",str(identity.descriptor_sha256)],[str(identity.scene_path),str(identity.scene_sha256)],[str(identity.import_script_path),str(identity.import_script_sha256)],[str(identity.base_import_helper_path),str(identity.base_import_helper_sha256)]]:
        if FileAccess.get_sha256(pair[0]) != pair[1]: return "tail184_native_pin:"+pair[0]
    var packed: PackedScene = ResourceLoader.load(str(identity.asset_path),"PackedScene") as PackedScene
    if packed == null: return "tail184_native_load"
    var instance: Node3D = packed.instantiate() as Node3D
    if instance == null: return "tail184_native_root"
    error = _check_imported084(instance,candidate.exports.tail_vertical,"tail_vertical")
    if not error.is_empty():
        instance.free()
        return "tail184_native_shape:"+error
    _source084_instances.tail_vertical.free()
    _source084_instances.tail_vertical = instance
    source084_manifest = candidate
    _override184 = identity
    return ""
func build(profile: Dictionary) -> void:
    _override184.clear()
    super.build(profile)
    if source084_ready and _reference_id == "c130j":
        _stats["resource_override184"] = {"group":"tail_vertical","source_sha256":_override184.resource_override184.source.source_blend_sha256,"manifest":_override184.manifest_path,"native_sha256":_override184.scene_sha256}
        _stats["geometry_authority"] = "saved084 inherited70 groups; saved183 tail_vertical imported through184"
func source_diagnostics084() -> Dictionary:
    var result: Dictionary = super.source_diagnostics084()
    if _reference_id == "c130j" and not _override184.is_empty():
        result["manifest"] = _override184.manifest_path
        result["resource_override184"] = _stats.get("resource_override184",{})
    return result
