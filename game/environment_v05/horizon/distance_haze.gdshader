shader_type spatial;
// One camera-child triangle. Read depth only; never competes with scene depth.
// Blend before ordinary aircraft glass and before the CanvasLayer HUD.
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D horizon_colors : filter_linear, repeat_enable;
uniform sampler2D display_decode_lut : filter_linear, repeat_disable;
uniform float distance_begin = 10000.0;
uniform float distance_end = 16000.0;
uniform float boundary_begin = 5700.0;
uniform float boundary_end = 7700.0;
uniform float protect_begin = 4500.0;
uniform float protect_end = 6500.0;

vec3 decode_visible(vec3 c) {
    c=clamp(c,vec3(0.0),vec3(1.0));
    vec2 unpack=vec2(1024.0/257.0,4.0/257.0);
    return vec3(dot(texture(display_decode_lut,vec2((c.r*255.0+.5)/256.0,.5)).rg,unpack),
                dot(texture(display_decode_lut,vec2((c.g*255.0+.5)/256.0,.5)).rg,unpack),
                dot(texture(display_decode_lut,vec2((c.b*255.0+.5)/256.0,.5)).rg,unpack));
}

void vertex() {
    POSITION=vec4(VERTEX.xy,1.0,1.0);
}

void fragment() {
    float depth=texture(scene_depth,SCREEN_UV).r;
    // Godot 4.6 Compatibility has reversed Z but OpenGL NDC [-1,1].
    // Do not use Vulkan's [0,1] NDC reconstruction here.
    vec3 ndc=vec3(SCREEN_UV,depth)*2.0-1.0;
    vec4 view_h=INV_PROJECTION_MATRIX*vec4(ndc,1.0);
    vec3 view_pos=view_h.xyz/view_h.w;
    vec3 world_ray=normalize((INV_VIEW_MATRIX*vec4(normalize(view_pos),0.0)).xyz);
    float distance_m=length(view_pos);
    float range_haze=smoothstep(distance_begin,distance_end,distance_m);
    vec3 world_pos=(INV_VIEW_MATRIX*vec4(view_pos,1.0)).xyz;
    // Broad visual apron softens the finite 15.6 km terrain boundary. The
    // contact mesh remains exact; scenery inside 4.5 km is always untouched.
    float outer_extent=max(abs(world_pos.x),abs(world_pos.z));
    float edge_haze=smoothstep(boundary_begin,boundary_end,outer_extent)*smoothstep(protect_begin,protect_end,distance_m);
    range_haze=max(range_haze,edge_haze);
    float below_horizon=smoothstep(0.0,0.028,-world_ray.y);
    // Background is the reverse-Z clear value. Match its lower-sky continuation
    // to fully hazed geometry so neither the far clip nor ocean edge is visible.
    // Exact zero, not a broad epsilon that would mistake distant water for sky.
    bool background=depth<=0.0;
    float amount=background ? below_horizon : range_haze*(1.0-smoothstep(0.0,0.06,world_ray.y));
    if(amount<=0.0) { discard; }
    // MSAA depth resolve can choose the background sample at a partially
    // covered nearby-aircraft edge. Never haze over a fragment whose 3x3
    // opaque-depth neighborhood contains nearby geometry. This also preserves
    // tiny exhaust/cockpit apertures without changing scene or camera depth.
    // Upper sky and zero-weight near geometry have already discarded above.
    vec2 depth_texel=1.0/vec2(textureSize(scene_depth,0));
    float closest_depth=depth;
    for(int y=-1;y<=1;y++) {
        for(int x=-1;x<=1;x++) {
            if(x!=0 || y!=0) {
                closest_depth=max(closest_depth,texture(scene_depth,SCREEN_UV+vec2(float(x),float(y))*depth_texel).r);
            }
        }
    }
    vec3 closest_ndc=vec3(SCREEN_UV,closest_depth)*2.0-1.0;
    vec4 closest_view=INV_PROJECTION_MATRIX*vec4(closest_ndc,1.0);
    if(length(closest_view.xyz/closest_view.w)<=protect_begin) { discard; }
    // Same SKY_COORDS azimuth convention as Godot GLES sky.glsl.
    float azimuth=atan(world_ray.x,-world_ray.z)/6.28318530718;
    if(azimuth<0.0) { azimuth+=1.0; }
    vec3 horizon=texture(horizon_colors,vec2(azimuth,0.5)).rgb;
    vec3 display_haze=mix(horizon,vec3(0.57,0.65,0.71),smoothstep(0.0,0.45,-world_ray.y));
    // Scene and sky use the same sRGB->linear->Filmic->sRGB pipeline in GLES.
    // Reuse admitted sky's exact inverse-display LUT rather than grading IBL.
    ALBEDO=decode_visible(display_haze);
    ALPHA=amount;
}
