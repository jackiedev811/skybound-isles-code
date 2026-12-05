extends MeshInstance3D
## Bounded render-only distance haze. No physics, world edits or camera range edits.
const HazeShader=preload("distance_haze.gdshader")
const DISTANCE_BEGIN:float=10000.0
const DISTANCE_END:float=16000.0
const BOUNDARY_BEGIN:float=5700.0
const BOUNDARY_END:float=7700.0
const PROTECT_BEGIN:float=4500.0
const PROTECT_END:float=6500.0
var haze_material:ShaderMaterial

func _init() -> void:
    name="Distant horizon haze (render only)"
    var vertices:=PackedVector3Array([Vector3(-1,-1,-1),Vector3(3,-1,-1),Vector3(-1,3,-1)])
    var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices
    var triangle:=ArrayMesh.new();triangle.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    mesh=triangle
    haze_material=ShaderMaterial.new();haze_material.shader=HazeShader
    haze_material.render_priority=-128
    haze_material.set_shader_parameter("distance_begin",DISTANCE_BEGIN)
    haze_material.set_shader_parameter("distance_end",DISTANCE_END)
    haze_material.set_shader_parameter("boundary_begin",BOUNDARY_BEGIN)
    haze_material.set_shader_parameter("boundary_end",BOUNDARY_END)
    haze_material.set_shader_parameter("protect_begin",PROTECT_BEGIN)
    haze_material.set_shader_parameter("protect_end",PROTECT_END)
    material_override=haze_material
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    extra_cull_margin=64.0
    visible=false

func configure(env:Environment,time_index:int,enabled:bool=true) -> Dictionary:
    # The first candidate is deliberately daylight-only. Dusk/night retain their
    # existing visible sky and all other rendering settings exactly.
    var material:ShaderMaterial=env.sky.sky_material as ShaderMaterial if env!=null and env.sky!=null else null
    var compatible:bool=material!=null and material.get_shader_parameter("visible_horizon_colors")!=null and material.get_shader_parameter("visible_decode_lut")!=null
    visible=enabled and time_index==0 and compatible
    if visible:
        haze_material.set_shader_parameter("horizon_colors",material.get_shader_parameter("visible_horizon_colors"))
        haze_material.set_shader_parameter("display_decode_lut",material.get_shader_parameter("visible_decode_lut"))
    return {"active":visible,"daylight_only":true,"distance_begin_m":DISTANCE_BEGIN,"distance_end_m":DISTANCE_END,"boundary_begin_m":BOUNDARY_BEGIN,"boundary_end_m":BOUNDARY_END,"near_unchanged_through_m":PROTECT_BEGIN,"boundary_full_after_m":PROTECT_END,"vertices":3,"triangles":1,"depth_texture_reads_max":9,"depth_texture_reads_near_or_upper_sky":1,"near_edge_protection_texels":1,"screen_texture_reads":0,"depth_writes":false,"ibl_changes":false,"camera_range_changes":false,"renderer":"gl_compatibility","device_performance_verified":false}

static func weight_at_distance(distance_m:float) -> float:
    return smoothstep(DISTANCE_BEGIN,DISTANCE_END,distance_m)

static func weight_for_position(distance_m:float,world_position:Vector3) -> float:
    var extent:float=maxf(absf(world_position.x),absf(world_position.z))
    return maxf(weight_at_distance(distance_m),smoothstep(BOUNDARY_BEGIN,BOUNDARY_END,extent)*smoothstep(PROTECT_BEGIN,PROTECT_END,distance_m))
