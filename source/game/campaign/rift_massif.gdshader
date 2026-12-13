shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform bool frost;
varying vec3 at;
varying vec3 face;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = normalize((MODEL_MATRIX * vec4(NORMAL,0.)).xyz);
}
void fragment() {
	vec3 n = normalize(face);
	vec3 w = n*n; w*=w;
	w/=max(.001,w.x+w.y+w.z);
	// The bedding plane runs across every stack. Gentle shear and a second,
	// oblique map scale stop the mineral colours from tiling up the walls.
	vec3 uv = at * (frost ? vec3(.015,.019,.015) : vec3(.052,.069,.052));
	vec2 broad = vec2(uv.x*.34+uv.z*.28,uv.y*.41-uv.x*.039);
	float worn = texture(stone,broad).g;
	uv.y += .065*sin(at.x*.18+at.y*.035)+.077*cos(at.z*.13)+.25*worn;
	uv.y = -uv.y;
	vec3 cliff = texture(stone,uv.zy).rgb*w.x + texture(stone,uv.xz).rgb*w.y + texture(stone,uv.xy).rgb*w.z;
	vec2 dx = texture(relief,uv.zy).xy*2.-1.;
	vec2 dy = texture(relief,uv.xz).xy*2.-1.;
	vec2 dz = texture(relief,uv.xy).xy*2.-1.;
	vec3 gradient = vec3(0.,dx.y,dx.x)*w.x+vec3(dy.x,0.,-dy.y)*w.y+vec3(dz.x,dz.y,0.)*w.z;
	vec3 rock_n = normalize(n+gradient*.65);
	NORMAL = normalize((VIEW_MATRIX * vec4(rock_n,0.)).xyz);
	float mineral = clamp(.74+1.18*worn,.75,1.40);
	if (frost) {
		float mist = 1.-smoothstep(-13.,54.,at.y);
		float snow = smoothstep(.54,.80,rock_n.y+.0042*at.y+.76*(worn-.28)+(cliff.g-.22)*.65);
		vec3 shale = vec3(.092,.127,.177)*(.33+cliff.g*2.5+worn*.54);
		vec3 drift = vec3(.62,.74,.85)*(.81+worn*.35+cliff.g*.16);
		ALBEDO = mix(shale,drift,snow);
		EMISSION = vec3(.21,.30,.39)*mist + vec3(.014,.026,.043);
	} else {
		float bed = smoothstep(-.55,.9,sin(uv.y*7.4+worn*.95))*.22;
		float patina = smoothstep(.07,.46,cliff.g+.16*worn);
		vec3 tone = mix(vec3(.66,.54,.50),vec3(1.01,.84,.74),bed+COLOR.r*.57);
		tone = mix(tone,vec3(1.08,1.08,.94),smoothstep(.56,.94,n.y)*.70);
		ALBEDO = cliff*tone*mineral*(.74+.3*patina)*mix(.54,1.,smoothstep(-57.,-22.,at.y));
	}
	ROUGHNESS=.92;
}
