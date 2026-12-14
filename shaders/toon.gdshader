shader_type spatial;
// Cartoony cel shader: two-tone lighting with a soft purple shade tint,
// a small crisp highlight and an optional rim light.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_tint : source_color = vec4(0.6, 0.56, 0.86, 1.0);
uniform float shade_threshold : hint_range(-1.0, 1.0) = 0.0;
uniform float shade_softness : hint_range(0.001, 0.5) = 0.05;
uniform float specular_size : hint_range(0.0, 1.0) = 0.12;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.3;
uniform vec4 rim_color : source_color = vec4(1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform float rim_width : hint_range(0.0, 1.0) = 0.3;
uniform float emission_strength = 0.0;

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.08, fresnel);
	EMISSION = albedo.rgb * emission_strength + rim_color.rgb * rim * rim_strength;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndl);
	float shadow = smoothstep(0.3, 0.7, ATTENUATION);
	lit = min(lit, shadow);
	vec3 band = mix(shade_tint.rgb, vec3(1.0), lit);
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;

	vec3 h = normalize(LIGHT + VIEW);
	float edge = 1.0 - specular_size * 0.1;
	float spec = smoothstep(edge - 0.005, edge + 0.005, dot(NORMAL, h));
	SPECULAR_LIGHT += spec * lit * specular_strength * LIGHT_COLOR / PI;
}
