shader_type spatial;
render_mode cull_disabled;

uniform sampler2D meadow : source_color, filter_linear_mipmap;
varying float ground_y;

void vertex() {
	ground_y = VERTEX.y;
}

void fragment() {
	vec3 grass = texture(meadow, UV).rgb;
	float exposure = smoothstep(0.10, 1.65, -ground_y);
	ALBEDO = mix(grass, COLOR.rgb, exposure);
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
}
