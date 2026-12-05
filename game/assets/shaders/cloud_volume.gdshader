shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert;
// A bounded set of real low-resolution sphere volumes. The limb fades instead
// of rendering a hard white polygon; these are not a backdrop or sky image.
void fragment() {
 float limb=clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
 ALBEDO=pow(vec3(0.76,0.80,0.81)*COLOR.rgb,vec3(2.2));
 ROUGHNESS=1.0;
 SPECULAR=0.0;
 ALPHA=smoothstep(0.025,0.43,limb)*0.93;
}
