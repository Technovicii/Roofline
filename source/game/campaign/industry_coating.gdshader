shader_type spatial;
global uniform bool roofline_low_spec;
// One tiled data lookup: RG relief, B aggregate / scratches, A bloom / rust.
// Finish 0 enamel, 1 safety marking, 2 fluted cargo, 3 rail glass, 4 cement.
uniform sampler2D finish_map : repeat_enable, filter_linear_mipmap;
uniform int district = 0;
uniform int finish = 0;
uniform vec4 pigment : source_color = vec4(1.);
uniform vec4 glow : source_color = vec4(0.);
uniform float power = 0.;
uniform float matte = .5;
uniform float metal = .3;
varying vec2 metres;
varying vec2 face_size;
varying vec3 world;
varying vec3 orientation;
varying vec2 offset;

void vertex() {
	mat3 frame = mat3(MODEL_MATRIX);
	face_size = max(vec2(.01), vec2(length(frame*TANGENT), length(frame*BINORMAL)));
	// BoxMesh packs its faces into a 3 × 2 atlas; recover 0..1 per face.
	// Untessellated box corners are further from the origin than cylinder rims.
	if (dot(VERTEX,VERTEX)>.62) {
		UV = .5+vec2(dot(VERTEX,TANGENT),-dot(VERTEX,BINORMAL));
	} else {
		face_size *= vec2(3.14159,2.);
	}
	metres = UV*face_size;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	orientation = normalize(frame*NORMAL);
	// Local phase stays on a moving carriage. Offset is for stationary cargo.
	offset = district==0 ? MODEL_MATRIX[3].xz*.23 : vec2(.0);
}

void fragment() {
	vec2 margins = min(UV,1.-UV)*face_size;
	float edge = min(margins.x,margins.y);
	vec2 sample_pos = metres*.238 + offset;
	vec4 finish_data = texture(finish_map, sample_pos);
	float salt = finish_data.a;
	float grit = finish_data.b - .5;
	float aged = clamp(.54 + grit*.87 - salt*.51,0.,1.);
	float abrasion = 1.-smoothstep(.002,.035,edge);
	float chip = smoothstep(.49,.76,aged + abrasion*.24);
	vec3 tint = district==0 ? COLOR.rgb : pigment.rgb;
	vec3 c = tint * (1.+grit*.31 - .11*salt);
	vec3 light_colour = glow.rgb * power;
	float rough = clamp(matte+grit*.23+.08*salt,.16,.96);
	float metallicity = metal;
	float bump = .11;
	float rib_slope = 0.;

	if (finish==1) {
		// Flaked line paint stays bright enough to recognise in motion.
		float flake = chip*(.28+.48*abrasion);
		c *= 1.-flake;
		light_colour *= (1.-flake)*(.73+.20*salt);
		rough = .58+.24*aged;
	} else if (finish==3) {
		// Smoked laminated windows: deep rubber surround; sunlit upper
		// headliner / darker seating below the sill, not a luminous cube.
		float seal = smoothstep(.012,.046,edge);
		float shade = smoothstep(.12,.76,UV.y);
		float glint = 1.-smoothstep(.016,.089,abs(UV.y-.23-.048*UV.x));
		c *= (.95-.59*shade+.16*glint)*(.36+.64*seal);
		light_colour *= (.77-.55*shade+.24*glint)*seal;
		rough = .16+.08*salt;
		metallicity = .48;
		bump = .015;
	} else if (finish==4) {
		// Streaks below coping and darker footing at the waterline.
		float soak = 1.-smoothstep(.0,.82,margins.y+.15*grit);
		c *= (.65+.39*grit-.18*soak);
		rough = .78+.15*aged;
		metallicity = .04;
		bump = .46;
	} else {
		float rust = smoothstep(.67,.90,salt-grit*.29+abrasion*.13);
		if (finish==2) {
			// Roll-formed steel. Fade high-frequency folds before they alias,
			// especially from the runner's very low camera during a slide.
			float wavelength = 3.42*metres.x;
			float visible = 1.-smoothstep(.15,.65,fwidth(wavelength));
			float phase = fract(wavelength)-.5;
			float recess = (1.-smoothstep(.047,.19,abs(phase)))*visible;
			float lip = (1.-smoothstep(.03,.16,edge));
			rib_slope = sign(phase)*smoothstep(.035,.075,abs(phase))*(1.-smoothstep(.15,.19,abs(phase)))*visible;
			c *= 1.-.30*recess-.26*lip-.14*salt+.26*grit;
			rough = .42+.21*salt+.13*recess;
			metallicity = .27;
			rust = smoothstep(.66,.91,salt-grit*.27+lip*.18+recess*.05);
			bump = .16;
		}
		float oxidised = rust*(district==1 ? .11 : .61);
		c = mix(c,vec3(.35,.17,.085)*(.77+grit),oxidised);
		c = mix(c,vec3(.59,.62,.62),chip*abrasion*.63);
		rough = mix(rough,.81,oxidised);
	}
	if (district==2 && finish!=1) {
		// A static orange bounce from the steel channels. Upward-facing
		// flanges remain dark; downward-facing pipework catches the glow.
		float falloff = clamp((10.-world.y)*.062,0.,1.);
		float under = clamp(.41-.53*orientation.y,0.,1.);
		light_colour += vec3(.60,.143,.047)*under*falloff*falloff*(.93+.45*grit);
	}
	if (!roofline_low_spec) {
		vec2 slopes = (finish_data.rg-.5)*bump;
		slopes.x -= rib_slope*.27;
		NORMAL = normalize(NORMAL+TANGENT*slopes.x+BINORMAL*slopes.y);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metallicity;
	EMISSION = light_colour;
}
