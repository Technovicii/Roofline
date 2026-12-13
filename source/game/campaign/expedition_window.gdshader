shader_type spatial;
// Opaque observation windows with recessed frames, warm blinds and shaded
// cabinets. One material serves the lit and unlit side of each station.
global uniform bool roofline_low_spec;
uniform bool ice;
varying float phase;
void vertex(){
	phase=fract(dot(MODEL_MATRIX[3].xyz,vec3(.323,.415,.147)));
}
void fragment(){
	vec2 side=min(UV,1.-UV);
	float frame=smoothstep(.026,.049,min(side.x,side.y));
	float view=clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	float shine=(1.-view)*(1.-view);
	float lit=ice ? step(.29,phase) : step(.77,phase);
	float blinds=0.;
	float equipment=0.;
	if(!roofline_low_spec){
		float slit=fract((UV.y+phase*.18)*17.);
		blinds=smoothstep(.15,.37,slit)*(1.-smoothstep(.55,.78,slit));
		blinds*=1.-smoothstep(.38+.15*phase,.66+.15*phase,UV.y);
		float panel=step(.47+.33*fract(phase*6.),UV.y);
		equipment=panel*smoothstep(.13,.18,UV.x)*(1.-smoothstep(.42,.44,UV.x));
	}
	vec3 cabin=ice?vec3(.063,.102,.218):vec3(.093,.188,.223);
	cabin*=.48+.67*(1.-UV.y)+.18*phase;
	vec3 sky=mix(vec3(.091,.184,.246),vec3(.48,.588,.665),shine);
	vec3 interior=mix(cabin,vec3(.71,.47,.281),lit);
	interior*=1.-blinds*.24-equipment*.47;
	ALBEDO=mix(vec3(.085,.12,.147),mix(interior,sky,.22+.33*shine),frame);
	EMISSION=lit*frame*vec3(.423,.278,.165)*(.84-.29*blinds-.31*equipment);
	METALLIC=.49;
	ROUGHNESS=.185+.26*(1.-frame);
}
