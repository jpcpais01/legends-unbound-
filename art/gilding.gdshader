shader_type canvas_item;
render_mode unshaded;

// A narrow band of light catches only the raised metal, leaving the shadow intact.
uniform float time;
void fragment() {
	float sweep = mod(time + .85, 7.5) * .67 - .45;
	float offset = abs(UV.x + .14 * UV.y - sweep);
	float highlight = 1. - smoothstep(.01,.115,offset);
	COLOR.rgb += vec3(.33,.39,.39) * highlight * smoothstep(.4,.96,COLOR.r);
}
