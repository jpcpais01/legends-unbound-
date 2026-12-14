shader_type canvas_item;
render_mode unshaded;
uniform float time;

void fragment() {
	vec2 p = UV * vec2(368.,260.);
	// Two attachment points. The breeze travels from the collar to the free edge.
	bool plume = p.y < 64.;
	float span = clamp((p.x-124.)/(plume ? 92. : 195.),0.,1.);
	float phase = time * 3.1 - p.x*.049 + p.y*.014;
	float fold = sin(phase)+.35*sin(phase*1.73+time*.87);
	p.y += span*fold*(plume ? 6. : 11.);
	p.x += span*span*cos(phase)*4.;
	vec4 silk = texture(TEXTURE, p/vec2(368.,260.));
	silk.rgb *= 1.+.21*span*cos(phase);
	COLOR = silk;
}
