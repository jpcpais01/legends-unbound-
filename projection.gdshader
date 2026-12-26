shader_type canvas_item;
render_mode unshaded;

// The deck mask and its luma are baked from the very same surface as the
// pavement. Only the small quads for shadows and ground magic sample it.
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 span;
uniform vec2 offset;
uniform bool silhouette = false;
uniform vec2 omen_page;
uniform sampler2D pigment : source_color, filter_nearest, repeat_disable;
varying flat float omen;
varying vec4 tint;

void vertex() {
	omen = float(all(lessThan(abs(TEXTURE_PIXEL_SIZE * omen_page - vec2(1.0)), vec2(.0015))));
	if (all(lessThan(abs(TEXTURE_PIXEL_SIZE * vec2(1536.,1576.) - vec2(1.)), vec2(.0015)))) { omen = 10.; }
	tint = COLOR;
}

void fragment() {
	vec2 deck = texture(field, SCREEN_UV * span + offset).rg;
	if (silhouette) {
		// Red is the coverage in the one-channel shadow atlas.
		COLOR = vec4(0.026, 0.016, 0.067, COLOR.r * COLOR.a);
	} else if (omen > 0.5) {
		// Painted roots and sword sockets sit in the same layer as
		// the floor pulse. They share the actors' lossless ink.
		int slot = int(texture(TEXTURE, UV).r * 255.0 + .5);
		COLOR = tint * texelFetch(pigment, ivec2(slot, int(omen)), 0);
	}
	COLOR.a *= deck.r;
	// Keep the material visible through bright etched lines. Do not
	// brighten normal contact shadows in the seams.
	COLOR.rgb *= mix(0.73, 1.15, smoothstep(0.07, 0.39, deck.g));
}
