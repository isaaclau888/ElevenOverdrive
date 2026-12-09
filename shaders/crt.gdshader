shader_type canvas_item;

void fragment(){
	float scan = sin(UV.y * 560.0) * 0.5 + 0.5;
	float scan_alpha = scan * 0.09;
	vec2 d = UV - vec2(0.5);
	float vig = smoothstep(0.40, 0.88, length(d));
	COLOR = vec4(0.0, 0.0, 0.0, clamp(scan_alpha + vig * 0.48, 0.0, 0.75));
}