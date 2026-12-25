shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Use the original board grain. The narrow grain along the strip changes
// separately from large, slow drainage across the deck. No height offset.
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D court : filter_linear_mipmap,repeat_enable;
varying vec3 tint;
varying vec3 position;
varying float face;
void vertex(){
    position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    face=smoothstep(.24,.96,n.y);
    vec3 varnish=1.055*pow(max(COLOR.rgb,vec3(.0031308)),vec3(.41666667))-.055;
    tint=mix(COLOR.rgb,varnish,OUTPUT_IS_SRGB ? .55 : 0.);
}
void fragment(){
    float distance_factor=smoothstep(6.,44.,-VERTEX.z);
    float rake=smoothstep(.15,.86,1.-abs(dot(VIEW,NORMAL)));
    float bias=.55*rake+.352*distance_factor;
    vec3 grain=texture(pigment,UV,bias).rgb;
    float knot=texture(court,UV*vec2(.061,.269)+position.xz*.0271+vec2(.61,.28),3.73).r;
    float shade=texture(court,position.xz*.0239+position.yy*.041,4.12).r;
    float runoff=1.-smoothstep(.67,.84,shade);
    float rain=runoff*face*(1.-distance_factor);
    float tint_var=clamp(.772+knot*.196+.149*shade,.83,1.21);
    ALBEDO=tint*grain*mix(vec3(1.16,1.197,1.247),vec3(.91,.996,1.086),rain)*tint_var;
    ROUGHNESS=clamp(.706-.254*rain+.076*(knot-.66),.42,.846);
    SPECULAR=.445-.046*rake;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    NORMAL_MAP=texture(relief,UV,bias).rgb;
    NORMAL_MAP_DEPTH=.66-.25*distance_factor-.14*rake;
}
