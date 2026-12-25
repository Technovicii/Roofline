shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
/* Original bank swallow / quay gull. UV payload carries one deployment
 * pose sampled directly on the articulated, closed Blender meshes.
 * No frame textures or transparent fades. All time except tiny head motion
 * comes from the game clock; a pause can't advance a flight or a cooldown. */
uniform bool silver;
uniform float age = -1.;
uniform float away = 1.;
uniform float quick = 1.;
varying vec3 feather;
vec2 tilt(vec2 v,float a){
	float s=sin(a),c=cos(a);
	return vec2(c*v.x-s*v.y,s*v.x+c*v.y);
}
void vertex(){
	float seed=INSTANCE_CUSTOM.g;
	float scale=silver?1.:.49;
	float delay=INSTANCE_CUSTOM.r;
	float t=max(0.,age-delay);
	float opened=smoothstep(.03,.30,t);
	float flap=t*(silver?15.1:23.5)+seed*1.5;
	float climb=sin(flap)*(.56-.38*smoothstep(.79,1.91,t));
	float part=floor(UV.x*10.);
	vec3 p=VERTEX + opened*vec3((UV2.x-.5)/.48,(UV.y-.5)/1.16,(UV2.y-.5)/.48);
	if(part>6.5&&part<7.5){
		p.z+=.11*scale*opened;
		p.y+=max(.0,.12*scale-p.y)*opened*.98;
	}
	// Only primaries flex: bill, eye, body and tail keep their volume.
	p.y+=max(0.,abs(p.x)-.11*scale)*opened*climb;
	p.z-=max(0.,abs(p.x)-.16*scale)*opened*climb*.22;
	float tick=TIME+.71*seed;
	if(p.y>.14*scale)p.y+=.003*scale*sin(tick*3.7)*(1.-opened);
	p.yz=tilt(p.yz,-.18*opened+.09*sin(t*.89)*opened);
	p.xy=tilt(p.xy,-away*.33*(smoothstep(.19,.61,t)-smoothstep(.62,1.9,t)));
	float speed=quick*(.97+seed*.07);
	float travel=t*t/(t+.29)*speed;
	float across=5.11+seed*.68;
	float north=4.81-seed*.37;
	float turn=.90+.2*seed;
	float reach=north*travel;
	if(silver){
		// The passenger boat can arrive at any time. Curl onto a
		// shore-parallel tangent before the traffic channel at -126.26 m.
		// Bound the distance to 1.24 m, including a full seven-second run.
		float fade=exp(-2.04*travel);
		reach=1.24*(1.-fade);
		turn=atan(across,2.5296*fade);
	}
	float yaw=INSTANCE_CUSTOM.b+.15*sin(tick*1.3);
	yaw=mix(yaw,away*turn,smoothstep(.0,.32,t));
	p.xz=tilt(p.xz,yaw);
	vec3 wind=vec3(away*across*travel,0.,-reach);
	wind.y=(silver?.72:.43)*smoothstep(0.,.37,t)+t*(1.47+seed*.29)+.12*sin(t*4.1)*opened;
	p*=INSTANCE_CUSTOM.a*(1.-smoothstep(5.15,6.85,t));
	VERTEX=wind+p;
	vec3 body=silver?vec3(.732,.718,.687):vec3(.041,.099,.143);
	if(part<.5)body=vec3(.014,.025,.048);
	else if(part<1.5)body*=1.;
	else if(part<2.5)body=silver?vec3(.22,.314,.372):vec3(.046,.076,.132);
	else if(part<3.5)body=silver?vec3(.39,.48,.54):vec3(.065,.153,.216);
	else if(part<4.5)body=silver?vec3(.829,.839,.786):vec3(.80,.67,.453);
	else if(part<5.5)body=silver?vec3(.443,.566,.641):vec3(.025,.051,.089);
	else if(part<7.5)body=silver?vec3(.76,.316,.054):vec3(.24,.139,.091);
	else if(part<8.5)body=vec3(.54,.128,.067);
	else body=vec3(.96,.92,.85);
	float key=.59+.27*smoothstep(-.05,.28,p.y/scale)+.15*abs(NORMAL.y);
	feather=body*key*(silver?vec3(1.,.956,.869):vec3(.955,1.,1.));
}
void fragment(){ ALBEDO=feather; }
