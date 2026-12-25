shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Water-washed stone. A 1:1 sample on a near, front-facing surface.
// Across a raking angle the visible colour tends towards the same stone's
// average pigment, rather than the individual sandy flecks. Two reads.
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
void fragment() {
    float raking=smoothstep(.21,.78,1.-abs(dot(NORMAL,VIEW)));
    float travel=smoothstep(2.05,11.7,-VERTEX.z);
    float fade=smoothstep(1.8,3.35,-VERTEX.z)*min(1.,.83*raking+.245*travel);
    float lod_bias=.59*raking*smoothstep(2.8,9.4,-VERTEX.z);
    vec3 paint=texture(pigment,UV,lod_bias).rgb;
    vec3 lime=OUTPUT_IS_SRGB ? vec3(.477,.449,.388) : vec3(.202,.178,.128);
    ALBEDO=mix(paint,lime,.59*fade)*COLOR.rgb;
    SPECULAR=.5-.075*fade;
    ROUGHNESS=.74;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    NORMAL_MAP=texture(relief,UV,lod_bias).rgb;
    NORMAL_MAP_DEPTH=.72-.5*fade;
}
