shader_type canvas_item;
render_mode unshaded;

// The actors use a one-channel palette index. Every piece of opaque ink
// covers the tile once, regardless of how many joints overlap it.
void fragment() {
	float cover = step(.002,texture(TEXTURE,UV).r);
	COLOR=vec4(vec3(1.),cover);
}
