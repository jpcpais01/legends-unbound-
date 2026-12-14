shader_type canvas_item;
render_mode unshaded;
uniform float time;
uniform float reveal;

void fragment() {
	vec2 at = UV * vec2(1560.,720.) - vec2(300.,90.);
	vec2 point = UV;
	float depth = clamp((at.y-354.)/112.,0.,1.);
	float ripple = sin(at.y*1.72 + time*2.7 + at.x*.043)
		+ .64*sin(at.x*.09 - time*1.8 + at.y*.67);
	point.x += depth * ripple*.0026;
	point.y += depth * sin(at.y*.76+time*1.35+at.x*.013)*.0019;
	vec3 c = texture(TEXTURE,point).rgb;
	vec2 ray = at - vec2(605.,157.);
	float d = length(ray);
	float a = atan(ray.y,ray.x);
	float beam = max(0.,cos(a*22.+sin(a*9.+time*.22)*1.8));
	c += vec3(.14,.099,.034)*pow(beam,6.)*smoothstep(70.,120.,d)*(1.-smoothstep(125.,335.,d));
	c += vec3(.085,.062,.025)*(.5+.5*sin(time*1.4))*(1.-smoothstep(70.,195.,d));
	c += vec3(.3,.22,.11)*depth*max(0.,ripple)*smoothstep(.42,.82,c.r);
	// Keep the sunset bright at the citadel and deepen the sky behind the title.
	float shade = 1.-smoothstep(250.,540.,at.x);
	c = mix(c,vec3(.014,.04,.10),reveal*shade*(.5+.25*smoothstep(0.,125.,at.y)));
	COLOR = vec4(c,1.);
}
