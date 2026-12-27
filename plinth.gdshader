shader_type canvas_item;
render_mode unshaded;

// The left leaf contains a raised stone dial. Use its local projection,
// independent of stretch, rotation, the moving rig and resolution.
uniform vec2 dial;
uniform bool silhouette;
varying vec2 tile;
uniform sampler2D pigment : source_color, filter_nearest, repeat_disable;
varying flat float plumage;
varying vec4 tint;

void vertex() {
	tint = COLOR;
	plumage = float(all(lessThan(abs(TEXTURE_PIXEL_SIZE * vec2(1088.,2176.) - vec2(1.)), vec2(.0015))));
	tile = ((MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy - dial) / vec2(209., 89.);
}

void fragment() {
	if (silhouette) {
		float density = tint.g>1.5 ? step(.002,COLOR.r) : COLOR.r;
		COLOR = vec4(.026,.016,.067,density*COLOR.a);
	} else if (plumage > .5) {
		int slot = int(texture(TEXTURE, UV).r * 255.0 + .5);
		COLOR = tint * texelFetch(pigment, ivec2(slot, 14), 0);
	}
	COLOR.a *= 1. - smoothstep(.902, .993, dot(tile, tile));
}
