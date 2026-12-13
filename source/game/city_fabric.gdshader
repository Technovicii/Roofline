shader_type spatial;
render_mode cull_disabled;
varying float billow;
void vertex(){
	float phase=TIME*4.15+MODEL_MATRIX[3].x*.1+MODEL_MATRIX[3].z*.34-UV.x*6.1;
	billow=sin(phase)+.27*sin(2.3*phase);
	VERTEX.z+=UV.x*billow*.19;
	VERTEX.y+=UV.x*(.052*sin(TIME*2.1+UV.x*4.6)-.13);
}
void fragment(){
	float paint=step(.22,UV.x)*step(UV.x,.37)+step(.40,UV.x)*step(UV.x,.47);
	ALBEDO=mix(vec3(.72,.18,.05),vec3(.88,.78,.56),paint)*(.86+billow*.12);
	ROUGHNESS=.8;
}
