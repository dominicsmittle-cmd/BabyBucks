shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 shallows : source_color = vec4(0.37,0.58,0.51,1.0);
uniform vec4 deep : source_color = vec4(0.21,0.41,0.46,1.0);
uniform vec2 center;
uniform vec2 radius = vec2(1.0);
uniform int channel = -1;
uniform float day_light = 1.0;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	float rim = length((world_xz-center)/radius);
	if (channel >= 0) {
		float x = world_xz.x;
		float west = 1.0-smoothstep(-172.0,-142.0,x);
		float east = smoothstep(149.0,197.0,x);
		float bend = 7.5*(smoothstep(-140.0,-115.0,x)-smoothstep(-96.0,-64.0,x));
		bend -= 6.2*(smoothstep(65.0,91.0,x)-smoothstep(117.0,142.0,x));
		float bed = -27.0+sin(x*0.065)*2.0+bend-west*(72.0+sin(x*0.044)*11.0)-east*(38.0+sin(x*0.037)*5.0);
		float width = 3.4;
		if (channel == 1) {
			bed = mix(bed,39.0+sin((x-191.0)*0.042)*9.0+smoothstep(240.0,304.0,x)*24.0,smoothstep(166.0,185.0,x));
			width = 3.1;
		} else if (channel == 2) {
			bed = 76.0+sin((x+285.0)*0.054)*7.0;
			width = 2.6;
		}
		rim = abs(world_xz.y-bed)/width;
	}
	float ripples = sin(world_xz.x*1.02+world_xz.y*2.13+sin(world_xz.y*0.42)*1.1-TIME*1.5);
	float glints = smoothstep(0.69,0.98,ripples)*smoothstep(-0.35,0.96,sin(world_xz.x*.41-world_xz.y*.71+TIME*.45));
	float shore = smoothstep(0.52,0.99,rim+sin(world_xz.x*.45+world_xz.y*.61)*0.07);
	vec3 water = mix(deep.rgb,shallows.rgb,shore);
	float foam = smoothstep(.92,.97,rim+sin(world_xz.x*.76+world_xz.y*.88+TIME*.52)*.026);
	ALBEDO = water*mix(0.68,1.0,day_light) + vec3(.52,.77,.74)*(glints*.12+foam*.06)*day_light;
}
