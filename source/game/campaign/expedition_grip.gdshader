shader_type spatial;
// Weatherproof modules: use the real width of each rotated/ramped piece,
// so the pressed tread and bolt scale remain constant around the course.
// One UV projection for the running surface replaces full triplanar maps.
global uniform bool roofline_low_spec;
uniform bool ice;
uniform sampler2D mottling : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D brushed : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec2 ground;
varying vec2 across;
varying float width;
varying float face;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	width=length(MODEL_MATRIX[0].xyz);
	across=VERTEX.xz*vec2(width,length(MODEL_MATRIX[2].xyz));
	face=step(.7,NORMAL.y);
}
float trim(float x,float limit,float aa){
	return 1.-smoothstep(max(.0,limit-aa),limit+aa,x);
}
void fragment(){
	float grain=texture(mottling,ground*.19).g;
	float flecks=texture(mottling,across*vec2(.89,.52)).r;
	float salt=.7*grain+.3*flecks;
	float edge=width*.5-abs(across.x);
	vec2 fw=max(fwidth(across),vec2(.0001));
	float clear=1.-smoothstep(.024,.091,max(fw.x,fw.y));
	float rim=trim(edge,.335,fw.x);
	float wear=1.-smoothstep(.065,.46,abs(abs(across.x)-.39)+.12*salt);
	vec3 c=ice ? vec3(.238,.327,.401) : vec3(.245,.305,.323);
	c*=.66+.61*salt+.125*wear;
	c*=1.-.28*rim+.14*trim(abs(edge-.331),.014,fw.x);
	float dampness=smoothstep(.34,.63,salt);
	float rough=.54-.32*dampness;
	float metal=.33;
	if(!roofline_low_spec){
		// Knurling on the maintenance strips and countersunk bolts.
		vec2 crosshatch=vec2(across.x+across.y,across.x-across.y);
		vec2 cell=abs(fract(crosshatch*8.)-.5);
		float knurl=trim(min(cell.x,cell.y),.08,max(fw.x,fw.y)*7.);
		float head=length(vec2(edge-.254,fract(across.y)-.5));
		c*=1.+clear*(.18*knurl*rim-.50*trim(head,.041,fw.y)+.95*trim(head,.024,fw.y));
		vec3 n=texture(brushed,ground*.28).rgb;
		NORMAL_MAP=n;
		NORMAL_MAP_DEPTH=.36-.25*dampness;
	}
	if(ice){
		// Windblown frost collects at the rail and misses the wear tracks.
		float bank=1.-smoothstep(.06,.66,edge+(.47-salt)*1.6);
		float powder=smoothstep(.58,.87,salt+.11*flecks-.14*wear);
		float snow=clamp(.85*bank+.72*powder,.0,.93);
		c=mix(c,vec3(.72,.83,.96)*(.72+.38*flecks),snow);
		rough=.42+.42*snow;
		metal=.29-.21*snow;
	}else{
		// Salt-white tide stain under the edge seals and rain-darkened plates.
		c=mix(c,c*vec3(.68,.78,.86),dampness);
		c+=vec3(.065,.057,.044)*trim(abs(edge-.288),.045,fw.x)*salt;
	}
	ALBEDO=mix(vec3(.18,.235,.26),c,face);
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=ice?vec3(.038,.064,.095):vec3(.017,.03,.036);
}
