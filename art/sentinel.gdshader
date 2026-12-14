shader_type canvas_item;
render_mode unshaded;
uniform vec2 breath;
uniform float time;

void fragment() {
	vec2 p = UV/TEXTURE_PIXEL_SIZE;
	// Inhale through the shoulders and helm. Fade to planted greaves,
	// keeping the gauntlet, blade and gem on the same rigid transform.
	float lift = max(1.-smoothstep(115.,199.,p.y),1.-smoothstep(90.,103.,p.x));
	vec2 at = p-breath*lift;
	vec4 steel = texture(TEXTURE,at*TEXTURE_PIXEL_SIZE);
	float glint = 1.-smoothstep(0.,6.,abs(at.x+.65*at.y-138.-57.*sin(time*1.18)));
	steel.rgb += vec3(.42,.31,.16)*glint*smoothstep(.35,.8,steel.g);
	COLOR = steel;
}
