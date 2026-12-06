shader_type spatial;
render_mode cull_disabled;

uniform sampler2D season_texture : source_color, filter_linear_mipmap;
uniform vec3 meadow : source_color = vec3(.47, .65, .29);
uniform vec3 woods : source_color = vec3(.32, .51, .25);
uniform vec3 marsh : source_color = vec3(.38, .50, .32);
varying vec3 quarry_point;

#include "res://TownGroundPalette.gdshaderinc"

void vertex() {
	quarry_point = VERTEX;
}

void fragment() {
	vec3 grass = grass_color(texture(season_texture, UV).rgb, quarry_point.xz, meadow, woods, marsh);
	float exposure = smoothstep(0.06, 1.36, -quarry_point.y);
	float seam = sin(quarry_point.y * 5.3 + sin(quarry_point.x * 0.37) * 0.65 + sin(quarry_point.z * 0.31) * 0.72);
	float gravel = sin(quarry_point.x * 15.1 + quarry_point.z * 9.47) * sin(quarry_point.z * 14.4);
	float band = mix(0.81, 1.06, smoothstep(-0.75, -0.21, seam));
	vec3 stone = COLOR.rgb * (band + gravel * 0.042) * vec3(.57, .65, .64);
	ALBEDO = mix(grass, stone, exposure);
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
}
