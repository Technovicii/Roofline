shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
/* Theatre: fabric folds, the painted sky and miniature moon.
 * Diner: the original pendants mark a series of pools on the timber.
 * Roof: warm glazed bowls, broth and egg on the existing carved meshes.
 * No screen copy, added lamp, decal passes, time dependence or displacement.
 * Local coordinates are from the Blender survey (Y-up, north is -Z). */
uniform int venue=0;
uniform int finish=0;
uniform sampler2D timber:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D grooves:hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec3 filament;
uniform float balance=.90;
varying vec3 p;
varying vec3 dye;
varying float crest;
void vertex(){
	p=VERTEX;
	dye=pow(max(vec3(.0001),COLOR.rgb),vec3(OUTPUT_IS_SRGB?.66:1.));
	crest=NORMAL.y;
}
void fragment(){
	// finish: 0 linen, 1 alloy, 2 wood, 3 lit glass.
	vec3 albedo=dye;
	vec3 glow=vec3(.0);
	float rough=.57;
	float spec=.355;
	float metal=.04;
	if(finish==1){
		rough=.47;metal=.395;spec=.34;
	}
	if(finish==2){
		// Same two samples as the original plank material.
		albedo*=texture(timber,UV).rgb;
		NORMAL_MAP=texture(grooves,UV).rgb;
		NORMAL_MAP_DEPTH=.57;
		rough=.588;
		metal=.0;
	}
	if(finish==3){
		glow=filament*balance;
		albedo=filament*.136;
		rough=.414;
		metal=.038;
		spec=.13;
	}
	if(venue==0){
		// The moon is a separate, lit circular mesh. Light is confined to
		// the screen's three staggered ridges, not the brass or back sign.
		vec2 d=p.xy-vec2(1.837,4.404);
		float r2=dot(d,d);
		if(finish==3&&abs(p.z-.174)<.015&&r2<.57){
			float limb=smoothstep(.075,.47,r2);
			albedo=vec3(.083,.069,.036);
			glow=mix(vec3(.97,.82,.51),vec3(.86,.525,.281),limb);
		}else if(abs(p.x)<3.98&&p.y>1.095&&p.y<5.53&&p.z>.14&&p.z<.205){
			float height=smoothstep(2.8,5.53,p.y);
			float shaft=1./(1.+.33*r2);
			float corner=1.-.128*smoothstep(2.96,3.952,abs(p.x));
			if(p.z<.18){
				// A warm horizon fades to a cold roof; no projected texture.
				vec3 lamp=mix(vec3(.944,.522,.277),vec3(.299,.283,.436),height);
				glow=(lamp+vec3(.13,.094,.048)*shaft)*corner;
			}else{
				vec3 j=p.z<.186?vec3(.177,.212,.326):(p.z<.193?vec3(.146,.15,.238):vec3(.128,.121,.172));
				glow=(j+vec3(.154,.096,.068)*shaft)*corner;
			}
			albedo=dye*.041;
			metal=.0;rough=.84;spec=.078;
		}else if(abs(p.x)>3.82&&abs(p.x)<7.03&&p.z>.094&&p.z<.47&&p.y>1.11&&p.y<5.57){
			// Cylinder folds remain modelled. The edge nearest the picture
			// picks up the projection; outer folds fall into cool velvet.
			float face=clamp(dot(NORMAL,VIEW),.0,1.);
			float edge=1.-smoothstep(3.92,6.91,abs(p.x));
			float fall=.64+.36*smoothstep(1.1,4.8,p.y);
			vec3 velvet=vec3(.273,.073,.116)*(.37+.63*face)+dye*vec3(.318,.49,.484);
			albedo=velvet*fall;
			glow=vec3(.024,.096,.083)+vec3(.118,.036,.009)*edge*fall*(.46+.54*face);
			spec=.171;metal=.09;rough=.756;
		}else if(finish!=3){
			if(p.y>5.48 && abs(p.x)<2.85 && p.z>.23){
				// Keep warm lettering, rather than clipping white across the title.
				albedo=dye*vec3(.82,.79,.715);
				spec=.184;
			}else{
				glow+=vec3(.102,.068,.038)*dye*clamp(.16+.84*crest,.0,1.);
			}
		}
	}else if(venue==1){
		// Two rows of pendant shades at |x|=1.539, with a gap for the
		// central boarding doors. The light reaches the aisle obliquely.
		float span=abs(abs(p.z)-5.64);
		float dz=min(span,abs(span-2.191));
		float dx=abs(abs(p.x)-1.539);
		float pool=1./(1.+dz*dz*1.92+dx*dx*1.41);
		if(finish==3){
			// Recessed tube diffusers, rounded ceramic shades and the two
			// brass cages have separate cores. The warm spill on a nearby
			// counter follows the actual row of hanging points.
			if(abs(p.x)<.13 && p.y>1.95){
				float soft=1.-smoothstep(.023,.113,abs(p.x));
				glow=mix(vec3(.753,.622,.484),vec3(.972,.902,.775),soft);
			}else if(dx<.15 && dz<.16 && p.y>1.414 && p.y<1.633){
				float bulb=1.-smoothstep(.026,.154,length(vec2(dx,dz)));
				float lamp=.969+.031*step(.0,p.x*p.z);
				glow=mix(vec3(.854,.627,.325),vec3(1.014,.911,.695),bulb)*lamp;
			}else if(abs(p.y-.658)<.21){
				float strip=1.-smoothstep(.016,.183,abs(p.y-.658));
				glow+=vec3(.02,.114,.139)*strip;
			}
		}else{
			vec3 honey=vec3(.302,.183,.079);
			float ground=smoothstep(.14,.88,crest);
			float h=smoothstep(-1.49,-.29,p.y);
			float fall=clamp(.24+.46*h+.57*ground,.0,1.);
			glow=honey*albedo*pool*fall;
			if(finish==2){
				albedo*=vec3(1.08,1.15,1.22);
				glow+=vec3(.055,.028,.009)*pool*ground;
				rough=.477+.13*(1.-pool);
			}else{
				albedo=mix(albedo,albedo*vec3(.73,.82,1.),.71);
				if(finish==1)metal=.29;
			}
		}
	}else if(venue==2){
		// Individual bowls share a .728-m pitch. Restrict the narrow
		// cobalt stripe to ceramic; leave each topping and second egg intact.
		vec2 q=vec2(p.x+.045,mod(p.z,.728)-.364);
		float radius=length(q);
		float rim=smoothstep(.137,.25,radius);
		float y=p.y-.047;
		float sheen=1.-clamp(dot(NORMAL,VIEW),.0,1.);
		if(y<.196&&finish==0){
			float band=1.-smoothstep(.0025,.006,abs(y-.093));
			float bounce=.48+.52*smoothstep(.0,.19,y);
			albedo=mix(dye*vec3(.87,.956,1.),vec3(.084,.224,.37),band)*bounce;
			glow=albedo*vec3(.174,.116,.079)*(.65+.35*sheen);
			rough=.291;spec=.327;
		}else if(finish==1){
			albedo=dye*vec3(.75,.95,1.);
			glow=vec3(.031,.078,.102);
			rough=.253;
		}else{
			float gold=smoothstep(.18,.55,dye.r-dye.b);
			albedo*=mix(vec3(.76,.782,.749),vec3(.98,.946,.872),gold);
			float occlusion=1.-.46*rim;
			albedo*=occlusion;
			glow=albedo*vec3(.192,.11,.052)*occlusion;
			rough=mix(.506,.337,gold);spec=.212;
		}
	}else if(venue==3){
		float centre=1.-smoothstep(.122,.49,abs(p.x));
		if(finish!=3){
			glow=vec3(.219,.115,.048)*albedo*(.22+.78*centre)*smoothstep(.29,1.,p.y);
			if(finish==0)albedo*=vec3(.844,.848,.916);
			if(finish==1 && p.y<.984){
				// Leave the drawer quieter than the glazed serving.
				albedo=mix(albedo,COLOR.rgb,.42);
			}
		}
	}
	ALBEDO=albedo;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=spec;
	EMISSION=glow;
}
