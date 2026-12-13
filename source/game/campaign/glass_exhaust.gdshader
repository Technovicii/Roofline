shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float t=TIME*.5712+MODEL_MATRIX[3].x;
	mat2 rot=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)));
	VERTEX.xy=rot*VERTEX.xy;
	NORMAL.xy=rot*NORMAL.xy;
}
void fragment(){
	ALBEDO=mix(vec3(.36,.51,.46),vec3(.94,.68,.37),step(.90,UV.y));
	ROUGHNESS=.41;
	METALLIC=.46;
}
