shader_type canvas_item;
render_mode unshaded;
uniform sampler2D flow : filter_linear,repeat_enable;
uniform vec2 tide;
uniform float intensity;
void fragment() {
	vec3 mask = texture(TEXTURE,UV).rgb;
	vec2 px = floor(UV * vec2(180.,412.));
	float d = px.y + px.x * .5 - 89.;
	// The same water covers more distance per second as it falls.
	float descent = sqrt(max(1.,d + 42.)) * .048;
	vec2 channel = vec2((px.x - 26. * clamp(d/310.,0.,1.))*.010, descent);
	vec3 ribbon = texture(flow,channel - vec2(.0,tide.x)).rgb;
	vec3 fine = texture(flow,channel * vec2(2.8,1.3) - vec2(0.,tide.y)).rgb;
	float cap = (1.-smoothstep(1.,20.,d)) * smoothstep(-10.,-3.,d);
	float streak = smoothstep(.22,.91,ribbon.r*.68 + fine.b*.65);
	float light = streak*(mask.g+.29) + cap*(.21 + .47*fine.g);
	float foam = smoothstep(.64,.99,ribbon.b+fine.r*.51);
	vec3 sky = mix(vec3(.03,.24,.31), vec3(.41,.89,.84),mask.g*.69 + streak*.45);
	vec3 flash = vec3(.44,.81,.97) * mask.b * foam;
	vec3 c = sky + (vec3(.39,.42,.46)*light + flash + cap*foam*.21)*intensity;
	float a = mask.r*(.68+streak*.32 + cap*.22) + mask.b*(.25 + .63*foam);
	COLOR=vec4(c, clamp(a,0.,1.));
}
