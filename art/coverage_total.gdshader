shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D blocks : filter_nearest, repeat_disable;
void fragment() {
	ivec2 total = ivec2(0);
	for (int y=0;y<20;y++) {
		for (int x=0;x<20;x++) {
			total += ivec2(round(texelFetch(blocks,ivec2(x,y),0).rg*255.));
		}
	}
	// Strictly more than 40%. Keep equality on the unoutlined side.
	COLOR = vec4(total.x*5>total.y*2 ? 1. : 0.,float(total.x)/max(1.,float(total.y)),0.,1.);
}
