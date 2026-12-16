shader_type spatial;
render_mode cull_back;
// Stylised lighting for characters, props and scenery: soft wrapped light
// with cool tinted shadows, a crisp highlight, a sky-coloured sheen on edges
// and a little warm bounce light from below. Multiplies by vertex/instance
// COLOR.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_tint : source_color = vec4(0.4, 0.38, 0.6, 1.0);
uniform float wrap : hint_range(0.0, 1.0) = 0.4;
uniform float gloss : hint_range(2.0, 256.0) = 40.0;
uniform float specular_strength : hint_range(0.0, 2.0) = 0.55;
uniform vec4 rim_color : source_color = vec4(0.85, 0.92, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;
uniform float bounce_light : hint_range(0.0, 1.0) = 0.2;
uniform float emission_strength = 0.0;

// Compatibility (the web build) hands light() a sun or fill LIGHT_COLOR pi
// times stronger than Mobile does, so lit surfaces there came out washed out.
// Lamps match. Measured with Godot 4.7.2: with this, lit grass in Lantern Rock
// matches Mobile to within 0.02 per channel.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float SUN_SCALE = 1.0 / (PI * PI);
#else
const float SUN_SCALE = 1.0 / PI;
#endif

// Compatibility also turns vertex and instance colours to linear as if they
// were sRGB, where Mobile passes them through, which darkened the plank decks.
// This turns them back.
vec3 vertex_tint(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return mix(12.92 * c, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
#else
	return c;
#endif
}

void fragment() {
	vec3 base = albedo.rgb * vertex_tint(COLOR.rgb);
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float not_floor = 1.0 - smoothstep(0.6, 0.95, world_n.y);
	vec3 rim = rim_color.rgb * fresnel * rim_strength * not_floor;
	float below = clamp(-world_n.y, 0.0, 1.0);
	vec3 bounce = base * vec3(1.0, 0.82, 0.7) * bounce_light * below;
	EMISSION = base * emission_strength + rim + bounce;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float diff = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	diff = smoothstep(0.0, 1.0, diff);
	float lit = diff * ATTENUATION;
	// The tinted shadow band is for sun and fill only. For lamps, ATTENUATION
	// carries the distance falloff, so a band there would end in a hard edge
	// at the light's range.
	vec3 band = LIGHT_IS_DIRECTIONAL ? mix(shade_tint.rgb, vec3(1.0), lit) : vec3(lit);
	float scale = LIGHT_IS_DIRECTIONAL ? SUN_SCALE : 1.0 / PI;
	DIFFUSE_LIGHT += band * LIGHT_COLOR * scale;

	vec3 h = normalize(LIGHT + VIEW);
	float spec = pow(clamp(dot(NORMAL, h), 0.0, 1.0), gloss);
	spec = smoothstep(0.25, 0.55, spec);
	SPECULAR_LIGHT += spec * specular_strength * ATTENUATION * LIGHT_COLOR * scale;
}
