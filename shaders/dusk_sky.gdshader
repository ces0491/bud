shader_type sky;
// Dusk over the storm. Deep indigo overhead grading to a warm band at the
// horizon, a glow round the low sun, faint streaks of high cloud, and a ring
// of storm-cloud towers along the horizon in two ranges, the far one hazier,
// so the world reads as going on past the islands. Below the horizon it's
// the far cloud sea in haze, the same colour the fog fades distant things
// to, so the sea meets it without an edge. Nothing here moves, so the sky is
// drawn into the reflection cubemap once.

uniform vec3 top_color : source_color = vec3(0.08, 0.07, 0.2);
uniform vec3 horizon_color : source_color = vec3(0.85, 0.42, 0.36);
// The far cloud sea in haze. Matches the environment's fog colour.
uniform vec3 sea_color : source_color = vec3(0.42, 0.3, 0.42);
uniform vec3 sun_color : source_color = vec3(1.0, 0.64, 0.42);
uniform float sun_glow = 0.6;
uniform float streaks = 0.35;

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
// visible squares (see cloud_sea.gdshader).
const mat2 TURN = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += noise(p) * a;
		p = TURN * p * 2.1 + vec2(3.1, 7.7);
		a *= 0.5;
	}
	return v;
}

// Height (as the sine of elevation) of a range of cloud towers at azimuth
// `az`. Each term is a row of rounded humps; whole-number frequencies make it
// wrap all the way round without a seam.
float towers(float az, float seed, float base, float amp) {
	float h = 0.45 * abs(sin(az * 2.0 + seed));
	h += 0.3 * abs(sin(az * 5.0 + seed * 2.3));
	h += 0.17 * abs(sin(az * 11.0 + seed * 3.7));
	h += 0.08 * abs(sin(az * 23.0 + seed * 1.9));
	return base + amp * h * h;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float el = d.y;
	float az = atan(d.x, d.z);
	vec3 mid_color = mix(top_color, horizon_color, 0.38) + vec3(0.03, -0.02, 0.06);

	vec3 col;
	if (el >= 0.0) {
		float t = pow(el, 0.5);
		col = mix(horizon_color, mid_color, smoothstep(0.0, 0.45, t));
		col = mix(col, top_color, smoothstep(0.4, 1.0, t));
	} else {
		col = mix(mix(horizon_color, sea_color, 0.6), sea_color, smoothstep(0.0, 0.05, -el));
	}

	// How much this direction faces the sun, round the horizon.
	float to_sun = 0.0;
	if (LIGHT0_ENABLED) {
		to_sun = max(dot(d, LIGHT0_DIRECTION), 0.0);
		vec2 flat_sun = normalize(LIGHT0_DIRECTION.xz + vec2(0.0001));
		float facing = max(dot(normalize(d.xz + vec2(0.0001)), flat_sun), 0.0);
		col += sun_color * sun_glow * (0.5 * pow(to_sun, 6.0) + 0.6 * pow(to_sun, 48.0));
		col += sun_color * 0.12 * pow(facing, 3.0) * (1.0 - smoothstep(0.0, 0.3, abs(el)));
	}

	// High streaks: noise on a plane far overhead, stretched along the wind,
	// fading out toward the horizon and the zenith.
	if (el > 0.02) {
		vec2 uv = d.xz / el * 0.6;
		float n = fbm(uv * vec2(0.6, 2.6) + vec2(5.0, 1.0));
		float band = smoothstep(0.05, 0.2, el) * (1.0 - smoothstep(0.45, 0.85, el));
		vec3 streak = mix(mid_color * 1.3, sun_color, 0.35 + 0.5 * pow(to_sun, 3.0));
		col = mix(col, streak, smoothstep(0.55, 0.8, n) * band * streaks);
	}

	// Cloud towers on the horizon, the far range behind and hazier. Their
	// sunward sides and tops catch the light.
	float far_h = towers(az, 1.3, 0.03, 0.17);
	float near_h = towers(az + 0.7, 4.1, -0.01, 0.1);
	float far_mask = smoothstep(far_h, far_h - 0.006, el) * step(-0.02, el);
	float near_mask = smoothstep(near_h, near_h - 0.005, el) * step(-0.02, el);
	vec3 far_cloud = mix(mix(horizon_color, top_color, 0.5), sea_color, 0.25);
	vec3 near_cloud = mix(top_color, sea_color, 0.55) * 0.9;
	float far_top = smoothstep(far_h - 0.06, far_h, el);
	float near_top = smoothstep(near_h - 0.05, near_h, el);
	float lit = pow(to_sun, 2.0);
	far_cloud += sun_color * (0.08 + 0.35 * lit) * far_top;
	near_cloud += sun_color * (0.05 + 0.3 * lit) * near_top;
	// Haze: the far range sinks into the horizon glow toward its base.
	far_cloud = mix(far_cloud, horizon_color, 0.35 * (1.0 - smoothstep(0.0, far_h, el)));
	col = mix(col, far_cloud, far_mask);
	col = mix(col, near_cloud, near_mask);

	COLOR = col;
}
