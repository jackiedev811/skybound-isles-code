shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D coastline_height : filter_linear, repeat_disable;
uniform bool inland_lake=false;
// Existing CC0 sky asset, shared with the environment; no reflection render pass.
uniform sampler2D reflection_sky : filter_linear_mipmap, repeat_enable;
uniform bool daylight_reflection=true;
uniform vec3 reflection_horizon=vec3(0.18,0.27,0.34);
uniform vec3 reflection_zenith=vec3(0.06,0.13,0.20);
varying vec3 world_pos;
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec2 p=world_pos.xz;
 // Sample the identical A-C-B/B-C-D contact triangles, not a bilinear
 // height texture that shifts shallow-water stripes across coarse shore cells.
 vec2 grid=(p+7800.0)/75.0;
 vec2 cell=floor(grid);vec2 f=fract(grid);
 float a=texture(coastline_height,(cell+vec2(0.5,0.5))/209.0).r;
 float b=texture(coastline_height,(cell+vec2(1.5,0.5))/209.0).r;
 float c=texture(coastline_height,(cell+vec2(0.5,1.5))/209.0).r;
 float d=texture(coastline_height,(cell+vec2(1.5,1.5))/209.0).r;
 float bed=f.x+f.y<=1.0 ? a+(b-a)*f.x+(c-a)*f.y : b*(1.0-f.y)+c*(1.0-f.x)+d*(f.x+f.y-1.0);
 if(max(abs(p.x),abs(p.y))>7790.0) { bed=-65.0; }
 float depth=max(-bed,0.0);
 float shoal=1.0-smoothstep(2.0,24.0,depth);
 float footprint=max(length(dFdx(p)),length(dFdy(p)));
 float swell=sin(p.x*0.038+p.y*0.027+TIME*0.6)*(1.0-smoothstep(6.0,48.0,footprint));
 float ripple=sin(p.x*0.21-p.y*0.17+TIME*1.05)*(1.0-smoothstep(1.0,8.0,footprint));
 // Keep inland depth colour gentle: strongly contrasting bands magnify
 // individual coarse contact triangles into implausible saw-tooth stripes.
 vec3 deep=inland_lake ? vec3(0.12,0.28,0.29) : vec3(0.095,0.275,0.355);
 vec3 shallow=inland_lake ? vec3(0.16,0.32,0.30) : vec3(0.15,0.36,0.37);
 vec3 water=mix(deep,shallow,shoal);
 water+=swell*0.006+ripple*0.002;
 float wash=(1.0-smoothstep(0.0,3.5,abs(bed))) * smoothstep(-1.0,0.5,sin(p.x*0.055+p.y*0.039+TIME*0.45));
 water=mix(water,vec3(0.58,0.65,0.59),wash*(inland_lake ? 0.0 : 0.25));

 // NORMAL is view space. The old world-space addition caused directionally
 // incorrect highlights as the camera turned. Analytical slopes stay stable.
 vec3 water_normal=normalize(vec3(swell*0.032+ripple*0.018,1.0,swell*0.026-ripple*0.015));
 NORMAL=normalize((VIEW_MATRIX*vec4(water_normal,0.0)).xyz);
 // Single sky lookup gives view-dependent cloud reflection on Compatibility.
 // Compress HDR highlights locally so the sun cannot wash out the horizon.
 vec3 view_world=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz);
 vec3 reflected=reflect(-view_world,water_normal);
 float sky_height=clamp(reflected.y,0.0,1.0);
 vec3 reflected_color=mix(reflection_horizon,reflection_zenith,sqrt(sky_height));
 if(daylight_reflection) {
  vec2 sky_uv=vec2(atan(reflected.x,reflected.z)/6.28318530718+0.5,acos(clamp(reflected.y,-1.0,1.0))/3.14159265359);
  vec3 radiance=textureLod(reflection_sky,sky_uv,2.5).rgb*0.8;
  reflected_color=radiance/(vec3(1.0)+radiance);
 }
 float fresnel=0.08+0.58*pow(1.0-clamp(dot(water_normal,view_world),0.0,1.0),4.0);
 ALBEDO=water*(1.0-fresnel);
 EMISSION=reflected_color*fresnel;
 ROUGHNESS=0.38;
 METALLIC=0.0;
 SPECULAR=0.0;
}
