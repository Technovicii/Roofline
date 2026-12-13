shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable, source_color;
varying float tint;
void vertex(){
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float flutter=sin(wp.x*1.25+wp.z+TIME*1.64)+.21*sin(TIME*3.73+wp.z*9.9);
	VERTEX.x+=.027*flutter*UV.y;
	tint=.81+.13*flutter+.15*VERTEX.y;
}
void fragment(){
	vec4 leaf=texture(leaves,UV);
	ALBEDO=leaf.rgb*COLOR.rgb*tint;
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.33;
	ROUGHNESS=.82;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
