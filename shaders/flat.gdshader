// Translucent unlit quads: blob shadows, glows and phantom walls.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D albedo_tex : filter_linear, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * tint.rgb * COLOR.rgb;
	ALPHA = t.a * tint.a * COLOR.a;
}
