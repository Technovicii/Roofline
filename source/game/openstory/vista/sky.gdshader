shader_type sky;
/* Shared direction with the level's sun and sea. No TIME or camera
 * position: reflection capture only updates on load/profile change. */
uniform sampler2D plate : filter_linear, repeat_enable;
uniform mat3 axes;
uniform vec3 star;
uniform vec3 zenith;
uniform vec3 stratus;
uniform vec3 key;
uniform float offset_u;
uniform float bias;
uniform int region;
uniform bool economy;
uniform bool film_stock=false;
void sky(){
	vec3 d=normalize(EYEDIR);
	float h=max(0.,d.y);
	float mu=max(dot(d,star),0.);
	float band=exp(-h*4.6);
	float core=length(d-star);
	vec3 c=mix(zenith,stratus,band);
	if(!economy){
		vec3 l=d*axes;
		vec2 uv=vec2(atan(l.x,l.z)/6.28318531+offset_u,min(.496,acos(clamp(l.y,-1.,1.))*.31830989));
		vec3 cloud=max(texture(plate,uv).rgb,vec3(0.))*bias;
		float light=dot(cloud,vec3(.28,.61,.11));
		cloud/=1.+.68*mix(cloud,vec3(light),.45);
		if(region==0){
			c=mix(c,cloud*mix(vec3(.50,.77,.99),vec3(1.03,.93,.72),band),.63);
		}else if(region==1){
			c=mix(c,cloud*mix(vec3(.54,.67,1.),vec3(1.45,.73,.43),exp(-abs(h-.13)*4.1)),.71);
		}else{
			// Stereographic stars. Use a resolution-aware
			// radial profile: a tiny star cannot jump on and off each
			// time a walking camera crosses a pixel centre.
			vec2 p=d.xz/(1.+h)*132.;
			vec3 serial=fract(floor(p).xyx*vec3(.103,.113,.098));
			serial+=dot(serial,serial.yzx+33.33);
			vec3 seed=fract((serial.xxy+serial.yzz)*serial.zyx);
			vec2 q=fract(p)-(.35+.30*seed.xy);
			float a2=dot(q,q);
			float footprint=min(.082,.25*(dot(dFdx(p),dFdx(p))+dot(dFdy(p),dFdy(p))));
			float primary=smoothstep(.968,.998,seed.z);
			float radius=.0031+.0038*primary;
			float kernel=radius+.39*footprint;
			float energy=(radius+.0036)/kernel;
			float pin=exp2(-.85*a2/kernel)*energy;
			float blue=smoothstep(.21,.93,seed.x);
			vec3 tint=mix(vec3(.99,.83,.61),vec3(.67,.85,1.09),blue);
			float night=smoothstep(.145,.48,h);
			// A narrow, dusty diagonal. Borrow the existing sky plate's
			// cloud density; no second panorama or animated sky updates.
			float latitude=dot(d,vec3(-.62,.448,-.644));
			float dust=exp(-22.*latitude*latitude)*night;
			c+=cloud*vec3(.26,.15,.14);
			c+=dust*(vec3(.020,.027,.044)+cloud*vec3(.027,.035,.069));
			float level=smoothstep(.947-.071*dust,.993,seed.z);
			c+=tint*pin*level*(.43+.34*primary)*night;
			c+=vec3(.38,.135,.05)*exp(-abs(h-.071)*9.)*max(.0,d.z);
		}
		if(film_stock){
			// Use the plate itself to reveal where the light cuts through
			// cloud. Keep the sun/moon, reflectance and key on one bearing.
			float forward=mu*mu;
			float rim=smoothstep(.06,.67,light);
			float vapour=(.27+.73*rim)*band;
			if(region==0){
				// Warm vapour on the east flank, pearly air to the west.
				vec3 dawn=mix(vec3(.655,.826,.961),vec3(1.075,.912,.773),forward);
				// Taper away close to the solar disc: the brightest HDR
				// cloud already contains its own natural silver lining.
				float off_axis=1.-smoothstep(.882,.999,mu);
				c=mix(c,dawn,vapour*(.38+.23*forward)*off_axis);
				c+=cloud*vec3(.084,.079,.067)*(.25+.75*forward)*off_axis;
			}else if(region==1){
				// Only the low side facing the sun catches copper spray.
				float fire=forward*forward;
				vec3 salt=mix(vec3(.514,.508,.583),vec3(1.098,.738,.476),fire);
				c=mix(c,salt,band*(.38-.12*rim));
				c+=cloud*vec3(.124,.057,.027)*fire;
			}else{
				// A last strip of magenta weather is distinct from the blue
				// light of the moon. No night-time solar glare.
				float high=smoothstep(.22,.61,h);
				c*=mix(vec3(.796,.874,.99),vec3(.96,.979,1.),high);
				c+=cloud*vec3(.092,.086,.149)*(.18+.82*forward);
				c+=vec3(.087,.038,.079)*vapour;
			}
		}
	}
	if(region==2){
		float disc=1.-smoothstep(.010,.013,core);
		float limb=length(d-star+axes[0]*.011-axes[1]*.008);
		c+=key*(disc*(.4+smoothstep(.006,.012,limb))+.24*exp(-core*18.));
	}else{
		float halo=pow(mu,11.);
		c+=key*(.092*halo+.31*exp(-core*12.)+1.42*(1.-smoothstep(.010,.014,core)));
	}
	COLOR=mix(stratus*.81,c,smoothstep(-.041,.035,d.y));
}
