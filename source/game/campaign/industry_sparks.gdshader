shader_type spatial;
render_mode unshaded, shadows_disabled, world_vertex_coords;
varying float heat;
void vertex() {
	float seed = float(INSTANCE_ID);
	float f = fract((.49+.14*cos(seed*1.15))*TIME+seed*.618);
	VERTEX.y += (3.25 + 2.14*sin(seed*24.)) * f;
	VERTEX.xz += vec2(sin(seed*19.+f*4.7),cos(seed*3.+f*4.5)) * f;
	heat = smoothstep(.0,.14,f)*(1.0-smoothstep(.57,1.,f));
}
void fragment() {
	if (heat < .08) { discard; }
	ALBEDO = vec3(1.25,.26,.038) + vec3(.75,.96,.36)*heat;
}
