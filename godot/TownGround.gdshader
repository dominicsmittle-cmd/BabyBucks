shader_type spatial;
render_mode cull_disabled;

uniform sampler2D season_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 meadow : source_color = vec3(.47, .65, .29);
uniform vec3 woods : source_color = vec3(.32, .51, .25);
uniform vec3 marsh : source_color = vec3(.38, .50, .32);
varying vec2 ground;

#include "res://TownGroundPalette.gdshaderinc"

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 color_map = texture(season_texture, UV).rgb;
	ALBEDO = grass_color(color_map, ground, meadow, woods, marsh);
	ROUGHNESS = .97;
}
