shader_type spatial;
render_mode cull_disabled;
// One instanced, tapered rotor mesh. Phase varies by nacelle, speed by radius.
// The axis is the local Z; the blades keep spinning without any scene scripts.
void vertex() {
	vec3 anchor = MODEL_MATRIX[3].xyz;
	float t = TIME * 0.88 + dot(anchor, vec3(.043,.279,.012));
	mat2 spin = mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)));
	VERTEX.xy = spin * VERTEX.xy;
	NORMAL.xy = spin * NORMAL.xy;
}
void fragment(){
	vec3 paint = mix(vec3(.84,.86,.82),vec3(.82,.19,.041),step(.5,UV.x));
	ALBEDO = paint;
	ROUGHNESS = .49;
	METALLIC = .15;
	EMISSION = paint*.085;
}
