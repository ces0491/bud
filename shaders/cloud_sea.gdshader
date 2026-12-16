shader_type spatial;
render_mode unshaded, cull_disabled;
// The storm far below the islands: rolling banks of dark cloud drifting with
// the wind, lit along their crests by the dusk sky, with now and then a soft
// glow of lightning swelling and fading deep inside. The detail evens out
// with distance, where it would only crawl, and the fog takes it from there.

uniform vec4 deep : source_color = vec4(0.09, 0.08, 0.17, 1.0);
uniform vec4 crest : source_color = vec4(0.34, 0.3, 0.5, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.55, 0.4, 1.0);
uniform vec4 flash : source_color = vec4(0.65, 0.75, 1.0, 1.0);
uniform float scale = 0.035;
uniform vec2 wind = vec2(0.012, 0.004);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Each octave is turned a little, so the noise grid doesn't line up into
// visible squares.
const mat2 TURN = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

float clouds(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += noise(p) * a;
		p = TURN * p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz * scale + TIME * wind;
	// Warp the lookup by a second layer so the banks roll and curl.
	vec2 warp = vec2(clouds(p * 0.6 + 3.1), clouds(p * 0.6 - 5.7));
	float c = clouds(p + warp * 1.4);
	float height = smoothstep(0.3, 0.85, c);
	vec3 col = mix(deep.rgb, crest.rgb, height);
	// Crests catch the sunset more toward the horizon.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col += glow.rgb * smoothstep(0.6, 0.95, height) * (0.12 + fresnel * 0.5);
	// Lightning: every few seconds a quarter of the 50 m cells may glow, as
	// a round patch that swells in a quarter second and fades over one. It
	// stays inside its cell, so no square edges show.
	vec2 cell = floor(wp.xz * 0.02);
	vec2 local = fract(wp.xz * 0.02) - 0.5;
	vec2 centre = (vec2(hash(cell + 3.7), hash(cell + 8.1)) - 0.5) * 0.24;
	float spot = 1.0 - smoothstep(0.05, 0.36, length(local - centre));
	float t = TIME * 0.12 + hash(cell) * 50.0;
	float phase = fract(t);
	float swell = smoothstep(0.0, 0.03, phase) * (1.0 - smoothstep(0.03, 0.15, phase));
	float chosen = step(0.75, hash(cell + floor(t)));
	col += flash.rgb * swell * chosen * spot * (1.0 - height) * 0.35;
	// Far off, settle to the banks' average tone.
	float far = smoothstep(120.0, 500.0, length(wp - CAMERA_POSITION_WORLD));
	col = mix(col, mix(deep.rgb, crest.rgb, 0.4), far);
	ALBEDO = col;
}
