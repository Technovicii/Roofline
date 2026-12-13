shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D aggregate : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rain_map : filter_linear_mipmap, repeat_enable;
uniform float wetness = .51;
uniform bool economy = false;
varying vec2 plane;
varying flat float kind;
varying flat vec3 pigment;
varying flat float upward;
varying float altitude;
varying flat float pivot_hash;

void vertex() {
    // The .blend stores swatches as scene-linear colors, while the existing
    // compatibility project uses sRGB albedo. No per-instance texture binds.
    kind = floor(UV.x * 8.0);
    vec3 raw = COLOR.rgb;
    pigment = OUTPUT_IS_SRGB ? sqrt(max(raw,vec3(.002))) : raw;
    if (kind==6.) {
        vec3 coat=INSTANCE_CUSTOM.rgb;
        pigment = (OUTPUT_IS_SRGB ? coat : coat*coat) * clamp(UV.y,.55,1.);
    }
    pivot_hash = fract(dot(MODEL_MATRIX[3].xz,vec2(.391,.2177)));
    if (kind==8.) {
        // Low-speed shaded rotor below the fixed safety mesh.
        float a = TIME * (1.8 + .76*pivot_hash) + 6.28 * pivot_hash;
        float c=cos(a), s=sin(a);
        mat2 turn=mat2(vec2(c,s),vec2(-s,c));
        VERTEX.xz=turn*(VERTEX.xz-vec2(-.278,.018))+vec2(-.278,.018);
        NORMAL.xz=turn*NORMAL.xz;
    }
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    upward=max(0.,NORMAL.y);
    altitude=VERTEX.y;
    plane=abs(NORMAL.y)>.6 ? p.xz : (abs(NORMAL.x)>.67 ? p.zy : p.xy);
}

void fragment() {
    bool alloy=kind==1.0 || kind==8.;
    bool lamp=kind==4. || kind==5.;
    bool glass=kind==3.;
    bool mineral=kind==7.;
    float rough=alloy?.39:(glass?.18:(mineral?.82:(kind==0.?.73:.51)));
    float metallic=alloy?.64:(glass?.53:(mineral?.02:(kind==0.?.08:.24)));
    vec3 base=pigment;
    // Filter fine roughness before it reaches subpixel scale.
    vec2 pix=fwidth(plane);
    float near=(1.-smoothstep(9.,48.,-VERTEX.z));
    float mip=clamp(log2(max(1.,max(pix.x,pix.y)*642.)),0.,7.);
    if (!economy && !lamp && near>.001) {
        float grain=textureLod(aggregate,plane*.70,mip).g-.43;
        vec2 field=upward>0.5 ? plane*.13 : plane*vec2(.68,.084);
        float runoff=textureLod(rain_map,field+vec2(pivot_hash,.0),max(0.,mip-3.5)).r;
        float rise=(1.-smoothstep(.0,.24+.127*runoff,altitude))*(1.-upward);
        float stains=smoothstep(.38,.76,runoff+.32*grain);
        float gloss=wetness*(.3+.65*runoff)*upward;
        float tarnish=.11*rise+.052*stains;
        base=mix(base,base*(1.+grain*(mineral?.74:.39)-tarnish),near);
        float erosion=smoothstep(.62,.91,runoff+1.6*grain)*rise;
        base=mix(base,vec3(.37,.214,.116),erosion*near*.37);
        rough=clamp(rough+near*(.18*grain+.13*rise-.245*gloss),.13,.91);
    }
    ALBEDO=base;
    ROUGHNESS=rough;
    METALLIC=metallic;
    float pulse = kind==5. ? (.18+1.97*smoothstep(.81,.96,sin(TIME*3.14+pivot_hash*5.))) : 0.;
    EMISSION=base*(kind==4. ? 1.12 : pulse);
}
