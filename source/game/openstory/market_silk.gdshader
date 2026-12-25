shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform bool roofline_low_spec;
uniform bool motion = true;
void vertex() {
    if (motion && !roofline_low_spec) {
        float v = clamp(UV.y, 0.0, 1.0);
        float t = mod(TIME, 2048.0);
        vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
        float phase = 2.15 * t + dot(p, vec3(.31,.26,.45));
        float fold = 0.175 * sin(phase) + 0.042 * sin(phase * 1.95 + 5.46 * UV.x);
        vec3 gust = vec3(0.085 + fold,0.024 * sin(phase * 1.67),0.051 * cos(phase));
        VERTEX += transpose(mat3(MODEL_MATRIX)) * gust * v * v;
    }
}
float band(float d,float radius,float blur){
    return 1.0 - smoothstep(radius-blur,radius+blur,abs(d));
}
void fragment() {
    vec2 uv = vec2(fract(UV.x),clamp(UV.y,0.0,1.0));
    vec3 cloth = COLOR.rgb;
    if (!roofline_low_spec) {
        float pixel = clamp(length(fwidth(uv))*.43, .001, .12);
        float stitch = band(abs(uv.x-.5)-.45,.010,pixel);
        float hem = band(uv.y-.881,.021,pixel)+band(uv.y-.935,.005,pixel);
        vec2 motif = (uv-vec2(.5,.365))*vec2(1.,2.18);
        float edge=length(motif);
        float base=band(edge-.284,.017,pixel*1.8);
        float arc=abs(motif.x);
        float wing=band(motif.y+arc*.49-.014,.061-arc*.192,pixel)*step(arc,.244);
        float split=band(motif.y-arc*.92-.012,.044,pixel)*step(arc,.124);
        float dye = clamp(.61*stitch+.82*hem+base+wing+split,0.,1.);
        cloth=mix(cloth,vec3(.91,.72,.435),dye);
        cloth*=1.+.038*sin(uv.y*330.+.941*sin(uv.x*32.))*(1.-smoothstep(.001,.016,pixel));
    }
    ALBEDO=cloth;
    EMISSION=.041*cloth;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    ROUGHNESS=.83;
    SPECULAR=.214;
}
