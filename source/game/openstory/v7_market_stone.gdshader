shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Original stone and relief survive. Add physically sized dressed limestone
// over the level courts, erosion on the parapets and damp salt at the base.
// No displaced walkable vertices, transparent overdraw or camera edits.
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D court : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 site;
varying vec3 tint;
varying vec3 face;
void vertex() {
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    face=abs(MODEL_NORMAL_MATRIX*NORMAL);
    vec3 dye=1.055*pow(max(COLOR.rgb,vec3(.0031308)),vec3(.41666667))-.055;
    tint=mix(COLOR.rgb,dye,OUTPUT_IS_SRGB ? .51:0.);
}
void fragment() {
    float rake=smoothstep(.08,.79,1.-abs(dot(NORMAL,VIEW)));
    float far_edge=smoothstep(11.,64.,-VERTEX.z);
    float lod=.64*rake+.19*far_edge;
    float plane=smoothstep(.998,.9997,face.y);
    float level=1.-smoothstep(.06,.44,abs(site.y));
    vec2 tile=mix(UV*vec2(.803,.945),site.xz*.16666667,plane*level);
    vec3 profile=texture(court,tile,lod).rgb;
    float silt=texture(court,site.xz*.027+site.y*.027+vec2(.197,.134),3.3).r;
    vec3 paint=texture(pigment,UV,lod).rgb;
    vec3 lime=OUTPUT_IS_SRGB ? vec3(.477,.449,.388) : vec3(.202,.178,.128);
    float craft=plane*(.337+.532*level)*(1.-.51*far_edge);
    // Runoff settles in the incised grooves and washed walls, not uniformly.
    float stain=1.-smoothstep(.037,.807,site.y);
    float damp=(1.-smoothstep(.59,.81,silt))*(.28+.43*stain)*(1.-far_edge);
    float wash=mix(1.,clamp(1.14*profile.r+.171*(profile.b-.65)+.211*(silt-.784),.46,1.17),craft);
    vec3 soaked=mix(vec3(1.),vec3(.758,.842,.882),damp);
    vec3 color=mix(paint,lime,clamp(.46*rake+.16*far_edge,0.,.66))*tint*wash*soaked;
    ALBEDO=color*(1.026+.198*craft);
    ROUGHNESS=clamp(.74+(profile.g-.65)*craft-.23*damp,.42,.88);
    SPECULAR=.50-.049*far_edge;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    NORMAL_MAP=texture(relief,UV,lod).rgb;
    NORMAL_MAP_DEPTH=.61-.3*far_edge;
}
