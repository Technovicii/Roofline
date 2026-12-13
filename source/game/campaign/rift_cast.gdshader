shader_type spatial;
// Concrete service galleries: dark aggregate, water seeping down formwork,
// and a wet sheen that catches the gallery lights without a reflection pass.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : repeat_enable, filter_linear_mipmap;
uniform bool pavement;
uniform bool ledge;
uniform bool damp;
varying vec3 p;
varying vec3 wall;
varying vec2 local_run;
varying vec3 longitudinal;
varying vec3 transverse;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	transverse = normalize(MODEL_MATRIX[0].xyz);
	longitudinal = normalize(MODEL_MATRIX[2].xyz);
	wall = mat3(transverse,normalize(MODEL_MATRIX[1].xyz),longitudinal)*NORMAL;
	local_run = VERTEX.xz * vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment() {
	vec3 n = normalize(wall);
	float cap = step(.74,abs(n.y));
	vec2 uv = abs(n.x)>abs(n.z) ? p.zy : p.xy;
	uv = mix(vec2(uv.x,-uv.y),p.xz,cap);
	float scale = pavement ? .248 : .139;
	float grit = texture(grain,uv*scale).r;
	vec2 normal_xy = texture(relief,uv*scale).rg*2.-1.;
	float rough = texture(rough_map,uv*scale).r;
	// Variation below the aggregate scale: salt lines, run-off and puddles.
	float weather = texture(grain,uv*vec2(.082,.057)).g;
	float drips = texture(grain,vec2(uv.x*.21,uv.y*.018)).r;
	float rivulet = smoothstep(.34,.57,drips*.76+weather*.37)*(.6+.4*grit);
	float dry = clamp(.71+.70*grit,.54,1.25);
	vec3 pattern = damp ? vec3(.34,.425,.45) : vec3(.343,.245,.191);
	vec3 delta = abs(n.x) > abs(n.z) ? vec3(0.,normal_xy.y,normal_xy.x) : vec3(normal_xy,0.);
	delta = mix(delta,vec3(normal_xy.x,0.,-normal_xy.y),cap);
	float water = smoothstep(.25,.52,.63*weather+.19*grit+.28*(1.-rough));
	float wet = damp ? mix(rivulet,water,cap) : .035;
	float line = 1.-smoothstep(-4.84,-3.8,p.y+.61*(grit+weather));
	pattern *= dry*(1.33-.53*rough)*(1.-.40*wet);
	if (damp) {
		vec3 algal = vec3(.047,.151,.146);
		pattern=mix(pattern,algal,line*.73);
		// Light follows the placement of narrow downlights on each span.
		vec3 world_ray = (INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz;
		vec3 reflected = reflect(world_ray,normalize(n+delta*.18));
		vec2 beam = vec2(dot(reflected,transverse),dot(reflected,longitudinal));
		vec2 ceiling = local_run + beam*4.95 / max(.13,reflected.y);
		float wash = 1.-smoothstep(.15,2.42,abs(ceiling.x+grit*.28-.1));
		float lamps = 1.-smoothstep(.035,.136,abs(fract(ceiling.y/10.4+.5)-.5));
		float strip = 1.-smoothstep(.1,1.55,abs(abs(ceiling.x)-2.3));
		float glint = ((.09+.51*lamps)*wash+.17*strip)*(.15+.85*wet);
		float rim = 1.-clamp(dot(VIEW,NORMAL),0.,1.);
		float damp_sheen = cap*smoothstep(.06,.35,reflected.y)*glint;
		float ambient = (ledge ? .158 : .065)+.038*max(0.,n.y)+rim*.042;
		EMISSION = vec3(.64,.91,1.)*(ambient*(.52+weather)+damp_sheen*.49);
		pattern *= 1.-.14*rivulet*(1.-cap);
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(delta,0.)).xyz * (.51-.38*wet));
	ALBEDO = pattern;
	ROUGHNESS = clamp(rough*.76+.19-.59*wet,.135,.9);
	METALLIC = .035;
}
