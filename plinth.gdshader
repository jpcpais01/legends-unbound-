shader_type canvas_item;
render_mode unshaded;

// The left leaf contains a raised stone dial. Use its local projection,
// independent of stretch, rotation, the moving rig and resolution.
uniform vec2 dial;
varying vec2 tile;

void vertex() {
	tile = ((MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy - dial) / vec2(209., 89.);
}

void fragment() {
	COLOR.a *= 1. - smoothstep(.902, .993, dot(tile, tile));
}
