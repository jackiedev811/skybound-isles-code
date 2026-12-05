shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
// Original optical approximation: weak body tint, stronger grazing reflection.
// No dirt or fabric normal maps on transparent aircraft acrylic.
uniform vec4 glass_tint : source_color = vec4(0.30,0.33,0.32,0.17);
uniform float edge_opacity : hint_range(0.0,1.0) = 0.33;
uniform float glass_roughness : hint_range(0.0,1.0) = 0.07;
void fragment() {
 float facing=clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
 float fresnel=pow(1.0-facing,4.0);
 ALBEDO=glass_tint.rgb;
 METALLIC=0.08;
 ROUGHNESS=glass_roughness;
 SPECULAR=0.78;
 CLEARCOAT=0.80;
 CLEARCOAT_ROUGHNESS=0.06;
 ALPHA=glass_tint.a+fresnel*edge_opacity;
}
