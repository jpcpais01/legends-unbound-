shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
#include "res://art/skylight.gdshaderinc"
uniform float dungeon = 0.0;
uniform float phase;
uniform vec3 walker;
uniform vec3 gate;
uniform vec4 spans[5];
uniform int span_count;
uniform vec2 flare_at;
uniform float pulse;
uniform vec3 flare_color;

float pool(vec2 p,float r) {
	vec2 q = p/r;
	return max(0.,1.-dot(q,q));
}
// Project the expanding crest onto the floor. Offsets snap to whole texels.
uniform vec2 origin;
// Ground geometry is centered on the entire landscape. Region UVs
// address each strip independently, including its refraction gutter.
varying vec2 ground_pixel;
void vertex() {
	ground_pixel = (MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy-origin;
}
void fragment() {
	vec2 uv = UV;
	vec2 p = ground_pixel;
	vec2 point = p;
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
	// Reconstruct painted texel boundaries on the oblique plane.
	vec2 tc = uv/TEXTURE_PIXEL_SIZE;
	vec2 edge = clamp(fwidth(tc)*.43,vec2(.21),vec2(.5));
	uv = (floor(tc-.5)+.5+smoothstep(.5-edge,.5+edge,fract(tc-.5)))*TEXTURE_PIXEL_SIZE;
	vec4 surface = texture(TEXTURE,uv+offset*TEXTURE_PIXEL_SIZE);
	vec3 c = surface.rgb;
	vec3 reflected = vec3(0.);
	float shelter = 0.;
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
		// Barrel vaults exclude overhead light. At either mouth, small
		// wavelets catch the gold of the braziers against the dark stone.
		for (int i=0; i<span_count; i++) {
			vec4 span = spans[i];
			vec2 local = plan(point)-span.xy;
			if (local.y< -215. || local.y>283. || local.x< -132. || local.x>span.z+64.) continue;
			float pitch = span.z/span.w;
			// A pier rises vertically, so its foot is downstream of its
			// crown in both plan coordinates.
			vec2 foot = local - mat2(to_plan.xy,to_plan.zw)*vec2(0.,110.);
			float pier = abs(foot.x-clamp(round(foot.x/pitch),0.,span.w)*pitch);
			float opening = smoothstep(-16.,20.,min(local.x,span.z-local.x));
			float vault = 1.-smoothstep(83.,164.,abs(local.y-8.)+eddy*2.);
			float footing = 1.-smoothstep(8.,34.,length(vec2(pier,(foot.y-72.)*1.35)));
			shelter = max(shelter,max(opening*vault,footing*.81));
			float radius = length(vec2(pier,(foot.y-73.)*2.7));
			float rim = smoothstep(.67,1.,sin(radius*.62-t*3.1+swell));
			float froth = (1.-smoothstep(16.,32.,radius))*rim*smoothstep(-.4,.74,broken);
			reflected += vec3(.34,.74,.79)*froth*.61;
			float bank = min(abs(foot.x-7.),abs(foot.x-span.z+7.));
			float flame = pool(vec2((bank+eddy*7.+swell*4.)*2.3,foot.y-84.),92.);
			float fleck = smoothstep(.22,1.42,eddy+broken*.64+crestline);
			if (!meadow) reflected += vec3(1.,.51,.12)*flame*flame*(.12+.85*fleck);
		}
		float ripple = length((point-walker.xy)*vec2(1.,1.97));
		float wake = max(0.,1.-ripple/69.)*smoothstep(.44,.97,sin(ripple*.37-t*6.+eddy*.64))*walker.z;
		c += vec3(.51,.89,1.)*(shore*(.26+.16*eddy)+shine*surface.a+crestline*.32+wake*.67);
	}
	if (meadow && surface.a>.99) {
		// Traveling silver-gold fronts pick up the tips of the grain.
		float wavefront = sin(point.x*.014-point.y*.026-phase*2.35);
		float grain = smoothstep(.10,.32,c.g-c.b);
		c *= 1.+grain*(.081*wavefront+.048*sin(point.x*.018+point.y*.04+phase*4.3));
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
	c *= mix(vec3(1.),vec3(.19,.35,.48),shelter);
	c += reflected;
	c *= 1.06-.66*dot(SCREEN_UV-.5,SCREEN_UV-.5);
	COLOR=vec4(c,1.);
}
