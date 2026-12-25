shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform int kind=0;
uniform float scale_n=.55;
uniform float dry_rough=.70;
uniform float metalness=.0;
varying vec3 spot;
void vertex() {
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	if (kind==5) {
		float v=clamp(dot(normalize(VIEW),normalize(NORMAL)),0.,1.);
		float f=pow(1.-v,2.9);
        vec3 shine=reflect(-normalize(VIEW),normalize(NORMAL));
		float cloud=.53+.47*sin(shine.y*5.4+shine.x*1.8);
		vec3 glass = vec3(.041,.052,.054)+COLOR.rgb*.099;
		float lit=smoothstep(.08,.31,COLOR.r-COLOR.b);
		ALBEDO=mix(glass,mix(vec3(.126,.176,.175),vec3(.192,.193,.164),cloud),f*.64);
		EMISSION=vec3(.105,.072,.039)*lit*(1.-f*.7);
		METALLIC=.265;
		ROUGHNESS=mix(.27,.43,cloud);
	} else if (kind==6) {
		ALBEDO=COLOR.rgb;
		ROUGHNESS=.63;
		float tea_sign = step(5.82,spot.x)*step(spot.x,14.17)*step(-2.65,spot.z)*step(spot.z,6.67)*step(2.84,spot.y);
		EMISSION=COLOR.rgb*(.27+.285*tea_sign);
	} else {
		vec3 al=texture(scan,UV).rgb*COLOR.rgb;
		float r=texture(rough_map,UV).r;
		float leaks=(.5+.5*sin(spot.x*7.13+spot.z*13.86));
		leaks=leaks*leaks*leaks*(.5+.5*cos(spot.y*.94));
		bool rough_stone=kind==0||kind==1;
		float tide=(1.-smoothstep(.12,1.19,spot.y));
		float top=1.-smoothstep(.017,.158,abs(spot.y));
		// Patchy darkening and softened specular on the wet deck. This is
		// roughness, not a fake reflecting plane or full-screen texture.
		float basin=.50+.25*sin(spot.x*.71+spot.z*.99)+.15*cos(spot.x*1.63-spot.z*.081);
		float wet=top*smoothstep(.49,.83,basin+r*.17);
		if (kind==0) wet*=.39;
		if (kind==2) wet*=.72;
		float dirt=(rough_stone?1.:.31)*leaks*(.44+tide*.56);
		ALBEDO=al*(1.-.31*dirt-.245*wet);
		ROUGHNESS=mix(dry_rough,r,.43)-wet*.254;
		METALLIC=metalness;
		NORMAL_MAP=texture(pores,UV).rgb;
		NORMAL_MAP_DEPTH=scale_n*(1.-wet*.36);
		AO=1.-.20*dirt;
		AO_LIGHT_AFFECT=.31;
		if ((kind==2 || kind==3) && spot.y>-.008 && spot.y<.025) {
			// Worn oak on both original unguarded edges. Soft indication,
			// not a lit guide rail: board grain breaks up its reflectance.
			float lateral=abs(spot.x);
			float run=smoothstep(23.99,24.14,-spot.z)*(1.-smoothstep(35.87,36.01,-spot.z));
			float abrasion=(smoothstep(3.49,3.53,lateral)*(1.-smoothstep(3.653,3.704,lateral)))*run;
			float weathered=.78+.155*sin(spot.z*21.0)+.065*r;
			vec3 worn=vec3(.64,.481,.269)*mix(vec3(.57),texture(scan,UV).rgb,.48);
			ALBEDO=mix(ALBEDO,worn,abrasion*.83*weathered);
			ROUGHNESS=mix(ROUGHNESS,.735,abrasion*.67);
			EMISSION=vec3(.088,.062,.033)*abrasion*weathered;
		}
	}
}
