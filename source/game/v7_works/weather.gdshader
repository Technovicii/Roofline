shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// Station sheet metal. One opaque surface for every mesh. The tilt and
// direction of each pressed face come from the authored metric UV chart.
// RG: tangent-plane micro-slope; B: rolled finish / salt / abrasion.
// UV2: baked roughness & metal fraction (above one = signal strength).
global uniform bool roofline_low_spec;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float saturation = 0.51;
varying vec3 paint;
varying float contact;
varying vec2 surface;
varying vec2 coord;
void vertex() {
    vec3 ink = COLOR.rgb;
    if (OUTPUT_IS_SRGB) {
        ink = max(vec3(0.0), 1.055 * pow(ink, vec3(0.41666667)) - 0.055);
    }
    // Stable even on bobbing courier cases (Y) or after a Z stream rebase.
    // The local UV chart keeps the wear pattern fixed when the case turns.
    vec2 seed=fract(MODEL_MATRIX[3].x * vec2(.1071, .1173));
    coord=UV+seed;
    paint=ink*mix(vec3(.96,.97,1.),vec3(1.05,1.01,.957),seed.y);
    contact=COLOR.a; // local BVH occlusion, independent of hue or sun
    surface=UV2;
}
void fragment() {
    float signal_power=max(surface.y-1.,0.);
    float metal=signal_power>.0 ? .16 : clamp(surface.y,0.,1.);
    float rough=clamp(surface.x,.12,1.);
    float grain=0.;
    float near_work=1.-smoothstep(14.,58.,-VERTEX.z);
    vec2 duv=dFdx(coord), dvv=dFdy(coord);
    if(!roofline_low_spec && near_work>.001 && signal_power==0.) {
        vec3 scratch=textureGrad(weather,coord,duv,dvv).rgb;
        float patina=textureGrad(weather,coord*.169,duv*.169,dvv*.169).b;
        grain=((scratch.b-.5)*.65+(patina-.5)) * near_work;
        NORMAL_MAP=vec3(scratch.rg,1.);
        NORMAL_MAP_DEPTH=(.24 + .61*rough) * near_work;
    } else {
        NORMAL_MAP=vec3(.5,.5,1.);
        NORMAL_MAP_DEPTH=0.;
    }
    float wet=saturation*(.36+near_work*.18);
    AO=clamp(contact,.48,1.);
    ALBEDO=paint*(1.+.38*grain-wet*.066);
    METALLIC=clamp(metal+.093*grain,0.,1.);
    ROUGHNESS=clamp(rough-.16*grain-.142*wet,.14,.94);
    EMISSION=paint*signal_power;
}
