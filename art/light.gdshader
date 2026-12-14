shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
#include "res://art/skylight.gdshaderinc"
uniform float dungeon = 0.0;
uniform float phase;
uniform vec3 walker;
uniform vec3 gate;
uniform vec2 flare_at;
uniform float pulse;
uniform vec3 flare_color;

float pool(vec2 p,float r) {
	vec2 q = p/r;
	return max(0.,1.-dot(q,q));
}
// Project the expanding crest onto the floor. Offsets snap to whole texels.
uniform vec2 ground_at;
uniform vec2 ground_scale;
// Ground geometry is centered on the entire landscape. Region UVs
// address each strip independently, including its refraction gutter.
varying vec2 ground_pixel;
void vertex() {
	ground_pixel = VERTEX;
}
void fragment() {
	vec2 uv = UV;
	vec2 p = ground_pixel;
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
	vec3 reflected = vec3(0.);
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
		float shine = (1.-smoothstep(.02,.14,ridge))*.16;
		float broken = sin(q.x*.183 + q.y*.237 - t) + .47*cos(q.x*.4+t);
		float crestline = smoothstep(1.39,1.9,eddy+swell*.68+broken*.44);
		float shore = smoothstep(.83,.97,surface.a+.034*swell);
		// Mirror each source beneath its anchor. Short horizontal streaks
		// break at the same ripples that displace the river bed.
		for (int i=0; i<lamp_count; i++) {
			vec2 delta = point-lamps[i].xy;
			delta.y -= lamps[i].w;
			delta.x += eddy*9.+swell*4.;
			float mask = pool(delta*vec2(2.25,1.),62.+lamps[i].w*.54);
			float glint = smoothstep(.48,1.42,eddy+broken*.4+crestline);
			reflected += hues[i].rgb*hues[i].w*mask*mask*(.13+glint*1.35);
		}
		float ripple = length((point-walker.xy)*vec2(1.,1.97));
		float wake = max(0.,1.-ripple/69.)*smoothstep(.44,.97,sin(ripple*.37-t*6.+eddy*.64))*walker.z;
		c += vec3(.51,.89,1.)*(shore*(.26+.16*eddy)+shine*surface.a+crestline*.32+wake*.67);
	}
	float stone = dot(c,vec3(.28,.59,.13));
	c = skylight(c,point,phase,dungeon);
	if (gate.z>0.) {
		vec2 q = (point-gate.xy)*vec2(1.,1.42);
		float light = pool(q,155.);
		float flow = .85+.15*sin(phase*3.+q.y*.08);
		c += mix(vec3(.12,.58,.84),vec3(.46,.29,.88),dungeon)*light*light*flow;
	}
	float flash = pool(p-flare_at,177.);
	c += flare_color*flash*flash*.29*pulse;
	// Keep the mortar dark and catch the light on raised stone pixels.
	vec3 spill = radiance(point,0.,vec2(0.)) + wave_color*crest;
	c += spill*(.14+.62*stone) - c*(vec3(1.)-min(spill,vec3(1.)))*.19*max(spill.r,max(spill.g,spill.b));
	c += reflected;
	c *= 1.06-.66*dot(SCREEN_UV-.5,SCREEN_UV-.5);
	COLOR=vec4(c,1.);
}
