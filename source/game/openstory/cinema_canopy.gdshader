shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Back-lit mulberry paper behind traditional timber glazing. Only the
// fibres glow. The cabinet, pots, ironwork and displays remain opaque PBR.
uniform sampler2D glaze : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
varying vec3 dye;
varying float paper;
void vertex() {
    dye=COLOR.rgb;
    if (OUTPUT_IS_SRGB) dye=1.055*pow(max(COLOR.rgb,vec3(.00313)),vec3(.416667))-.055;
    paper=step(.5,UV.x)*(1.-step(.75,UV.x))*step(.5,UV.y);
}
void fragment() {
    float incidence=1.-smoothstep(.01,.67,abs(dot(VIEW,NORMAL)));
    vec3 stain=texture(glaze,UV,.42*incidence).rgb*dye*vec3(.90,.861,.831);
    vec3 response=texture(orm,UV,.30*incidence).rgb;
    NORMAL_MAP=texture(relief,UV,.29*incidence).rgb;
    NORMAL_MAP_DEPTH=.64-.25*incidence;
    ALBEDO=stain*mix(.63,1.15,response.r);
    ROUGHNESS=clamp(response.g,.39,.87);
    METALLIC=.68*response.b;
    SPECULAR=.4;
    EMISSION=stain*vec3(1.,.855,.69)*(.074+.327*paper);
    if(!FRONT_FACING) NORMAL=-NORMAL;
}
