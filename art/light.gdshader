shader_type canvas_item;
uniform float dungeon = 0.0;
void fragment() {
	vec2 uv = UV;
	float pool = step(uv.x,0.07) + step(.92,uv.y);
	uv.x += (1.0-dungeon)*min(1.0,pool)*sin(uv.y*300.0 + TIME*3.0)*0.0014;
	vec3 c = texture(TEXTURE,uv).rgb;
	vec2 p = UV - 0.5;
	float ray = sin((uv.x+uv.y*.42)*31.0+sin(TIME*.5)*.8);
	float beam = smoothstep(.44,1.,ray)*(.5+.5*sin(uv.x*33.+uv.y*14.+TIME))*(1.-uv.y);
	c += mix(vec3(.12,.094,.035),vec3(.06,.03,.13),dungeon)*beam;
	c *= 1.05 - dot(p,p)*.82;
	c += dungeon*vec3(.08,.02,.15)*(.5+.5*sin(TIME*2.7))*smoothstep(.42,.65,c.b);
	COLOR=vec4(c,1.);
}
