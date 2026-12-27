shader_type canvas_item;
render_mode unshaded;

// Use the same pixel centre rule on both sides of every cut. Interpolating
// independent UVs makes alternate triangles round differently at 1.5x.
uniform highp vec4 window;
varying flat highp vec2 shift;
varying flat vec4 tint;

void vertex() {
	shift = UV;
	tint = COLOR;
}

void fragment() {
	highp vec2 p = floor(SCREEN_UV * window.xy + .000245);
	COLOR = tint * texelFetch(TEXTURE, ivec2(p + window.zw + shift), 0);
}
