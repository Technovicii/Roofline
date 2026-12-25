shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
// Field coordinates are in metres. UV maps the adaptive triangulation back
// to the dense USGS normal, directional visibility and sky-access channels.
// No camera-fixed backdrop and no dependency on a screen or depth texture.
uniform sampler2D basalt : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D contour : filter_linear_mipmap,repeat_enable;
uniform vec3 key;
uniform vec3 star;
uniform vec3 haze;
uniform int region;
uniform bool economy;
uniform bool film_stock=false;
uniform float response=0.;
varying vec3 field;
varying vec3 unit_normal;
varying float r;
varying float horizon;
varying float focus;
void vertex(){
    field=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    unit_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    r=distance(CAMERA_POSITION_WORLD,field);
    horizon=length(field.xz);
    vec2 gaze=normalize(field.xz-CAMERA_POSITION_WORLD.xz);
    focus=max(0.,dot(gaze,normalize(star.xz)));
}
void fragment(){
    float night=region==2?1.:0.;
    float coast=region==1?1.:0.;
    float direct=focus*focus*focus*focus;
    float foreground=1.-smoothstep(600.,854.,horizon);
    float far_layer=smoothstep(820.,1060.,horizon);
    float valley=1.-smoothstep(5.,126.,field.y);
    float deep=smoothstep(248.,1235.,r);
    vec3 n=normalize(unit_normal);
    float ember=0.;
    vec3 paint;
    if(UV.x<1.12){
        float crest=.46;
        float occlusion=1.;
        float grain=.51;
        if(!economy){
            vec4 dim=texture(contour,UV);
            vec2 xz=dim.xy*2.-1.;
            vec3 high=vec3(xz.x,sqrt(max(.005,1.-dot(xz,xz))),xz.y);
            n=normalize(mix(n,high,.82));
            crest=dim.z;
            occlusion=dim.w;
            vec3 stone=field*.0143;
            vec2 A=vec2(stone.x+.28*stone.z,stone.y*.9+.14*stone.z);
            vec2 B=vec2(stone.z-.17*stone.x,stone.y*1.13-.2*stone.x);
            vec3 g=mix(texture(basalt,A).rgb,texture(basalt,B).rgb,smoothstep(.07,.72,abs(n.x)));
            if(film_stock){
                // Mirror the scanned cliff's erosion at broad and fine scales.
                // Deposit snow in fissures; leave exposed blades of blue rock.
                vec2 face=n.x*n.x>n.z*n.z?B:A;
                vec3 chip=texture(basalt,face*2.39+.096*n.yz).rgb;
                g=g*.54+chip*.46;
                n=normalize(n+vec3(.39,.72,-.51)*(chip.g-.47));
            }
            grain=dot(g,vec3(.24,.65,.11));
        }
        float tree_line=region==0?243.:(region==1?261.:219.);
        float elevation=field.y+98.*(grain-.40);
        float earth=smoothstep(.28,.91,n.y);
        float pine=earth*(1.-smoothstep(tree_line-67.,tree_line+12.,elevation));
        float snow=smoothstep(tree_line-14.,tree_line+90.,elevation+72.*(n.y-.47));
        float ice=snow*(.03+.97*smoothstep(.19,.88,n.y+.38*(grain-.49)));
        float key_ratio=max(0.,dot(star,n));
        float glare=(.35+.65*crest)*key_ratio;
        vec3 stone=mix(vec3(.242,.265,.302),vec3(.414,.411,.382),earth);
        vec3 green=mix(vec3(.111,.181,.155),vec3(.255,.293,.159),grain);
        vec3 chalk=mix(stone,green,pine);
        chalk*=mix(vec3(.68,.76,.86),vec3(1.4,1.23,1.),grain);
        // Snow gathers in the sloping basins, not a white bevel
        // along the entire ridge silhouette. No snow at the copper bay.
        ice*=region==0?.73:(region==1?0.:.61);
        chalk=mix(chalk,vec3(.77,.821,.873),ice);
        vec3 return_light=mix(vec3(.42,.60,.73),vec3(.654,.78,.911),n.y);
        vec3 direct_light=key*glare*(1.07+.22*coast);
        vec3 sunlit=chalk*(return_light+direct_light);
        vec3 moonlit=chalk*(vec3(.192,.274,.434)+glare*vec3(.377,.421,.56));
        paint=mix(sunlit,moonlit,night)*(.74+.26*occlusion);
        // Atmospheric line through the lower banks on either side of the pass.
        paint+=vec3(.032,.039,.058)*smoothstep(55.,255.,field.y);
    }else{
        float kind=floor((UV.x-1.2)*10.);
        float lit=max(0.,dot(n,star));
        if(kind<.5){
            paint=mix(vec3(.28,.261,.225),vec3(.63,.565,.481),UV.y);
            vec2 plane=vec2(field.x+.51*field.z,field.y)*vec2(.299,.317);
            float coverage=1.-smoothstep(.21,.6,max(fwidth(plane).x,fwidth(plane).y));
            vec2 d=abs(fract(plane)-.5);
            paint*=mix(.79,1.-.48*(1.-smoothstep(.15,.32,max(d.x,d.y))),coverage);
        }else if(kind<1.5){
            paint=mix(vec3(.10,.16,.204),vec3(.25,.265,.265),UV.y);
        }else if(kind<2.5){
            float threshold=clamp(.445+.00061*field.x+.0026*field.y,.031,.812);
            ember=smoothstep(threshold,threshold+.148,response)*(.70+.30*UV.y);
            paint=vec3(.168,.219,.297);
        }else{
            paint=mix(vec3(.046,.105,.11),vec3(.18,.295,.207),UV.y);
        }
        paint*=mix(vec3(.74,.805,.869)+.42*lit*key,vec3(.34,.47,.68)+.2*lit,night);
    }
    // A cool undercloud in the shade, a softer ray through the port outlet.
    float thick=.249+.252*deep+.147*far_layer+.138*valley-.032*foreground;
    if(region==0){
        // The middle escarpment now extends to 425 m. Maintain aerial
        // ordering at its far edge even from the west / south viewpoints.
        float low=1.-smoothstep(35.,200.,field.y);
        thick=.432+.204*deep+.104*far_layer+.139*low+.048*direct;
        thick-=.145*(1.-smoothstep(235.,491.,r));
    }
    if(film_stock)thick+=.025*valley-.028*foreground;
    vec3 air=mix(haze,vec3(.605,.738,.839),.55);
    air=mix(air,vec3(.765,.665,.675),coast*.614);
    air=mix(air,vec3(.362,.421,.597),night);
    vec3 warmth=mix(vec3(.249,.148,-.002),vec3(.292,.096,.029),coast);
    air+=warmth*direct*(1.-night)*(.64+.32*valley);
    air+=night*vec3(.13,.036,.077)*valley;
    if(region==0){
        float silver=smoothstep(.51,.96,direct);
        air+=vec3(.068,.043,.016)*silver;
        paint=mix(paint,paint*vec3(.91,.934,.982),far_layer);
    }
    if(region==1) {
        // Distinct mauve promontories under copper clouds; less direct
        // scatter away from the sea channel behind the bridge.
        air=mix(vec3(.48,.382,.442),vec3(.91,.597,.413),direct);
        thick=.32+.29*deep+.05*far_layer+.138*valley;
    }
    if(region==2) {
        air=mix(vec3(.309,.355,.555),vec3(.46,.352,.54),direct*.54);
        thick=.32+.217*deep+.088*far_layer+.122*valley;
    }
    vec3 result=mix(paint,air,clamp(thick,.11,.839));
    result+=vec3(.98,.618,.296)*ember*(.43+.51*night);
    ALBEDO=result;
}
