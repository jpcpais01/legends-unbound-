shader_type canvas_item;
render_mode unshaded, blend_add;

// The bed is already in the paving. Crossed projections of rippling light
// scroll across that bed. Their phase follows game time, including pause.
uniform sampler2D dapples : filter_linear, repeat_enable;
uniform vec2 tide;
uniform float intensity;

void fragment() {
	vec3 mask = texture(TEXTURE, UV).rgb;
	vec3 ink = vec3(0.);
	if (mask.r > .01) {
		vec2 plane = floor(UV * vec2(1088., 544.) * .5) * vec2(.0067, .0113);
		vec3 lace = texture(dapples, plane + tide).rgb;
		vec3 lace2 = texture(dapples, plane * vec2(.9, 1.16) - tide.yx * 2.).rgb;
		float beam = smoothstep(.20, .79, (lace.r * .36 + lace2.g * .64));
		float tip = smoothstep(.38, .69, (lace.b * .44 + lace2.r * .55));
		vec3 lit = vec3(.069,.207,.196) * beam + vec3(.17,.18,.157) * tip;
		ink = lit * (mask.g * .64 + .15) + vec3(.29,.33,.32) * smoothstep(.68,.94,tip*beam);
	}
	COLOR = vec4(ink * intensity, mask.r);
}
