shader_type spatial;
uniform sampler2D foam_map : source_color, repeat_enable, filter_linear_mipmap;
uniform bool cascade;
varying vec3 p;
varying float height;
void vertex() {
	height = VERTEX.y+.5;
	if (cascade) {
		float f = .96+.06*sin(6.*TIME+MODEL_MATRIX[3].z*2.+height*12.);
		VERTEX.xz *= f;
	}
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 uv = cascade ? vec2(p.x+p.z,p.y) : p.xz;
	vec2 pace = cascade ? vec2(.015,.266) : vec2(.008,-.049);
	vec2 flow = uv * (cascade ? vec2(.79,.063) : vec2(.045,.078));
	float a = texture(foam_map,flow+TIME*pace).g;
	float b = texture(foam_map,flow*vec2(2.87,.71)+TIME*pace*1.35).g;
	float c = texture(foam_map,flow*vec2(1.57,.86)+TIME*pace*1.15).g;
	float l = .6*a + .26*b + .14*c;
	float light = smoothstep(.123,.441,l);
	float grazing = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 base;
	if(cascade){
		float edge = grazing*.63 + (1.-height)*.53;
		base = mix(vec3(.047,.153,.185),vec3(.41,.69,.72),clamp(light+.56*edge,.0,1.));
		EMISSION=base*.51+vec3(.11,.19,.20)*light;
	} else {
		base = mix(vec3(.013,.081,.10),vec3(.103,.258,.30),light);
		float shimmer=smoothstep(.1,.81,cos(p.x*.655+1.2*a)+b-.4)*l;
		EMISSION=vec3(.059,.129,.151)*(.36+shimmer+grazing+light*.63);
	}
	ALBEDO=base;
	ROUGHNESS=.155+.45*light;
	METALLIC=.15;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(a-.35,.0,c-.35,0.)).xyz*.37);
}
