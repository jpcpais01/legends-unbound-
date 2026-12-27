shader_type canvas_item;
render_mode unshaded, blend_mix;

// The little rooms share one pane mask and two walks. The lamp passes
// behind all four strips of lead without sliding over the stonework.
uniform float evening;
varying flat vec4 room;
void vertex() {
	room = COLOR;
}
void fragment() {
	vec4 pane = texture(TEXTURE, UV);
	if (pane.a <= 0.1) { discard; }
	float seed = room.r;
	float swing = fract(491.24*seed);
	float heat = room.b;
	float day = room.g;
	vec2 loc = pane.rg;
	float clock = evening + seed*374.9;
	float t = fract(clock/(15.2+seed*9.3));
	// Cross once, linger beyond the frame, then walk back.
	float step_time = fract(2.0*t)*(7.6+seed*4.65)-0.25;
	float dx = t < 0.5 ? 1.0 : -1.0;
	float passage = step_time*(15.5 + swing*5.25);
	float fire = fract(seed*1.76+0.12);
	float lantern = 0.0;
	float spill = 0.0;
	float visitor = 0.0;
	if (step_time < 3.8) {
		vec2 foot = vec2((loc.x-0.5)*25.0*dx+39.0-passage,(loc.y-.135)*35.5);
		if (foot.x>=0.0 && foot.x<32.0 && foot.y>=0.0 && foot.y<32.0) {
			vec2 pose = vec2(floor(fract(step_time*(.85+.22*swing))*16.0),step(.43,fire));
			vec2 uv = (floor(foot)+.5+pose*32.0)*TEXTURE_PIXEL_SIZE;
			vec2 ink = texture(TEXTURE,uv).rg;
			visitor = ink.r;
			lantern = ink.g;
			vec2 offset = (foot-vec2(22.0,19.5))*vec2(.132,.12);
			spill = pose.y*max(0.0,1.0-dot(offset,offset));
		}
	}
	float flicker = 0.955 + 0.026*sin(4.05*clock)+0.018*cos(clock*7.01);
	float fire_x = .22 + .56*fire;
	float light = max(0.0,1.0-length((loc-vec2(fire_x,.69))*vec2(1.11,1.7)));
	float glass = smoothstep(.0,.68,loc.y);
	vec3 rose = vec3(.91,.34,.32);
	vec3 honey = vec3(1.0,.62,.27);
	vec3 cream = vec3(1.,.79,.47);
	vec3 candle = mix(rose,honey,smoothstep(.04,.53,heat));
	candle = mix(candle,cream,smoothstep(.58,.93,heat));
	vec3 hue = mix(vec3(.29,.145,.29),candle,.38+.45*glass+.04*day);
	hue += vec3(.3,.28,.16)*light*light;
	hue += vec3(.32,.23,.12)*spill*spill;
	hue = mix(hue,vec3(.122,.059,.127),visitor*.94);
	hue = mix(hue,vec3(1.,.916,.615),lantern);
	float gain = (.59+.41*day)*(.54+.46*pane.b)*flicker;
	COLOR = vec4(hue*gain,room.a*pane.a);
}
