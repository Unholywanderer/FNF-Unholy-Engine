shader_type canvas_item;

//"port" by mae :p
//https://github.com/FunkinCrew/funkin.assets/blob/b91f1ca5f9ee56ce1a3266c5f22cae7c4f70442b/preload/shaders/InverseDots.frag#L4
//https://godotshaders.com/shader/animated-selection-rectangle-marching-ants/


uniform float alpha:hint_range(0.0,1.0)  = 1.0 ;

uniform bool flash = true;
uniform float flash_speed:hint_range(0.0,10.0) = 2.0;

group_uniforms dots;
uniform bool show_dots = true;
uniform bool follow_screen = true;
uniform float dots_alpha:hint_range(0.0,1.0)  = 0.5;
uniform float dots_scale:hint_range(0.0,1.0)  = 0.5;

group_uniforms ants;
uniform bool show_ants = true;
uniform float ants_alpha:hint_range(0.0, 1.0, 0.1) = 0.2;
uniform float ant_speed:hint_range(0.0,20.0) = 4.0;

group_uniforms color;
uniform float hue :hint_range(0, 300) = 0;
uniform float saturation  :hint_range(-100, 500) = 0;
uniform float brightness  :hint_range(-280, 280) = 0;
uniform float contrast  :hint_range(-500, 500) = 0;

vec3 applyHue(vec3 aColor, float aHue)
{
    float angle = radians(aHue);
    vec3 k = vec3(0.57735, 0.57735, 0.57735);
    float cosAngle = cos(angle);
    return aColor * cosAngle + cross(k, aColor) * sin(angle) + k * dot(k, aColor) * (1.0 - cosAngle);
}

vec3 applyHSBCEffect(vec3 color)
{
    color = clamp(color + ((brightness) / 255.0), 0.0, 1.0);

    color = applyHue(color, hue);

    color = clamp((color - 0.5) * (1.0 + ((contrast) / 255.0)) + 0.5, 0.0, 1.0);

    vec3 intensity = vec3(dot(color, vec3(0.30980392156, 0.60784313725, 0.08235294117)));
    color = clamp(mix(intensity, color, (1.0 + (saturation / 100.0))), 0.0, 1.0);

    return color;
}


vec4 create_ants(vec2 uv){
	float ant_width = 4.0; float ant_length = 10.0;
	vec4 ant_color_1 = vec4(vec3(1.0),ants_alpha);
	vec2 fw = fwidth(uv);
    float adjusted_ant_width = min(ant_width, min(0.5 / fw.x, 0.5 / fw.y));
    vec2 aw = fw * adjusted_ant_width;

    vec2 cond = (sign(abs(uv - 0.5) - 0.5 + aw) + 1.0) * 0.5 * ceil(((sign(uv.yx - aw.yx) + 1.0) * 0.5 * (sign(uv - 0.5) * vec2(0.5, -0.5) + 0.5) * 0.5 + (sign(1.0 - aw.yx - uv.yx) + 1.0) * 0.5 * (sign(uv - 0.5) * vec2(-0.5, 0.5)+ 0.5) * 0.5));
    float dir = dot(vec2(cond.y, -cond.x), sign(uv.yx - 0.5) * uv / aw);
    float ant_type = round(fract((dir * adjusted_ant_width + TIME * ant_speed) * 0.5 / ant_length));
    vec4 ant_color = mix(ant_color_1, vec4(0.0), ant_type);
    return (cond.x + cond.y) * ant_color;
}

void fragment() {
	COLOR = texture(TEXTURE, UV);
	COLOR.rgb = applyHSBCEffect(COLOR.rgb);
	
	if (show_dots){
		vec2 texel_pos = follow_screen ? SCREEN_UV / SCREEN_PIXEL_SIZE : UV / TEXTURE_PIXEL_SIZE;
		vec2 texel = floor(mod(texel_pos * dots_scale, 4.0));
		if (abs(texel.x - texel.y) < 0.0001 && abs(mod(texel.x, 2.0)) < 0.0001) {
			vec3 texelsColor = (2.0 * COLOR.rgb - 1.0) * 0.5;
			COLOR.rgb = mix(COLOR.rgb,texelsColor,dots_alpha);
		}
	}
	
	
	if (flash){
		float speed = sin(TIME * flash_speed);
		COLOR.rgb *= mix(1.0,1.2,speed);
	}
	
	if (show_ants){
		vec4 ants_color = create_ants(UV);
		COLOR = mix(COLOR,ants_color,dot(dot(ants_color.r,ants_color.g),ants_color.b));
	}
	
	COLOR.a *= alpha;
}