shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Aluminium, enamel, glass, warm strip light and marker beacons share
// one opaque surface. No per-window lights or additional shadow maps.
uniform bool wheel = false;
uniform vec2 spin = vec2(1.,0.);
varying flat vec2 tuning;
void vertex() {
	tuning=INSTANCE_CUSTOM.xy;
	if(wheel){
		vec2 p=INSTANCE_CUSTOM.zw;
		vec2 move=mat2(spin,vec2(-spin.y,spin.x))*p-p;
		VERTEX.xy+=move/vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	}
}
void fragment() {
	vec3 value=COLOR.rgb;
	ALBEDO=value;
	METALLIC=tuning.y;
	ROUGHNESS=.66-.52*tuning.y;
	EMISSION=tuning.x*value;
}
