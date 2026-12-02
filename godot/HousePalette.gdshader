shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D house_texture : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 wall_tint : source_color;
uniform vec4 roof_tint : source_color;

void fragment() {
	vec3 pixel = texture(house_texture, UV).rgb;
	float value = max(max(pixel.r, pixel.g), pixel.b);
	vec3 color = pixel;
	if (pixel.g > pixel.r * 1.12 && pixel.g > pixel.b * 1.06) {
		color = roof_tint.rgb * clamp(value / 0.65, 0.45, 1.25);
	} else if (pixel.r > pixel.g * 1.12 && pixel.r > pixel.b * 1.04 && value > 0.35) {
		color = wall_tint.rgb * clamp(value / 0.8, 0.45, 1.2);
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
