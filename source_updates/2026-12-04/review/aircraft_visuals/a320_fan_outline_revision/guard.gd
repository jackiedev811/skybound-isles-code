extends RefCounted
# Extra narrow source-derived geometry qualification, not a replacement validator.
const Portable = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const RECIPE_PATH := "res://assets/original/a320_fan_outline_revision/recipe.json"
const RECIPE_SHA := "548c4992f358fffd823f0f1d8840e7da5e277949870aab4e96d88126ac4b1ea1"
const BASE_SHA := "d8df099ae1e85a7beddec203367b7f21d650d48ee62fb23e206addc00c250707"
const FINAL_SHA := "332afee498105e64495c8f3aa9494cbf01e033335e4b28347f0f64857f2cf447"
const PRIOR_V12 := "res://assets/original/a320_fan_outline_revision/source/v12_prior_fan_manifest.json"
const V12_TX := "res://assets/original/a320_fan_outline_revision/source/v12_shell_delta.json"
const V12_PIN := "eb1a6f33c058dafa63fc2d1cce149694df816197e1ed7f2446e8c8a7d557bd6e"
const V12_SECTIONS := ["fuselage","wing_left","wing_right","flap_left_0","flap_right_0"]

static func validate(active:Dictionary)->String:
	if FileAccess.get_sha256(V12_TX)!=V12_PIN: return "v12_recipe_hash"
	var v=JSON.parse_string(FileAccess.get_file_as_string(V12_TX))
	if not v is Dictionary or v.prior_sha256!=FINAL_SHA or v.groups.size()!=V12_SECTIONS.size(): return "v12_recipe_format"
	if v.manifest!="res://assets/original/a320_master089/a320_200/manifest.json" or FileAccess.get_sha256(v.manifest)!=v.manifest_sha256: return "v12_manifest_hash"
	if active!=JSON.parse_string(FileAccess.get_file_as_string(v.manifest)): return "v12_manifest_argument"
	var original=JSON.parse_string(FileAccess.get_file_as_string(PRIOR_V12))
	if not original is Dictionary or FileAccess.get_sha256(PRIOR_V12)!=FINAL_SHA: return "v12_prior_hash"
	var prior:Dictionary=active.duplicate(true)
	for s in V12_SECTIONS:
		if not v.groups.get(s) is Dictionary: return "v12_unknown_group"
		var cfg:Dictionary=v.groups[s]
		if prior.exports.get(s)!=cfg.new or original.exports.get(s)!=cfg.previous: return "v12_shell_export:"+s
		if cfg.previous.file!=cfg.new.file: return "v12_shell_target:"+s
		for k in cfg.new:
			if k not in ["bytes","sha256","triangles","source_objects","tangent_canonicalization"] and cfg.new[k]!=cfg.previous.get(k): return "v12_shell_nonvisual_scope:"+s
		if prior.source_objects.get(cfg.new_object)!=cfg.new_record: return "v12_shell_source_objects:"+s
		prior.source_objects.erase(cfg.new_object)
		for key in cfg.previous_objects:
			if prior.source_objects.has(key) or original.source_objects.get(key)!=cfg.previous_objects[key]: return "v12_shell_prior_objects:"+s
			prior.source_objects[key]=cfg.previous_objects[key]
		prior.exports[s]=cfg.previous
	if prior!=original: return "v12_untouched_scope"
	return _validate_fan_original(prior)

static func _validate_fan_original(manifest: Dictionary) -> String:
	if FileAccess.get_sha256(RECIPE_PATH) != RECIPE_SHA: return "fan_outline_recipe_hash"
	var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECIPE_PATH))
	if not r is Dictionary: return "fan_outline_recipe_parse"
	if r.get("schema") != "a320.fan_outline_revision.v1" or r.get("parent_manifest_sha256") != BASE_SHA or r.get("final_manifest_sha256") != FINAL_SHA: return "fan_outline_recipe_identity"
	if r.get("groups") != ["fan_0", "fan_1"]: return "fan_outline_groups"
	if FileAccess.get_sha256(r.baseline_manifest_path) != BASE_SHA: return "fan_outline_baseline_hash"
	if r.manifest_path != "res://assets/original/a320_master089/a320_200/manifest.json" or FileAccess.get_sha256(PRIOR_V12) != FINAL_SHA: return "fan_outline_manifest_hash"
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRIOR_V12))
	if manifest != expected: return "fan_outline_manifest_argument"
	for input: Dictionary in r.source_inputs:
		if (Portable.is_payload_mode() and not Portable.verify_identity(input.path,input.sha256).is_empty()) or (not Portable.is_payload_mode() and FileAccess.get_sha256(input.path) != input.sha256): return "fan_outline_source:" + str(input.path)
	for output: Dictionary in r.outputs:
		if FileAccess.get_sha256(output.path) != output.sha256: return "fan_outline_output:" + str(output.path)
	var baseline: Variant = JSON.parse_string(FileAccess.get_file_as_string(r.baseline_manifest_path))
	if not baseline is Dictionary: return "fan_outline_baseline_parse"
	var restored: Dictionary = manifest.duplicate(true)
	for group: String in r.groups:
		if manifest.exports.get(group) != r.after_exports[group] or baseline.exports.get(group) != r.before_exports[group]: return "fan_outline_export_scope:" + group
		restored.exports[group] = r.before_exports[group]
	var current: Dictionary = {}
	var previous: Dictionary = {}
	for name: String in manifest.source_objects:
		if manifest.source_objects[name].get("runtime_export") in r.groups: current[name] = manifest.source_objects[name]
	for name: String in baseline.source_objects:
		if baseline.source_objects[name].get("runtime_export") in r.groups: previous[name] = baseline.source_objects[name]
	if current != r.after_source_objects or previous != r.before_source_objects: return "fan_outline_object_scope"
	for name: String in current: restored.source_objects.erase(name)
	for name: String in previous: restored.source_objects[name] = previous[name]
	if manifest.variant_notes != r.after_variant_notes or baseline.variant_notes != r.before_variant_notes: return "fan_outline_provenance"
	restored.variant_notes = r.before_variant_notes
	if restored != baseline: return "fan_outline_untouched_scope"
	return ""
