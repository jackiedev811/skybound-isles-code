shader_type spatial;
// Real CC0 PBR maps from Poly Haven, projected in world metres. The vertex
// position is never displaced: aircraft contact remains the exact 75 m mesh.
uniform int biome = 0;
uniform vec4 airport_frames[3];
uniform vec2 airport_sizes[3];
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_pos;
varying vec3 terrain_normal;
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise21(vec2 p) {
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),f.x),f.y);
}
vec3 decode_normal(vec3 n) {
 vec2 xy=n.xy*2.0-1.0;
 return vec3(xy,sqrt(max(0.001,1.0-dot(xy,xy))));
}
void vertex() {
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 terrain_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 // Only omit hidden visual terrain under existing airport pavement. The full
 // 75 m mesh and contact-height arrays are retained without alteration.
 for(int i=0;i<3;i++) {
  vec4 a=airport_frames[i]; vec2 d=world_pos.xz-a.xz;
  float c=cos(a.w),s=sin(a.w);vec2 q=vec2(c*d.x-s*d.y,s*d.x+c*d.y);
  vec2 half_size=airport_sizes[i]*.5+vec2(7.);
  bool runway=abs(q.x)<half_size.x && abs(q.y)<half_size.y;
  bool apron=q.x>45. && q.x<195. && q.y> -130. && q.y<190.;
  bool taxi=q.x>airport_sizes[i].x*.5 && q.x<45. && abs(abs(q.y)-120.)<10.5;
  if(runway || apron || taxi) discard;
 }

 vec3 N=normalize(terrain_normal);
 if(biome==0 || biome==3 || biome==4) {
  vec2 grass_uv=world_pos.xz/2.0;
  // Aerial Rocks 04 is an 80 m photogrammetry material, not a tiny pebble map
  // enlarged into a mountain. Its normal detail provides local light response.
  vec2 rock_uv=world_pos.xz/80.0;
  float macro=noise21(world_pos.xz/650.0);
  float meadow=noise21(world_pos.xz/170.0+vec2(31.7,9.2));
  float scrub=noise21(world_pos.xz/24.0+vec2(7.3,19.1));
  float slope=1.0-N.y;
  float rock_mix=smoothstep(0.038,0.21,slope);
  rock_mix=max(rock_mix,smoothstep(150.0,260.0,world_pos.y)*0.36);
  vec3 grass=texture(grass_albedo,grass_uv).rgb;
  // Standard triplanar colour sampling: blend sampled colours, never UVs.
  // Fourth-power weights avoid stretching the scan on cliffs while keeping
  // continuous transitions across the unchanged smooth terrain normals.
  vec3 weights=pow(abs(N),vec3(4.0));weights/=max(dot(weights,vec3(1.0)),.001);
  vec3 rock=texture(rock_albedo,world_pos.zy/80.0).rgb*weights.x
           +texture(rock_albedo,rock_uv).rgb*weights.y
           +texture(rock_albedo,world_pos.xy/80.0).rgb*weights.z;
  // source_color sampling already agrees with StandardMaterial albedo in
  // Compatibility. Do not apply a second manual gamma conversion here.
  // The scanned leaf litter/lichen is yellow-brown. Biome calibration keeps
  // the photographic surface detail but shifts the airfield to olive grass
  // and restrained grey coastal stone rather than an orange volcanic slope.
  // At flight altitude the 2 m scan must converge to its measured average,
  // not reveal a repeating checkerboard of leaf litter across kilometres.
  vec3 grass_mean=OUTPUT_IS_SRGB ? vec3(0.592192,0.515064,0.349530) : vec3(0.3256,0.2396,0.1051);
  float far_ground=smoothstep(35.0,180.0,length(VERTEX));
  grass=mix(grass,grass_mean,far_ground);
  // Landscape-scale wet/dry meadow variation remains visible from flight altitude.
  // Two broad frequencies, no new textures, no changes to terrain/contact shape.
  grass*=vec3(0.57,0.85,0.76)*mix(0.79,1.13,macro);
  float dry=smoothstep(0.34,0.76,meadow)*0.72;
  grass*=mix(vec3(1.0),vec3(1.18,1.015,0.79),dry);
  // 24 m low-contrast rough meadow patches: neither giant leaves nor flat fill.
  grass*=mix(.96,1.04,scrub);
  grass=mix(grass,grass*vec3(1.20,1.06,.80),smoothstep(.56,.78,meadow)*smoothstep(.45,.73,scrub)*.45);
  float stone_luma=dot(rock,vec3(0.30,0.59,0.11));
  rock=mix(rock,vec3(stone_luma),0.82)*1.35;
  // Reduce kilometre-scale repetition of the 80 m rock scan without erasing
  // the local photographic relief near the aircraft.
  vec3 rock_mean=OUTPUT_IS_SRGB ? vec3(.43,.435,.415) : vec3(.155,.159,.143);
  rock=mix(rock,rock_mean,smoothstep(220.0,1500.0,length(VERTEX))*.48);
  vec3 col=mix(grass,rock,rock_mix);
  float beach=1.0-smoothstep(3.0,10.0,world_pos.y);
  vec3 sand=vec3(0.59,0.55,0.44);
  if(!OUTPUT_IS_SRGB) sand=pow(sand,vec3(2.2));
  ALBEDO=mix(col,sand,beach);
  vec3 gn=decode_normal(texture(grass_normal,grass_uv).rgb);
  vec3 rn=decode_normal(texture(rock_normal,rock_uv).rgb);
  float grass_detail=1.0-smoothstep(60.0,280.0,length(VERTEX));
  vec3 tn=normalize(mix(vec3(gn.xy*0.12*grass_detail,gn.z),vec3(rn.xy*0.25,rn.z),rock_mix));
  // The retained topology is a height field, so a world-X tangent with its
  // matching bitangent provides a stable frame without geometry displacement.
  vec3 T=normalize(vec3(N.y,-N.x,0.0));
  vec3 B=normalize(cross(T,N));
  vec3 detailed=normalize(T*tn.x+B*tn.y+N*tn.z);
  NORMAL=normalize((VIEW_MATRIX*vec4(mix(detailed,N,beach),0.0)).xyz);
  float rough=mix(texture(grass_roughness,grass_uv).r,texture(rock_roughness,rock_uv).r,rock_mix);
  ROUGHNESS=clamp(rough,0.75,1.0);
 } else {
  float grain=noise21(world_pos.xz*0.21);
  vec3 biome_color=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
  ALBEDO=biome_color*(0.94+grain*0.09)*(biome==1 ? 0.52 : 0.62);
  ROUGHNESS=0.96;
 }
 SPECULAR=0.18;
}
