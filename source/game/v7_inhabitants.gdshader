shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Shared by the market, harbour and station. Vertex RGB = baked contact and
// dyed linear albedo. A = 1/16 through 8/16, with no blended passes.
uniform sampler2D weave : repeat_enable, filter_linear_mipmap;
uniform vec3 resident_sun = vec3(0.,1.,0.);
uniform vec3 resident_plaster = vec3(1.);
uniform float resident_return = 0.;
uniform float resident_ocular = 1.;
varying float room_return;
varying vec3 cut;
varying flat int finish;
void vertex() {
    cut = VERTEX;
    vec3 world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    float clear_sky = .62 + .38 * smoothstep(-.86,.68,world_normal.y);
    float away = 1. - smoothstep(-.31,.55,dot(world_normal,resident_sun));
    room_return = clear_sky * (.34 + .66 * away);
    finish = int(COLOR.a * 16.0 + .5);
}

void fragment() {
    vec3 dye = COLOR.rgb;
    // Preserve the dockworkers' terracotta and the elderly conductor's
    // complexion under both diffuse overcast and the high warm market sun.
    float response = finish == 2 ? .756 : (finish == 3 ? .61 : (finish == 4 ? .83 : .665));
    if (OUTPUT_IS_SRGB) { dye = pow(max(dye, vec3(0.)), vec3(response)); }
    vec2 grain = cut.xy + cut.zz * vec2(.42,-.78);
    vec3 swatch = texture(weave,grain*2.36).rgb;
    float patina = swatch.b - .5;
    float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.,1.),3.);
    vec3 sky = VIEW_MATRIX[1].xyz;
    float lightward = smoothstep(-.15,.86,dot(reflect(-VIEW,NORMAL),sky));
    float satin = 0.;
    float tooth = .185;
    float rough = .78-.32*patina;
    float stain = .49;
    float gloss = .33;
    vec3 glow = vec3(0.);
    // A little sky in the upper parts of the folds. Warm, indirect flesh
    // response; no additive light over the whole person or second outline.
    if (finish == 2) {
        rough=.687-.086*lightward;
        stain=.128;
        dye *= vec3(.966,.935,.926);
        tooth=.071;
        gloss=.245;
        glow=dye*vec3(.036,.022,.017) + vec3(.027,.012,.008)*edge;
    } else if (finish == 3) {
        float scalp = 67. * (cut.x + .23*cut.y + cut.z*.57);
        float comb = (1.-smoothstep(.16,.85,fwidth(scalp)))*cos(scalp*6.2832);
        dye *= .97 + .089*comb;
        stain=.27;
        rough=.623-.084*lightward;
        glow = dye*.087 + vec3(.036,.039,.046)*lightward + vec3(.033,.021,.017)*edge;
        gloss=.188;
        tooth=.058;
    } else if (finish == 4) {
        rough=.275;
        gloss=.53;
        tooth=0.;stain=0.;
        glow=vec3(.035,.046,.053)*lightward;
    } else if (finish == 5) {
        rough=.584;
        tooth=.06;
        stain=.15;
        gloss=.325;
    } else if (finish == 6) {
        satin=.61;
        rough=.38-.21*patina;
        tooth=.043;
        stain=.16;
        glow=dye * (.04+.195*lightward);
        gloss=.47;
    } else if (finish == 7) {
        rough=.57-.45*patina;
        stain=.42;
        tooth=.12;
    } else {
        glow=(dye*.059+vec3(.024,.046,.056))*edge;
        if (finish == 8) rough -= .15;
    }
    // Construct a tangent pair from the world vertical for originally
    // unwrapped-free garments. Avoid a singularity on top of the head.
    vec3 across = cross(NORMAL,sky);
    float axis = length(across);
    vec3 tangent = across/max(.001,axis);
    vec3 rake = tangent * (swatch.r-.5) + cross(tangent,NORMAL)*(swatch.g-.5);
    NORMAL = normalize(NORMAL + tooth*rake*smoothstep(.0,.29,axis));
    ALBEDO = dye * (1.+patina*stain);
    ROUGHNESS = clamp(rough,.19,.91);
    METALLIC = satin;
    SPECULAR = gloss;
    float light_back = resident_return * (.74 + .26 * resident_ocular);
    float pupil_soft = mix(.38,1.,resident_ocular);
    vec3 room_glow = resident_plaster * (dye * (.19 + 1.15 * room_return) * light_back * pupil_soft
                       + light_back * resident_ocular * edge * vec3(.026,.037,.046));
    // Retain the original room return without doubling new local material emission.
    glow = max(glow,room_glow);
    EMISSION = OUTPUT_IS_SRGB ? glow : glow*glow;
}
