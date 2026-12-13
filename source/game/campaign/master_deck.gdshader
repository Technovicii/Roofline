shader_type spatial;
// Flush seams, a worn central line and edge-pressed grips in metre space.
// The three materials have different panel layouts; the amber/silver edge
// language is applied to geometry so it is legible even without this detail.
global uniform bool roofline_low_spec;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D embossed : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int district;
varying vec2 local;
varying float breadth;
varying float top;
varying vec3 wp;
void vertex(){
	breadth=length(MODEL_MATRIX[0].xyz);
	local=VERTEX.xz*vec2(breadth,length(MODEL_MATRIX[2].xyz));
	top=step(.75,NORMAL.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float line(float v,float w,float aa){
	return 1.-smoothstep(max(0.,w-.45*aa),w+.72*aa,abs(v));
}
float seam(float v,float w){
	float aa=max(.0001,fwidth(v));
	return line(fract(v+.5)-.5,w,aa)*(1.-smoothstep(.15,.47,aa));
}
void fragment(){
	vec2 p=local;
	vec2 deriv=max(fwidth(p),vec2(.0001));
	float edge=breadth*.5-abs(p.x);
	float noise=texture(grain,wp.xz*.21).r;
	float rough=texture(grain,p*vec2(.41,.67)).g;
	float wear=smoothstep(.12,.83,noise+.24*rough);
	float tracks=1.-smoothstep(.03,.54,abs(abs(p.x)-.32)+noise*.11);
	vec3 paint=vec3(.342,.363,.351);
	float sheen=.49;
	float metal=.30;
	float board=0.;
	float joint=0.;
	if(district==0){
		// Segmented ceramic panels. Fine grid, broad sand scours.
		float grid=max(seam(p.x/1.18,.006),seam(p.y/1.93,.004));
		paint=mix(vec3(.31,.368,.397),vec3(.539,.478,.362),wear);
		paint*=1.-grid*.43;
		paint+=vec3(.039,.022,.008)*line(edge-.38,.042,deriv.x);
		board=seam(p.y*.51,.005);
		joint=length(vec2(abs(edge-.25),(fract(p.y*.51)-.5)*1.78));
	}else if(district==1){
		// Slate and thin copper battening, with staggered rectangular joints.
		float col=floor(p.x*2.33);
		float tile=p.y*1.38+mod(col,2.)*.5;
		float stagger=max(seam(p.x*2.33,.012),seam(tile,.018));
		float delta=fract((floor(tile)*.387+col*.279)*37.28);
		paint=mix(vec3(.153,.191,.246),vec3(.231,.302,.307),delta);
		paint*=1.-.49*stagger;
		paint+=vec3(.16,.073,.021)*line(edge-.25,.029,deriv.x);
		sheen=.54;
		metal=.08;
		board=seam(p.y*.46,.005);
		joint=length(vec2(abs(edge-.16),fract(p.y*.94)-.5));
	}else{
		// Rain on blue steel, with bands of perforated drainage.
		vec2 perforations=fract(p*7.25)-.5;
		float visible=1.-smoothstep(.012,.072,max(deriv.x,deriv.y));
		float holes=1.-smoothstep(.12,.22,length(perforations));
		paint=mix(vec3(.082,.143,.214),vec3(.205,.314,.382),wear);
		paint*=1.-.57*holes*visible*line(edge-.32,.146,deriv.x);
		board=seam(p.y*.74,.007);
		joint=length(vec2(abs(edge-.49),(fract(p.y*1.48)-.5)*.64));
		sheen=.39-.18*smoothstep(.36,.63,noise);
		metal=.44;
	}
	float aa=max(deriv.x,deriv.y);
	float stud=line(joint,.039,aa)-.7*line(joint,.025,aa);
	float grit=.758+.43*rough+.19*tracks;
	paint*=grit*(1.-.44*board-.61*stud*(1.-smoothstep(.023,.084,aa)));
	if(!roofline_low_spec){
		vec3 bump=texture(embossed,wp.xz*.32).rgb;
		NORMAL_MAP=bump;
		NORMAL_MAP_DEPTH=.21+.23*tracks;
	}
	ALBEDO=mix(vec3(.108,.127,.151),paint,top);
	ROUGHNESS=clamp(sheen+.21*(.46-rough),.13,.89);
	METALLIC=metal;
	EMISSION=district==2 ? vec3(.026,.043,.074) : vec3(.023,.026,.034);
}
