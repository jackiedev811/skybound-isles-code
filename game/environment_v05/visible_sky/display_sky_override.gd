extends RefCounted
## Visible display-referred sky only. Preserves the calibrated HDR lighting cube.
const DisplayShader=preload("display_sky.gdshader")
static var _lut_cache:Dictionary={}

static func configure(cloudscape:Node, env:Environment, tier:int, enabled:bool=true) -> Dictionary:
    var material:ShaderMaterial=cloudscape.sky_material
    if material.shader!=DisplayShader:
        var retained:Dictionary={}
        for field:String in ["calibrated_ibl","preserve_daylight_ibl","zenith_color","horizon_color","ground_color","sun_direction","sunlight_color","sky_gain","daylight"]:
            var value=material.get_shader_parameter(field)
            if value!=null:retained[field]=value
        material.shader=DisplayShader
        for field:String in retained:material.set_shader_parameter(field,retained[field])
    material.set_shader_parameter("calibrated_ibl_gain",.8)
    material.set_shader_parameter("legacy_visible_gain",.92)
    return _configure_material(material,env,tier,enabled)

static func apply_to_environment(env:Environment,tier:int,time_index:int,enabled:bool=true) -> Dictionary:
    # Call after Main._apply_environment(). Non-day Main sky is left exactly as is.
    if time_index!=0:return {"applied":false,"reason":"Keep Main non-day sky unchanged"}
    var material:ShaderMaterial
    if env.sky.sky_material is ShaderMaterial and env.sky.sky_material.shader==DisplayShader:
        material=env.sky.sky_material
    else:
        var legacy:Material=env.sky.sky_material
        material=ShaderMaterial.new();material.shader=DisplayShader
        var panorama:Texture2D
        var gain:float=.8
        if legacy is PanoramaSkyMaterial:
            panorama=legacy.panorama;gain=legacy.energy_multiplier
        else:
            panorama=load("res://assets/cc0/polyhaven/sunflowers_puresky_2k.hdr")
        material.set_shader_parameter("calibrated_ibl",panorama)
        material.set_shader_parameter("calibrated_ibl_gain",gain)
        material.set_shader_parameter("legacy_visible_gain",gain)
        material.set_shader_parameter("preserve_daylight_ibl",true)
        env.sky.sky_material=material
    return _configure_material(material,env,tier,enabled)

static func _configure_material(material:ShaderMaterial,env:Environment,tier:int,enabled:bool) -> Dictionary:
    var quality:int=clampi(tier,0,2)
    var label:String="low" if quality==0 else "high"
    var source:String=DisplayShader.resource_path.get_base_dir().path_join("display_sky_"+label+"_cube.png")
    var cube:TextureLayered=load(source)
    material.set_shader_parameter("visible_daylight_sky",cube)
    material.set_shader_parameter("visible_horizon_colors",load(DisplayShader.resource_path.get_base_dir().path_join("display_horizon_colors.png")))
    material.set_shader_parameter("visible_decode_lut",_inverse_display_lut(env.tonemap_white,env.tonemap_exposure))
    material.set_shader_parameter("use_hd_visible",enabled)
    # No Environment, light, ambient or cloud geometry parameters are changed.
    return {"tier":label,"face_size":[1024,2048,2048][quality],"faces":6,"expected_bc1_etc2_rgb_mip_bytes":[4194384,16777296,16777296][quality],"source":source,"source_format":"CC0 official tonemapped RGB8 JPG resampled to cubemap","renderer":"gl_compatibility","ibl_unchanged":true,"decode_white":env.tonemap_white,"decode_exposure":env.tonemap_exposure}

static func _inverse_display_lut(white:float,exposure:float) -> ImageTexture:
    var key:String=str(white)+":"+str(exposure)
    if _lut_cache.has(key):return _lut_cache[key]
    var img:=Image.create(256,1,false,Image.FORMAT_RGB8)
    for i in 256:
        var desired:float=float(i)/255.0
        var low:float=0.0;var high:float=4.0
        for step in 32:
            var mid:float=(low+high)*.5
            if _pipeline(mid,white,exposure)<desired:low=mid
            else:high=mid
        var packed:int=clampi(roundi(((low+high)*.5)/4.0*65535.0),0,65535)
        img.set_pixel(i,0,Color(float(packed>>8)/255.0,float(packed&255)/255.0,0,1))
    var texture:=ImageTexture.create_from_image(img)
    _lut_cache[key]=texture
    return texture

static func _pipeline(value:float,white:float,exposure:float) -> float:
    # Matches Godot4.6.3 GL sky.glsl and tonemap_inc.glsl's display pipeline.
    var linear:float=value*(value*(value*.305306011+.682171111)+.012522878)
    var mapped:float=_filmic(linear*exposure)/_filmic(white)
    return maxf(1.055*pow(maxf(mapped,0.0),.416666667)-.055,0.0)

static func _filmic(x:float) -> float:
    return ((x*(.88*x+.06)+.002)/(x*(.88*x+.60)+.06))-(.01/.30)
