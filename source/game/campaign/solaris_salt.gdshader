shader_type spatial;
global uniform bool roofline_low_spec;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=wp.xz;
	float low=texture(grain,p*.0073).r;
	float grainy=texture(grain,p*vec2(.047,.065)).r;
	float sand=smoothstep(.19,.49,low+.28*grainy);
	vec3 copper=mix(vec3(.491,.214,.102),vec3(.745,.473,.267),sand);
	float veins=1.-smoothstep(.018,.089,abs(.319-low-.067*grainy));
	float above=smoothstep(-15.,1.,wp.y);
	float crust=.34*veins+.17*sand;
	if(!roofline_low_spec){
		float ridge=.5+.5*sin(p.x*.87+1.27*sin(p.y*.61)+2.53*low);
		copper*=.92+.11*ridge;
	}
	float cut=texture(grain,wp.xz*.003+wp.yy*vec2(.017,.012)).b;
	float terraces=smoothstep(.19,.57,cut+.16*sin(wp.y*.68+wp.x*.042+low*.92));
	copper=mix(copper,copper*vec3(.683,.502,.433),terraces*.67*above);
	ALBEDO=mix(copper,vec3(.796,.709,.591),crust*(1.-above));
	ROUGHNESS=.73+above*.21;
	METALLIC=.079;
}
