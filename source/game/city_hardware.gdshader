shader_type spatial;
// Pack a finish index in the unused fourth instance-color channel. Opaque
// trim, sheet metal and signs now share a single draw per mesh and block.
// The lookup executes per vertex, not per fragment. No transparency pass.
uniform vec3 finishes[16];
varying flat vec3 finish;
void vertex(){
	finish = finishes[int(COLOR.a*15.0+0.5)];
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = finish.x;
	METALLIC = finish.y;
	EMISSION = COLOR.rgb*finish.z;
}
