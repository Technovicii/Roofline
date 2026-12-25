shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
/*
   Tide table. Keep the three old packing strips for the whole Blender
   batch. Only the five steel piers inside it get a second paint history.
   Surface distances and the tide datum are in metres, not projected UVs.
   No clock updates, screen reads, depth writes beyond the original pass,
   extra geometry, or another light.
*/
uniform sampler2D pigments : source_color,filter_nearest,repeat_disable;
uniform sampler2D lamps : source_color,filter_nearest,repeat_disable;
uniform sampler2D response : filter_nearest,repeat_disable;
uniform sampler2D patina : source_color,filter_linear_mipmap,repeat_enable;

varying vec4 wall;
varying float where;

void vertex() {
	// Exact cross-sections of the two square posts and three H-piers.
	// Only a side of a matching plate receives the finish. Walkable
	// upper lips, other metalwork, trim and type keep their original PBR.
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 section = p.x<133. ? vec3(129.16,.7866,.93775) :
		p.x<143. ? vec3(137.61,1.6238,1.06425) :
		p.x<153. ? vec3(148.18,1.4835,1.16325) :
		vec3(p.x<160.?157.:163.,.355,.355);
	vec2 delta = p.xz-vec2(section.x,-148.);
	vec2 fit = abs(abs(delta)-section.yz);
	bool side = abs(NORMAL.x)>.95;
	bool match_piece = abs(UV.x-.785714)<.012 && abs(NORMAL.y)<.04 && max(fit.x,fit.y)<.014;
	wall=vec4(side?delta.y:delta.x,p.y,side?section.z:section.y,match_piece?1.:0.);
	where=section.x+(side?7.:0.);
}
void fragment() {
	vec3 base=texture(pigments,UV).rgb*COLOR.rgb;
	vec3 glow=texture(lamps,UV).rgb*2.65;
	vec2 surface=texture(response,UV).gb;
	float spec=.5;
	if(wall.w>.99 && -VERTEX.z<63.) {
		float h=wall.y;
		float edge=wall.z-abs(wall.x);
		vec2 sample_point=wall.xy+vec2(where*1.93,.0);
		vec2 dust=OUTPUT_IS_SRGB?vec2(.453,.415):vec2(.174,.143);
		float pock=clamp((texture(patina,sample_point*vec2(.82,.41)).r-dust.r)*2.3,-.71,.65);
		float streak=clamp((texture(patina,sample_point*vec2(2.65,.124)).g-dust.g)*3.,-.55,.69);
		float width=max(fwidth(h),fwidth(edge));
		float resolved=1.-smoothstep(.011,.081,width);
		float near_view=1.-smoothstep(19.,63.,-VERTEX.z);
		float tide=-.04+.18*pock+.136*streak;
		float wet=1.-smoothstep(tide-.51,tide+.043,h);
		float bloom=1.-smoothstep(.022,.139,abs(h-tide));
		float blur=clamp(width*.63,.008,.24);
		float rib=(1.-smoothstep(.054-blur,.054+blur,edge))*resolved;
		float line=smoothstep(.059,.07,edge)*(1.-smoothstep(.074,.082,edge));
		float collar=(1.-smoothstep(.075-blur,.075+blur,abs(h-.328)))*(.51+.49*near_view);
		float weld=abs(fract((h-.318)/2.77+.5)-.5)*2.77;
		float seam=1.-smoothstep(.036-blur,.036+blur,weld);
		float pitch=abs(fract((h-.328)/.43+.5)-.5)*.43;
		// Staggering of the salt crust and oxide follows the actual pier.
		float wear=clamp(pock*.34+streak*.33+.14,.0,.72);
		float ring=smoothstep(.065,.076,abs(h-.328))*(1.-smoothstep(.076,.094,abs(h-.328)));
		float tack=length(vec2(edge-.033,pitch));
		float head=1.-smoothstep(.013,.023,tack);
		vec3 coat=mix(base,vec3(.093,.182,.216),.69);
		coat*=.90+.28*pock+.23*streak;
		coat=mix(coat,vec3(.045,.121,.138),wet*.74);
		coat=mix(coat,vec3(.47,.54,.465),bloom*(.24+wear*.5));
		coat=mix(coat,vec3(.39,.166,.071),wear*(.12+seam*.65+rib*.48));
		float upper=smoothstep(.58,3.75,h);
		coat=mix(coat,base,upper*.39);
		// A reddish lap with a worn bare edge. Its height is below the
		// character's eyeline; never reads like another white jump lip.
		coat=mix(coat,vec3(.403,.158,.081)*(.85+.22*pock),collar*.85);
		coat*=1.-resolved*(.27*line+.45*ring+.31*rib+.33*seam);
		coat+=resolved*(vec3(.194,.168,.124)*head+vec3(.108,.117,.12)*smoothstep(.067,.075,edge)*(1.-smoothstep(.075,.09,edge)));
		float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		vec3 cool=vec3(.009,.026,.047)*(.72+.28*streak)*(1.-.62*upper);
		cool+=vec3(.018,.036,.046)*grazing*grazing;
		float blend=near_view;
		glow=cool*blend;
		base=mix(base,coat,blend);
		surface.x=mix(surface.x,clamp(.47+.15*pock-.193*wet+.096*wear,.24,.74),blend);
		surface.y=mix(surface.y,.33+.24*head*resolved-.17*wet,blend);
		spec=mix(spec,.39,blend);
	}
	ALBEDO=base;
	ROUGHNESS=surface.x;
	METALLIC=surface.y;
	EMISSION=glow;
	SPECULAR=spec;
}
