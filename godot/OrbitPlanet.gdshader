shader_type canvas_item;

uniform float turn = 0.0;

float signal_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec4 weights = fract(sin(vec4(dot(cell,vec2(93.13,17.17)),dot(cell+vec2(1.0,0.0),vec2(93.13,17.17)),
		dot(cell+vec2(0.0,1.0),vec2(93.13,17.17)),dot(cell+vec2(1.0),vec2(93.13,17.17))))*41964.7);
	return mix(mix(weights.x,weights.y,f.x),mix(weights.z,weights.w,f.x),f.y);
}

void fragment() {
	vec2 disk = (UV-0.5)*2.05;
	float r = length(disk);
	float altitude = sqrt(max(0.0,1.0-r*r));
	vec3 normal = vec3(disk.x,-disk.y,altitude);
	vec2 globe = vec2(atan(normal.x,normal.z)+turn,asin(normal.y));
	float terrain = signal_noise(globe*5.0)*0.55+signal_noise(globe*11.0)*0.29+signal_noise(globe*23.0)*0.16;
	vec3 water = mix(vec3(0.04,0.19,0.44),vec3(0.12,0.49,0.64),smoothstep(0.37,0.54,terrain));
	vec3 land = mix(vec3(0.22,0.57,0.48),vec3(0.58,0.56,0.34),smoothstep(0.62,0.83,terrain));
	vec3 base = mix(water,land,smoothstep(0.55,0.575,terrain));
	float clouds = signal_noise(vec2(globe.x*6.0+1.0,globe.y*16.0))*0.71+signal_noise(globe*24.0)*0.29;
	float ice = smoothstep(0.74,0.96,abs(normal.y)+terrain*0.12);
	base = mix(base,vec3(0.84,0.93,0.96),max(smoothstep(0.64,0.77,clouds)*0.65,ice));
	float daylight = smoothstep(-0.26,0.7,dot(normal,normalize(vec3(-0.73,0.53,0.85))));
	float rim = pow(1.0-altitude,3.5);
	vec3 lit = base*(0.16+0.84*daylight)+vec3(0.11,0.43,0.66)*rim*(0.35+0.65*daylight);
	float atmosphere = smoothstep(1.023,0.987,r)*smoothstep(0.974,1.0,r);
	COLOR = vec4(mix(lit,vec3(0.21,0.57,0.81),atmosphere),1.0-smoothstep(0.995,1.024,r));
}
