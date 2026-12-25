shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled;
/* Fresnel against the sky, two directional slope samplers and a downsampled
 * azimuthal impostor of this district's real outer coast. No screen reads.
 * The softly lapped seams follow actual quay footprints. */
uniform vec3 star;
uniform vec3 key;
uniform vec3 stratus;
uniform vec3 zenith;
uniform vec3 shallows;
uniform vec3 trough;
uniform int region;
uniform bool economy;
uniform bool still;
uniform float response = 0.;
uniform float sheltered_harbour = 1.;
uniform sampler2D slopes : repeat_enable,filter_linear_mipmap;
uniform sampler2D coast : repeat_enable,filter_linear;
uniform sampler2D shelf : repeat_disable,filter_linear;
varying vec3 p;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 xy=p.xz;
	float r=distance(CAMERA_POSITION_WORLD,p);
	vec3 ray=normalize(p-CAMERA_POSITION_WORLD);
	float t=still?0.:TIME;
	vec3 flow=texture(slopes,xy*.027+vec2(.009,.018)*t).rgb-.5;
	if(!economy){
		vec2 small=mat2(vec2(.84,.54),vec2(-.54,.84))*xy*.083;
		flow+=.54*(texture(slopes,small+vec2(-.004,.024)*t).rgb-.5);
	}
	float shelter=0.;
	// The ferry channel lies between the dock heads, shielded from the
	// open-bay sky. Fade with the surveyed water plane, not the camera.
	if(region==1 && !economy){
		vec2 inlet=vec2(xy.x*.024,(xy.y+18.)*.014);
		shelter=sheltered_harbour*(1.-smoothstep(.69,1.42,length(inlet)));
	}
	float scale=region==1?mix(.41,.237,shelter):.26;
	float span=smoothstep(24.,203.,r);
	scale*=mix(1.,.31,span);
	vec3 n=normalize(vec3(flow.r*scale,1.,flow.g*scale));
	vec3 ref=reflect(ray,n);
	float cap=clamp(.5+.8*flow.b,.0,1.);
	float sh=texture(shelf,xy/544.+.5+flow.rb*.00079).r;
	float foam=smoothstep(.51,.99,sh)*(.21+.79*cap);
	vec3 body=mix(trough,shallows,clamp(.18+.4*cap+.28*sh,.0,1.));
	vec3 wave=mix(stratus,zenith,smoothstep(-.02,.8,ref.y));
	float spec=max(.0,dot(ref,star));
	wave+=key*(.18*pow(spec,21.)+(1.37-.94*span)*pow(spec,364.));
	if(!economy){
		// One refinement at the bearing of the measured ridge, rather than
        // assuming a flat, constant-distance wall behind every coastline.
        vec2 pos=ref.xz+CAMERA_POSITION_WORLD.xz/900.;
		float u=atan(pos.x,-pos.y)*.159154943;
		vec3 horizon=texture(coast,vec2(u,(float(region)+.5)/3.)).rgb;
		float bank=max(478.,1200.*horizon.g);
        pos=ref.xz+CAMERA_POSITION_WORLD.xz/bank;
        u=atan(pos.x,-pos.y)*.159154943;
        horizon=texture(coast,vec2(u,(float(region)+.5)/3.)).rgb;
        float rise=max(0.,ref.y)-max(CAMERA_POSITION_WORLD.y,0.)/bank;
		// When one grazing pixel spans several ripples, widen just the
		// reflected coast's edge. Preserve the sun path over level water:
		// the keyed specular streak needs its full broken silhouette.
		float cone=0.;
		if(region==1){
			float footprint=length(fwidth(xy));
			float sun_path=dot(vec3(ray.x,-ray.y,ray.z),star);
			cone=clamp((footprint-.158)*.125,0.,.029);
			cone*=(1.-smoothstep(.28,.46,abs(ray.y)))*(1.-smoothstep(.94,.977,sun_path));
		}
		float dark=1.-smoothstep(horizon.r*.44-.012-cone,horizon.r*.44+.021+cone,rise);
		wave=mix(wave,trough*.75+stratus*.25,dark*.69);
		// Taper coverage where a distant window cluster becomes subpixel.
		// Reflect only the settled light; the harbour reply is the lamp above.
		float panel=smoothstep(.025,.158,horizon.b);
		// Broken vertical reflected streaks, not a polyline through the
		// binned max heights. Soft coverage stays stable on a flight.
		float extent=.021+horizon.b*.346;
		float vertical=1.-smoothstep(.0,extent,max(.0,rise-.008));
		float shimmer=mix(.30,1.,smoothstep(.25,.74,cap+.84*flow.r));
		float channel=region==1?.68:(.24+.76*response);
		wave+=vec3(.232,.159,.082)*vertical*panel*shimmer*channel;
        if(region==0){
            float glancing=1.-smoothstep(.013,.136,ref.y);
            wave=mix(wave,vec3(.565,.677,.716),glancing*.218);
        }
	}else{
		// The small profile skips the directional shore lookup. At the
		// grazing angles seen from a pier, preserve the darker water mass
		// underneath the sun. Reuse the existing normal and foam channels.
		float beach=1.-smoothstep(.00,.173,ref.y-.0012*max(CAMERA_POSITION_WORLD.y,.0));
		float spray=smoothstep(.22,.75,cap+.67*flow.r);
		vec3 reef=mix(trough,shallows,.19+.35*spray);
		wave=mix(wave,reef*.76+stratus*.24,beach*mix(.77,.29,span));
	}
	float f=clamp(.22+.71*pow(1.-clamp(abs(dot(ray,n)),.0,1.),3.5),.19,.94);
	if(shelter>.0){
		// Dielectric water-air F0 at n=1.333, not an opaque blue mirror.
		float turn=1.-clamp(abs(dot(ray,n)),0.,1.);
		float turn2=turn*turn;
		float fresh=.0204+.9796*turn2*turn2*turn;
		f=mix(f,fresh,shelter*.97);
		// The roofline cuts out most bright horizon directions in the
		// sheltered basin. Keep the narrow copper streak where open.
		float track=smoothstep(.929,.998,spec);
		float blocked=shelter*(1.-.65*track);
		wave*=mix(vec3(1.),vec3(.557,.562,.605),blocked);
		float bank=sh*(1.-.66*track);
		body*=1.-.28*bank*shelter;
	}
	vec3 c=mix(body,wave,f);
	// At low light foam borrows the same blue-violet air as the stone.
	// Keep the original coverage mask, but remove its milky overlay.
	vec3 wash=mix(vec3(.68,.84,.86),vec3(.337,.381,.423),shelter);
	c=mix(c,wash,mix(.39,.245,shelter)*foam);
	// Lantern room (117, 42.4, -160). A muted apricot ripple where
	// the west-facing beam sweeps the outer harbour in a single 18° arc.
	if(region==1&&response>.0){
		vec2 axis=vec2(-.951057,.309017);
		if(response<.999){
			float phi=.31415927*smoothstep(.0,1.,response);
			axis=vec2(-cos(phi),sin(phi));
		}
		vec3 to_beacon=vec3(117.,42.4,-160.)-p;
		float along=dot(-to_beacon.xz,axis);
		float across=dot(to_beacon.xz,vec2(axis.y,-axis.x))+flow.r*1.35;
		float angle=across/max(2.,2.2+along*.086);
		float soft=1.-smoothstep(.13,1.25,abs(angle));
		soft*=smoothstep(22.,39.,along)*(1.-smoothstep(92.,154.,along))*smoothstep(.0,.24,response);
		float glint=.55+.45*cap;
		if(!economy)glint+=.70*pow(max(.0,dot(ref,normalize(to_beacon))),15.);
		c+=vec3(.188,.103,.038)*soft*glint;
	}
	vec3 mist=mix(stratus,trough,.17);
    if(region==0)mist=mix(mist,vec3(.558,.688,.769),.59);
    ALBEDO=mix(c,mist,.47*smoothstep(160.,612.,r));
}
