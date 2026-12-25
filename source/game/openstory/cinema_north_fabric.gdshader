shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metalness = 0.0;
uniform float paint_roughness = 0.8;
uniform float coat_depth = 0.54;
uniform int fabric = 0;
varying vec3 world_surface;
void vertex() {
    world_surface = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    if (fabric == 4) {
        float at = clamp(dot(normalize(NORMAL), normalize(VIEW)),0.0,1.0);
        float fresnel = pow(1.0-at,2.71);
        float bloom = smoothstep(.08,.39,COLOR.r-COLOR.b);
        vec3 mirror = reflect(-VIEW,normalize(NORMAL));
        float clouds = 0.5 + 0.5 * sin(mirror.y*7.0+mirror.x*4.0);
        ALBEDO = mix(vec3(0.039,0.053,0.059) + COLOR.rgb * 0.14,
                     mix(vec3(.096,.144,.17),vec3(.271,.252,.205),clouds),fresnel*.73);
        ROUGHNESS = mix(.27,.49,clouds);
        METALLIC = .29;
        EMISSION = vec3(0.084,0.053,0.029) * bloom * (1.0-fresnel*.77);
    } else if (fabric == 5) {
        ALBEDO = COLOR.rgb;
        ROUGHNESS = 0.71;
        EMISSION = 0.052 * COLOR.rgb;
    } else {
        vec3 scan = texture(albedo_map,UV).rgb;
        vec3 norm = texture(normal_map_tex,UV).rgb;
        float grit = texture(rough_map,UV).r;
        float y = world_surface.y;
        float brick = (fabric == 0 || fabric == 1) ? 1.0 : 0.0;
        float tide = (1.0-smoothstep(.06,1.47,y)) * brick;
        float leak = sin(world_surface.x*4.32+world_surface.z*8.43)*.48+.52;
        leak = leak*leak*leak * (sin(y*.65)*.48+.52) * brick;
        float mineral = smoothstep(.66,.84,grit) * (1.0-smoothstep(.29,.69,y))*brick;
        vec3 pigment = scan * COLOR.rgb * mix(vec3(1.0),vec3(.74,.84,.91),tide*.6);
        pigment = mix(pigment, pigment*vec3(.58,.57,.49), leak*.34);
        pigment = mix(pigment,vec3(.224,.211,.158),mineral*.24);
        ALBEDO = pigment;
        NORMAL_MAP = norm;
        NORMAL_MAP_DEPTH = coat_depth;
        ROUGHNESS = mix(paint_roughness,grit,.54)-tide*.062;
        METALLIC = metalness;
        SPECULAR = mix(.47,.37,brick);
        AO = 1.0 - tide*.11 - leak*.118;
        AO_LIGHT_AFFECT = 0.32;
    }
}
