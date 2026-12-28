shader_type canvas_item;
render_mode unshaded;

// The two 2048-wide plates have a reserved yellow modulation.
// The other canvas commands retain Godot's normal colour and opacity.
varying flat int pose;

void vertex() {
	pose = -1;
	if (TEXTURE_PIXEL_SIZE.x == (1.0 / 2048.0) && COLOR.gb == vec2(1.0, 0.0)) {
		pose = int(round(255.0 * COLOR.r));
	}
}

void fragment() {
	if (pose >= 0) {
		ivec2 p = ivec2(UV * vec2(textureSize(TEXTURE, 0)));
		ivec2 cell = p >> 3;
		ivec2 head = ivec2(1024 * (pose & 1) + cell.y * 28 + cell.x, pose >> 1);
		ivec2 index = ivec2(round(texelFetch(TEXTURE, head, 0).rg * 255.0));
		ivec2 place = index * 8 + ivec2(0, 96) + (p & ivec2(7));
		ivec2 raw = ivec2(round(texelFetch(TEXTURE, place, 0).rg * 255.0));
		int word = (raw.y << 8) | raw.x;
		ivec3 bits = ivec3(word >> 10, word >> 5, word) & ivec3(31);
		vec3 rgb = word == 1 ? vec3(9.0, 7.0, 26.0) / 255.0 : round(vec3(bits) * (255.0 / 31.0)) / 255.0;
		COLOR = vec4(rgb, float(word != 0));
	}
}
