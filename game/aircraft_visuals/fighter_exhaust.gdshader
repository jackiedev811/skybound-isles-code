shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Original analytic flame: no textures, screen/depth sampling, particles or dynamic lights.
uniform float power : hint_range(0.0,1.0)=0.0;
uniform float effect_time=0.0;
uniform float engine_phase=0.0;
uniform float detail=1.0;
uniform bool is_glow=false;
uniform bool rectangular=false;
// All card vertices have nonzero radial XY; fold their signs so each plane has
// one consistent normal. The normal matrix handles flattened F22 scaling.
void vertex(){
	if(!is_glow){
		vec2 radial=VERTEX.xy;
		float side=abs(radial.x)>0.01 ? sign(radial.x) : sign(radial.y);
		NORMAL=normalize(vec3(-radial.y,radial.x,0.0)*side);
	}
}
void fragment(){
	vec3 color=vec3(0.0);float opacity=0.0;
	if(is_glow){
		vec2 p=UV*2.0-1.0;
		float r=rectangular ? max(abs(p.x),abs(p.y)) : length(p);
		float edge=1.0-smoothstep(0.72,1.0,r);
		float center=1.0-smoothstep(0.0,0.76,r);
		color=mix(vec3(1.0,0.17,0.025),vec3(1.0,0.66,0.30),center*smoothstep(0.10,0.85,power));
		opacity=edge*power*(0.92+0.08*sin(effect_time*27.0+engine_phase));
	}else{
		float z=UV.x;float r=abs(UV.y*2.0-1.0);
		float pulse=sin(z*35.0-effect_time*19.0+engine_phase)*sin(z*83.0+effect_time*13.0);
		float width=(0.93-0.24*z)*(1.0+detail*0.035*pulse);
		float radial=1.0-smoothstep(width*0.56,width,r);
		float core=1.0-smoothstep(width*0.23,width*0.78,r);
		float cells=pow(max(0.0,cos(z*27.0-0.4)),6.0)*(1.0-z*0.5);
		float tail=1.0-smoothstep(0.52,1.0,z);
		float base=smoothstep(0.0,0.025,z);
		vec3 rim=mix(vec3(0.38,0.30,0.74),vec3(0.92,0.31,0.08),smoothstep(0.03,0.6,z));
		color=mix(rim,vec3(0.96,0.63,0.35),core*(0.72+0.28*cells));
		color+=vec3(0.12,0.15,0.22)*cells*core;
		opacity=power*radial*tail*base*(0.24+core*0.11+cells*0.15)*(0.96+detail*0.04*pulse);
	}
	// Nearly edge-on cards must not draw bright radial seams across the nozzle.
	// The recessed circular/rectangular glow remains visible straight from aft.
	if(!is_glow){
		float facing=abs(dot(normalize(NORMAL),VIEW));
		opacity*=smoothstep(0.015,0.18,facing);
	}
	ALBEDO=color;ALPHA=clamp(opacity,0.0,1.0);
}
