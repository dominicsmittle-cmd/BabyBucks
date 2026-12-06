shader_type spatial;
render_mode cull_disabled;

uniform sampler2D season_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 meadow : source_color = vec3(.47, .65, .29);
uniform vec3 woods : source_color = vec3(.32, .51, .25);
uniform vec3 marsh : source_color = vec3(.38, .50, .32);
uniform bool rocky_ridge = false;
varying vec2 ground;
varying vec2 strata;

#include "res://TownGroundPalette.gdshaderinc"

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	strata = COLOR.rg;
}

void fragment() {
	vec3 color_map = texture(season_texture, UV).rgb;
	vec3 turf = grass_color(color_map, ground, meadow, woods, marsh);
	if (rocky_ridge) {
		vec3 bedrock = mix(vec3(.185,.215,.225),vec3(.43,.45,.43),strata.y);
		ALBEDO = mix(turf,bedrock,strata.x);
	} else {
		ALBEDO = turf;
	}
	ROUGHNESS = .97;
}
