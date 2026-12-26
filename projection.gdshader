shader_type canvas_item;
render_mode unshaded;

// The deck mask and its luma are baked from the very same surface as the
// pavement. Only the small quads for shadows and ground magic sample it.
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 span;
uniform vec2 offset;
uniform bool silhouette = false;

void fragment() {
	vec2 deck = texture(field, SCREEN_UV * span + offset).rg;
	if (silhouette) {
		// Red is the coverage in the one-channel shadow atlas.
		COLOR = vec4(0.026, 0.016, 0.067, COLOR.r * COLOR.a);
	}
	COLOR.a *= deck.r;
	// Keep the material visible through bright etched lines. Do not
	// brighten normal contact shadows in the seams.
	COLOR.rgb *= mix(0.73, 1.15, smoothstep(0.07, 0.39, deck.g));
}
