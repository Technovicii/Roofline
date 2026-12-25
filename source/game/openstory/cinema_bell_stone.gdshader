shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Original stone and relief survive. Add physically sized dressed limestone
// over the level courts, erosion on the parapets and damp salt at the base.
// No displaced walkable vertices, transparent overdraw or camera edits.
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D court : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matrix : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D erosion : filter_linear_mipmap, repeat_enable;
uniform sampler2D grey_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grey_nor_gl : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grey_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_nor_gl : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_rough : filter_linear_mipmap, repeat_enable;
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
    float craft=plane*(.595+.251*level)*(1.-.5*far_edge);
    // World-locked pitting and hairline abrasion kept independent from the
    // old district tint. Wear darkens joints before it reaches a level slab.
    vec2 rake_uv=mix(vec2(site.x+site.z,site.y),site.xz,plane);
    vec2 tools_uv=mat2(vec2(.347,.027),vec2(-.027,.347))*rake_uv;
    vec3 stains=texture(matrix,tools_uv,lod).rgb;
    float grit=texture(erosion,tools_uv,lod).r;
    float local=smoothstep(.30,.85,profile.r);
    vec3 chips=mix(vec3(.64,.619,.573),stains,1.-.5*far_edge);
    // Runoff settles in the incised grooves and washed walls, not uniformly.
    float stain=1.-smoothstep(.037,.807,site.y);
    float damp=(1.-smoothstep(.59,.81,silt))*(.28+.43*stain)*(1.-far_edge);
    float wash=mix(1.,clamp(1.14*profile.r+.171*(profile.b-.65)+.211*(silt-.784),.46,1.17),craft);
    vec3 soaked=mix(vec3(1.),vec3(.758,.842,.882),damp);
    vec3 color=mix(paint,lime,clamp(.46*rake+.16*far_edge,0.,.66))*tint*wash*soaked;
    float dust=clamp(.91+1.63*(dot(chips,vec3(.318,.437,.245))-.514)+.34*(grit-.48),.57,1.35);
    ALBEDO=color*(.994+.178*craft)*mix(1.,dust,(.356+.41*plane)*(1.-.604*far_edge))*mix(.814,1.,local);
    ROUGHNESS=clamp(.77+(profile.g-.65)*craft-.171*damp+.289*(grit-.48),.49,.89);
    SPECULAR=.436-.051*far_edge;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    NORMAL_MAP=mix(texture(relief,UV,lod).rgb,texture(aggregate,tools_uv,lod).rgb,.427*(1.-far_edge));
    NORMAL_MAP_DEPTH=.61-.3*far_edge;
    // True-scale scanned stones: retain lime render above the plinth;
    // continuous cobble setts stop at the workshop thresholds.
    float ground=level*plane;
    float brick=(1.-plane)*(1.-smoothstep(3.7,6.1,site.y));
    float approach=1.-smoothstep(19.,47.,-VERTEX.z);
    vec2 chase=vec2(mix(site.x,site.z,step(.707,face.x)),-site.y)/1.05;
    vec2 walk=site.xz*.4;
    if((brick+ground)*approach>.013){
        vec2 surface_uv=mix(chase,walk,ground);
        vec3 colour;
        vec3 impact;
        float r;
        if(ground>.5){
            colour=texture(cobble_diff,surface_uv,lod).rgb*vec3(1.062,1.036,.995);
            impact=texture(cobble_nor_gl,surface_uv,lod).rgb;
            r=texture(cobble_rough,surface_uv,lod).r;
        }else{
            colour=texture(grey_diff,surface_uv,lod).rgb*vec3(1.034,1.115,1.189);
            impact=texture(grey_nor_gl,surface_uv,lod).rgb;
            r=texture(grey_rough,surface_uv,lod).r;
        }
        float coverage=(.724*brick+.83*ground)*approach;
        vec3 patina=colour*soaked*mix(vec3(1.),tint,mix(.57,.283,ground));
        ALBEDO=mix(ALBEDO,patina,coverage);
        ROUGHNESS=mix(ROUGHNESS,clamp(r*.844+.125-.115*damp,.449,.879),coverage);
        NORMAL_MAP=mix(NORMAL_MAP,impact,coverage);
        NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.92,coverage);
        SPECULAR=mix(SPECULAR,.38,coverage);
    }
}
