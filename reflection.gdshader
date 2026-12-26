shader_type canvas_item;
render_mode unshaded, blend_add;

uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 span;
uniform vec2 offset;

// Each draw covers a small local patch. Keep the outline tied to the
// floor and let the roughness interrupt a reflection across the bevel.
void fragment() {
	vec3 deck = texture(field, SCREEN_UV * span + offset).rgb;
	float polish = smoothstep(0.13, 0.79, deck.b);
	float face = smoothstep(0.055, 0.34, deck.g);
	COLOR.a *= deck.r * (0.13 * face + 0.26 * deck.b + 0.61 * polish);
}
