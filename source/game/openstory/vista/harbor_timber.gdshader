shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Weathered larch on the 9 m gangboard in front of the tea house. Retain the
// Blender planks, their original grain and the ten metal cross-cleats. No
// screen reads, timers, new lights, duplicated triangles or additional maps.
uniform sampler2D boards : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D ribs : hint_normal,filter_linear_mipmap,repeat_enable;
const float salinity=1.;
varying vec3 deck;
varying vec3 wood;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec2 d=p.xz-vec2(18.,-114.5);
    // All four original corners on the slope, not the flat dock and tables
    // in the same mesh. UV and vertex pigment continue across plank seams.
    bool corner=abs(abs(d.x)-2.84)<.012 && abs(abs(d.y)-4.5)<.012;
    bool top=abs((MODEL_NORMAL_MATRIX*NORMAL).y-.99771)<.00049;
    deck=vec3(d,corner && top ? 1.:0.);
    wood=COLOR.rgb;
    if(corner && top && OUTPUT_IS_SRGB){
        wood=1.055*pow(max(wood,vec3(.0031308)),vec3(.41666667))-.055;
    }
}
void fragment(){
    vec3 dye=texture(boards,UV).rgb;
    vec3 grooves=texture(ribs,UV).rgb;
    vec3 colour=dye*COLOR.rgb;
    float relief=.72;
    float rough=.63;
    float spec=.5;
    vec3 bounce=vec3(0.);
    if(deck.z>.999 && -VERTEX.z<48.){
        // Diffuse weathering: high-traffic planks dry first under shelter.
        // A continuous band of side-light off the sea, never a glowing line.
        float grain=dot(dye,vec3(.39,.49,.12));
        float pit=clamp((grain-(OUTPUT_IS_SRGB?.275:.065))*(OUTPUT_IS_SRGB?2.7:6.),-.38,.34);
        float wear=1.-smoothstep(.73,2.63,abs(deck.x)+.271*pit);
        float fade=(1.-smoothstep(22.,48.,-VERTEX.z))*(1.-smoothstep(3.86,4.5,abs(deck.y)));
        float mask=fade*(.25+.75*wear);
        vec3 pigment=wood*dye;
        vec3 chalk=vec3(.28,.46,.62)+vec3(.115,.184,.251)*salinity;
        vec3 pale=pigment*(vec3(1.)+chalk+.15*pit);
        colour=mix(colour,pale,mask);
        rough+=mask*(.067+.074*pit);
        spec-=.079*mask;
        relief-=.125*mask;
        float turn=1.-clamp(dot(NORMAL,VIEW),0.,1.);
        float response=(OUTPUT_IS_SRGB?.023:.003)*salinity;
        bounce=vec3(.79,.93,1.)*response*mask*(.64+turn*turn+.37*pit);
    }
    ALBEDO=colour;
    NORMAL_MAP=grooves;
    NORMAL_MAP_DEPTH=relief;
    ROUGHNESS=rough;
    SPECULAR=spec;
    EMISSION=bounce;
    if(!FRONT_FACING) NORMAL=-NORMAL;
}
