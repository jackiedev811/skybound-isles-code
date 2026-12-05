shader_type spatial;
// Original pavement treatment. No vertex displacement: support stays at datum.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool concrete = false;
varying vec3 world_pos;
varying vec2 runway_local;
varying vec4 runway_dims;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise21(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;runway_local=VERTEX.xz;runway_dims=INSTANCE_CUSTOM;}
float rect(vec2 p,vec2 halfsize){vec2 d=abs(p)-halfsize;vec2 aa=max(fwidth(p),vec2(.015));return (1.-smoothstep(-aa.x,aa.x,d.x))*(1.-smoothstep(-aa.y,aa.y,d.y));}
void fragment(){
 vec2 uv=world_pos.xz/3.0;
 float range=length(VERTEX);
 float macro=noise21(world_pos.xz/38.0);
 vec3 scan=texture(albedo_map,uv).rgb;
 vec2 turn=mat2(vec2(.8,.6),vec2(-.6,.8))*uv+vec2(13.4,27.7);
 scan=mix(scan,texture(albedo_map,turn).rgb,.50);
 vec3 mean=OUTPUT_IS_SRGB ? vec3(.33) : vec3(.089);
 scan=mix(scan,mean,smoothstep(130.,650.,range)*.50);
 if(concrete){
  // Restrained poured concrete colour: macro panels are actual 6 m slabs.
  vec2 slab=world_pos.xz/6.; vec2 f=fract(slab);
  float edge=min(min(f.x,1.-f.x),min(f.y,1.-f.y));
  float aa=max(fwidth(edge),.0001);
  float joint=1.-smoothstep(.002-aa,.002+aa,edge);
  float joint_fade=1.-smoothstep(35.,150.,range);
  vec3 c=OUTPUT_IS_SRGB ? vec3(.48,.485,.46) : vec3(.198,.20,.18);
  // Retain restrained real aggregate detail beneath macro slabs.
  float grain=dot(scan,vec3(.333));
  ALBEDO=c*(.982+.036*hash21(floor(slab)))*(.94+.12*macro)*(1.-joint*.16*joint_fade)*mix(1.,.88+grain*.45,1.-smoothstep(45.,220.,range));
  ROUGHNESS=.93;
 }else{
  ALBEDO=scan*.62*(.90+.20*macro);
  ROUGHNESS=clamp(texture(roughness_map,uv).r,.82,1.);
 }
 if(runway_dims.z>.5){
  vec2 q=runway_local*runway_dims.xy;float w=runway_dims.x,l=runway_dims.y;
  float edge=rect(vec2(abs(q.x)-(w*.5-2.),q.y),vec2(.4,l*.5-11.));
  float threshold=rect(vec2(mod(q.x+18.,6.)-3.,abs(q.y)-(l*.5-33.)),vec2(1.5,13.))*step(abs(q.x),18.);
  float touchdown=rect(vec2(abs(q.x)-13.,abs(q.y)-(l*.5-145.)),vec2(2.5,18.));
  float count=floor(l/56.)-2.;
  float center=rect(vec2(q.x,mod(q.y+l*.5-84.+12.5,56.)-12.5),vec2(.55,12.5))*step(-l*.5+71.5,q.y)*step(q.y,-l*.5+84.+(count-1.)*56.+12.5);
  float paint=max(max(edge,threshold),max(touchdown,center));
  vec3 white=OUTPUT_IS_SRGB ? vec3(.86,.87,.855) : vec3(.71,.73,.70);
  ALBEDO=mix(ALBEDO,white,paint*.93);
 }
 SPECULAR=.18;
 // Fragment normal map does not change physical geometry.
 NORMAL_MAP=texture(normal_map,uv).rgb;
 NORMAL_MAP_DEPTH=(concrete ? .055 : .18)*(1.-smoothstep(45.,250.,range));
}
