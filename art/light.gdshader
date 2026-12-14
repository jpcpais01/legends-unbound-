shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
uniform float dungeon = 0.0;
uniform float phase;
uniform vec3 walker;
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
	vec2 p = (uv - .5) / TEXTURE_PIXEL_SIZE;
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
	vec4 surface = texture(TEXTURE,uv+offset*TEXTURE_PIXEL_SIZE);
	vec3 c = surface.rgb;
	// Alpha stores the depth of the river bed. Sample refracted strata beneath
	// the surface, then add narrow ridges of reflected sky and shoreline foam.
	if (surface.a < .99) {
		vec2 q = floor(point) * vec2(1.,2.15);
		float t = phase * 1.65;
		float swell = sin(q.x*.026 + q.y*.055 + t) + .57*cos(q.y*.12-t*.71);
		float eddy = sin(q.y*.22 + sin(q.x*.046+t)*1.62 + swell + t*1.35);
		vec2 bend = floor(vec2(swell*3.,eddy*1.74)+.5);
		vec4 floor_tex = texture(TEXTURE,uv+(offset+bend)*TEXTURE_PIXEL_SIZE);
		if (floor_tex.a<.99) c = floor_tex.rgb;
		float ridge = abs(sin(q.x*.063 + swell + t*.6) + .73*cos(q.y*.076 + t + eddy*.12));
		float shine = step(.09,ridge) * .035 + (1.-smoothstep(.02,.14,ridge))*.24;
		float broken = sin(q.x*.183 + q.y*.237 - t) + .47*cos(q.x*.4+t);
		float crestline = smoothstep(1.39,1.9,eddy+swell*.68+broken*.44);
		float shore = smoothstep(.83,.97,surface.a+.034*swell);
		float ripple = length((point-walker.xy)*vec2(1.,1.97));
		float wake = max(0.,1.-ripple/69.)*smoothstep(.44,.97,sin(ripple*.37-t*6.+eddy*.64))*walker.z;
		c += vec3(.51,.89,1.)*(shore*(.35+.19*eddy)+shine*surface.a+crestline*.46+wake*.67);
	}
	float stone = dot(c,vec3(.28,.59,.13));
	float x = p.x-.54*p.y+135.;
	float gust = sin(phase*.56+x*.012);
	float swath = smoothstep(-.4,.93,sin(x*.023+gust*.51)+.38*sin(x*.047-phase*.17));
	float glints = smoothstep(.57,1.1,sin(x*.09+gust)+.31*cos(x*.21));
	float rays = (.062*glints+.128*swath)*.73;
	vec3 sun = mix(vec3(1.,.81,.49),vec3(.36,.61,1.),dungeon);
	c *= .89+.16*swath;
	c += sun*(rays+.012);
	float flash = pool(p-flare_at,177.);
	c += flare_color*flash*flash*.29*pulse;
	// Keep the mortar dark and catch the light on raised stone pixels.
	vec3 spill = radiance(point,0.) + wave_color*crest;
	c += spill*(.14+.62*stone) - c*(vec3(1.)-min(spill,vec3(1.)))*.19*max(spill.r,max(spill.g,spill.b));
	c *= 1.04-.33*dot(SCREEN_UV-.5,SCREEN_UV-.5);
	COLOR=vec4(c,1.);
}
