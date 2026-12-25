shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// V7 / Tideglass. Blender panel tags are packed in UV2.y on load.
// This is an opaque single-pass garment: labels, patterned reinforcements,
// lenses and the webbing do not draw a second surface or a transparent quad.
uniform sampler2D threads : repeat_enable, filter_linear_mipmap;
uniform sampler2D transfers : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 tailoring = vec4(0.0); // Left / right grip, phase, fabric pressure
uniform vec2 details = vec2(0.0); // game clock / compress the tail in a roll
varying vec3 local;
varying flat int panel;

void vertex() {
	panel = int(UV2.y + 0.5);
	local = VERTEX;
	if (panel == 4 || panel == 5) {
		// Bend about the base of each finger, then close the distal joint.
		// The wrist patch / knuckle guards stay fixed. Handedness is mirrored.
		float side = panel == 4 ? -1.0 : 1.0;
		float flex = panel == 4 ? tailoring.x : tailoring.y;
		float phalanx = clamp((-VERTEX.y - 0.080) / 0.056, 0.0, 1.0);
		float bend = -side * flex * (0.65 + 0.56 * phalanx);
		mat2 turn = mat2(vec2(cos(bend), sin(bend)), vec2(-sin(bend), cos(bend)));
		vec2 pivot = vec2(-0.001 * side, -0.081);
		VERTEX.xy = pivot + turn * (VERTEX.xy - pivot);
		NORMAL.xy = turn * NORMAL.xy;
		TANGENT.xy = turn * TANGENT.xy;
		BINORMAL.xy = turn * BINORMAL.xy;
	} else if (panel == 6) {
		// A pinned selvage. Wave travel and crosswind grow towards the free
		// edge. No TIME: the cloth freezes exactly with gameplay / photo mode.
		float t = clamp(-VERTEX.y / 0.264, 0.0, 1.0);
		float air = tailoring.w * (1.0 - details.y);
		VERTEX.y *= 1.0 - 0.70 * details.y;
		float phi = tailoring.z - 7.9 * t;
		float sag = t * t;
		VERTEX.x += air * sag * (0.046 * cos(phi * 0.5) + 0.022 * sin(phi));
		VERTEX.z += air * t * (0.035 * sin(phi) - 0.034 * t);
		float slope = air * (0.035 * sin(phi) - 0.2765 * t * cos(phi) - 0.068 * t) / 0.264;
		NORMAL.y += slope * NORMAL.z;
		NORMAL = normalize(NORMAL);
	}
}

