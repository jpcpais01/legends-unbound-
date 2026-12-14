shader_type canvas_item;
uniform float dungeon = 0.0;
uniform float phase;
uniform vec2 flare_at;
uniform float pulse;
uniform vec3 flare_color;

float pool(vec2 p,float r) {
	vec2 q = p/r;
	return max(0.,1.-dot(q,q));
}
void fragment() {
	vec2 uv = UV;
	vec3 c = texture(TEXTURE,uv).rgb;
	vec2 p = (uv - .5) * vec2(1320.,540.);
	float x = p.x-.54*p.y+135.;
	float gust = sin(phase*.56+x*.012);
	float swath = smoothstep(-.4,.93,sin(x*.023+gust*.51)+.38*sin(x*.047-phase*.17));
	float glints = smoothstep(.57,1.1,sin(x*.09+gust)+.31*cos(x*.21));
	float rays = (.062*glints+.128*swath)*(1.-uv.y);
	float window = pool(p+vec2(0.,214.),170.);
	vec3 sun = mix(vec3(1.,.81,.49),vec3(.36,.61,1.),dungeon);
	// Sunlit dust, cold light in the vault, and shifting pools around the six fires.
	c *= 1.-(.105-.046*dungeon)*(1.-swath);
	c += sun*(rays+.23*window*window+.032);
	vec2 mirrored = vec2(abs(p.x),p.y);
	float fire = pool(mirrored-vec2(310.,-154.),82.) + pool(mirrored-vec2(576.,45.),90.)
		+ pool(mirrored-vec2(220.,153.),93.);
	float flicker = .82+.11*sin(phase*11.+p.x*.016)+.07*sin(phase*19.+p.y*.037);
	c += vec3(1.,.435,.092)*fire*fire*.27*flicker;
	float flash = pool(p-flare_at,177.);
	c += flare_color*flash*flash*.54*pulse;
	c *= 1.035-.21*dot(uv-.5,uv-.5);
	COLOR=vec4(c,1.);
}
