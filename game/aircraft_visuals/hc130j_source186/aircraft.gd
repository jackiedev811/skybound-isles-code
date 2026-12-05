extends "res://aircraft_visuals/c130j30_source185/aircraft.gd"
## One saved-source resource override. All original084 admission and rig behavior retained.
const Portable186 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const ID_PATH186 := "res://aircraft_visuals/hc130j_source186/IDENTITY186.json"
const ID_SHA186 := "d7072e7fcbed410cc487823e670f329247d9b91d6c51e56be8fdd3eb0e4029d8"
var _override186: Dictionary = {}
func _prepare_source084() -> String:
    var error: String = super._prepare_source084()
    if not error.is_empty() or _reference_id != "hc130j": return error
    if FileAccess.get_sha256(ID_PATH186) != ID_SHA186: return "tail186_identity_pin"
    var identity: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ID_PATH186))
    if FileAccess.get_sha256(_source084_directory + "manifest.json") != str(identity.original_manifest_sha256): return "tail186_original_manifest_pin"
    if FileAccess.get_sha256(str(identity.manifest_path)) != str(identity.manifest_sha256): return "tail186_manifest_pin"
    var candidate: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(identity.manifest_path)))
    var allowed: Array = ["exports","source_objects","materials","resource_override186"]
    for key: String in source084_manifest:
        if key not in allowed and candidate.get(key) != source084_manifest[key]: return "tail186_unrelated_manifest:" + key
    if candidate.size() != source084_manifest.size()+1: return "tail186_manifest_fields"
    if candidate.materials.size() != source084_manifest.materials.size()+1: return "tail186_material_count"
    for role: String in source084_manifest.materials:
        if candidate.materials.get(role) != source084_manifest.materials[role]: return "tail186_old_material:"+role
    if identity.additional_materials.size() != 1 or not identity.additional_materials.has("HC130J_fin_root186"): return "tail186_new_material_role"
    if identity.additional_materials.HC130J_fin_root186 != source084_manifest.materials.C130_fin: return "tail186_new_material_recipe"
    if candidate.materials.get("HC130J_fin_root186") != identity.additional_materials.HC130J_fin_root186: return "tail186_new_material_binding"
    if candidate.exports.size() != 71: return "tail186_group_count"
    for group: String in source084_manifest.exports:
        if group != "tail_vertical" and candidate.exports.get(group) != source084_manifest.exports[group]: return "tail186_unchanged_group:"+group
    if candidate.exports.tail_vertical != identity.export_record: return "tail186_export_record"
    if candidate.source_objects.size() != source084_manifest.source_objects.size()+1: return "tail186_source_owner_count"
    for name: String in source084_manifest.source_objects:
        if candidate.source_objects.get(name) != source084_manifest.source_objects[name]: return "tail186_old_source_owner:"+name
    for name: String in identity.additional_source_object:
        if candidate.source_objects.get(name) != identity.additional_source_object[name]: return "tail186_added_source_owner:"+name
    if candidate.resource_override186 != identity.resource_override186: return "tail186_provenance"
    error = Portable186.verify_identity(str(identity.asset_path),str(identity.asset_sha256))
    if not error.is_empty(): return "tail186_asset:"+error
    for pair: Array in [[str(identity.asset_path)+".import",str(identity.descriptor_sha256)],[str(identity.scene_path),str(identity.scene_sha256)],[str(identity.import_script_path),str(identity.import_script_sha256)],[str(identity.base_import_helper_path),str(identity.base_import_helper_sha256)]]:
        if FileAccess.get_sha256(pair[0]) != pair[1]: return "tail186_native_pin:"+pair[0]
    var packed: PackedScene = ResourceLoader.load(str(identity.asset_path),"PackedScene") as PackedScene
    if packed == null: return "tail186_native_load"
    var instance: Node3D = packed.instantiate() as Node3D
    if instance == null: return "tail186_native_root"
    error = _check_imported084(instance,candidate.exports.tail_vertical,"tail_vertical")
    if not error.is_empty():
        instance.free()
        return "tail186_native_shape:"+error
    _source084_instances.tail_vertical.free()
    _source084_instances.tail_vertical = instance
    source084_manifest = candidate
    _override186 = identity
    return ""
func build(profile: Dictionary) -> void:
    _override186.clear()
    super.build(profile)
    if source084_ready and _reference_id == "hc130j":
        _stats["resource_override186"] = {"group":"tail_vertical","source_sha256":_override186.resource_override186.source.source_blend_sha256,"manifest":_override186.manifest_path,"native_sha256":_override186.scene_sha256}
        _stats["geometry_authority"] = "saved084 inherited70 groups; saved186 HC tail_vertical imported through186"
func source_diagnostics084() -> Dictionary:
    var result: Dictionary = super.source_diagnostics084()
    if _reference_id == "hc130j" and not _override186.is_empty():
        result["manifest"] = _override186.manifest_path
        result["resource_override186"] = _stats.get("resource_override186",{})
    return result
