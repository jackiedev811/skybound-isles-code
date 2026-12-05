shader_type sky;
// The static cube path preserves the calibrated v0.4 IBL. Visible sky is original
// procedural atmosphere. No camera/TIME dependency or per-frame cube refresh.
uniform sampler2D calibrated_ibl : filter_linear, repeat_enable;
// Compatibility sky() supplies display/sRGB values to its scene tonemapper.
// The visible texture is already display-referred; this LUT reverses only that
// fixed sky tone-map stage, avoiding a second tonal compression of the JPG.
uniform samplerCube visible_daylight_sky : filter_linear_mipmap;
uniform sampler2D visible_decode_lut : filter_linear, repeat_disable;
uniform bool use_hd_visible = true;
uniform sampler2D visible_horizon_colors : filter_linear, repeat_enable;
vec3 decode_visible(vec3 c) {
    c=clamp(c,vec3(0.0),vec3(1.0));
    vec2 unpack=vec2(1024.0/257.0,4.0/257.0);
    return vec3(dot(texture(visible_decode_lut,vec2((c.r*255.0+.5)/256.0,.5)).rg,unpack),
                dot(texture(visible_decode_lut,vec2((c.g*255.0+.5)/256.0,.5)).rg,unpack),
                dot(texture(visible_decode_lut,vec2((c.b*255.0+.5)/256.0,.5)).rg,unpack));
}
uniform bool preserve_daylight_ibl = true;
uniform float calibrated_ibl_gain = .8;
uniform float legacy_visible_gain = .8;
uniform vec3 zenith_color : source_color = vec3(.24,.48,.72);
uniform vec3 horizon_color : source_color = vec3(.68,.79,.87);
uniform vec3 ground_color : source_color = vec3(.25,.33,.37);
uniform vec3 sun_direction = vec3(-.4,.65,.65);
uniform vec3 sunlight_color : source_color = vec3(1.0,.96,.88);
uniform float sky_gain = 1.10;
uniform float daylight = 1.0;
void sky() {
    if(AT_CUBEMAP_PASS && preserve_daylight_ibl) {
        COLOR=texture(calibrated_ibl,SKY_COORDS).rgb*calibrated_ibl_gain;
    } else if (preserve_daylight_ibl) {
        // Licensed existing HDR acts only as distant/high cloud structure.
        // Near banks are world geometry and can occlude ground and aircraft.
        if(use_hd_visible) {
            vec3 display_rgb=texture(visible_daylight_sky,EYEDIR).rgb;
            // Pure-sky panorama's artificial stretched lower half is not a
            // physical ground reflection. Transition to distance haze below the
            // horizon; this does not modify or claim to repair world geometry.
            if(EYEDIR.y<0.0) {
                vec3 horizon_sample=texture(visible_horizon_colors,vec2(SKY_COORDS.x,.5)).rgb;
                vec3 lower_haze=mix(horizon_sample,vec3(.57,.65,.71),smoothstep(.0,.45,-EYEDIR.y));
                display_rgb=mix(display_rgb,lower_haze,smoothstep(.0,.028,-EYEDIR.y));
            }
            COLOR=decode_visible(display_rgb);
        } else {
            COLOR=texture(calibrated_ibl,SKY_COORDS).rgb*legacy_visible_gain;
        }
    } else {
        float y=clamp(EYEDIR.y,0.0,1.0);
        float elevation=pow(y,.40);
        vec3 col=mix(horizon_color,zenith_color,elevation);
        float mu=max(dot(EYEDIR,sun_direction),0.0);
        // Broad Mie-like aureole, narrow disc, Rayleigh-like blue gradient.
        float aureole=pow(mu,16.0)*.17+pow(mu,128.0)*.06;
        col=mix(col,sunlight_color,aureole*daylight);
        float sun=smoothstep(.999972,.999988,mu)*daylight;
        col+=sunlight_color*sun*.85;
        // Continuous below-horizon transition has no panorama seam or horizon strip.
        col=mix(col,ground_color,smoothstep(.0,.25,-EYEDIR.y));
        COLOR=col*sky_gain*mix(.30,1.0,daylight);
    }
}
