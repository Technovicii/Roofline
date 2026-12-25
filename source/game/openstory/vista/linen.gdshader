shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
/* The original Blender Patina attribute contains the painter's palette and
 * local AO. Bounce varies with the face turned away from the real daylight;
 * no screen-space hatching, extra pass or per-resident lamps. */
uniform vec3 sun;
uniform vec3 plaster;
uniform float return_energy = .215;
uniform float surface = 1.;
varying vec3 patina;
varying float bounce;
void vertex(){
	vec3 pigment=max(COLOR.rgb,vec3(.0001));
	// A single exponent flattens warm cheek shading when it restores dark
	// indigo cloth. Use the warm clay pigment itself as the blend mask.
	float clay=smoothstep(.026,.112,pigment.r-pigment.b)*smoothstep(.064,.19,pigment.r);
	float gamma=mix(.519,.65,clay)+.063*(1.-surface);
	patina=pow(pigment,vec3(OUTPUT_IS_SRGB?gamma:1.));
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float sky=.62+.38*smoothstep(-.86,.68,n.y);
	float occlusion=1.-smoothstep(-.31,.55,dot(n,sun));
	bounce=sky*(.34+.66*occlusion);
}
void fragment(){
	float graze=1.-clamp(dot(NORMAL,VIEW),.0,1.);
	float edge=graze*graze;
	float reflectance=return_energy*(.74+.26*surface);
	ALBEDO=patina*.895;
	ROUGHNESS=.707;
	SPECULAR=.275;
	EMISSION=plaster*(patina*(.19+1.15*bounce)*reflectance+surface*edge*vec3(.026,.037,.046));
}
