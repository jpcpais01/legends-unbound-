shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
uniform float dungeon = 0.0;
uniform float phase;
uniform vec2 flare_at;
uniform float pulse;
uniform vec3 flare_color;

float pool(vec2 p,float r) {
	vec2 q = p/r;
	return max(0.,1.-dot(q,q));
}
// Project the expanding crest onto the floor. Offsets snap to whole texels.
uniform vec4 wave;
uniform vec3 wave_color;
uniform vec2 ground_at;
uniform vec2 ground_scale;
void fragment() {
	vec2 uv = UV;
	vec2 p = (uv - .5) * vec2(1320.,540.);
	vec2 point = ground_at + p*ground_scale;
	vec2 offset = vec2(0.);
	float crest = 0.;
	if (wave.w > 0.) {
		vec2 delta = floor(point - wave.xy)*vec2(1.,1.754);
		float r = length(delta);
		float gap = r - wave.z;
		float fringe = max(0.,1. - abs(gap)*.023);
		float caustic = sin(.21*r - phase*16. + sin(delta.x*.094 + phase*7.) + cos(delta.y*.18));
		crest = fringe*fringe*wave.w;
		offset = floor(delta/max(1.,r) * (crest*(3.+caustic*3.)) + .5);
		crest *= .73+.27*caustic;
	}
	vec3 c = texture(TEXTURE,uv+offset*TEXTURE_PIXEL_SIZE).rgb;
	float stone = dot(c,vec3(.28,.59,.13));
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
	c += flare_color*flash*flash*.29*pulse;
	// Keep the mortar dark and catch the light on raised stone pixels.
	vec3 spill = radiance(point,0.) + wave_color*crest;
	c += spill*(.14+.62*stone) - c*(vec3(1.)-min(spill,vec3(1.)))*.19*max(spill.r,max(spill.g,spill.b));
	c *= 1.035-.21*dot(uv-.5,uv-.5);
	COLOR=vec4(c,1.);
}
