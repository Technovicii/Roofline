shader_type spatial;
// A single scan sample, no anisotropic fetch, tangent normal, trigonometric
// hash or procedural octave loop. A tiny cached rain texture carries only
// low frequencies; keep broad highlights from sparkling in motion.
uniform sampler2D scan_col : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D rain_map : filter_linear_mipmap, repeat_enable;
uniform float scanned = 0.;
varying vec2 ground;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec3 grain=texture(scan_col,ground*.40).rgb;
	float rain=texture(rain_map,ground*.0197).r;
	float wet=smoothstep(.39,.72,rain);
	// Reuse the full profile's slab spacing as a near-field speed cue.
	// Fade the joint before it is too thin to resolve without MSAA.
	vec2 slab=ground/vec2(2.65,1.35);
	slab.x+=.5*mod(floor(slab.y),2.);
	vec2 edge=(.5-abs(fract(slab)-.5))*vec2(2.65,1.35);
	float seam=(1.-smoothstep(.003,.030,min(edge.x,edge.y)))*(1.-smoothstep(5.,14.,-VERTEX.z));
	vec3 pigment=clamp(grain*2.90+.42,vec3(.45),vec3(1.85));
	pigment=mix(pigment,vec3(1.67),smoothstep(5.,20.,-VERTEX.z));
	ALBEDO=COLOR.rgb*(.95-.14*wet-.17*seam)*mix(vec3(1.),pigment,.76*scanned);
	ROUGHNESS=.78-.47*wet;
	METALLIC=.035+.075*wet;
	SPECULAR=.54;
}
