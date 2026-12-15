shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
#include "res://art/skylight.gdshaderinc"
uniform float dungeon = 0.0;
uniform float phase;
uniform bool full_detail = true;
uniform sampler2D actor_sheet : filter_nearest, repeat_disable;
uniform vec2 actor_at;
uniform vec3 wade;
uniform vec2 actor_pivot;
uniform vec3 footprints[3];
uniform int print_count = 0;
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
	vec3 sun_path = vec3(0.);
	// Alpha stores the depth of the river bed. Sample refracted strata beneath
	// the surface, then add narrow ridges of reflected sky and shoreline foam.
	if (surface.a < .99) {
		// Moving patterns travel with the channel in plan space. The
		// shorter cross ripples stay horizontal in the reflected image.
		vec2 river = plan(point);
		vec2 q = floor(point) * vec2(1.,2.15);
		float t = phase * (city ? 1.08 : (meadow ? 1.85 : mix(1.58,1.08,dungeon)));
		float depth = clamp(1.14-surface.a,0.,1.);
		float current = river.y-t*15.;
		float surge = sin(current*.047+river.x*.014);
		float swell = surge+.57*cos(q.y*.105-t*.84);
		float eddy = sin(q.y*.19 + sin(q.x*.04+t)*1.62 + swell + t*1.35);
		float broken = sin(q.x*.183 + q.y*.237 - t) + .47*cos(q.x*.4+t);

		// Each planted boot excites a short packet of concentric waves.
		// Advect the departing ripples downstream even when motion stops.
		vec2 displacement = vec2(0.);
		float wake = 0.;
		for (int i=0; i<print_count; i++) {
			vec3 toe = footprints[i];
			vec2 delta = (point-toe.xy-vec2(11.,10.)*toe.z)*vec2(1.,1.95);
			float r = length(delta);
			float gap = r-6.-67.*toe.z;
			float fade = (1.-smoothstep(.15,.56,toe.z))*(1.-smoothstep(2.,21.,abs(gap)));
			float peak = fade*sin(gap*.54+eddy*.41);
			displacement += delta/max(r,1.)*peak*4.;
			wake += max(0.,peak);
		}
		// Split the current at the shins, opening two trailing arms.
		// Keep the crest and its refraction inside the water mask.
		vec2 bow = (point-actor_at)*vec2(1.,1.95);
		if (wade.z>0. && abs(bow.x)<92. && abs(bow.y)<92.) {
			float speed = length(wade.xy);
			vec2 heading = normalize(wade.xy*vec2(1.,1.95)+vec2(.0001,.0001));
			float aft = max(0.,-dot(bow,heading));
			float side = abs(dot(bow,vec2(-heading.y,heading.x)));
			float radius = 15.+wade.z*.23;
			float line = length(bow)-radius;
			float arm = side-radius-.42*aft;
			float gap = mix(line,arm,smoothstep(0.,16.,aft)*smoothstep(.05,.45,speed));
			float patch = .71+.21*sin(q.x*.38+q.y*.22)+speed*.23*eddy;
			float ridge = gap+1.5*patch+speed*swell;
			float curl = (1.-smoothstep(1.,4.6,abs(ridge)))*patch;
			curl += .45*(1.-smoothstep(.5,3.,abs(ridge-7.)))*speed;
			float mask = smoothstep(0.,10.,wade.z)*(1.-smoothstep(15.,87.,aft));
			wake += curl*mask*(.46+speed);
			displacement += bow/max(length(bow),1.)*curl*mask*3.;
		}
		// Light mode keeps surface motion, shoreline, wakes and shadows.
		// Skip the second texture read and the submerged light patterns.
		float focus = smoothstep(.16,.88,surface.a);
		float caustic = 0.;
		float shine = 0.;
		if (full_detail) {
			vec2 bend = vec2(swell*1.95-eddy,eddy*1.52)*(1.+.21*depth)+displacement;
			// The displacement is continuous but each sample retains a
			// painted pixel core. The combined offset fits the 12px gutter.
			vec2 drift = clamp(offset+bend,vec2(-10.),vec2(10.));
			vec4 floor_tex = texture(TEXTURE,uv+drift*TEXTURE_PIXEL_SIZE);
			if (floor_tex.a<.99) c = floor_tex.rgb;
			// Two refracted families of wavefronts fold into patches of
			// light over submerged stones, fading out in deep water.
			float bands = sin(river.x*.094+swell+t*.7) + .77*cos(current*.116+eddy*.24+surge);
			caustic = 1.-smoothstep(.015,.23,abs(bands));
			float ridge = abs(sin(q.x*.046 + swell + t*.6) + .73*cos(q.y*.076+t+eddy*.12));
			shine = 1.-smoothstep(.02,.14,ridge);
		}
		float crestline = smoothstep(1.34,1.98,eddy+swell*.68+broken*.44);
		// Thin scallops travel up and down the shallow edge. Keep
		// patches of pale gravel visible through the foam at fords.
		float shore = smoothstep(.82,.96,surface.a+.034*swell);
		float foam = shore*(.08+.31*smoothstep(.22,1.18,eddy+.49*broken+surge*.53));
		vec3 water_light = mix(vec3(.44,.94,.96),vec3(.49,.65,1.),dungeon);
		c *= 1.+(.05*surge-.04*eddy)*focus;
		c += water_light*(foam+caustic*focus*(.095+.14*shine)+.075*shine+.21*crestline);
		// Sky glints ride broad bands instead of blinking at random.
		float sheen = smoothstep(.22,.96,sin(q.x*.013-q.y*.003+t*.26)+.27*surge);
		float sparkle = smoothstep(1.1,1.85,broken+.62*eddy);
		reflected += mix(vec3(1.,.94,.72),vec3(.64,.83,1.),dungeon)*sheen*
			(.21*shine*crestline+sparkle*(.12+.40*shine+.23*crestline));
		if (city) {
			// A sheltered canal, with dark green depths. The afternoon
			// reflection stretches toward the camera, broken horizontally
			// by the same ripples refracting the cobbles beneath.
			c = c*vec3(.87,1.06,.93)+vec3(.003,.051,.035)*depth;
			float line = q.x+eddy*8.+swell*6.+displacement.x*2.;
			float path = smoothstep(.47,1.,sin(line*.012+q.y*.0019+.12*surge));
			float ripples = smoothstep(.39,1.24,eddy+.39*broken+.22*swell);
			float gold = path*(.065+.18*ripples+.62*ripples*shine+.32*crestline);
			sun_path = vec3(1.,.693,.301)*gold;
		}
		reflected += water_light*min(wake,1.)*.48;
		// Read the actual rendered pose around the boots. Horizontal
		// bands shear with the current and ring waves break the outline.
		vec2 below = point-actor_at;
		if (abs(below.x)<104. && below.y>0. && below.y<84.) {
			float distortion = 1.1+below.y*.087;
			vec2 sample_at = actor_pivot+vec2(below.x,-below.y*1.68-wade.z);
			sample_at += distortion*vec2(eddy+swell*.46,surge+.4*broken)+displacement;
			vec4 pose = texelFetch(actor_sheet,ivec2(floor(sample_at)),0);
			float damping = 1.-smoothstep(24.,84.,below.y);
			float presence = pose.a*damping*(.46+.085*eddy)*(1.-min(1.,wake));
			vec3 ink = mix(vec3(.022,.082,.14),water_light*.8,pose.g*pose.g);
			c = mix(c,ink,presence);
		}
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
			vec2 local = river-span.xy;
			if (local.y< -215. || local.y>332. || local.x< -198. || local.x>span.z+64.) continue;
			float pitch = span.z/span.w;
			float opening = smoothstep(-16.,20.,min(local.x,span.z-local.x));
			float vault = 1.-smoothstep(83.,164.,abs(local.y-8.)+eddy*2.);
			shelter = max(shelter,opening*vault);
			// Project each pixel vertically onto the bridge's front
			// edge, then mirror the cut arch from its spring line.
			vec2 down = to_plan.zw;
			float drop = (local.y-72.)/down.y;
			float axis = local.x-down.x*drop;
			if (axis< -43. || axis>span.z+43. || drop<88.) continue;
			vec2 ripple = vec2(eddy*5.+swell*4.,swell*4.+broken*1.7);
			float u = axis+ripple.x;
			float h = drop-115.+ripple.y;
			float pier = abs(u-clamp(round(u/pitch),0.,span.w)*pitch);
			float arch_x = clamp((pitch*.5-pier)/(pitch*.5-17.),0.,1.);
			float rim = 22.+51.*sqrt(1.-arch_x*arch_x);
			float thickness = mix(5.,15.,smoothstep(0.,85.,h));
			float reflected_stone = smoothstep(rim-thickness,rim+thickness,h);
			float stem = 1.-smoothstep(10.,17.,pier);
			float envelope = smoothstep(-16.,5.,h)*(1.-smoothstep(37.,107.,h));
			envelope *= smoothstep(-36.,-11.,min(axis,span.z-axis));
			float masonry = max(reflected_stone,stem)*envelope;
			shelter = max(shelter,masonry*(.66+.21*eddy));
			reflected += water_light*envelope*(1.-smoothstep(0.,8.,abs(h-rim)))*(.08+.06*eddy);
			// The bow wave splits around the foot of the pier, leaving
			// short streaks of aerated water in its lee.
			float radius = length(vec2(pier,(drop-115.)*2.35));
			float rim_wave = smoothstep(.56,1.,sin(radius*.51-t*3.1+swell));
			float froth = (1.-smoothstep(15.,35.,radius))*rim_wave*smoothstep(-.4,.74,broken);
			reflected += water_light*froth*.65;
			float bank = min(abs(u-7.),abs(u-span.z+7.));
			float flame = pool(vec2(bank*2.62,h-43.),80.)*smoothstep(-25.,-5.,h);
			float fleck = smoothstep(.22,1.42,eddy+broken*.64+crestline);
			if (!meadow) reflected += vec3(1.,.51,.12)*flame*flame*(.12+.85*fleck);
		}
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
		// The threshold runs east. Light fans south down the steps,
		// broken by the raised edges of the individual courses.
		vec2 q = plan(point)-plan(gate.xy);
		float y = max(q.y,0.);
		float side = abs(q.x)/(61.+y*.30);
		float light = (1.-smoothstep(.76,1.26,side))*smoothstep(-15.,0.,q.y)*exp(-y*.017);
		float flow = .74+.12*sin(phase*1.7+q.x*.133-q.y*.044);
		float edges = .62+.52*smoothstep(.22,.74,dot(c,vec3(.3,.55,.15)));
		c += threshold_hue*light*flow*edges;
	}
	float flash = pool(p-flare_at,177.);
	c += flare_color*flash*flash*.29*pulse;
	// Keep the mortar dark and catch the light on raised stone pixels.
	vec3 spill = radiance(point,0.,vec2(0.)) + wave_color*crest;
	// Retain the pigment of each tile. Raised edges catch a stronger
	// specular stroke, while the same light scatters over water.
	float ridge = min(.22,abs(dFdx(stone))+abs(dFdy(stone)));
	float catch_light = (.13+.48*stone+ridge+.14*surface.a*stone);
	c += spill*catch_light/(1.+spill*.32) - c*(vec3(1.)-min(spill,vec3(1.)))*.19*max(spill.r,max(spill.g,spill.b));
	c *= mix(vec3(1.),vec3(.19,.35,.48),shelter);
	c += reflected+sun_path*(1.-shelter);
	c *= 1.06-.66*dot(SCREEN_UV-.5,SCREEN_UV-.5);
	COLOR=vec4(c,1.);
}
