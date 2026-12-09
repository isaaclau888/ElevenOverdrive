shader_type canvas_item;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float len = length(uv);
	float ang = atan(uv.y, uv.x);
	float swirl = sin(ang * 5.0 + len * 18.0 - TIME * 1.4 + sin(len * 8.0 - TIME));
	float bands = smoothstep(-0.12, 0.12, swirl);
	float accent = smoothstep(0.55, 0.72, sin(len * 22.0 - TIME * 2.0 + ang * 2.0));
	vec3 navy = vec3(0.05, 0.09, 0.25);
	vec3 crim = vec3(0.56, 0.07, 0.16);
	vec3 dark = vec3(0.03, 0.04, 0.12);
	vec3 col = mix(navy, crim, bands);
	col = mix(col, dark, accent * 0.45);
	COLOR = vec4(col, 1.0);
}