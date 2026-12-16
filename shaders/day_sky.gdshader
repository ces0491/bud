shader_type sky;
// A clear afternoon over the cloud sea. Blue overhead paling toward the
// horizon, a bright sun with a soft glow, scattered fair-weather clouds, and
// a low range of white cloud towers round the horizon. Toward
// `storm_azimuth` the towers build into the grey storm the Stormfair rides
// on, so the fair reads as far off. Below the horizon it's the far cloud sea
// in haze, the same colour the fog fades distant things to, so the sea meets
// it without an edge. Nothing here moves, so the sky is drawn into the
// reflection cubemap once.

uniform vec3 top_color : source_color = vec3(0.13, 0.4, 0.84);
uniform vec3 horizon_color : source_color = vec3(0.64, 0.8, 0.96);
// The far cloud sea in haze. Matches the environment's fog colour.
uniform vec3 sea_color : source_color = vec3(0.8, 0.87, 0.95);
uniform vec3 sun_color : source_color = vec3(1.0, 0.96, 0.84);
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shade : source_color = vec3(0.7, 0.78, 0.92);
uniform vec3 storm_color : source_color = vec3(0.45, 0.5, 0.62);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.42;
// Where the storm stands round the horizon (radians, as atan(x, z) of the
// direction; PI is straight down -Z), and how far either side it spreads.
uniform float storm_azimuth = 3.1;
uniform float storm_width = 0.8;

// A hash without sin(), which loses precision on large inputs on some GPUs
// and shows up as hard straight edges in the clouds.
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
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
	for (int i = 0; i < 4; i++) {
		v += noise(p) * a;
		p = TURN * p * 2.1 + vec2(0.31, 0.77);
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

	vec3 col;
	if (el >= 0.0) {
		col = mix(horizon_color, top_color, smoothstep(0.0, 0.95, pow(el, 0.55)));
	} else {
		col = mix(horizon_color, sea_color, smoothstep(0.0, 0.05, -el));
	}

	float to_sun = 0.0;
	vec3 sun_dir = vec3(0.0, 1.0, 0.0);
	if (LIGHT0_ENABLED) {
		sun_dir = LIGHT0_DIRECTION;
		to_sun = max(dot(d, sun_dir), 0.0);
		col += sun_color * (0.18 * pow(to_sun, 8.0) + 0.45 * pow(to_sun, 90.0));
		col += sun_color * 2.0 * smoothstep(0.9993, 0.9997, to_sun);
	}

	// Fair-weather clouds on a plane overhead. A side is lit where the cloud
	// is thinner a little way toward the sun. They thin out toward the
	// horizon, where the towers take over.
	if (el > 0.0) {
		vec2 uv = d.xz / (el + 0.12) * 0.55;
		float n = fbm(uv + vec2(1.3, 0.4));
		float edge = 1.0 - cloud_cover;
		float dense = smoothstep(edge, edge + 0.07, n);
		float toward_sun = fbm(uv + vec2(1.3, 0.4) + normalize(sun_dir.xz + vec2(0.0001)) * 0.06);
		float lit = clamp((n - toward_sun) * 6.0 + 0.6, 0.0, 1.0);
		vec3 cloud = mix(cloud_shade, cloud_color, lit);
		cloud += sun_color * 0.15 * pow(to_sun, 4.0);
		col = mix(col, cloud, dense * smoothstep(0.02, 0.16, el) * 0.95);
	}

	// Cloud towers on the horizon, built up into the storm toward
	// `storm_azimuth`. The far range is hazier.
	float off = abs(mod(az - storm_azimuth + PI, TAU) - PI);
	float storm = 1.0 - smoothstep(storm_width * 0.35, storm_width, off);
	float far_h = towers(az, 1.3, 0.02, 0.07 + 0.16 * storm);
	float near_h = towers(az + 0.7, 4.1, -0.005, 0.05 + 0.07 * storm);
	float far_mask = smoothstep(far_h, far_h - 0.006, el) * step(-0.02, el);
	float near_mask = smoothstep(near_h, near_h - 0.005, el) * step(-0.02, el);
	float far_top = smoothstep(far_h - 0.05, far_h, el);
	float near_top = smoothstep(near_h - 0.04, near_h, el);
	float lit = 0.5 + 0.5 * pow(to_sun, 2.0);
	// Storm clouds are grey below and white where their tops catch the sun.
	vec3 far_cloud = mix(mix(cloud_shade, cloud_color, far_top * lit), storm_color, storm * 0.85 * (1.0 - far_top * 0.75));
	vec3 near_cloud = mix(mix(cloud_shade, cloud_color, 0.3 + 0.7 * near_top * lit), storm_color * 0.9, storm * 0.85 * (1.0 - near_top * 0.6));
	// Haze: both ranges sink into the horizon toward their base.
	far_cloud = mix(far_cloud, horizon_color, 0.45 * (1.0 - smoothstep(0.0, far_h, el)));
	near_cloud = mix(near_cloud, horizon_color, 0.25 * (1.0 - smoothstep(0.0, near_h, el)));
	col = mix(col, far_cloud, far_mask);
	col = mix(col, near_cloud, near_mask);

	COLOR = col;
}
