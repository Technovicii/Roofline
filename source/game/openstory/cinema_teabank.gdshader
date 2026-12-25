shader_type spatial;
render_mode cull_disabled, fog_disabled, diffuse_burley, specular_schlick_ggx;
uniform bool rock;
uniform bool leaf;
uniform bool eco;
uniform sampler2D grit : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D basalt : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D glaze : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D porosity : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 dye;
varying float veil;
varying vec3 haze;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    dye=OUTPUT_IS_SRGB ? 1.055*pow(max(COLOR.rgb,vec3(.0031308)),vec3(.41667))-.055:COLOR.rgb;
    vec3 v=p-CAMERA_POSITION_WORLD;
    float r=length(v);
    float foot=1.-smoothstep(-8.,65.,p.y);
    float sun=pow(clamp(dot(normalize(v),vec3(.49,.473,-.729)),0.,1.),4.);
    veil=.042+.70*smoothstep(0.,630.,r)+(.144+.096*sun)*foot;
    haze=mix(vec3(.526,.677,.741),vec3(.952,.819,.582),sun*(.28+.64*foot));
}
void fragment(){
    vec3 albedo=dye;
    vec3 orm=vec3(.91,.71,0.);
    vec3 detail=vec3(.5,.5,1.);
    if(!FRONT_FACING)NORMAL=-NORMAL;
    if(rock){
        vec3 stone=texture(grit,UV).rgb;
        float h=dot(stone,vec3(.21,.65,.14));
        float streak=texture(grit,vec2(p.x*.006+p.z*.003,p.y*.009)).g;
        albedo*=.50+.94*h+.27*streak;
        detail=texture(basalt,UV).rgb;
        orm.g=.64+.11*h;
    }else{
        albedo*=texture(glaze,UV,.21).rgb;
        orm=texture(porosity,UV,.25).rgb;
        detail=texture(relief,UV,.26).rgb;
    }
    float sunlight=pow(max(dot(normalize(p-CAMERA_POSITION_WORLD),vec3(.493,.43,-.751)),0.),3.);
    float lamplight=(dye.r>.80 && dye.g>.47 && dye.g<.738 && dye.b<.425)?1.:0.;
    float glow=rock?.091:.071;
    ALBEDO=albedo*(1.-veil)*(rock?1.31:1.21);
    ROUGHNESS=rock?orm.g:max(.55,orm.g);
    METALLIC=orm.b;
    AO=orm.r;
    SPECULAR=rock?.078:.142;
    EMISSION=haze*veil+albedo*(glow+lamplight*.72)*(1.-veil);
    NORMAL_MAP=detail;
    NORMAL_MAP_DEPTH=eco?0.:(rock?.51:.42);
}
