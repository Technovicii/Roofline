shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Metres, independent of roof size. Each cap still uses exactly one box.
// The two tiny weather-field reads replace 8–12 sin hashes per pixel.
uniform sampler2D scan_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D scan_rgh : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D scan_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rain_map : filter_linear_mipmap, repeat_enable;
uniform float scanned = 0.;
uniform bool felt = false;
uniform float saturation = .51;
uniform bool falling_rain = false;

varying vec2 paving;
varying vec2 centred;
varying flat vec2 half_span;
varying flat float horizontal;

// Seed the droplet position per cell, not per fragment or frame.
vec3 droplet(vec2 tile){
	vec3 h=fract(tile.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.xxy+h.yzz)*h.zyx);
}

void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	half_span=.5*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	centred=VERTEX.xz*2.*half_span;
	horizontal=step(.9,NORMAL.y);
	// Project the 24 cm vertical cut too, instead of smearing its last row.
	paving=abs(NORMAL.y)>.5 ? w.xz : vec2(abs(NORMAL.x)>.5 ? w.z : w.x,-w.y);
}

void fragment(){
	vec2 p=paving;
	vec2 uv=p*(felt ? .40 : .335);
	vec3 stone=texture(scan_col,uv).rgb;
	float grit=texture(scan_rgh,uv).r;
	vec3 normal_t=texture(scan_nor,uv).rgb;
	float grain=dot(stone,vec3(.25,.55,.2))-(felt ? .51 : .43);
	float macro=texture(rain_map,p*.0197).r;
	float breakup=texture(rain_map,vec2(p.y,-p.x)*.086+vec2(.08,.31)).r;
	float field=.73*macro+.27*breakup+grain*.16;
	float z=-VERTEX.z;
	float detail=1.-smoothstep(12.,29.,z);
	vec2 px=fwidth(p);
	float aa=clamp(max(px.x,px.y)*.5,.0006,.072);
	vec2 lip=max(half_span-abs(centred),vec2(0.));
	float rim=min(lip.x,lip.y);
	float wet_edge=.085*(1.-smoothstep(0.,.73,rim));
	float pool=field+(saturation-.5)*.35+wet_edge;
	float damp=smoothstep(.27,.59,pool)*horizontal;
	float water=smoothstep(.536,.617,pool)*horizontal;
	vec3 tint=clamp(stone*(felt ? 3.25 : 2.66)+(felt ? -.08 : .43),vec3(.49),vec3(2.04));
	vec3 pigment=COLOR.rgb*mix(vec3(1.),tint,scanned*.81);
	pigment*=.93+.22*breakup-.23*damp-.075*water;
	float rough=mix(.84,.43,damp)*mix(1.,.78+.33*grit,scanned);
	rough=mix(rough,.195+.085*breakup,water);
	float metal=.022+.10*water;
	float normal_weight=mix(.69,.12,water)*scanned;

	// Felt lap seams run with the roll. Poured slabs have staggered joints.
	// Keep derivatives outside of distance-dependent branches on GLES.
	vec2 span=felt ? vec2(5.3,1.09) : vec2(2.65,1.35);
	vec2 tile=p/span;
	tile.x+=.5*mod(floor(tile.y),2.);
	vec2 joint=(fract(tile+.5)-.5)*span;
	if(detail>0. && horizontal>.5){
		vec2 j=abs(joint);
		float seam=min(j.x,j.y);
		float seam_w=felt ? .012 : .008;
		float cover=1.-smoothstep(seam_w-aa,seam_w+.005+aa,seam);
		float border=1.-smoothstep(.014,.048+aa,seam);
		float clear=detail*(1.-smoothstep(.010,.035,aa))*(1.-.64*water);
		pigment*=1.-(.29*cover+.09*border)*clear;
		// Tiny chamfer: one light-facing lip on either side of a recessed joint.
		vec2 slope=sign(joint)*(vec2(1.)-smoothstep(vec2(.005),vec2(.024+aa),j));
		normal_t.xy+=vec2(slope.x,-slope.y)*.073*clear;
		float fillet=1.-smoothstep(.0,.22,rim);
		float curb=1.-smoothstep(.008,.022+aa,abs(rim-.19));
		float corner=1.-smoothstep(3.05,3.75,max(lip.x,lip.y));
		// Bitumen upstand, grime along the fold and dark runoff at parapet bases.
		float base=corner*(1.-smoothstep(.30,.60+breakup*.27,rim));
		pigment*=1.-detail*(.24*fillet+.21*curb+.31*base);
		// Flush rainwater strainers with recessed grid and a tarnished flange.
		vec2 drain=lip-vec2(.86,.73);
		float edge=max(abs(drain.x)-.19,abs(drain.y)-.143);
		float ring=1.-smoothstep(-aa,.003+aa,edge);
		float slots=1.-smoothstep(.007-aa,.009+aa,abs(fract(drain.x*27.+.5)-.5)/27.);
		float grid=slots*smoothstep(.007,.017+aa,abs(drain.y))*(1.-smoothstep(-.034-aa,-.026+aa,edge));
		float dark=1.-smoothstep(-.012-aa,-.008+aa,edge);
		vec3 brass=vec3(.36,.36,.32)*(.9+grain*.55-.7*grid-.25*dark);
		pigment=mix(pigment,brass,ring*detail);
		metal=mix(metal,.54,ring*detail);
		rough=mix(rough,.43,ring*detail);
		if (falling_rain && water>.08) {
			vec2 coord=p*1.72;
			vec3 seed=droplet(floor(coord));
			vec2 offset=fract(coord)-(.24+.52*seed.xy);
			float radius=length(offset);
			float age=fract(TIME*1.43+seed.z);
			float wave=radius-age*.29;
			float crest=(1.-smoothstep(.0,.024+aa,abs(wave)))*(1.-age)*detail*water*(1.-smoothstep(.013,.036,aa));
			normal_t.xy+=offset*(.27*crest/max(.015,radius));
			normal_weight+=.65*crest;
			rough+=crest*.115;
		}
	}
	if(horizontal<.5){
		pigment*=.73+.23*breakup;
		rough=.79;
	}
	ALBEDO=pigment;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.61+.13*water;
	NORMAL_MAP=normal_t;
	NORMAL_MAP_DEPTH=normal_weight;
}
