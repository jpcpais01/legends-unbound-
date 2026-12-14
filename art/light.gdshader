shader_type canvas_item;
uniform float dungeon = 0.0;

void fragment() {
	vec2 uv = UV;
	vec3 c = texture(TEXTURE,uv).rgb;
	vec2 p = uv - vec2(.5,.53);
	float phase = TIME * .28;
	float x = uv.x - .31 * uv.y;
	float clouds = sin(12.*x+phase)*.55 + sin(27.*x-phase)*.32 + .13*sin(71.*x+phase);
	float shaft = smoothstep(.1,.94,clouds)*(1.-uv.y);
	float scatter = exp(-12.*abs(x-.43))*(1.-uv.y);
	vec3 sun = mix(vec3(1.,.79,.44),vec3(.34,.55,.95),dungeon);
	c += sun*(.128*shaft+.18*scatter);
	c *= 1.01-.37*dot(p,p);
	COLOR=vec4(c,1.);
}
