shader_type spatial;
render_mode unshaded, shadows_disabled;
global uniform bool roofline_low_spec;
// The same filtered data texture as the steelwork. Surface dross rides over
// the bright core. In the falling stream the oxide stretches with gravity.
uniform sampler2D scale_tex : repeat_enable, filter_linear_mipmap;
uniform bool cascade = false;
varying vec3 p;
varying vec3 relative;
varying float upright;

void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	relative = p-MODEL_MATRIX[3].xyz;
	upright = abs(normalize(mat3(MODEL_MATRIX)*NORMAL).y);
}

void fragment() {
	float flow = TIME*.049;
	bool falling = cascade && upright<.58;
	vec2 uv = falling ? vec2((p.x+.68*p.z)*.58,p.y*.026+flow*3.0) : p.xz*.043 + flow*vec2(.64,-.36);
	vec4 skin = texture(scale_tex,uv);
	float scale = skin.a;
	float iron = skin.b;
	if (!roofline_low_spec) {
		vec2 drift = falling ? vec2(.0,flow*1.17) : vec2(-flow*.86,flow*.68);
		vec2 curl = (skin.rg-.5)*.056;
		vec4 swirl = texture(scale_tex,uv*1.61+drift+curl);
		scale = mix(scale,swirl.a,.31);
		iron = mix(iron,swirl.b,.38);
	}
	float heat = smoothstep(.24,.72,scale*.83+iron*.17);
	if (falling) {
		float core = pow(clamp(dot(NORMAL,VIEW),0.,1.),2.);
		float taper = smoothstep(-7.,3.,p.y);
		vec3 gold = mix(vec3(1.28,.28,.015),vec3(1.78,.89,.21),heat);
		gold += vec3(.26,.19,.067)*(core+.55*taper);
		ALBEDO = gold;
	} else {
		float seam = smoothstep(.41,.49,scale+.14*(iron-.5));
		vec3 scoria = mix(vec3(.145,.035,.023),vec3(.53,.084,.019),heat);
		vec3 liquid = mix(vec3(.91,.13,.014),vec3(1.50,.57,.04),heat);
		vec3 pool = mix(scoria,liquid,seam);
		if (cascade) {
			float splash = 1.-smoothstep(.32,2.3,length(relative.xz));
			pool = mix(liquid,vec3(1.78,.92,.29),splash);
		}
		// Solidified crust below the surface line on exposed channel sides.
		ALBEDO = mix(vec3(.22,.045,.018),pool,smoothstep(.13,.75,upright));
	}
}
