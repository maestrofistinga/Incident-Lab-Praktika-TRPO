shader_type canvas_item;

float edge(float value, float height) {
	return smoothstep(height - 0.0015, height + 0.0015, value);
}

void fragment() {
	vec2 uv = UV;
	float x = uv.x;
	float y = uv.y;
	vec3 color = mix(vec3(0.078, 0.133, 0.267), vec3(0.19, 0.43, 0.49), x);
	float rise = smoothstep(0.07, 0.86, x);
	float far = 0.83 - 0.64 * rise + 0.045 * sin(x * 13.0 + 1.2);
	float mid = 0.91 - 0.52 * smoothstep(0.27, 0.94, x) + 0.035 * sin(x * 12.0);
	float near = 0.99 - 0.44 * smoothstep(0.42, 0.99, x) + 0.029 * sin(x * 12.0 + 1.0);
	color = mix(color, mix(vec3(0.20, 0.32, 0.47), vec3(0.48, 0.70, 0.66), x), edge(y, far));
	color = mix(color, mix(vec3(0.133, 0.219, 0.36), vec3(0.36, 0.58, 0.66), x), edge(y, mid));
	color = mix(color, mix(vec3(0.101, 0.18, 0.33), vec3(0.28, 0.46, 0.57), x), edge(y, near));
	float contour = 0.0;
	for (int i = 1; i < 5; i++) {
		float offset = float(i) * 0.019;
		contour += 1.0 - smoothstep(0.00055, 0.00145, abs(y - far + offset));
	}
	contour += 1.0 - smoothstep(0.0006, 0.00155, abs(y - near + 0.015));
	color += contour * vec3(0.14, 0.21, 0.23) * 0.58;
	COLOR = vec4(color, 1.0);
}

