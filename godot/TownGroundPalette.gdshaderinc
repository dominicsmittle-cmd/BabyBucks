vec3 grass_color(vec3 color_map, vec2 site, vec3 grass_tint, vec3 forest_tint, vec3 marsh_tint) {
	float shade = dot(color_map, vec3(.299, .587, .114));
	float broken_ground = sin(site.x * .10 + sin(site.y * .077) * 2.0) * .019;
	broken_ground += sin(site.y * .18 - site.x * .15) * .010;
	float northwest = 1.0 - smoothstep(.72, 1.32, length((site - vec2(-194, -156)) / vec2(91, 70)));
	float southeast = 1.0 - smoothstep(.37, 1.21, length((site - vec2(231, 174)) / vec2(109, 65)));
	float west = 1.0 - smoothstep(.46, 1.31, length((site - vec2(-234, 94)) / vec2(80, 181)));
	float bog = 1.0 - smoothstep(.25, 1.18, length((site - vec2(220, -155)) / vec2(99, 55)));
	float coast = smoothstep(.69, 1.03, length((site - vec2(2., 58.)) / vec2(320., 191.)));
	float knolls = sin(site.x*.034 + cos(site.y*.058)*2.17) * sin(site.y*.049 + site.x*.017);
	float shelter = max(max(northwest, west), southeast);
	vec3 grass = mix(grass_tint, forest_tint, min(.86, shelter * .81 + coast * (.10 + .14 * knolls)));
	grass *= 1.0 + knolls * .085;
	grass = mix(grass, marsh_tint, bog * .78);
	return grass * (.60 + broken_ground + (shade - .34) * .29);
}
