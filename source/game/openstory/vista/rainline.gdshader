shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

// Six pieces of the Blender station. Coordinates are east, height, south.
// A mirrored eye ray hits each practical light's own plane, and loses focus
// as the eye gets closer to the paving. The only textures are the original
// aggregate and aggregate normal; the asphalt retains one texture lookup.
uniform int place=0;
uniform int coat=0;
uniform sampler2D patina:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D slab:hint_normal,filter_linear_mipmap,repeat_enable;
uniform bool powered=false;
varying vec3 p;
varying vec3 dye;
varying vec3 native_dye;
varying float crest;

// Only the two visible soles near the close, lit paving intercept a
// part of the reflected light. zw is the projected long axis attenuated
// as that sole lifts; a zero vector makes the untouched plate exact.
uniform vec4 shoe_l=vec4(0.);
uniform vec4 shoe_r=vec4(0.);
float footprint(vec2 q,vec4 foot){
	vec2 delta=q-foot.xy;
	float v=dot(delta,foot.zw);
	float d=max(0.,dot(delta,delta)-.572*v*v);
	float f=max(0.,1.-12.48*d);
	float g=f*f;
	return g*(.23+.595*g*g)*dot(foot.zw,foot.zw);
}

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	native_dye=COLOR.rgb;
	dye=pow(max(vec3(.0001),COLOR.rgb),vec3(OUTPUT_IS_SRGB?.66:1.));
	crest=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}

float pool(vec2 d){
	return 1./(1.+dot(d,d));
}

// Lobe elongated in the observer's direction, broken by real stone grain.
float spec_pool(vec2 q, vec2 along, float stretch){
	vec2 d=vec2(dot(q,along)/stretch, dot(q,vec2(-along.y,along.x)));
	float f=pool(d);
	return f*f;
}
vec2 mirror_pole(vec2 q,float x,float z){
	float dx=q.x-(q.x<0.?-x:x);
	return vec2(dx-(dx<0.?-.891:.891),q.y-z);
}

// Choose the closest lamp in the *elongated* reflection metric,
// not simply by nearest X or Z. This keeps the lobe continuous when
// an oblique viewer crosses a bay midpoint. No sorting or history.
float twin_glint(vec2 q,vec2 along,float row,float offset,float lengthen,float scale){
	float k=1.-1./(lengthen*lengthen);
	float centre=q.x-q.y*k*along.x*along.y/(1.-k*along.x*along.x);
	float nearest=centre<0.?-row:row;
	nearest+=(centre<nearest?-offset:offset);
	return spec_pool(vec2(q.x-nearest,q.y)*scale,along,lengthen);
}
float arcade_glint(vec2 q,vec2 along){
	float k=1.-1./(3.05*3.05);
	float slope=k*along.x*along.y/(1.-k*along.y*along.y);
	float outshine=.0;
	for(int i=-1;i<=1;i++){
		float dx=q.x-3.198*float(i);
		float bay=clamp(round((q.y-slope*dx)/7.5),-1.,1.);
		outshine=max(outshine,spec_pool(vec2(dx,q.y-7.5*bay)*1.033,along,3.05));
	}
	return outshine;
}

