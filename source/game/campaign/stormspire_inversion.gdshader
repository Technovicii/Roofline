shader_type spatial;
// The boundary layer is below the entire traversable tower. Vertex noise
// breaks up the horizon; no screen copies or transparency on the decks.
render_mode unshaded, cull_disabled;
global uniform bool roofline_low_spec;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 span;
varying float density;
float h(vec2 seed){
	vec3 q=fract(vec3(seed.xyx)*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx + 19.19);
	return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
	vec2 z=floor(p);
	vec2 k=fract(p);
	k=k*k*(3.-2.*k);
	return mix(mix(h(z),h(z+vec2(1,0)),k.x),mix(h(z+vec2(0,1)),h(z+vec2(1,1)),k.x),k.y);
}
void vertex(){
	span=VERTEX.xz;
	vec2 q=span*.021;
	float cloud=n(q)*.59+n(q*1.92+vec2(3.27,2.59))*.29+n(q*3.81)*.12;
	float edge=smoothstep(133.,562.,length(span));
	density=cloud*(1.-.59*edge);
	VERTEX.y+=cloud*(19.+11.*edge)+edge*25.-8.;
}
void fragment(){
	vec2 q=span*.022;
	float base=texture(grain,q*.21).r;
	float billow=n(q*4.76+base*.56)*.17+n(q*9.23)*.119;
	float rim=0.;
	if(!roofline_low_spec){
		float ripple=texture(grain,q*vec2(.62,.45)).g;
		billow+=.06*(ripple-.24)+.04*(n(q*18.96)-.5);
		rim=(1.-smoothstep(.023,.081,abs(billow+density-.81)))*.042;
	}
	float cap=smoothstep(.21,.92,.89*density+billow+.16*base);
	vec3 mass=mix(vec3(.049,.11,.193),vec3(.301,.451,.582),cap);
	ALBEDO=mass+vec3(.61,.88,1.)*rim;
}
