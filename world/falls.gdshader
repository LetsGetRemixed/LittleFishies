shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment(){
	float x = floor(UV.x*48.);
	float streak = fract(UV.y*(1.6+fract(x*.723)) - TIME*1.6 + sin(x*36.));
	vec3 water = mix(vec3(.13,.62,.95),vec3(.49,.93,.98),fract(x*.817));
	ALBEDO = mix(water,vec3(.91,1.,1.),.65*smoothstep(.72,1.,streak)+.35*smoothstep(.7,1.,UV.y));
}
