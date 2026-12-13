shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// One transparent pass over the 3D image only. No opaque-colour copy, previous
// frame or history buffer. The window, menu and type never go through the lens.
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_direction;
uniform vec3 scatter_color = vec3(1.0,0.58,0.24);
uniform float scatter = 0.0;
uniform bool quiet = false;
varying flat vec3 solar;
varying flat vec2 projection;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
	vec4 pos=PROJECTION_MATRIX*VIEW_MATRIX*vec4(sun_direction,0.);
	solar=vec3(.5+.5*pos.xy/max(.001,pos.w),pos.w);
	projection=vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
}

// Reconstruct two real world scales from reverse-Z. A close camera can still
// distinguish the sole and its contact patch from a distant wall.
vec3 eye(sampler2D zbuffer, vec2 uv, mat4 inv){
	float raw=textureLod(zbuffer,uv,0.).r;
	vec4 h=inv*vec4(uv*2.-1.,mix(CLIP_SPACE_FAR,1.,raw),1.);
	return h.xyz / max(h.w,.000001);
}

float occlusion(sampler2D zbuffer, vec2 uv, vec3 centre, vec3 face, mat4 inv, vec2 pixel){
	// Optimised for running-height shots, not distant architecture. No
	// stochastic rotation: every ray is stable while panning past rails.
	float z=-centre.z;
	float range=clamp(.12+.046*z,.17,.63);
	float limit=min(29.,.5*range*projection.y/(z*pixel.y));
	vec2 dir=vec2(1.,0.);
	float sum=0.;
	for (int i=0; i<12; i++){
		float radius=.065+.082*float(i);
		vec2 st=clamp(uv+dir*pixel*max(1.5,radius*limit),pixel,1.-pixel);
		vec3 delta=eye(zbuffer,st,inv)-centre;
		float len=max(length(delta),.001);
		float falloff=1.-smoothstep(.12*range,range,len);
		float bias=max(.0012,.0006*z);
		sum+=max(0.,(dot(face,delta)-bias)/len-.103)*falloff;
		dir=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*dir;
	}
	return clamp(sum*.092,0.,.28)*(1.-smoothstep(14.,24.,z));
}

float is_sky(sampler2D zbuffer, vec2 uv){
	return 1.-smoothstep(.0,.000003,textureLod(zbuffer,uv,0.).r);
}

float glint(vec2 delta, float radius){
	vec2 p=delta/radius;
	return max(0.,1.-dot(p,p));
}
vec3 exposure(sampler2D zbuffer, vec2 uv, float aspect, float z){
	// Sample the actual sky through roof geometry. A pylon in front of
	// the solar disc dims the bloom and optical reflections, not the key.
	vec2 s=solar.xy;
	vec2 scale=vec2(aspect,1.);
	vec2 xy=(uv-s)*scale;
	vec2 axis=(s-.5)*scale;
	float d=length(xy);
	float t=smoothstep(.0,.053,min(min(s.x,1.-s.x),min(s.y,1.-s.y)));
	vec2 r=vec2(.0048)/scale;
	float sun=.28*is_sky(zbuffer,s);
	sun+=.12*(is_sky(zbuffer,s+r*vec2(-1.,0.))+is_sky(zbuffer,s+r*vec2(1.,0.)));
	sun+=.12*(is_sky(zbuffer,s+r*vec2(.5,.866))+is_sky(zbuffer,s+r*vec2(-.5,.866)));
	sun+=.12*(is_sky(zbuffer,s+r*vec2(.5,-.866))+is_sky(zbuffer,s+r*vec2(-.5,-.866)));
	float halo=exp(-9.*d)*.113+exp(-41.*d)*.173;
	float streak=.044*exp(-abs(xy.y)*258.-abs(xy.x)*5.2);
	vec3 light=(halo+streak)*scatter_color;
	if(!quiet){
		// Two manganese-coated internal reflections and a broad iris
		// ring. Kept off the aiming point and below the brightness of gates.
		vec2 ring=xy+axis*1.71;
		float flare=1.-smoothstep(.0,.028,abs(length(ring)-.099));
		light+=vec3(.011,.026,.025)*glint(xy+axis*1.38,.032);
		light+=vec3(.028,.014,.010)*glint(xy+axis*1.61,.069);
		light+=vec3(.014,.009,.004)*flare;
	}
	// Integrate only in the forward cone, muffle shafts in front of nearby
	// surfaces. No radial blur is applied to the player's image.
	float rays=0.;
	if(d<.54){
		for(int i=0;i<10;i++){
			float k=(float(i)+.5)*.095;
			rays+=is_sky(zbuffer,mix(uv,s,k))*(1.-.65*k);
		}
	}
	float haze=exp(-d*4.25)*(1.-smoothstep(.25,.54,d));
	vec3 shafts=scatter_color*rays*.014*haze*smoothstep(1.5,9.,z);
	return (light*sun+shafts*(.33+.67*sun))*t*scatter;
}

void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 pixel=1./VIEWPORT_SIZE;
	vec3 pos=eye(scene_depth,uv,INV_PROJECTION_MATRIX);
	vec3 n=cross(dFdx(pos),dFdy(pos));
	n/=max(length(n),.00000001);
	n*=sign(dot(n,-pos));
	float z=-pos.z;
	float ao=0.;
	if(z>.12 && z<24.) ao=occlusion(scene_depth,uv,pos,n,INV_PROJECTION_MATRIX,pixel);
	vec3 add=vec3(0.);
	if(scatter>0. && solar.z>.03 && all(greaterThan(solar.xy,vec2(0.))) && all(lessThan(solar.xy,vec2(1.)))){
		add=exposure(scene_depth,uv,VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,z);
	}
	vec2 box=2.*uv-1.;
	float corner=dot(box,box);
	float edge=.115*smoothstep(.23,1.94,corner);
	// Premultiplication: AO attenuates the target; glare only adds radiance.
	ALBEDO=add+vec3(.009,.018,.031)*edge;
	ALPHA=ao+edge-ao*edge;
}
