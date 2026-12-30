// Period look: Gouraud (per-vertex) lighting, vertex colours, one small texture,
// a cheap highlight and distance fog. No PBR, no post-processing.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D albedo_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float gloss = 0.0;
uniform float solid = 0.0;   // 1: paint in the tint alone, ignoring vertex colour
uniform float emissive = 0.0;
uniform vec2 scroll = vec2(0.0);
uniform float wobble = 0.0;
global uniform vec4 fog_color;
global uniform vec2 fog_range;

varying vec3 light;
varying vec3 spec;
varying float fog;

void vertex() {
	if (wobble > 0.0) {
		VERTEX.y += sin(TIME * 1.7 + VERTEX.x * 1.3 + VERTEX.z * 1.9) * wobble;
	}
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 sun = normalize(vec3(-0.45, 0.82, 0.36));
	float d = max(dot(n, sun), 0.0);
	float back = max(dot(n, vec3(0.6, 0.1, -0.79)), 0.0);
	light = vec3(0.52, 0.50, 0.60) + vec3(0.62, 0.56, 0.42) * d + vec3(0.10, 0.16, 0.26) * back;
	vec3 view = normalize(CAMERA_POSITION_WORLD - wp);
	spec = vec3(1.0, 0.95, 0.8) * pow(max(dot(reflect(-sun, n), view), 0.0), 14.0) * gloss;
	fog = smoothstep(fog_range.x, fog_range.y, distance(CAMERA_POSITION_WORLD, wp));
}

void fragment() {
	vec4 t = texture(albedo_tex, UV + scroll * TIME);
	vec3 base = mix(t.rgb * COLOR.rgb * tint.rgb, tint.rgb, solid);
	vec3 c = mix(base * light + spec, base, emissive);
	ALBEDO = mix(c, fog_color.rgb, fog);
}
