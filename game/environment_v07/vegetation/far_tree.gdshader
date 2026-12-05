shader_type spatial;
// Original far-tree material: deliberately lit, with scene fog/day-night response.
// Explicit canopy normals avoid orientation-dependent double-sided normal flips.
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D albedo_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float crown_gain : hint_range(0.0, 1.0) = 0.70;
void fragment() {
 vec4 leaf=texture(albedo_atlas,UV);
 ALBEDO=leaf.rgb*COLOR.rgb*crown_gain;
 ALPHA=leaf.a;
 ALPHA_SCISSOR_THRESHOLD=0.18;
 NORMAL=normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
 ROUGHNESS=1.0;
 SPECULAR=0.0;
}
