shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Seat the existing 8x8 storey atlas behind the new mullions. Curtains,
// varied roughness, sill runoff and small flecks of ageing. No extra lights.
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D candles : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D court : filter_linear_mipmap, repeat_enable;
uniform vec3 lighting=vec3(.872);
varying vec3 site;
varying vec3 tint;
varying vec2 tangent_wall;
void vertex() {
    site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=abs(MODEL_NORMAL_MATRIX*NORMAL);
    tangent_wall=vec2(n.x>.65?site.z:site.x,site.y);
    vec3 dye=1.055*pow(max(COLOR.rgb,vec3(.0031308)),vec3(.41666667))-.055;
    tint=mix(COLOR.rgb,dye,OUTPUT_IS_SRGB?.47:0.);
}
void fragment() {
    vec2 q=UV*8.;
    vec2 f=fract(q);
    vec2 pane=abs(f-.5);
    float r=smoothstep(20.,76.,-VERTEX.z);
    float safe=clamp(fwidth(q.x),.008,.14);
    float glass=(1.-smoothstep(.334-safe,.334+safe,pane.x))*(1.-smoothstep(.25-safe,.25+safe,pane.y));
    float phase=fract(dot(floor(q),vec2(.9345,.4367)));
    float wave=cos((f.x+.02*sin(f.y*9.+phase))*39.);
    float curtain=smoothstep(.166+phase*.181,.309+phase*.17,pane.x)*(1.-r);
    float seam=1.-smoothstep(.01,.064,pane.x);
    float fillet=smoothstep(.1,.279,pane.y);
    float thread=1.-.43*fillet-.22*seam-.37*curtain*(.74+.26*wave);
    vec3 light=texture(candles,UV).rgb;
    vec3 body=texture(pigment,UV).rgb;
    vec3 lime=texture(court,tangent_wall*vec2(.081,.096)).rgb;
    float casing=(1.-smoothstep(.38-safe,.38+safe,pane.x))*(1.-smoothstep(.29-safe,.29+safe,pane.y));
    float grain=texture(court,tangent_wall*.1667+vec2(.32,.457),.17).r;
    float header=1.-.29*smoothstep(.326,.428,pane.y);
    float base=1.-.21*(1.-smoothstep(.12,1.67,site.y));
    vec3 wash=tint*clamp(.738+.219*grain+.174*(lime.g-.861),.52,.968)*header*base;
    vec3 dry=mix(wash,body*tint*(.841+.152*lime.r),mix(casing,1.,r));
    vec3 sky=vec3(.232,.318,.347)*(.521+.437*(1.-f.y));
    vec3 wet=mix(dry,sky,.416+.12*phase);
    ALBEDO=mix(dry,wet*thread,glass*(1.-.51*r));
    // Individual paper bays read as occupied rooms only on the sheltered
    // side. Parallax of the inner jamb derives from view, not from time.
    vec3 ray=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
    float shift=mix(ray.x,ray.z,step(abs(ray.z),abs(ray.x)));
    float room=fract(dot(floor(tangent_wall*vec2(.33,.308)+.04),vec2(.757,.63)));
    float slat=.63+.37*smoothstep(.017,.098,abs(fract((f.x-.144*shift)*5.)-.5));
    float inside=(1.-smoothstep(.16,.34,abs(f.x-.5+.132*shift)))*(1.-smoothstep(.13,.25,pane.y));
    vec3 paper=vec3(.453,.295,.162)*glass*inside*slat*thread*smoothstep(.48,.96,room);
    EMISSION=light*lighting*mix(1.,thread,.71*(1.-r))+paper*(1.-.481*r);
    ROUGHNESS=mix(.727,.286+.078*lime.g,glass);
    METALLIC=.023+.063*glass;
    SPECULAR=.406;
    if (!FRONT_FACING) NORMAL=-NORMAL;
}
