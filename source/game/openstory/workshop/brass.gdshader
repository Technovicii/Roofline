shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pitting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local;
// This kit's UV stores the two calibrated material responses. Use local
// position instead of a shared texture origin for the wear on each casting.
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec2 uv = local.xy * vec2(.95, .53) + local.z * vec2(.11,.34);
	float weather = clamp(dot(texture(pitting, uv).rgb, vec3(.38,.42,.20)),0.,1.);
	float alloy = UV.x;
	vec3 dye = COLOR.rgb;
	// Castings collect darker staining round the edges. Leave the
	// printed porcelain labels and enamel bands largely untouched.
	float mottling = texture(pitting, uv * 3.1).g;
	float streak = texture(pitting, uv * vec2(3.35,.94)).b;
	float shade = clamp(.73 + weather * .69 + mottling * .36 + streak * .4, .62, 1.31);
	float corrosion = smoothstep(.23,.43,streak + .3 * mottling) * alloy * .17;
	ALBEDO = mix(clamp(dye*shade, vec3(.01), vec3(.98)), vec3(.054,.133,.095), corrosion);
	ROUGHNESS = clamp(UV.y + .21*weather + corrosion*.83,.28,.82);
	METALLIC = .73*alloy;
	vec3 micro = texture(grain,uv*1.41).xyz*2.-1.;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*MODEL_MATRIX*vec4(micro.xy,0.,0.)).xyz * .108);
	EMISSION = ALBEDO * .115;
}
