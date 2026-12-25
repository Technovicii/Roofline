shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Service enamel and visor in one opaque draw. Signal strips use a separate
// mesh driven directly by the original alarm's warm / cold material.
varying vec3 part;
varying flat int coat;
void vertex() {
    part=VERTEX;
    coat=int(COLOR.a*8.+.5);
}
void fragment() {
    vec3 base=COLOR.rgb;
    if(OUTPUT_IS_SRGB) base=pow(max(base,vec3(0.)),vec3(.533));
    float rim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
    float sky=dot(reflect(-VIEW,NORMAL),VIEW_MATRIX[1].xyz);
    float stripe=part.x*276.+part.y*17.+part.z*44.;
    float marks=cos(6.283*stripe)*(1.-smoothstep(.15,1.,fwidth(stripe)));
    float scuff=sin(part.y*68.+part.x*15.+2.*cos(13.*part.x-41.*part.z))*sin(part.z*24.+18.*part.x);
    float clear=clamp(.032*scuff+.062*marks,-.046,.065);
    vec3 shine=vec3(0.);
    float metal=.16;
    float finish=.45;
    if(coat==2 || coat==5) {
        metal=coat==5?.71:.66;
        finish=coat==5?.36:.42;
        shine=base*(.024+.18*smoothstep(-.03,.77,sky));
    } else if(coat==3) {
        metal=.52;
        finish=.226;
        shine=vec3(.073,.134,.157)*smoothstep(-.09,.74,sky)+vec3(.054,.032,.017)*exp(-abs(sky)*18.);
    } else if(coat==4) {
        finish=.78;
        metal=.07;
    } else {
        shine=vec3(.067,.074,.072)*rim;
    }
    ALBEDO=base*(1.+.48*clear);
    ROUGHNESS=finish+clear;
    METALLIC=metal;
    EMISSION=OUTPUT_IS_SRGB ? shine : shine*shine;
}
