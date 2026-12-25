shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Wet dockside masonry, storm-painted ribbing and inset windows.
// Input: the 16 inset atlas cells baked by Quayside. No screen reads,
// runtime noise generator, transparent layers or scrolling 'glass'.
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
varying vec2 front;
varying float vertical;
void vertex() {
	world_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 t = normalize(MODEL_NORMAL_MATRIX*TANGENT);
	vec3 b = normalize(MODEL_NORMAL_MATRIX*BINORMAL);
	front = vec2(dot(t,world_pos),dot(b,world_pos));
	vertical = 1.-smoothstep(.05,.32,abs(n.y));
}
void fragment() {
	vec2 quadrant = floor(UV*4.);
	float k = quadrant.y*4.+quadrant.x;
	vec2 frame = (UV*4.-quadrant-.026)/.948;
	bool courses = (k==3. || k==7.) && vertical>.8;
	bool pane = (k==4. || k==6. || k==9.) && vertical>.66;
	vec2 face_uv = front/(k==3.?vec2(.931,.793):vec2(1.528,1.087));
	vec2 field = courses?face_uv*.237:UV;
	vec2 coord = courses?(quadrant+.026+.948*fract(face_uv))*.25:UV;
	vec2 dx = dFdx(field);
	vec2 dy = dFdy(field);
	vec3 albedo = textureGrad(base_map,coord,dx,dy).rgb*COLOR.rgb;
	vec3 orm = textureGrad(orm_map,coord,dx,dy).rgb;
	vec3 norm = textureGrad(normal_map,coord,dx,dy).rgb;
	vec3 stain = texture(weather,vec2((world_pos.x+world_pos.z)*.174+world_pos.y*.029,world_pos.y*.156+world_pos.z*.07)).rgb;
	float pores = dot(stain,vec3(.33,.43,.24));
	float wet = 1.-smoothstep(-.29,1.72,world_pos.y+2.19*(pores-.446));
	float spread = smoothstep(.291,.546,pores);
	float aged = (k==1. || k==2. || k==5. || k==10.)?.72:(courses?1.:.26);
	albedo *= mix(1.,.718+.417*spread,aged);
	albedo *= mix(vec3(1.),vec3(.685,.771,.812),wet*aged);
	orm.g += aged*(.084*(1.-spread)-.269*wet);
	if(pane) {
		// The backplane recedes behind the sill. Reveal width changes
		// with the angle under which the player passes each window.
		float nd = clamp(dot(NORMAL,VIEW),.001,1.);
		vec2 view_uv = vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL));
		vec2 rear = frame-.264*view_uv/max(.19,nd);
		vec2 recess = min(rear,1.-rear);
		float face = smoothstep(-.013,.014,min(recess.x,recess.y));
		float jamb = 1.-smoothstep(.012,.074,min(min(frame.x,frame.y),min(1.-frame.x,1.-frame.y)));
		float Fresnel = pow(1.-nd,3.);
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float horizon = smoothstep(-.19,.28,ray.y);
		float tone = clamp(2.17*COLOR.g-.621,0.,1.);
		float blind = step(.18,fract((rear.y+.041)*12.));
		float lit = (k==6.?.217:.052)*(.621+.59*tone);
		float rail = smoothstep(.026,.069,abs(fract(rear.x*3.+.01)-.5));
		vec3 corridor = mix(vec3(.052,.064,.081),vec3(1.,.594,.251),lit*(.73+.27*blind)*(.422+.578*rail));
		vec3 return_tint = mix(vec3(.072,.081,.097),vec3(.234,.374,.503),horizon);
		albedo *= mix(.58,1.12,face)*(1.-.34*jamb);
		albedo = mix(albedo,return_tint,.126+.201*Fresnel);
		vec3 glass = mix(corridor*(.316+.666*face),return_tint,.117+.638*Fresnel);
		EMISSION = (OUTPUT_IS_SRGB?glass:pow(glass,vec3(2.2)))*(.742-.443*jamb);
		orm.g = mix(.151,.318,1.-spread);
		orm.b = max(orm.b,.206);
	}
	AO = clamp(orm.r,0.,1.);
	ALBEDO = max(albedo,vec3(0.));
	ROUGHNESS = clamp(orm.g,.164,.925);
	METALLIC = orm.b;
	NORMAL_MAP = norm;
	NORMAL_MAP_DEPTH = courses?.976:.723;
}
