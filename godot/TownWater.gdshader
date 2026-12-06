shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 shallows : source_color = vec4(0.37,0.58,0.51,1.0);
uniform vec4 deep : source_color = vec4(0.21,0.41,0.46,1.0);
uniform vec2 center;
uniform vec2 radius = vec2(1.0);
uniform bool river = false;
uniform float west_reach_shift = 0.0;
uniform float day_light = 1.0;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	float rim = length((world_xz-center)/radius);
	if (river) {
		float reach = world_xz.x-west_reach_shift*(1.0-smoothstep(-268.0,-243.0,world_xz.x));
		rim = abs(world_xz.y+27.0-sin(reach*0.065)*2.0)/3.4;
	}
	float ripples = sin(world_xz.x*1.02+world_xz.y*2.13+sin(world_xz.y*0.42)*1.1-TIME*1.5);
	float glints = smoothstep(0.69,0.98,ripples)*smoothstep(-0.35,0.96,sin(world_xz.x*.41-world_xz.y*.71+TIME*.45));
	float shore = smoothstep(0.52,0.99,rim+sin(world_xz.x*.45+world_xz.y*.61)*0.07);
	vec3 water = mix(deep.rgb,shallows.rgb,shore);
	float foam = smoothstep(.92,.97,rim+sin(world_xz.x*.76+world_xz.y*.88+TIME*.52)*.026);
	ALBEDO = water*mix(0.68,1.0,day_light) + vec3(.52,.77,.74)*(glints*.12+foam*.06)*day_light;
}
