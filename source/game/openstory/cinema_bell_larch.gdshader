shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Use the original board grain. The narrow grain along the strip changes
// separately from large, slow drainage across the deck. No height offset.
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D court : filter_linear_mipmap,repeat_enable;
uniform sampler2D wood : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D carve : hint_normal,filter_linear_mipmap,repeat_enable;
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
    // Second pass runs with the board cuts, not the camera. Preserve
    // the painted footpath and lit cases protected by the morning profile.
    vec2 planks=UV*vec2(.537,.872)+vec2(.147,.333);
    vec3 fibres=texture(wood,planks,bias).rgb;
    vec3 grain_relief=texture(carve,planks,bias).rgb;
    float pattern=dot(fibres,vec3(.266,.525,.209));
    float weight=(.29+.57*face)*(1.-distance_factor*.77);
    float etch=mix(1.,clamp(.46+1.226*pattern,.54,1.35),weight);
    vec3 shelter=mix(vec3(1.248,1.29,1.389),vec3(1.059,1.14,1.201),rain);
    ALBEDO=(tint*grain+.053*fibres)*shelter*tint_var*etch;
    EMISSION=(tint*grain+.043*fibres)*.11*etch;
    ROUGHNESS=clamp(.753-.206*rain+.142*(pattern-.45),.49,.848);
    SPECULAR=.395-.046*rake;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    NORMAL_MAP=mix(texture(relief,UV,bias).rgb,grain_relief,.57*weight);
    NORMAL_MAP_DEPTH=.66-.25*distance_factor-.14*rake;
}
