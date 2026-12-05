extends RefCounted
const RECIPE_PATH = "res://assets/original/e175_fan_outline_revision/recipe.json"
const RECIPE_SHA256 = "5ad4a2271d64d9cb246a3edb23c61b228a2f1328541d901d62db60c1904ca2d3"
static func verify_sources()->String:
 if not FileAccess.file_exists(RECIPE_PATH) or FileAccess.get_sha256(RECIPE_PATH)!=RECIPE_SHA256:return "e175_outline_recipe_identity"
 var recipe:Variant=JSON.parse_string(FileAccess.get_file_as_string(RECIPE_PATH))
 if not recipe is Dictionary:return "e175_outline_recipe_parse"
 if FileAccess.get_sha256(recipe.manifest_path)!=recipe.final_manifest_sha256:return "e175_outline_manifest_identity"
 for item in recipe.source_inputs:
  if not FileAccess.file_exists(item.path) or FileAccess.get_sha256(item.path)!=item.sha256:return "e175_outline_source_identity:"+str(item.path)
 for item in recipe.outputs:
  if not FileAccess.file_exists(item.path) or FileAccess.get_sha256(item.path)!=item.sha256:return "e175_outline_output_identity:"+str(item.path)
 return ""
