shader_type spatial;
global uniform bool roofline_low_spec;
uniform sampler2D finish_map : repeat_enable, filter_linear_mipmap;
uniform int district = 0;
varying vec2 metres;
varying vec2 face_size;
varying vec2 phase;
varying vec3 world;
varying float top;

void vertex() {
	mat3 frame = mat3(MODEL_MATRIX);
	face_size = max(vec2(.01),vec2(length(frame*TANGENT),length(frame*BINORMAL)));
	// Rebuild one continuous 0..1 face instead of using the BoxMesh atlas.
	UV = .5+vec2(dot(VERTEX,TANGENT),-dot(VERTEX,BINORMAL));
	metres = UV*face_size;
	phase = MODEL_MATRIX[3].xz*.24;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	top = clamp(normalize(frame*NORMAL).y,0.,1.);
}

// A narrow line with a screen-space feather for low/glancing camera angles.
float strip(float distance_m, float half_width, float pixel) {
	return 1.-smoothstep(max(.0001,half_width-pixel*.5),half_width+pixel*.5,distance_m);
}

// Nearest pouring lip from the nine static ladles. Only a 12 m halo; the
// mid-line selection boundaries are all well outside the visible falloff.
float cast_glow(vec2 at) {
	vec2 nozzle;
	if (at.x<20.) {
		float row = clamp(floor((-at.y-15.)/44.+.5),0.,2.);
		nozzle = vec2(5.88,-15.-44.*row);
	} else if (at.x>112.) {
		float row = clamp(floor((-at.y-37.)/33.+.5),0.,2.);
		nozzle = vec2(126.12,-37.-33.*row);
	} else if (at.x<56.) {
		nozzle = vec2(37.12,-66.);
	} else {
		nozzle = at.y< -78. ? vec2(79.,-137.88) : vec2(98.,-17.12);
	}
	vec2 delta = at-nozzle;
	float influence = max(0.,1.-dot(delta,delta)/144.);
	return influence*influence;
}

void fragment() {
	vec2 margins = min(UV,1.-UV)*face_size;
	float edge = min(margins.x,margins.y);
	float across = margins.x;
	vec2 sample_pos = metres*.247+phase;
	vec4 texel = texture(finish_map,sample_pos);
	float dust = texel.b-.50;
	float bloom = texel.a;
	vec2 footprint = max(vec2(.0005),fwidth(metres));
	float pixel = max(footprint.x,footprint.y);
	float near_view = 1.-smoothstep(.012,.063,pixel);
	float seam = 0.;
	float relief = .28;
	float rough = .58;
	float metal = .15;
	vec2 slope = vec2(0.);
	vec3 c;
	vec3 glow = vec3(0.);

	if (district==0) {
		// Cast slabs, dark flexible joints with a paler chamfer, sea salt
		// and a pair of overlapping rubber tracks from the container lift.
		vec2 q = metres/vec2(2.64,1.92) + phase;
		vec2 cells = abs(fract(q+.5)-.5)*vec2(2.64,1.92);
		float joint = min(cells.x,cells.y);
		float variation = fract(dot(floor(q),vec2(.613,.307)))-.5;
		float wash = smoothstep(.55,.85,bloom-dust*.32);
		float tyre = abs(abs(metres.x-.5*face_size.x)-1.32);
		float rubber = (1.-smoothstep(.08,.22,tyre+dust*.08))*top;
		float stain = wash*.16+rubber*(.19+.17*dust);
		seam = strip(joint,.011,pixel)*(.4+.60*near_view);
		float rim = strip(joint,.036,pixel)-seam;
		c = vec3(.404,.438,.437)*(1.+variation*.128+.41*dust-.57*seam+.125*rim-stain);
		rough = .71+.22*dust-wash*.39-rubber*.11;
		metal = .075;
		relief = .28-.15*wash;
		if (!roofline_low_spec) {
			vec2 sign_cell = sign(fract(q+.5)-.5);
			slope -= sign_cell*(1.-smoothstep(vec2(.008),vec2(.035),cells))*.21*near_view;
		}
	} else {
		// Station: pale composite panels with stainless conduit lids.
		// Foundry: iron plates with a cold rolled web and scorched margins.
		bool hot = district==2;
		vec3 bed = hot ? vec3(.373,.329,.304) : vec3(.322,.368,.393);
		float dirty = smoothstep(.48,.84,bloom-.37*dust);
		float dark_band = 1.-smoothstep(.22,.64,across+.065*dust);
		float ledge = strip(abs(across-.30),.16,footprint.x);
		ledge *= smoothstep(.105,.14,across);
		float trim = strip(abs(across-.453),.011,footprint.x);
		float groove = strip(abs(across-.435),.008,footprint.x);
		float seam_dist = abs(fract((metres.x-.5*face_size.x)/1.54+.5)-.5)*1.54;
		seam = strip(seam_dist,.007,footprint.x);
		c = bed*(1.+.45*dust-.17*dirty-.22*dark_band-.24*seam);
		c = mix(c,(hot ? vec3(.24,.223,.214) : vec3(.286,.362,.432))*(1.+dust*.49),ledge*.72);
		c *= 1.+.38*trim-.45*groove;
		rough = .53+.24*dust+.14*dirty-ledge*.15;
		metal = (hot ? .47 : .15)+ledge*.22;
		relief = hot ? .24 : .18;
		glow = hot ? vec3(.08,.061,.055) : vec3(.027,.041,.048);
		if (hot) {
			// Near the lips of each bay the underside reflection climbs the
			// ironwork. At pouring points a softer patch shows in the oxide.
			float below = clamp((12.-world.y)/15.,.28,1.);
			float lip = 1.-smoothstep(.0,.42,edge+.032*dust);
			float bounce = (1.-.82*top+.94*lip+.23*dark_band)*below;
			if (!roofline_low_spec) {
				bounce += .65*cast_glow(world.xz)*(.74+.30*dirty);
			}
			glow += vec3(.314,.083,.021)*bounce*(.91+dust*.39);
		}
		if (!roofline_low_spec && top>.5) {
			// Staggered diamond tread milled into board edges. Fade out
			// before the repeat distance drops below the pixel footprint.
			vec2 q = vec2(metres.x+metres.y,metres.x-metres.y)/.109;
			vec2 cell = fract(q+.5)-.5;
			float flip = mod(floor(q.x+.5)+floor(q.y+.5),2.);
			vec2 rv = mix(cell,cell.yx,flip);
			float tread = 1.-smoothstep(.057,.196,abs(rv.x)+.43*abs(rv.y));
			float coverage = hot ? (.61+.37*dark_band) : ledge*.78;
			float strength = near_view*tread*coverage;
			c *= 1.+strength*(.18-.24*sign(rv.x));
			slope += vec2(1.,1.-2.*flip)*sign(rv.x)*.14*strength;
			// Rivets sit on the conduit lid rather than over the centreline.
			vec2 pin = vec2(across-.387,fract(metres.y+.36)-.5);
			float bolt = length(pin);
			float fastener = strip(bolt,.023,pixel)*near_view;
			c *= 1.-.72*fastener+.69*strip(bolt,.015,pixel)*near_view;
			slope += pin*8.*fastener;
		}
	}
	if (!roofline_low_spec) {
		slope += (texel.rg-.5)*relief;
		NORMAL = normalize(NORMAL+TANGENT*slope.x+BINORMAL*slope.y);
	}
	ALBEDO = c*(.83+.17*top);
	EMISSION = glow;
	ROUGHNESS = clamp(rough,.22,.96);
	METALLIC = metal;
}
