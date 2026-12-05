shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Original fictional civil finish. Coordinates are frozen at the closed-door
// bind pose, so the paint moves with the individual door rather than the world.
uniform mat4 bind_to_airframe;
uniform vec4 pearl : source_color = vec4(0.91, 0.93, 0.91, 1.0);
uniform vec4 navy : source_color = vec4(0.08, 0.17, 0.24, 1.0);
uniform vec4 accent : source_color = vec4(0.11, 0.57, 0.63, 1.0);
uniform vec4 pinstripe : source_color = vec4(0.75, 0.64, 0.39, 1.0);
uniform float scheme = 0.0;
varying vec3 airframe_vertex;
void vertex() {
    airframe_vertex = (bind_to_airframe * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    float y = airframe_vertex.y;
    float z = airframe_vertex.z;
    float aft_sweep = smoothstep(-0.7, 6.0, z);
    float belt = -0.18 + 0.50 * aft_sweep;
    if (scheme > 0.5) { belt = -0.25 + 0.42 * smoothstep(-0.5, 3.6, z); }
    float aa = max(fwidth(y - belt) * 0.85, 0.001);
    vec3 color = mix(navy.rgb, pearl.rgb, smoothstep(belt - aa, belt + aa, y));
    float broad = smoothstep(belt + 0.045 - aa, belt + 0.045 + aa, y) *
                  (1.0 - smoothstep(belt + 0.145 - aa, belt + 0.145 + aa, y));
    color = mix(color, accent.rgb, broad);
    float fine = smoothstep(belt + 0.18 - aa, belt + 0.18 + aa, y) *
                 (1.0 - smoothstep(belt + 0.202 - aa, belt + 0.202 + aa, y));
    color = mix(color, pinstripe.rgb, fine);
    // PC12 fin and rudder share the same authored stripe equation.
    if (scheme < 0.5 && z > 3.5 && y > 0.80) {
        color = navy.rgb;
        float sweep = y - (z - 4.4) * 0.67;
        float tail_accent = smoothstep(0.70-aa,0.70+aa,sweep) * (1.0-smoothstep(0.91-aa,0.91+aa,sweep));
        color = mix(color, accent.rgb, tail_accent);
        float tail_fine = smoothstep(1.01-aa,1.01+aa,sweep) * (1.0-smoothstep(1.055-aa,1.055+aa,sweep));
        color = mix(color, pinstripe.rgb, tail_fine);
    }
    ALBEDO = color;
    METALLIC = 0.0;
    ROUGHNESS = 0.34;
    SPECULAR = 0.42;
    CLEARCOAT = 0.20;
    CLEARCOAT_ROUGHNESS = 0.34;
}
