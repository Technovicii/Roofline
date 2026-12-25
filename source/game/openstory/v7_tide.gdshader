shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Harbour slates. One packed, linear 1K working field, two differently-sized
// tiled reads, no animated noise, screen sample, fake light, or extra draw.
// Use existing Blender UVs (incl. sloped ramps), normal basis and paint tint.
uniform sampler2D slab : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool asphalt=false;
varying float upward;
varying vec2 broad;
void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec3 n=MODEL_NORMAL_MATRIX*NORMAL;
	upward=smoothstep(0.20,0.985,n.y);
	broad=vec2(p.x*.049+p.z*.024-p.y*.013,p.z*.056-p.x*.017+p.y*.034);
}
void fragment() {
	vec4 cell=texture(slab,UV*(asphalt?0.771:0.846));
	vec4 spread=texture(slab,broad);
	vec3 tint=mix(COLOR.rgb,vec3(0.73,0.798,0.813),asphalt?.24:.51);
	float salt=smoothstep(.31,.64,spread.a);
	float wet=upward*(1.-salt)*.77;
	vec3 surface=tint*(cell.b*.853+spread.b*.205);
	surface=mix(surface,surface*vec3(.764,.889,.966),wet);
	ALBEDO=OUTPUT_IS_SRGB?surface:pow(max(surface,vec3(0.)),vec3(2.20));
	NORMAL_MAP=vec3(cell.rg,1.);
	NORMAL_MAP_DEPTH=mix(.632,.329,wet);
	ROUGHNESS=clamp(mix(.745,cell.a,.63*upward)+salt*.043-.139*wet,.232,.812);
	METALLIC=asphalt?.044:0.;
	SPECULAR=.377+.042*wet;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
