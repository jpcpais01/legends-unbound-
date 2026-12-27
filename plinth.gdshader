shader_type canvas_item;
render_mode unshaded;

// The left leaf contains a raised stone dial. Use its local projection,
// independent of stretch, rotation, the moving rig and resolution.
uniform vec2 dial;
uniform bool silhouette;
varying vec2 tile;
varying float joint;

void vertex() {
	joint = COLOR.g;
	tile = ((MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy - dial) / vec2(209., 89.);
}

void fragment() {
	if (silhouette) {
		float density = joint>1.5 ? step(.002,COLOR.r) : COLOR.r;
		COLOR = vec4(.026,.016,.067,density*COLOR.a);
	}
	COLOR.a *= 1. - smoothstep(.902, .993, dot(tile, tile));
}
