shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
// Analytic proxy for the small-scale roof contact light lost on compatibility mode.
void fragment(){
	vec2 q=abs(UV-.5)*2.;
	float falloff=1.-smoothstep(.55,1.,max(q.x,q.y));
	ALBEDO=vec3(.022,.023,.027);
	ALPHA=falloff*.39;
}
