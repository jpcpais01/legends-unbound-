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
		float inner = max(0.,wave.z-44.);
		float outer = wave.z+44.;
		float dist_sq = dot(delta,delta);
		if (dist_sq>=inner*inner && dist_sq<=outer*outer) {
			float r = length(delta);
			float gap = r - wave.z;
			float fringe = max(0.,1. - abs(gap)*.023);
			float caustic = sin(.21*r - phase*16. + sin(delta.x*.094 + phase*7.) + cos(delta.y*.18));
			crest = fringe*fringe*wave.w;
			offset = floor(delta/max(1.,r) * (crest*(3.+caustic*3.)) + .5);
			crest *= .73+.27*caustic;
		}
	}
	// Reconstruct painted texel boundaries on the oblique plane.
	vec2 tc = uv/TEXTURE_PIXEL_SIZE;
	vec2 edge = clamp(fwidth(tc)*.43,vec2(.21),vec2(.5));
	uv = (floor(tc-.5)+.5+smoothstep(.5-edge,.5+edge,fract(tc-.5)))*TEXTURE_PIXEL_SIZE;
	vec4 surface = texture(TEXTURE,uv+offset*TEXTURE_PIXEL_SIZE);
	vec3 c = surface.rgb;
	vec3 reflected = vec3(0.);
	float shelter = 0.;
	float pier_shadow = 0.;
	vec3 sky_map = sky_sample(point,phase);
	vec2 sky = vec2(sky_map.r+.18*sky_map.g,sky_map.g*.065);
	vec2 field = texture(light_field,(plan(point)-map_origin)/map_span).rb;
	vec3 fixtures_here = fixture_light(point,0.,vec2(0.));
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
			float extent = 27.+67.*toe.z;
			if (toe.z>=.56 || dot(delta,delta)>extent*extent) continue;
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
		float foam = shore*(.046+.17*smoothstep(.22,1.18,eddy+.49*broken+surge*.53));
		vec3 water_light = mix(vec3(.44,.94,.96),vec3(.49,.65,1.),dungeon);
		// Block the directional glints as well as the river bed.
		float open_sky = (1.-field.x)*clamp(sky.x*1.25,0.,1.);
		c *= 1.+(.05*surge-.04*eddy)*focus;
		c += water_light*(foam+open_sky*(caustic*focus*(.087+.11*shine)+.061*shine));
		if (city) c = c*vec3(.87,1.06,.93)+vec3(.003,.051,.035)*depth;
		// Long facets reflect the blue sky. A much smaller group faces
		// the sun or moon at the right angle to catch its bright core.
		float sheen = smoothstep(-.4,.91,sin(q.x*.013-q.y*.003+t*.26)+.33*surge);
		float sparkle = smoothstep(1.13,1.96,broken+.62*eddy);
		float facets = smoothstep(.49,1.34,eddy+.42*broken+.28*swell);
		float glint = sheen*(sparkle*(.12+.27*shine)+facets*(.12+.34*crestline));
		vec3 cool = mix(vec3(.25,.57,.83),vec3(.27,.44,.84),dungeon);
		reflected += cool*(.021+.075*facets+.084*crestline)*(.39+.61*depth)*(.4+.6*open_sky);
		reflected += sky_key(dungeon)*open_sky*glint*(city ? 1.14 : .81);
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
		// Break both reflected spells and stationary lights on the same
		// horizontal ripples. The brightest slivers turn towards the eye.
		vec2 mirror = point+vec2(eddy*8.+swell*5.,swell*4.+broken*2.)+displacement;
		float fleck = smoothstep(.50,1.43,eddy+broken*.4+crestline);
		for (int i=0; i<lamp_count; i++) {
			vec2 delta = mirror-lamps[i].xy;
			delta.y -= lamps[i].w;
			float mask = pool(delta*vec2(2.25,1.),62.+lamps[i].w*.54);
			reflected += hues[i].rgb*hues[i].w*mask*mask*(.11+fleck*.88);
		}
		if (full_detail) {
			// A light above a quay can be two bank heights farther down
			// the image than one at the water's edge. Let scattered
			// highlights trail below the reflected flame through this range.
			for (int i=0; i<fixture_count; i++) {
				vec2 delta = mirror-fixtures[i].xy;
				if (abs(delta.x)>48. || delta.y<0.) continue;
				float drop = delta.y-fixtures[i].w;
				float width = 17.+.08*clamp(drop,0.,240.);
				float mask = 1.-smoothstep(.0,width,abs(delta.x));
				mask *= smoothstep(-70.,0.,drop)*(1.-smoothstep(122.,330.,drop));
				reflected += tints[i].rgb*tints[i].w*mask*(.075+fleck*(.53+.68*shine));
			}
		}
		// Barrel vaults exclude overhead light and darken the reflections.
		for (int i=0; i<span_count; i++) {
			vec4 span = spans[i];
			vec2 local = river-span.xy;
			if (local.y< -215. || local.y>332. || local.x< -198. || local.x>span.z+64.) continue;
			float pitch = span.z/span.w;
			float opening = smoothstep(-16.,20.,min(local.x,span.z-local.x));
			float vault = 1.-smoothstep(102.,182.,abs(local.y-8.)+eddy*2.);
			shelter = max(shelter,opening*vault);
			// Intersect the eye ray with the front plane of the arches.
			vec2 down = to_plan.zw;
			float drop = (local.y-72.)/down.y;
			float axis = local.x-down.x*drop;
			if (axis< -43. || axis>span.z+43. || drop<32.) continue;
			// Each cutwater projects five units past the face and rests
			// 115 below the road. Cast its shadow west along the return.
			float foot = drop-115.-5./down.y;
			float toe_x = axis+5.*down.x/down.y;
			float distance_x = toe_x-clamp(round(toe_x/pitch),0.,span.w)*pitch;
			vec2 toe = vec2(distance_x,foot);
			vec2 heel = vec2(-19.,-29.);
			vec2 side = toe-heel*clamp(dot(toe,heel)/dot(heel,heel),0.,1.);
			float r = length(side*vec2(.91,1.56));
			float contact = 1.-smoothstep(14.,42.,r+eddy*1.7);
			pier_shadow = max(pier_shadow,contact);
			// The reflection is still at the mortar seam and breaks
			// into longer horizontal streaks farther down the current.
			float spread = smoothstep(-8.,89.,foot);
			float u = axis+(eddy*10.+swell*6.)*spread;
			float h = foot+(swell*6.+broken*3.)*spread;
			float pier = abs(u-clamp(round(u/pitch),0.,span.w)*pitch);
			float arch_x = clamp((pitch*.5-pier)/(pitch*.5-17.),0.,1.);
			float rim = 27.+51.*sqrt(1.-arch_x*arch_x);
			float thickness = mix(4.,15.,spread);
			float reflected_stone = smoothstep(rim-thickness,rim+thickness,h);
			float stem = 1.-smoothstep(10.,19.,pier);
			float envelope = smoothstep(-16.,4.,h)*(1.-smoothstep(46.,138.,h));
			envelope *= smoothstep(-36.,-11.,min(axis,span.z-axis));
			float masonry = max(reflected_stone,stem)*envelope;
			shelter = max(shelter,masonry*(.79+.14*eddy));
			c = mix(c,vec3(.057,.111,.16),.49*masonry);
			reflected += water_light*envelope*(1.-smoothstep(0.,8.,abs(h-rim)))*(.082+.057*eddy);
			// Leave just a few broken beads of foam beyond the shadow.
			float rim_wave = smoothstep(.60,1.,sin(r*.66-t*2.7+swell));
			float froth = (1.-smoothstep(26.,44.,r))*rim_wave*smoothstep(-.16,.85,broken);
			reflected += water_light*froth*.47;
		}
	}
	if (meadow && surface.a>.99) {
		// Traveling silver-gold fronts pick up the tips of the grain.
		float wavefront = sin(point.x*.014-point.y*.026-phase*2.35);
		float grain = smoothstep(.10,.32,c.g-c.b);
		c *= 1.+grain*(.081*wavefront+.048*sin(point.x*.018+point.y*.04+phase*4.3));
	}
	// The blue channel locates the baked fire pools. Only take back
	// excess amber. On the Strand this mask lights the actors alone.
	float amber = max(0.,c.r-c.b-.095);
	float wash = min(.57*amber,(city ? .12 : .43)*field.y);
	c -= min(c*.55,vec3(1.,.41,.069)*wash);
	float stone = dot(c,vec3(.28,.59,.13));
	c = sky_color(c,sky,dungeon);
	// Surface contact is in the paint. Projected shadows extend from
	// the same anchors onto dry stone, fords and open water.
	float shade = field.x*cast_weight(sky.x);
	c = mix(c,vec3(.035,.043,.095),shade);
	c += vec3(.006,.012,.021)*field.x*(1.-stone);
	c += vec3(.006,.060,.078)*sky_map.b*(.24+stone)*surface.a;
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
	// Polished edges pick up a little more lamplight than mortar.
	// Keep the diffuse pool low on water, where the mirror is dominant.
	float gain = surface.a<.99 ? .094 : .16+.42*stone+.69*ridge;
	c += fixtures_here*gain/(1.+.51*fixtures_here);
	// In the vault the floor is damp in the lows of each flagstone.
	// Use the very same offset courses as the stone painter. Mortar
	// interrupts the reflection and worn edges catch a silver thread.
	if (vault_night && surface.a>.99 && full_detail) {
		vec2 floor_at = floor(plan(point)-map_origin)-vec2(7.,6.);
		float row = floor(floor_at.y/29.);
		floor_at.x -= 27.*mod(row,2.);
		vec2 within = mod(floor_at,vec2(55.,29.));
		vec2 face = min(within,vec2(55.,29.)-within);
		float joint = min(face.x,face.y);
		float wet = smoothstep(1.,4.,joint)*smoothstep(.115,.23,stone);
		vec2 q = floor(point);
		float rock = sin(q.x*.033+q.y*.008)+sin(.057*q.y-.009*q.x);
		float ripple = sin(q.y*.86+.48*rock+q.x*.024)+.37*sin(q.x*.16+q.y*1.26);
		float pattern = rock+.26*ripple;
		float pool_mask = smoothstep(.57,1.14,pattern);
		float moon = sky.x*(1.-field.x);
		float streak = smoothstep(.71,1.41,ripple);
		vec3 light = vec3(.24,.59,.97)*moon + fixtures_here*1.6 + spill*.63;
		c += wet*pool_mask*(light*(.095+streak*.245)-c*.093);
		c += wet*(1.-smoothstep(0.,.11,abs(pattern-.84)))*light*.11;
	}
	vec3 high = max(c-.82,vec3(0.));
	c = min(c,vec3(.82))+high/(1.+high*3.);
	c *= mix(vec3(1.),vec3(.24,.39,.51),shelter);
	reflected *= 1.-.86*shelter;
	c += reflected/(1.+1.14*reflected);
	c = mix(c,vec3(.024,.068,.108),.76*pier_shadow);
	c *= 1.06-.66*dot(SCREEN_UV-.5,SCREEN_UV-.5);
	COLOR=vec4(c,1.);
}
