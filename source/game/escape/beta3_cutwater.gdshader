shader_type spatial;
render_mode cull_back;
// One site palette per plate, one material and one pass per mesh. The
// extrusion seams and folded sheet edges are actual Blender geometry.
// The same concrete scan as the city adds rain deposits and fine scratches.
global uniform bool roofline_low_spec;
uniform sampler2D weather : filter_linear_mipmap,repeat_enable;
varying vec2 plane;
varying vec3 enamel;
varying float signal_power;
varying float sheet;
void vertex() {
    vec3 n=abs(NORMAL);
    plane = n.y>max(n.z,n.x) ? VERTEX.xz : vec2(n.x>n.z ? VERTEX.z:VERTEX.x,VERTEX.y);
    vec3 p=COLOR.rgb;
    if (OUTPUT_IS_SRGB) { p = max(vec3(0.0),1.055*pow(p,vec3(0.41666667))-0.055); }
    // Vary each plate in object coordinates only. Cycling the floating
    // origin every 384 m must never shift a single scratch on a kit.
    float ink=fract(sin(dot(MODEL_MATRIX[3].xy,vec2(17.37,43.12)))*127.19);
    enamel=p*mix(vec3(0.94,0.98,1.02),vec3(1.04,1.00,0.95),ink);
    signal_power=UV.x;
    sheet=clamp((p.r+p.g+p.b)*.47,.0,1.);
}
void fragment() {
    float work=1.-smoothstep(14.,69.,-VERTEX.z);
    float oxidation=0.;
    float scale=1.;
    if (!roofline_low_spec && work>.005) {
        vec2 st=plane*vec2(.46,.083);
        float streak=texture(weather,st).r;
        float tooth=texture(weather,plane*.96).g-.55;
        oxidation=work*smoothstep(.52,.84,streak+tooth*.51);
        scale+=work*.27*tooth-.13*oxidation;
    }
    ALBEDO=enamel*scale;
    ROUGHNESS=.52+.14*sheet+.13*oxidation;
    METALLIC=.35-.13*sheet;
    EMISSION=enamel*signal_power;
}
