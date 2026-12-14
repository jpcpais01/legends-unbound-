shader_type canvas_item;
render_mode unshaded;
uniform float time;
uniform float gust;
uniform vec2 breath;

void fragment() {
	vec2 p = UV/TEXTURE_PIXEL_SIZE-breath;
	bool plume = p.y < 65. && p.x < 229.;
	float u = clamp((p.x-124.)/(plume ? 87. : 195.),0.,1.);
	float v = clamp((p.y-84.)/114.,0.,1.);
	// The trailing hem lifts with a gust after the upper edge fills.
	// Keep the crest and shoulder seam pinned to the breathing figure.
	float weight = plume ? u : min(1.,u+.20*v*v);
	float phase = time*(plume ? 6.4 : 4.2)-u*8.6+v*1.55;
	float wave = sin(phase)+.28*sin(phase*1.75+time*.98);
	float lift = gust*(plume ? 5. : 19.);
	float heave = (plume ? 6.2 : 15.)*(.46+.72*gust);
	// Beyond the end of the plume, the flying hem can rise above it.
	p.y += weight*(lift+wave*heave);
	p.x += weight*((1.-gust)*9.+cos(phase)*5.5);
	// Clamp to each panel to keep the plume out of the mantle's sampling area.
	if (p.x < 220.) { p.y = plume ? min(p.y,63.) : max(p.y,66.); }
	vec4 silk = texture(TEXTURE,p*TEXTURE_PIXEL_SIZE);
	float fold = cos(phase)+.28*cos(phase*1.75+time*.98);
	silk.rgb *= 1.+weight*fold*.28;
	silk.rgb += vec3(.19,.064,.016)*weight*pow(max(0.,fold*.78),4.)*gust;
	COLOR = silk;
}
