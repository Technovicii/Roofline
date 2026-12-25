shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// V7 / Lin Du. Blender panel tags are packed in UV2.y on load.
// This is an opaque single-pass garment: labels, patterned reinforcements,
// lenses and the webbing do not draw a second surface or a transparent quad.
uniform sampler2D threads : repeat_enable, filter_linear_mipmap;
uniform sampler2D transfers : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 tailoring = vec4(0.0); // Left / right grip, phase, fabric pressure
uniform bool youth = false;
uniform vec2 details = vec2(0.0); // game clock / compress the tail in a roll
varying vec3 local;
varying flat int panel;

// Uploaded once per pose, NOT global time. Identity defaults are safe for
// garment previews in editor and for the first frame of a wardrobe change.
uniform vec4 knee_l = vec4(0.,0.,0.,1.);
uniform vec4 knee_r = vec4(0.,0.,0.,1.);
uniform vec4 elbow_l = vec4(0.,0.,0.,1.);
uniform vec4 elbow_r = vec4(0.,0.,0.,1.);
vec3 curve_turn(vec4 r, vec3 point) {
	return point + 2.0 * cross(r.xyz, cross(r.xyz, point) + r.w * point);
}

void vertex() {
	panel = int(UV2.y + 0.5);
	local = VERTEX;
	if (panel >= 41 && panel <= 44) {
		// Arc skinning keeps the extensor cover round instead of linearly
		// collapsing the knee into the thigh in a roll. Preserve local UVs.
		bool knee = panel < 43;
		vec4 q = panel == 41 ? knee_l : (panel == 42 ? knee_r : (panel == 43 ? elbow_l : elbow_r));
		q *= q.w < 0. ? -1. : 1.;
		vec3 origin = knee ? vec3(0.,-.443,0.) : vec3(0.,-.282,.003);
		float radial = abs(local.x) / (knee ? .079 : .071);
		float dist = (knee ? .09 : .066)*(1.-.35*radial*radial);
		float u = 1. - smoothstep(-dist, dist, local.y-origin.y);
		vec4 curl = normalize(mix(vec4(0.,0.,0.,1.), q, u));
		VERTEX = origin + curve_turn(curl, VERTEX-origin);
		NORMAL = curve_turn(curl,NORMAL);
		TANGENT = curve_turn(curl,TANGENT);
		BINORMAL = curve_turn(curl,BINORMAL);
	} else if (panel == 4 || panel == 5) {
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
	} else if (panel == 39) {
		// Scarf cut on the bias. Tails stream out with speed; no movement
		// during pause. Pin the knot, then attenuate before a roll or slide.
		float t = smoothstep(0.0,1.0,(0.482-local.y)/0.22);
		float air = (0.089+0.911*tailoring.w)*(1.0-details.y);
		float phase = tailoring.z - 6.1*t + local.x*12.;
		VERTEX.x -= air*t*(0.022+0.032*sin(phase*.5));
		VERTEX.y += air*t*(0.137 + 0.050*cos(phase));
		VERTEX.z += air*t*(0.137 + 0.025*sin(phase));
		NORMAL = normalize(NORMAL-vec3(0.0,.50*air*t*sin(phase),0.0));
	} else if (panel == 36 || panel == 37 || panel == 38) {
		// A short lid action on an irregular double interval, separated
		// from idle head turns. Catchlight disappears behind the lash.
		float time = mod(details.x,8.0);
		float blink = min(min(abs(time-2.31),abs(time-6.42)),abs(time-6.75)+0.038);
		float weight = 1.0 - smoothstep(0.016,0.095,blink);
		float lid = (youth ? .1148 : .1205) + .109*(abs(local.x)-.030);
		VERTEX.y = mix(local.y,lid,weight*(panel==37 ? .83 : .99));
		if(panel!=37) VERTEX.z += weight*.009;
	} else if (panel == 32) {
		// Bend the ends only; fixed roots at forehead and short nape.
		float w = smoothstep(0.18, 0.27, local.y) * tailoring.w;
		float phase = 0.5*tailoring.z - 26.0*local.x + 11.0*local.z;
		VERTEX.x += 0.004*w*sin(phase);
		VERTEX.y += 0.004*w*cos(phase);
		VERTEX.z += 0.009*w;
	} else if (panel == 35) {
		float t = (1.0 - smoothstep(-0.012, 0.08, local.y)) * smoothstep(-0.04, 0.04, local.y);
		float flutter = 0.0035*t*tailoring.w*sin(tailoring.z + 29.0*local.x + 17.0*local.z);
		VERTEX.xz += normalize(local.xz + vec2(0.0001)) * flutter;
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

void fragment() {
	vec3 c = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { c = pow(max(c, vec3(0.0)), vec3(2.2)); }
	float fabric = float(panel == 1 || panel == 2 || panel == 3 || panel == 6 || panel == 10 || panel == 11 || (panel >= 12 && panel <= 29) || panel == 34 || panel == 35 || panel == 39 || (panel >= 41 && panel <= 44));
	// V7. Weave follows cut space in metres. Do not reuse one repeat on a
	// buckle and an entire trouser. Shoulders retain their bias reinforcement.
	vec2 swatch = (local.xy + local.zz * vec2(.49,-.73)) * 2.54;
	vec3 grain_sample = texture(threads, swatch).rgb;
	vec3 yarn = vec3(grain_sample.rg,1.);
	// Picked pairs of twill extending into the storm yoke. The broader
	// thread pitch survives a portrait without speckling in a long shot.
	float textile = float(panel == 1 || panel == 22 || panel == 27 || panel == 28 || panel == 34 || panel == 35 || panel >= 41);
	vec2 rib_uv = (local.xy + local.zz*vec2(.39,-.54))*vec2(179.,214.);
	rib_uv.x += 0.36*local.y*52. + 0.041*sin(local.y*89.);
	float rib_fade=1.-smoothstep(.33,1.36,length(fwidth(rib_uv)));
	float diagonal = .47*sin(6.283185*rib_uv.x)+.45*cos(6.283185*(rib_uv.y+rib_uv.x*.47));
	float picked = textile*rib_fade*diagonal;
	c *= 1.0+.157*picked;
	yarn.g += .22*picked;
	float wear = grain_sample.b - .5;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float sheen = 0.0;
	vec3 glint = vec3(0.0);
	float roughness = COLOR.a;
	if (panel == 6) {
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
		float level = reflect(-VIEW, NORMAL).y;
		vec3 reflected = mix(vec3(0.04, 0.095, 0.15), vec3(0.30, 0.81, 0.90), smoothstep(-0.06, 0.65, level));
		glint = reflected * 0.53 + vec3(0.49, 0.29, 0.11) * exp(-abs(level + 0.01) * 16.0);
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
	} else if (panel == 15 || panel == 18) {
		float t = local.y + (panel == 15 ? 0.331 : 0.219) + 0.36*local.z;
		float dart = 1.0 - smoothstep(0.001,0.005,abs(t));
		c *= 0.82 + 0.18*smoothstep(-0.005,0.002,t) - 0.36*dart;
	} else if (panel == 16) {
		float reinforcement = smoothstep(0.026,0.064,local.z);
		c *= 1.0 - 0.34*reinforcement;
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
	} else if (panel == 26 || panel == 27 || panel == 35) {
		// Waxed leather and the ripstop on Lin Du’s soft mail satchel.
		vec2 cell = local.xy * 139.0 + local.zz * vec2(-52.0,104.0);
		float sharp = 1.0-smoothstep(0.25,1.05,length(fwidth(cell)));
		float grid = smoothstep(0.38,0.49,max(abs(fract(cell.x)-0.5),abs(fract(cell.y)-0.5)));
		float mottling = cos(7.1*cell.y+3.7*sin(cell.x*1.58))*sin(4.1*cell.x);
		c *= 1.0 + sharp * (panel == 26 ? 0.11*mottling : 0.09*grid);
		roughness -= (panel == 26 ? .13 + .095*rim : 0.055*grid*sharp);
		float seam_wash = smoothstep(-.12,.201,wear);
		if (panel == 26) {
			c *= .943 + .145*seam_wash;
			c += vec3(.04,.023,.013)*seam_wash;
		} else if (panel == 27) {
			c += vec3(.016,.043,.049)*seam_wash;
			roughness += .08*(1.-seam_wash);
		}
	} else if (panel == 28 || panel == 34) {
		float rib = UV.x*128.0+2.6*sin(UV.y*6.28);
		float sharp = 1.0-smoothstep(0.1,0.9,fwidth(rib));
		c *= 1.0 + 0.125*sharp*cos(rib*6.283);
		sheen = 0.04 * rim;
	} else if (panel == 29) {
		float twist = UV.x*6.0 - UV.y*50.0;
		c *= 0.95 + 0.18*cos(twist*6.283)*(1.0-smoothstep(0.23,0.95,fwidth(twist)));
	} else if (panel == 30) {
		// Warmth over cheekbone and ears, cooler under the jaw. This
		// varies with the sculpt, not the skin tone of other costumes.
		float front = smoothstep(0.051,0.099,-local.z);
		vec2 cheek = (vec2(abs(local.x),local.y)-vec2(.043,.096))/vec2(.025,.018);
		vec2 orbit = (vec2(abs(local.x),local.y)-vec2(.032,.123))/vec2(.022,.014);
		vec2 tip = (local.xy-vec2(.0,.091))/vec2(.013,.009);
		float blush = front * (exp(-dot(cheek,cheek)) + 0.46*exp(-dot(tip,tip)));
		float socket = front * exp(-dot(orbit,orbit));
		c *= 1.0 + blush * vec3(.013,-.121,-.112);
		c *= 1.0 - socket * vec3(.08,.17,.19);
		c *= 1.0 - .07 * front * (1.-smoothstep(.041,.072,local.y));
		float damp = exp(-dot(tip,tip)) + .31*socket;
		roughness = .688 + wear * .36 - .129*damp;
		float temple = smoothstep(.046,.071,abs(local.x));
		c *= vec3(.959,.936,.930) * (1.0 + .205*wear);
		c *= 1.-temple*.057;
		c *= 1.-.07*front*(1.-smoothstep(.041,.071,local.y));
		float stubble = front * (1.-smoothstep(.055,.089,local.y));
		if(!youth) c *= 1.0-stubble*vec3(.073,.05,.037);
		glint = c * vec3(0.075,0.056,0.043) + rim*vec3(0.051,0.020,0.016);
	} else if (panel == 31) {
		sheen = 0.28 + 0.08*sin(details.x*3.14159);
	} else if (panel == 32) {
		float strand = UV.y*1.6+UV.x*35.0;
		c *= 0.96 + 0.19*cos(strand*6.283)*(1.0-smoothstep(0.11,0.92,fwidth(strand)));
		// The low blue fill under a viaduct was losing every dark lock
		// to the filmic toe. A broad skylight lobe follows the V axis
		// of each modelled sweep. No scrolling texture or hard rim.
		vec3 up = VIEW_MATRIX[1].xyz;
		float sky = smoothstep(-.81,.73,dot(reflect(-VIEW,NORMAL),up));
		float lengthwise = abs(dot(BINORMAL, .58*VIEW + .42*up));
		float silk = 1. - smoothstep(.035,.55,lengthwise);
		// Same dye also appears in the brows. Stop before the brow,
		// let the nape fall into shadow, keep the warmer tip tint.
		float crown = smoothstep(.035,.174,local.y);
		float hair = max(smoothstep(-.071,-.043,local.z),smoothstep(.16,.194,local.y));
		vec3 bounce = COLOR.rgb*(.215 + .35*crown);
		vec3 lift = vec3(.089,.094,.108)*sky*(.34 + .66*silk);
		vec3 fibre = (bounce + lift)*hair*(.39 + .61*crown);
		glint = vec3(.056,.044,.038)*rim + (OUTPUT_IS_SRGB ? fibre : fibre*fibre);
		roughness = clamp(roughness - .108*silk*sky, .48,.76);
		c *= .86+.15*smoothstep(.086,.257,local.y);
	} else if (panel == 36) {
		float glass = smoothstep(.12,.86,dot(reflect(-VIEW,NORMAL), VIEW_MATRIX[1].xyz));
		glint += (.026+.042*glass)*vec3(.58,.71,.93);
		roughness = min(roughness,.30);
	} else if (panel == 38) {
		sheen = .22;
	} else if (panel == 39) {
		float grain = (local.x+local.y*.24+local.z*.15)*285.;
		float thread = (1.0-smoothstep(0.08,.92,fwidth(grain)))*cos(grain*6.283);
		c *= .98+.11*thread;
		sheen = .058;
	} else if (panel == 33) {
		vec3 sky = vec3(0.24,0.33,0.43)*smoothstep(0.12,0.84,dot(reflect(-VIEW,NORMAL),VIEW_MATRIX[1].xyz));
		glint = sky*c*0.57+rim*vec3(0.055,0.065,0.067);
	}
	// Crease modulation is filtered against the actual image footprint:
	// a sleeve creases up close, but does not sparkle in a chase camera.
	float arch = local.z * 0.58 + local.x * 0.42;
	float knot = (local.y + arch * 0.34 + 0.008 * sin(28.0*local.x + 37.0*local.z)) * 118.0;
	float weave_view = 1.0-smoothstep(0.13,1.32,fwidth(knot));
	if(panel == 1 || panel == 27 || panel == 35) {
		float daylight = 0.032 * sin(29.*local.y + 16.*local.x)*cos(37.*local.z+29.*local.x);
		c *= .99+daylight + (0.039*sin(1.47*knot)*weave_view);
	}
	float flex = 0.0;
	if (panel == 13 || panel == 15 || panel == 18 || panel == 16 || panel == 12) {
		float bent = (panel==15 ? -0.376 : (panel==13 ? -0.31 : (panel==18 ? -0.21 : -0.086)));
		flex = 1.0 - smoothstep(0.0,0.178,abs(local.y-bent));
	}
	if (panel == 27 || panel == 34) {
		flex = panel==34 ? .51 : .42;
	}
	float slope = sin(knot+sin(knot*0.4)*1.2);
	float pleat = 0.5+0.5*slope;
	c *= 1.0+weave_view*flex*(0.085*slope-0.19*pleat*pleat*pleat*pleat);
	yarn.g += weave_view*flex*0.27*cos(knot);
	// Directional nap on coated thread; keep dark fabrics legible in shade.
	c *= 1.0 + ((yarn.r + yarn.g - 1.0)*.20 + wear*.68)*fabric;
	SPECULAR = panel == 30 ? .28 : (panel == 32 ? .18 : .47);
	ALBEDO = c;
	EMISSION = glint + c * sheen + fabric * rim * vec3(0.057, 0.082, 0.092);
	ROUGHNESS = clamp(roughness - .56 * wear * fabric + .086*picked, .19, .94);
	METALLIC = UV2.x;
	NORMAL_MAP = mix(vec3(0.5,0.5,1.0), yarn, panel == 30 ? .126 : (panel == 26 ? .32 : .58 * fabric));
}
