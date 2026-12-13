shader_type spatial;
render_mode cull_disabled;
global uniform bool roofline_low_spec;
// The root stays welded to its petiole; the lighter end curls down-wind.
varying vec3 pigment;
void vertex(){
	float flex=UV.y*UV.y;
	vec3 o=MODEL_MATRIX[3].xyz;
	float wave=sin(o.x+o.z*.42+TIME*1.72+UV.y*1.35);
	VERTEX.y+=flex*.071*wave;
	VERTEX.x+=flex*.04*wave;
	pigment=COLOR.rgb*(.62+.43*UV.y+.09*wave);
}
void fragment(){
	float blade=abs(UV.x-.5);
	float rib=(1.-smoothstep(.003,.028,blade))*.42;
	if(!roofline_low_spec){
		float trace=UV.y*15.-blade*4.;
		rib+=.09*(1.-smoothstep(.0,.22,abs(fract(trace)-.5)))*(1.-smoothstep(.018,.32,fwidth(trace)));
	}
	ALBEDO=pigment*(1.+rib);
	ROUGHNESS=.48+blade*.31;
	SPECULAR=.33;
	EMISSION=pigment*(FRONT_FACING?.06:.15);
}
