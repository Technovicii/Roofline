shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float density : hint_range(0.0, 1.0) = 0.0;

// No through-wall pass, labels, post-process or cast shadows. A pale folded
// figure should read as a rehearsal partner, never as a waypoint or an NPC.
varying float above_step;
void vertex() {
	above_step = smoothstep(0.018,0.56,VERTEX.y);
}

void fragment() {
	float ink = COLOR.r;
	float side = clamp(abs(dot(normalize(NORMAL),normalize(VIEW))), 0.0, 1.0);
	vec3 fibre = mix(vec3(0.24, 0.58, 0.68),vec3(0.69, 0.99, 0.95),ink);
	fibre = mix(fibre, vec3(1.0, 0.75, 0.37),smoothstep(0.74,0.93,ink));
	ALBEDO = fibre * (0.77 + 0.23*side);
	ALPHA = density * mix(0.49,0.25,side) * mix(0.08,1.0,above_step);
}
