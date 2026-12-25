shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
uniform sampler2D canopy: source_color, filter_linear_mipmap;
uniform bool eco;
varying vec3 dye;
varying vec3 glow;
varying float threshold;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 v=p-CAMERA_POSITION_WORLD;
    vec3 pigment=OUTPUT_IS_SRGB ? 1.055*pow(max(COLOR.rgb,vec3(.0031308)),vec3(.41667))-.055:COLOR.rgb;
    float foot=1.-smoothstep(-8.,65.,p.y);
    float sun=pow(clamp(dot(normalize(v),vec3(.49,.473,-.729)),0.,1.),4.);
    float veil=.04+.67*smoothstep(0.,630.,length(v))+(.104+.067*sun)*foot;
    vec3 haze=mix(vec3(.526,.677,.741),vec3(.952,.819,.582),sun*(.28+.64*foot));
    dye=pigment*(.61+.10*sun)*(1.-veil);
    glow=veil*haze;
    threshold=.49-.26*smoothstep(90.,508.,length(v));
}
void fragment(){
    vec4 leaf=texture(canopy,UV,eco?.16:-.21);
    if (leaf.a<threshold)discard;
    ALBEDO=leaf.rgb*dye+glow;
}
