shader_type spatial;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec4 color_1 : source_color;
uniform vec4 color_2 : source_color;
uniform vec4 color_3 : source_color;
uniform vec4 color_4 : source_color;
uniform vec4 color_5 : source_color;
uniform float morph_fault : hint_range(0.0, 1.0) = 0.0;
varying flat int clothing_region;

void vertex() {
	clothing_region = int(round(COLOR.r * 255.0 / 40.0));
}

void fragment() {
	vec3 original = texture(atlas, UV).rgb;
	vec3 tint = original;
	float value = max(original.r, max(original.g, original.b));
	float shade = 0.72 + 0.28 * clamp(value, 0.0, 1.0);
	if (clothing_region == 1) {
		tint = color_1.rgb * shade;
	} else if (clothing_region == 2) {
		tint = color_2.rgb * shade;
	} else if (clothing_region == 3) {
		tint = mix(color_3.rgb, vec3(0.19, 0.80, 0.56), morph_fault) * shade;
		EMISSION = vec3(0.04, 0.16, 0.10) * morph_fault;
	} else if (clothing_region == 4 && value < 0.30) {
		tint = mix(original, color_4.rgb, 0.68);
	} else if (clothing_region == 5) {
		tint = color_5.rgb * shade;
	}
	ALBEDO = tint;
	ROUGHNESS = 0.9;
}