void fragment(){
	vec3 base=place<3?native_dye:dye;
	vec3 grain=vec3(1.);
	vec2 pebble=vec2(0.);
	vec3 glow=vec3(.0);
	vec3 hearth=vec3(1.,.575,.255);
	vec3 rain=vec3(.338,.619,.96);
	NORMAL_MAP=vec3(.5,.5,1.);
	NORMAL_MAP_DEPTH=.0;
	float rough=.74;
	float metal=.0;
	float spec=.5;
	if(coat<=1){
		grain=texture(patina,UV).rgb;
		base*=grain;
		if(coat==1){
			vec3 bump=texture(slab,UV).rgb;
			NORMAL_MAP=bump;
			NORMAL_MAP_DEPTH=.72;
			pebble=bump.rg-.5;
		}else{
			rough=.52;
			metal=.07;
			pebble=vec2(grain.r-.538,grain.g-.511)*.452;
		}
	}
	vec3 eye=CAMERA_POSITION_WORLD-p;
	float reach=max(.001,length(eye));
	vec2 along=eye.xz/max(.001,length(eye.xz));
	float face=clamp(dot(NORMAL,VIEW),.0,1.);
	float fres=1.-face;
	float facing=clamp(crest,.0,1.);
	if(place<3){
		float plane=1.-smoothstep(.07,.15,abs(p.y-(place==2?14.4:0.)));
		float mask=plane*facing*(1.-smoothstep(30.,62.,reach));
		if(place==0){
			mask*=1.-smoothstep(18.,22.,abs(p.x));
			mask*=1.-smoothstep(42.,50.,abs(p.z-4.));
		}else if(place==1){
			mask*=1.-smoothstep(11.45,16.,abs(p.z-101.5));
		}else{
			mask*=1.-smoothstep(10.3,12.45,abs(p.x+95.));
			mask*=1.-smoothstep(8.5,10.5,abs(p.z+177.));
		}
		if(mask>.001){
			float h=max(.23,eye.y);
			vec2 ray=-eye.xz/h;
			float tile=clamp(grain.g*(OUTPUT_IS_SRGB?1.:2.1),.0,1.);
			float low=coat==0?.459:.333;
			float wet=1.-smoothstep(low,low+(coat==0?.119:.164),tile);
			float film=(.253+.747*wet)*smoothstep(.072,.62,eye.y);
			float edge=(.25+.75*fres*fres)*film;
			vec3 light=vec3(.0);
			vec2 surf=p.xz;
			vec2 ripple=pebble*(.875+1.16*wet)*min(7.,reach);
			// Preserve dry aggregate outside the galleries and avoid
			// washing out the dark gaps between each row of lamps.
			vec3 stone=mix(native_dye,dye,place==1?.61:.28)*grain;
			stone*=mix(vec3(.949,.988,1.030),vec3(.782,.858,.988),wet);
			base=mix(base,stone,mask);
			spec=mix(spec,.32,mask);
			rough=mix(rough,.601-.197*wet,mask);
			if(place==0){
				// Twin amber lamp posts on either side of the brass wind rose.
				vec2 q=surf+ray*4.03+ripple;
				vec2 r=surf+ray*4.27+ripple;
				float shine=twin_glint(q-vec2(.0,20.2),along,7.6,.891,5.11,.875)
					+twin_glint(r-vec2(.0,37.),along,13.2,.891,4.86,.858);
				float pools=pool(mirror_pole(surf,7.6,20.2)*.38)+pool(mirror_pole(surf,13.2,37.)*.36);
				light+=hearth*(.115*pools+1.197*shine*edge);
				// Yuntai, south square: the virtual image of the memorial clock
				// and its fanlights, split by the short cobble joints. A plane hit
				// cannot reflect points above the horizon behind the eye.
				float fan_weight=smoothstep(7.6,17.6,surf.y);
				vec2 grain_uv=(p.xz+vec2(20.5,-7.5))*vec2(19./41.,20./43.);
				vec2 stone_id=floor(grain_uv);
				float pitch_shift=.5*mod(stone_id.x,2.);
				vec2 block=vec2(grain_uv.x*2.0,grain_uv.y*3.0+pitch_shift);
				vec2 joint=.5-abs(fract(block)-.5);
				float course=smoothstep(.006,.019,min(joint.x,joint.y*.69));
				vec2 cell=floor(block);
				vec3 rand3=fract(cell.xyx*vec3(.1031,.1030,.0973));
				rand3+=dot(rand3,rand3.yzx+33.33);
				float block_var=fract((rand3.x+rand3.y)*rand3.z);
				float narrow=1.-smoothstep(12.,31.,reach);
				float granite=clamp(dot(grain.rgb,vec3(.235,.64,.125)),.01,1.);
				float sheet=smoothstep(.28,.56,.79-granite+.083*block_var);
				float inlay=length(surf-vec2(.0,29.));
				float crescent=1.-smoothstep(.024,.111,abs(inlay-10.1));
				float stone_weight=fan_weight*mask;
				vec3 night_blue=vec3(.639,.731,.83);
				vec3 style=mix(night_blue,vec3(.966,.862,.787),.43*block_var);
				base=mix(base,(.59*base+.41*native_dye*.432)*style*
					(1.-.56*narrow*(1.-course))*(.74+.37*block_var*narrow),stone_weight);
				rough=mix(rough,.459-.256*sheet+.093*(1.-course),stone_weight);
				NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.376,stone_weight);
				vec2 pepper=pebble*(1.36+.47*sheet);
				vec2 v=ray+pepper*.345+vec2(.005,-.012)*(block_var-.52);
				float point=(surf.y-5.783)/max(.105,-v.y);
				vec2 pane=vec2(surf.x+point*v.x,point-12.35);
				vec2 ell=pane/vec2(24.5,8.07);
				float radius=length(ell);
				float cover=smoothstep(-1.1,.38,pane.y)*(1.-smoothstep(.91,1.16,radius));
				float band=smoothstep(.43,.66,radius)*(1.-smoothstep(.91,1.08,radius));
				float raynum=atan(ell.y,ell.x+.00001)*12.732395;
				float frame=smoothstep(.01,.15,abs(fract(raynum+.5)-.5));
				float chronos=1.-smoothstep(1.63,3.79,length(pane-vec2(.0,1.44)));
				float open_angle=smoothstep(.09,.41,-v.y);
				float gloss=fan_weight*open_angle*(.13+.87*sheet)*(.52+.48*fres*fres)*(.48+.52*course);
				light+=gloss*(vec3(.946,.566,.247)*band*cover*(.26+.417*frame)
					+vec3(.263,.502,.869)*cover*.367+vec3(.817,.91,1.)*.731*chronos);
				light+=hearth*(.182*pools+.992*shine*edge)*fan_weight;
				light+=vec3(.272,.157,.044)*crescent*fan_weight*sheet;
				// Old station platforms: short taut-jointed ashlar beneath
				// the coffered ceiling. The two rows of 3.9 m opal pendants
				// are independent of the powered strips on the platform sides.
				float hall=(1.-smoothstep(5.05,6.42,abs(p.x)))
					*(1.-smoothstep(17.98,20.21,abs(p.z+8.5)));
				if(hall>.001){
					vec3 slate_color=mix(vec3(.682,.779,.924),vec3(.899,.802,.727),block_var);
					float edging=abs(abs(p.x)-3.932);
					float gilded=(1.-smoothstep(.039,.064,edging))*narrow;
					vec3 ashlar=(.53*base+.47*native_dye*.438)*(1.-.46*narrow*(1.-course));
					ashlar*=slate_color*(.891+.176*block_var*narrow);
					base=mix(base,mix(ashlar,vec3(.377,.238,.121),gilded),hall*mask);
					rough=mix(rough,.519-.249*sheet+.114*(1.-course),hall*mask);
					NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.437,hall*mask);
					vec2 lamp_ray=surf+ray*3.87+pebble*2.91;
					vec2 hit=vec2(abs(lamp_ray.x)-.864,lamp_ray.y+8.5);
					hit.y-=clamp(round(hit.y/5.94+.5)-.5,-2.5,2.5)*5.94;
					float lobe=spec_pool(hit*1.97,along,3.91);
					// The six-panel bays are each 5.94 m long.
					float in_bay=(fract((p.z+8.5)/5.94)-.5)*5.94;
					float warmth=pool(vec2(abs(p.x)-.864,in_bay)*.763);
					float collar=pool(vec2(abs(p.x)-4.49,2.97-abs(in_bay))*3.19);
					float film0=(.073+.927*sheet)*(.53+.47*course)*(.43+.57*fres*fres);
					vec3 gleam=vec3(1.,.674,.361)*(.151*warmth+.536*film0*lobe)
						+vec3(.34,.52,.82)*(.038+.051*sheet)+vec3(.134,.084,.034)*gilded;
					light+=gleam*hall;
					base*=1.-.56*collar*hall;
				}
				// Milk-glass title and the three amber accents at each end.
				vec2 sign_hit=surf+ray*6.66+vec2(.0,-14.64)+ripple;
				float title=pool(sign_hit*vec2(.327,.42));
				float stripe=pool(vec2((abs(sign_hit.x)-4.58)*1.21,sign_hit.y*.338));
				light+=vec3(1.,.773,.511)*title*(.061+.361*edge)+hearth*.568*stripe*edge;
				// Flush gate reader lights. Their turquoise line is narrow
				// enough to leave the bronze paving and the NPC readable.
				vec2 gate=surf+ray*.99+vec2(.0,-15.19)+ripple*.151;
				light+=vec3(.224,.871,.836)*twin_glint(gate,along,2.8725,.7035,4.78,3.9)*edge*.303;
				// Three stationary coaches facing east. 1.408 m mullion pitch.
				float side=max(.18,-ray.x);
				float d=(p.x+7.810)/side;
				float xmask=smoothstep(-7.91,-7.38,p.x)*(1.-smoothstep(-1.8,1.,p.x));
				float window_z=p.z+ray.y*d+ripple.y*.31+14.66;
				float car_z=abs(window_z-clamp(round(window_z/15.32),-1.,1.)*15.32);
				float mullion=abs(fract(car_z/1.408+.5)-.5);
				float train=pool(vec2((d-2.11)*1.97,max(.0,car_z-6.75)*4.));
				float panel=mix(.29,1.,smoothstep(.021,.18,mullion));
				// A pair of narrow door lights interrupts each row of seats.
				float z_local=window_z-clamp(round(window_z/15.32),-1.,1.)*15.32;
				float door=min(abs(z_local+.704),abs(car_z-6.336));
				panel*=.55+.45*smoothstep(.43,.74,door);
				float leak=pool(vec2((p.x+7.810)*.497,max(.0,abs(p.z+14.66)-22.)));
				light+=vec3(1.,.588,.311)*xmask*(.139*leak+.813*panel*edge*train*smoothstep(.22,.85,-ray.x));
				light+=vec3(.155,.417,.951)*.183*edge;
				// Only when the in-world Restored2 lamps are actually on:
				// six suspended strips on each side of the central hall.
				if(powered){
					vec2 lamp=surf+ray*4.136+vec2(.0,8.5)+ripple;
					lamp.y-=clamp(round(lamp.y/6.166667+.5)-.5,-2.5,2.5)*6.166667;
					lamp.x=abs(lamp.x)-3.11;
					lamp.y=max(.0,abs(lamp.y)-1.138);
					float slit=pool(lamp*vec2(1.944,.89));
					vec2 bounce=vec2(abs(p.x)-3.11,max(.0,abs(p.z+8.5)-16.6));
					float wash=pool(bounce*vec2(.79,.981));
					light+=vec3(1.,.812,.548)*(.598*slit*edge+.134*wash);
				}
			}else if(place==1){
				// Three bays, each with a central industrial shade and two
				// lights under the gallery. The alley stays cooler between bays.
				vec2 q=surf+ray*4.95+ripple+vec2(69.83,-101.5);
				vec2 r=surf+vec2(69.83,-101.5);
				vec2 pitch=vec2(3.198,7.5);
				vec2 b=r-pitch*clamp(round(r/pitch),vec2(-1.),vec2(1.));
				float shine=arcade_glint(q,along);
				float warmth=pool(b*vec2(.79,.812));
				light+=hearth*(.267*warmth+.868*shine*edge);
				light+=rain*(.026+.104*edge)*(1.-warmth);
			}else{
				// Reflect the film's sunset, mountain cut-outs and miniature moon.
				float depth=p.z+187.014;
				float hfilm=depth/max(.115,-ray.y);
				vec2 hit=vec2(p.x+95.+ray.x*hfilm,hfilm)+ripple*.39;
				vec2 moon=hit-vec2(1.837,4.404);
				float disc=pool(moon*1.53);
				float horizon=2.24+.157*abs(hit.x-1.6);
				float cut=smoothstep(horizon-.354,horizon+.32,hit.y);
				float scatter=pool(vec2(max(.0,abs(hit.x)-3.3),max(.0,abs(hit.y-3.28)-1.49))*1.34);
				vec3 film_tint=mix(vec3(.95,.471,.194),vec3(.211,.243,.411),smoothstep(2.62,5.5,hit.y));
				film_tint=mix(vec3(.127,.154,.283),film_tint,cut)+vec3(.714,.581,.15)*disc*disc;
				vec2 q=vec2(max(.0,abs(p.x+95.)-3.),abs(depth));
				light+=film_tint*scatter*edge*1.42*smoothstep(.18,.8,-ray.y);
				light+=vec3(.975,.376,.198)*.205*pool(q*vec2(.36,.238));
				float curtain=pool(vec2(max(.0,abs(abs(hit.x)-5.36)-.88),max(.0,abs(hit.y-3.4)-1.62))*1.8);
				light+=vec3(.388,.067,.11)*curtain*edge*smoothstep(.18,.8,-ray.y);
				light+=vec3(.154,.395,.905)*.158*edge;
			}
			glow+=light*mask;
			// At full contact, 1/sqrt(12.48*(1-.572)) < .433 m.
			// Bound both soles before shading the few nearby fragments.
			vec2 gap=min(abs(p.xz-shoe_l.xy),abs(p.xz-shoe_r.xy));
			if(reach<10.5 && max(gap.x,gap.y)<.45){
				float shade=max(footprint(p.xz,shoe_l),footprint(p.xz,shoe_r))*mask;
				base*=1.-.645*shade;
				spec*=1.-.787*shade;
				glow*=1.-.957*shade;
			}
		}
	}else if(place==3){
		// Warm light catches the shoulder of the old tea urns; cool rim
		// picks up skylight from the open east-west street.
		float side=min(abs(p.z-94.),abs(p.z-109.));
		float clip=1.-smoothstep(.69,2.7,side);
		if(coat==2){
			float glint=fres*fres;
			metal=.42;rough=.348;spec=.346;
			glow+=hearth*(.068+.123*facing+.048*clip);
			glow+=rain*(glint*.185);
		}else{
			glow+=vec3(.19,.116,.059)*(.31+.69*facing)*clip;
		}
	}else if(place==4){
		rough=.56;metal=.04;spec=.39;
		if(coat==4 || (abs(p.y-4.982)<.322 && abs(abs(p.x+69.829)-3.198)<.364)){
			base=vec3(.086,.065,.036);
			float edge=smoothstep(.17,.95,fres);
			float strength=coat==4?1.:.675;
			glow=mix(vec3(.988,.871,.616),vec3(.842,.459,.174),edge)*strength;
			rough=.54;spec=.14;
		}
	}else{
		// The three 21:42 coaches had red upholstery and shaded blinds
		// in the original mesh. Filament o used to turn every interior
		// surface uniformly amber, even the seat backs and the outside wall.
		if(coat==3){
			float blind=smoothstep(.304,.553,native_dye.r);
			float row=.5+.5*cos((p.z+14.66)*.972);
			float canopy=smoothstep(2.78,3.14,p.y);
			float back=smoothstep(-11.038,-10.978,p.x);
			vec3 lamp=mix(vec3(.92,.494,.186),vec3(.98,.766,.453),canopy);
			float reach_seat=smoothstep(1.12,2.83,p.y);
			base=dye*(.694-.395*blind);
			glow=lamp*(.461+.18*row+.127*reach_seat)*blind*back;
			glow+=vec3(.148,.063,.029)*(1.-blind)*(.78+.22*facing);
			rough=.607;spec=.155;
		}else{
			// Cooled enamel and brass are legible below the illuminated
			// windows, but the running gear and the top stay neutral.
			float trim=smoothstep(-8.332,-7.989,p.x)*smoothstep(.55,1.,p.y)*(1.-smoothstep(3.18,3.42,p.y));
			float strip=1.-smoothstep(.08,.513,abs(p.y-1.399));
			base=mix(native_dye,dye,trim);
			metal=.517;spec=.389;rough=.383;
			glow+=(rain*(.063+.145*fres*fres)+hearth*.086*strip)*trim;
		}
	}
	ALBEDO=base;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=spec;
	EMISSION=glow;
}
