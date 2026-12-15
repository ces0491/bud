shader_type spatial;
render_mode unshaded, cull_back;
// Bud's face: an old TV screen showing a low-res pixel image (`face`, white =
// lit) with a visible pixel grid, scanlines, a rolling bar, static and
// horizontal glitch tearing.

uniform sampler2D face : source_color, filter_nearest;
uniform vec2 grid = vec2(32.0, 24.0);
uniform vec4 glow_color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform vec4 back_color : source_color = vec4(0.02, 0.05, 0.08, 1.0);
uniform float brightness = 1.7;
// Shifts the image by whole pixels, e.g. to make the eyes look around.
uniform vec2 offset_px = vec2(0.0);
uniform float static_amount : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float t = TIME;
	vec2 uv = UV - offset_px / grid;
	// Tear random rows sideways while glitching.
	float row = floor(UV.y * grid.y);
	float tear = step(0.55, hash(vec2(row * 3.1, floor(t * 14.0))));
	uv.x += (hash(vec2(row, floor(t * 22.0))) - 0.5) * glitch * 0.3 * tear;
	float lit = texture(face, uv).r;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		lit = 0.0;
	}
	// Dark gaps between pixels.
	vec2 cell = fract(uv * grid);
	float gap = smoothstep(0.0, 0.14, cell.x) * smoothstep(0.0, 0.14, 1.0 - cell.x)
			* smoothstep(0.0, 0.14, cell.y) * smoothstep(0.0, 0.14, 1.0 - cell.y);
	vec3 col = mix(back_color.rgb, glow_color.rgb * brightness, lit * mix(0.55, 1.0, gap));
	float noise = hash(floor(UV * vec2(80.0, 60.0)) + floor(t * 30.0));
	col = mix(col, vec3(noise * 0.9), static_amount);
	float scan = 0.86 + 0.14 * sin(UV.y * 150.0);
	float roll = 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.08, abs(fract(UV.y + t * 0.3) - 0.5)));
	vec2 c = UV - 0.5;
	float vignette = 1.0 - dot(c, c) * 1.3;
	ALBEDO = col * scan * roll * vignette;
}
