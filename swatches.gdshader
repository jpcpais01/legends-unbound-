shader_type canvas_item;
render_mode unshaded;

// Only the Courier's L8 pages use the ink table. Select them once per
// vertex, keeping the regular draw order for the blade, cloak and scenery.
uniform sampler2D swatches : source_color, filter_nearest, repeat_disable;
uniform vec2 first_page;
uniform vec2 second_page;
varying flat float lookup;
varying vec4 tint;

bool matches_page(vec2 texel, vec2 extent) {
	// Leave room for reduced-precision reciprocal sizes on mobile. The
	// art build reserves this small band around each indexed page.
	return all(lessThan(abs(texel * extent - vec2(1.0)), vec2(0.0015)));
}

void vertex() {
	lookup = float(matches_page(TEXTURE_PIXEL_SIZE, first_page) ||
				   matches_page(TEXTURE_PIXEL_SIZE, second_page));
	tint = COLOR;
}

void fragment() {
	if (lookup > 0.5) {
		int slot = int(texture(TEXTURE, UV).r * 255.0 + 0.5);
		COLOR = tint * texelFetch(swatches, ivec2(slot, 0), 0);
	}
}
