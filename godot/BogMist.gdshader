shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float density : hint_range(0.0, 1.0) = 0.28;
uniform vec4 mist_color : source_color = vec4(0.73, 0.81, 0.76, 1.0);
uniform vec2 bypass_outfall;
uniform bool bypass_stopped = false;

varying vec2 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 edge = min(UV, vec2(1.0) - UV);
	float falloff = smoothstep(0.0, 0.21, min(edge.x, edge.y));
	float wisps = sin(UV.x * 18.0 + UV.y * 8.0 + TIME * 0.19);
	wisps += sin(UV.x * 10.5 - UV.y * 25.0 - TIME * 0.24);
	ALBEDO = mist_color.rgb;
	ALPHA = density * falloff * smoothstep(-1.9, 1.55, wisps);
	if (bypass_stopped) {
		ALPHA *= mix(0.23, 1.0, smoothstep(12.0, 38.0, distance(ground_position, bypass_outfall)));
	}
}
