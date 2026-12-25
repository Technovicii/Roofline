shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
/* Use the same three survey strips and the game's concrete variation.
   The centered U coordinates encode glass / enamel / brass / wet paint.
   These four local batches carry no normal displacement or extra pass. */
uniform sampler2D pigments : source_color,filter_nearest,repeat_disable;
uniform sampler2D lamps : source_color,filter_nearest,repeat_disable;
uniform sampler2D response : filter_nearest,repeat_disable;
uniform sampler2D patina : source_color,filter_linear_mipmap,repeat_enable;
uniform int place;
uniform bool spin=false;
varying vec3 world;
varying vec3 n;
varying vec3 pigment;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=MODEL_NORMAL_MATRIX*NORMAL;
	pigment=pow(max(COLOR.rgb,vec3(.0001)),vec3(OUTPUT_IS_SRGB?.723:1.));
}
void fragment(){
	vec3 paint=texture(pigments,UV).rgb;
	vec3 filament=texture(lamps,UV).rgb;
	vec2 brushed=texture(response,UV).gb;
	vec3 base=paint*pigment;
	vec3 glow=vec3(.0);
	float spec=.385;
	float rough=brushed.x;
	float metal=brushed.y;
	bool chip=UV.x<.571;
	bool ice=place==0&&world.x>11.05&&world.x<15.72&&world.z< -2.48&&world.z> -6.73&&world.y<1.78;
	// The remaining shopfront and distant landing lamps are untouched.
	if((place==0&&!ice)||(place==3&&world.y<35.)){
		base=paint*COLOR.rgb;
		glow=filament*2.65;
		spec=.5;
	}else if(place==3){
		// Through seven horizontal bronze rings, two Fresnel elements
		// revolve slowly. The crown stays warm even between the lobes.
		vec3 lens=world-vec3(117.,42.36,-160.);
		float t=spin?TIME*.405:.68;
		vec2 axis=vec2(cos(t),sin(t));
		float beam=abs(dot(normalize(lens.xz+vec2(.0001)),axis));
		float lobe=smoothstep(.37,.993,beam);
		float heart=1.-smoothstep(.06,2.52,abs(lens.y));
		vec3 ridges=vec3(.9,.486,.175);
		vec3 lens_tint=mix(vec3(.74,.225,.063),vec3(1.,.88,.519),.27+heart*.46+lobe*.27);
		glow=(UV.x<.14?ridges:lens_tint)*(.90+.17*heart+.176*lobe);
		base*=.034;spec=.098;rough=.271;metal=.069;
	}else if(chip){
		// Legible porcelain type rather than clipped luminous rectangles.
		glow=filament*1.218;
		base=paint*.118;
		rough=.436;metal=.095;spec=.123;
	}else{
		float angle=1.-clamp(dot(NORMAL,VIEW),.0,1.);
		float rim=angle*angle;
		vec2 plane=abs(n.y)>.72?world.xz:vec2(abs(n.x)>.76?world.z:world.x,world.y);
		float stain=texture(patina,plane*.423).r;
		float grain=clamp((stain-(OUTPUT_IS_SRGB?.55:.263))*1.4,-.37,.31);
		float occ=1.;
		vec3 bounce=vec3(.011,.018,.025);
		if(place==0){
			// Blue reflected sky within the two open wells. The sign below
			// remains static and accepts its real repair label as before.
			float chill=smoothstep(1.025,1.62,world.y);
			occ=.68+.32*smoothstep(.0,.45,world.y);
			bounce+=vec3(.023,.087,.126)*chill;
			rough*=1.-.30*chill;
			if(metal>.35){
				bounce+=rim*vec3(.086,.147,.191);
				spec=.52;
			}
		}else if(place==1){
			// Enamel lip and brass studs at the slide opening.
			float slat=smoothstep(1.03,1.64,world.y)*(1.-smoothstep(1.64,2.62,world.y));
			bounce+=vec3(.021,.079,.093)*slat;
			occ=.70+.30*smoothstep(.02,.512,world.y);
		}else{
			// Wind-blown salt and cast seam beneath each actual iron ring.
			float height=world.y-14.2;
			if(height>5.46&&height<24.4){
				float seam=fract((height-5.48)/3.76);
				float chalk=smoothstep(.027,.175,seam)*(1.-smoothstep(.846,1.,seam));
				occ=.715+.285*chalk;
				base*=mix(vec3(.92,.852,.753),vec3(1.,1.,.979),chalk);
				bounce+=vec3(.058,.04,.028)*chalk;
			}else if(height<=5.46){
				float porch=1.-smoothstep(1.12,2.61,abs(world.x-117.));
				bounce+=porch*vec3(.13,.056,.019)*max(0.,n.z);
			}
		}
		base*=occ*(1.+grain*.445);
		bounce+=vec3(.015,.021,.026)*rim;
		glow=bounce*occ*(.77+.23*pigment)*(.86+grain);
		rough+=grain*.36;
	}
	ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.191,.85);
	SPECULAR=spec;
	EMISSION=glow;
}
