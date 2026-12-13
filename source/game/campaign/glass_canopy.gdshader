shader_type spatial;
global uniform bool roofline_low_spec;
uniform sampler2D crowns : repeat_enable, filter_linear_mipmap;
varying vec2 offset;
varying float light;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	offset=(p.xz+vec2(.47,1.3)*p.y)*.139;
	light=.61+.49*(VERTEX.y+.5);
}
void fragment(){
	float fleck=texture(crowns,offset).r;
	float tone=smoothstep(.36,.61,fleck);
	if(!roofline_low_spec){
		float seed=texture(crowns,offset.yx*vec2(.29,.46)).r;
		tone*=.47+.63*smoothstep(.32,.57,seed);
	}
	vec3 pigment=COLOR.rgb*(.65+.63*tone)*light;
	ALBEDO=pigment+vec3(.035,.031,.0)*tone;
	EMISSION=pigment*.098;
	ROUGHNESS=.83;
	SPECULAR=.26;
}