// Texture is a hand-authored SVG atlas. Inset linework wears the same light
// and creases as the fabric, unlike floating mesh badges.
vec4 label_at(vec2 xy, vec2 origin, vec2 extent) {
	vec2 edge = step(vec2(0.0), xy) * step(xy, vec2(1.0));
	vec4 ink = texture(transfers, (origin + xy * extent) / 1024.0);
	ink.a *= edge.x * edge.y;
	return ink;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { c = pow(max(c, vec3(0.0)), vec3(2.2)); }
	float fabric = float(panel == 1 || panel == 2 || panel == 3 || panel == 6 || panel == 10 || panel == 11 || panel >= 12);
	// V7. Weave follows cut space in metres. Do not reuse one repeat on a
	// buckle and an entire trouser. Shoulders retain their bias reinforcement.
	vec2 swatch = (local.xy + local.zz * vec2(.49,-.73)) * 2.54;
	vec3 grain_sample = texture(threads, swatch).rgb;
	vec3 yarn = vec3(grain_sample.rg,1.);
	float wear = grain_sample.b - .5;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float sheen = 0.0;
	vec3 glint = vec3(0.0);
	float roughness = COLOR.a;
	if (panel == 2) {
		vec2 uv = vec2((local.x + 0.084) / 0.172, (-local.y - 0.021) / 0.078);
		vec4 mark = label_at(uv, vec2(0., 0.), vec2(512., 243.));
		mark.a *= smoothstep(0.041, 0.065, local.z);
		c = mix(c, mark.rgb, mark.a);
		sheen = 0.10 * mark.a;
		float tape = 1.0 - smoothstep(0.001, 0.004, abs(abs(local.x) - 0.106));
		c *= 1.0 - 0.22 * tape;
		// Two coated stitch tracks, with filtered gaps instead of fine
		// geometry. The centre stays clear for the original radio mark.
		float edge = abs(abs(local.x)-.089);
		float narrow = 1.-smoothstep(.0006,.0022,edge);
		float holes = local.y*131.;
		float eyelet = smoothstep(.2,.75,fract(holes));
		float far_view = smoothstep(.14,.89,fwidth(holes));
		c = mix(c,vec3(.81,.63,.34),narrow*mix(eyelet,.46,far_view)*.69);
		roughness -= .11;
		roughness += .075*cos(41.*local.y+sin(17.*local.z));
	} else if (panel == 3) {
		// Contrasting centre gore in the hood; taper to meet the crown.
		float hood = abs(local.x) + 0.24 * smoothstep(0.13, 0.30, local.y) * 0.108;
		float band = smoothstep(0.024, 0.088, local.z);
		float seam = 1.0 - smoothstep(0.0, 0.003, abs(hood - 0.050));
		c = mix(c, c * vec3(0.54, 0.67, 0.76), (1.0 - smoothstep(0.043, 0.051, hood)) * band);
		c = mix(c, vec3(0.78,0.78,0.63), seam * band * 0.68);
		vec4 mark = label_at(vec2(0.5 + local.x / 0.061, (0.165 - local.y) / 0.059), vec2(0.), vec2(245., 245.));
		c = mix(c, mark.rgb, mark.a * band);
	} else if (panel == 6) {
		float t = -local.y / 0.264;
		float cut = t + 4.0 * local.x;
		float stripe = smoothstep(0.54, 0.55, cut) - smoothstep(0.64, 0.65, cut);
		stripe += smoothstep(0.70, 0.71, cut) - smoothstep(0.75, 0.76, cut);
		c = mix(c, vec3(0.92, 0.90, 0.74), stripe);
		c = mix(c, vec3(0.11, 0.20, 0.25), smoothstep(0.91, 0.925, t));
		sheen = 0.2 * stripe;
	} else if (panel == 7) {
		// Mirror-coated wraparound visor. The highlight follows the view,
		// not the eye socket, and is confined to the curved polariser.
		vec3 reflected_ray = reflect(-VIEW,NORMAL);
		float level=dot(reflected_ray,VIEW_MATRIX[1].xyz);
		vec3 reflected = mix(vec3(0.04, 0.095, 0.15), vec3(0.30, 0.81, 0.90), smoothstep(-0.06, 0.65, level));
		glint = reflected * 0.44 + vec3(0.38, 0.24, 0.105) * exp(-abs(level + 0.01) * 11.0);
		glint += vec3(.05,.088,.13)*smoothstep(-.75,.28,dot(reflected_ray,VIEW_MATRIX[0].xyz));
		roughness = .229+.062*wear;
		// A very narrow edge of the sunshade catches the sky as the runner turns.
		float sky = smoothstep(0.14,0.16,level)-smoothstep(0.19,0.21,level);
		glint += sky * vec3(0.06,0.11,0.12);
		glint += vec3(0.08,0.18,0.17) * rim;
		c *= 0.62;
	} else if (panel == 8) {
		sheen = 0.16;
	} else if (panel == 9) {
		vec2 dial = vec2((local.y + 0.004) / 0.0195, local.z / 0.022);
		float angle = atan(dial.y, dial.x) + details.x * 1.04719755;
		float compass = smoothstep(0.52,0.65,length(dial)) - smoothstep(0.74,0.85,length(dial));
		float needle = 1.0 - smoothstep(0.05,0.16,abs(dial.x-0.9*abs(dial.y)+0.16));
		needle *= 1.0 - smoothstep(0.34,0.56,length(dial));
		c = vec3(0.021,0.053,0.074);
		glint = vec3(0.39,0.93,0.85) * compass * (0.53+0.34*cos(13.0*angle));
		glint += vec3(1.0,0.51,0.21) * needle + vec3(0.022,0.088,0.105);
	} else if (panel == 10 || panel == 11) {
		float hand = panel == 10 ? -1.0 : 1.0;
		vec2 uv = vec2(0.5 - hand * local.z / 0.123, (-local.y - 0.036) / 0.055);
		vec4 mark = label_at(uv, vec2(526., 10.), vec2(476., 226.));
		c = mix(c, mark.rgb, mark.a * smoothstep(0.044, 0.068, hand * local.x));
	} else if (panel == 12 || panel == 13) {
		float contour = texture(transfers, vec2(fract(UV.x * 2.0), 0.26 + 0.72 * UV.y)).a;
		float edge = smoothstep(0.023, 0.066, abs(local.x));
		c += vec3(0.09, 0.14, 0.135) * (contour * edge);
		roughness -= 0.17 * contour * edge;
		// Diagonal, bonded-stretch overlays and the bright reveal at the
		// back of the ankle catch light when each leg passes the other.
		float line = local.y + (panel == 12 ? 0.128 : 0.245) + 0.53 * local.z;
		c *= 0.75 + 0.25 * smoothstep(-0.003,0.003,line);
		float weld = 1.0 - smoothstep(0.002,0.005,abs(line));
		c = mix(c,vec3(0.047,0.115,0.132),weld);
		if (panel == 13) {
			float flash = 1.0 - smoothstep(0.004,0.010,abs(line+0.012));
			c = mix(c,vec3(0.56,0.69,0.66),flash * smoothstep(0.022,0.06,local.z));
			sheen = flash * 0.16;
		}
	} else if (panel == 14) {
		// Mirrored mask seam and heat-bonded nose dart.
		float v = local.y - 0.069 - 0.42 * abs(local.x);
		c *= 0.76 + 0.24*smoothstep(-0.02,0.01,v);
		c += vec3(0.08,0.10,0.11) * (1.0 - smoothstep(0.0005,0.0025,abs(v)));
	} else if (panel == 15 || panel == 18) {
		float t = local.y + (panel == 15 ? 0.331 : 0.219) + 0.36*local.z;
		float dart = 1.0 - smoothstep(0.001,0.005,abs(t));
		c *= 0.82 + 0.18*smoothstep(-0.005,0.002,t) - 0.36*dart;
	} else if (panel == 16) {
		float reinforcement = smoothstep(0.026,0.064,local.z);
		c *= 1.0 - 0.34*reinforcement;
	} else if (panel == 17) {
		float contour = texture(transfers, vec2(fract(UV.x * 2.0), 0.26 + 0.72 * UV.y)).a;
		c += vec3(0.039,0.060,0.058) * contour;
		float v = local.y - 0.134 - abs(local.x)*0.37;
		c *= 0.82 + 0.18 * smoothstep(-0.002,0.002,v);
		c += vec3(0.08,0.12,0.12)*(1.0-smoothstep(0.001,0.005,abs(v)));
	} else if (panel == 19) {
		float binding = 1.0 - smoothstep(0.001,0.006,abs(local.y-0.465));
		c = mix(c, vec3(0.63,0.23,0.12), binding);
	} else if (panel == 20) {
		// Warp ribbing on webbing and bartack thread along both edges.
		vec2 st = UV * vec2(19.0, 82.0);
		float limit = 1.0 - smoothstep(0.25,0.75,length(fwidth(st)));
		float rib = abs(fract(st.y) - 0.5);
		c *= 1.0 - 0.3 * limit * smoothstep(0.22,0.41,rib);
	} else if (panel == 21) {
		// Soft rubber shoe mesh and face guard vents; filter out at distance.
		vec2 cell = (local.xz + local.yy * vec2(0.09, 0.73)) * 155.0;
		cell.x += 0.5 * mod(floor(cell.y),2.0);
		float d = length(fract(cell)-0.5);
		float coverage = 1.0-smoothstep(0.15,0.78,length(fwidth(cell)));
		c *= 1.0 - 0.70 * coverage * (1.0-smoothstep(0.15,0.33,d));
	} else if (panel == 22 || panel == 23) {
		// Gusset strips are laminated along the diagonal bias of the shell.
		float d = (local.x+local.y+local.z*0.41) * 124.0;
		float weight = 1.0-smoothstep(0.20,0.93,fwidth(d));
		c *= 0.96 + weight*0.065*cos(6.283185*d);
	}
	// Crease modulation is filtered against the actual image footprint:
	// a sleeve creases up close, but does not sparkle in a chase camera.
	float arch = local.z * 0.58 + local.x * 0.42;
	float knot = (local.y + arch * 0.34 + 0.008 * sin(28.0*local.x + 37.0*local.z)) * 118.0;
	float weave_view = 1.0-smoothstep(0.13,1.32,fwidth(knot));
	float flex = 0.0;
	if (panel == 13 || panel == 15 || panel == 18 || panel == 16 || panel == 12) {
		float bent = (panel==15 ? -0.376 : (panel==13 ? -0.31 : (panel==18 ? -0.21 : -0.086)));
		flex = 1.0 - smoothstep(0.0,0.178,abs(local.y-bent));
	}
	if (panel == 19 || panel == 3) {
		flex = (panel==3 ? (1.0-smoothstep(0.02,0.11,local.y)) : 0.78);
	}
	float slope = sin(knot+sin(knot*0.4)*1.2);
	float pleat = 0.5+0.5*slope;
	c *= 1.0+weave_view*flex*(0.085*slope-0.19*pleat*pleat*pleat*pleat);
	yarn.g += weave_view*flex*0.27*cos(knot);
	// Directional nap on coated thread; keep dark fabrics legible in shade.
	float bias = (local.y + .32*local.x + .23*local.z)*239.;
	float selvedge=(1.-smoothstep(.18,1.23,fwidth(bias)))*sin(bias*6.283);
	c *= 1.0 + ((yarn.r + yarn.g - 1.0)*.17 + wear*.64 + .091*selvedge)*fabric;
	yarn.g += .11*selvedge;
	ALBEDO = c;
	EMISSION = glint + c * sheen + fabric * rim * vec3(0.057, 0.082, 0.092);
	ROUGHNESS = clamp(roughness - .46 * wear * fabric, .19, .94);
	METALLIC = UV2.x;
	NORMAL_MAP = mix(vec3(0.5,0.5,1.0), yarn, 0.50 * fabric);
}
