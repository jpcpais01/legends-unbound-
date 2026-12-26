shader_type canvas_item;
render_mode unshaded, blend_add;

// The red mask comes from the same pen strokes as the bronze, malachite
// and pearl. Green measures distance across the engraving. Blue orders
// the facets around it for the travelling caustic at the rim.
uniform vec2 tide;
uniform float gain;
varying vec4 light;
void vertex() {
	light = COLOR;
}
void fragment() {
	vec3 data = texture(TEXTURE, UV).rgb;
	float arrival = light.a * 2.45 - data.g;
	float edge = smoothstep(-0.15, 0.075, arrival);
	float after = 1.0 - smoothstep(0.08, 1.02, arrival);
	float glint = max(0.0, 1.0 - 10.0 * abs(fract(3.0 * data.b - tide.x + data.g * 0.27) - 0.5));
	float level = 0.18 + 0.052 * tide.y + 0.22 * glint * glint;
	level += 0.61 * after + 0.31 * (1.0 - smoothstep(0.0, 0.21, abs(arrival)));
	vec3 hue = mix(light.rgb, vec3(1.0,0.96,0.84), 0.35*after);
	COLOR = vec4(hue, data.r * edge * level * gain);
}
