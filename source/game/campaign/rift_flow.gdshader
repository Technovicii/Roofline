shader_type spatial;
render_mode cull_disabled;
uniform bool cascade = false;
uniform bool canyon = false;
varying vec3 p;
float hash(vec2 v) {
	vec3 q = fract(vec3(v.xyx) * vec3(.1031, .1030, .0973));
	q += dot(q, q.yxz + 19.19);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	vec2 s = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),s.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),s.x),s.y);
}
void vertex(){
	p=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 uv = cascade ? vec2(p.x+p.z,p.y) : p.xz;
	vec2 stream = uv * (cascade ? vec2(3.5,.48) : vec2(.43,.15));
	stream.y += TIME * (cascade ? 2.82 : -.81);
	float broad = noise(stream);
	float fine = noise(stream * 4.0 + vec2(0.0,TIME*.37));
	float l = .72*broad + .28*fine;
	float edge = smoothstep(.68,.87,l);
	vec3 base = mix(vec3(.009,.055,.070),vec3(.035,.195,.206),l);
	if(canyon) base=mix(vec3(.035,.12,.13),vec3(.19,.30,.27),l);
	if(cascade) base=mix(vec3(.037,.18,.22),vec3(.56,.76,.71),l);
	ALBEDO=mix(base,vec3(.56,.78,.73),edge*.70);
	EMISSION=base*(cascade?.28:.16)+edge*.056;
	METALLIC=.12;
	ROUGHNESS=mix(.15,.73,edge);
	NORMAL=normalize(NORMAL + (fine-.5)*.19*vec3(.7,.2,.48));
}
