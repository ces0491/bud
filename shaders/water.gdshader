shader_type spatial;
// Shiny toy-like water: gentle animated ripples, sky-tinted edges and
// little twinkles drifting across the surface.

uniform vec4 shallow : source_color = vec4(0.45, 0.82, 1.0, 1.0);
uniform vec4 deep : source_color = vec4(0.22, 0.5, 0.95, 1.0);
uniform float ripple_scale = 0.35;
uniform float twinkle = 0.6;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = wp.x * ripple_scale + TIME * 0.8;
	float b = wp.z * ripple_scale * 0.8 - TIME * 0.6;
	vec3 n_world = normalize(vec3(cos(a) * 0.08, 1.0, cos(b) * 0.08));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	float wave = sin(a) * 0.5 + sin(b) * 0.5;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(deep.rgb, shallow.rgb, wave * 0.25 + 0.5);
	float sparkle = smoothstep(0.9, 0.98, sin(wp.x * 1.3 + wp.z * 0.7 + TIME * 1.5) * sin(wp.z * 1.1 - TIME));
	EMISSION = vec3(1.0) * sparkle * twinkle + vec3(0.8, 0.9, 1.0) * fresnel * 0.35;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}
