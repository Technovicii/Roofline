shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Existing larch floor and lip. Restore the pigment of the covered
// galleries, but not the neighbouring buildings in the same GLB batch.
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 boards;
varying float patina;
void vertex() {
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 a=abs(p-vec3(134.02,7.45,147.));
    float court=1.-smoothstep(1.,1.116,max(a.x/9.28,max(a.z/10.97,a.y/7.43)));
    float angle=clamp((MODEL_NORMAL_MATRIX*NORMAL).y*.68+.63,.32,1.);
    patina=court*angle;
    vec3 coloured=1.055*pow(max(COLOR.rgb,vec3(.0031308)),vec3(.41666667))-.055;
    boards=mix(COLOR.rgb,coloured,OUTPUT_IS_SRGB ? patina*.824 : 0.);
}
void fragment() {
    vec3 tone=texture(pigment,UV).rgb;
    ALBEDO=boards*tone*(vec3(1.)+patina*vec3(.376,.594,.749));
    NORMAL_MAP=texture(relief,UV).rgb;
    NORMAL_MAP_DEPTH=.72-.19*patina;
    ROUGHNESS=.63+.033*patina;
    SPECULAR=.50-.018*patina;
    if (!FRONT_FACING) NORMAL=-NORMAL;
}
