shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
#include "res://art/skylight.gdshaderinc"
uniform sampler2D grove_sheet : source_color, filter_linear, repeat_disable;
uniform sampler2D livery : source_color, filter_nearest, repeat_disable;
uniform sampler2D relief_sheet : source_color, filter_linear, repeat_disable;
uniform vec2 eye;
uniform vec2 south;
varying vec3 relief;
uniform vec2 origin;
uniform vec2 hero_at;
uniform float time_of_day;
varying vec2 local;
uniform float dungeon = 0.0;
uniform float pulse = 0.0;
uniform vec2 flare_at;
uniform vec3 flare_color;
varying vec4 tint;
varying vec2 world;

// The same silhouettes used to shade the path, stored at quarter scale.
// Red is coverage, green is premultiplied blocker height, blue is brazier spill.
uniform sampler2D light_field : filter_linear, repeat_disable;
uniform vec2 map_origin;
uniform vec2 map_span;
varying float pivot_y;

vec2 environment_at(vec2 point, float height) {
	// Intersect the ray through the raised pixel with the floor. A short
	// obstruction below the receiving surface cannot shade that surface.
	vec2 floor_point = point + height * vec2(.38,1.38);
	vec2 mask = texture(light_field,(plan(floor_point)-map_origin)/map_span).rg;
	float blocker = mask.g*382.5/max(.01,mask.r);
	float shade = mask.r*smoothstep(-8.,12.,blocker-height);
	float fire = texture(light_field,(plan(point+vec2(0.,height))-map_origin)/map_span).b;
	return vec2(1.-.94*shade,fire);
}

vec3 shade_actor(vec3 base, vec2 finish, vec2 normal, float height) {
	vec2 sky = sky_field(world,time_of_day);
	vec2 env = environment_at(world,height);
	float direct = sky.x*env.x;
	float glint = smoothstep(.60,1.05,direct);
	vec3 key = sky_key(dungeon);
	vec3 ambient = mix(vec3(.58,.68,.86),vec3(.46,.57,.84),dungeon);
	if (city) ambient = vec3(.633,.728,.895);
	float lit_edge = max(0.,-dot(normal,vec2(.55,.83)));
	float bounce = max(0.,normal.x*.68-normal.y*.34);
	float polish = finish.r;
	float face = finish.g;
	// Painted facets carry the relief even on the interior of a breastplate.
	// Open edges get warm rim light on the upper left and cool reflected sky.
	float facing = .58+.58*face+.29*lit_edge;
	float reflection = polish*smoothstep(.28,.86,face);
	vec3 col = base*(ambient+key*direct*facing);
	if (city) col += vec3(.013,.079,.084)*max(0.,normal.y)*(.24+polish);
	col += vec3(.057,.12,.20)*bounce*(.48+polish);
	col += key*(direct*lit_edge*(.23+.46*polish) + reflection*(.13*direct+.43*glint));
	// The narrow, bright filaments also scatter across the dark inlay.
	col += key*sky.y*env.x*(.81+.57*face+.46*glint);
	col += key*glint*(.045+.08*polish)*smoothstep(.0,.48,face);
	if (env.y>.002) {
		// Follow the local gradient of the baked pool, so the warm rim
		// changes sides when a character walks past a brazier.
		vec2 fire_uv = (plan(world+vec2(0.,height))-map_origin)/map_span;
		vec2 step_uv = vec2(10.)/map_span;
		vec2 slope = vec2(texture(light_field,fire_uv+to_plan.xy*step_uv).b,
			texture(light_field,fire_uv+to_plan.zw*step_uv).b)-env.y;
		float fire_edge = max(0.,dot(normal,slope)*inversesqrt(.0005+dot(slope,slope)));
		float fire = env.y*(.95+.05*sin(time_of_day*6.));
		col += vec3(1.,.41,.10)*fire*(.29+.68*face+.93*fire_edge);
	}
	// Local light stays visible under tree cover, including on the dark rim.
	float flare = max(0.,1.-length(world-flare_at)*.006)*pulse;
	// A polished facet responds with a narrow specular lobe to passing
	// projectiles. Cloth absorbs more of the spill and holds its dye.
	vec3 local_light = radiance(world,1.,normal);
	vec3 emission = flare_color*flare*.84 + local_light*(.56+.22*face);
	col += min(vec3(.30),local_light*local_light*reflection*.15);
	col += emission*(.23+dot(base,vec3(.27,.58,.15)));
	// Compress bright facets without flattening the dark engraved seams.
	vec3 excess = max(col-.78,vec3(0.));
	return min(col,vec3(.78)) + excess/(1.+excess*3.7);
}

void vertex() {
	relief = vec3(0.);
	// Ground anchors never move. Project perpendicular returns toward
	// the view center, with a gentler convergence along the vertical.
	if (abs(TEXTURE_PIXEL_SIZE.x-1./2176.)<.000001) {
		vec2 foot = MODEL_MATRIX[3].xy-origin;
		vec2 offset = (MODEL_MATRIX*vec4(VERTEX,0.,0.)).xy;
		float depth = COLOR.r*255.-128.;
		float attr = COLOR.b*255.;
		float kind = floor((attr+.1)/32.);
		float flex = (attr-32.*kind)/31.;
		vec2 angle = (foot+offset-eye)/vec2(1050.,2180.);
		angle = clamp(angle,vec2(-.76,-.22),vec2(.76,.22));
		float lift = max(-VERTEX.y,0.);
		float bias = min(lift,300.)*.067;
		// In the local (east,vertical) frame, reconstruct the full south
		// axis. All courses, including the bases, stay parallel to paving.
		if (MODEL_MATRIX[0].y < -.01) {
			float slope = MODEL_MATRIX[0].y/MODEL_MATRIX[0].x;
			angle = vec2(south.x,south.y-slope*south.x);
			bias = 0.;
		} else if (depth==0. && kind!=5.) {
			bias = 0.;
		}
		if (kind==3. || kind==5.) {
			float crown = smoothstep(56.,305.,lift);
			bias = 17.*crown;
			float gust = sin(time_of_day*1.52+foot.x*.026+VERTEX.y*.021);
			VERTEX.x += crown*gust*(kind==3. ? 2.4 : .84);
		}
		if (kind==4.) {
			float phase = time_of_day*3.5+foot.x*.021-flex*5.7;
			VERTEX.x += flex*(2.5+3.1*sin(phase)+1.55*sin(phase*1.71));
			depth += flex*(4.+4.*cos(phase));
			VERTEX.y -= flex*flex*(2.4+2.*sin(phase));
		}
		// The horizontal parallax of high objects adds a little lean.
		// Stone fronts keep their original texel spacing at the center.
		VERTEX += angle*depth + vec2(angle.x*bias,0.);
		relief = vec3(kind,angle.x,COLOR.g*255./160.);
	}
	pivot_y = MODEL_MATRIX[3].y - origin.y;
	tint = COLOR;
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - origin;
}

// Inside the arch, the gate opens onto a fissure of moving light.
vec4 passage(vec2 pos,float t) {
	vec2 p = floor(pos);
	float h = clamp((-p.y-165.)/81.,0.,1.);
	float edge = 59.*(1.-h*h)-abs(p.x);
	vec2 q = vec2(p.x,(p.y+113.)*.52);
	float r = length(q);
	float angle = atan(q.y,q.x+.01);
	// Spiral inwards through successive bright and dark strata. Only the
	// arch interior pays for the polar coordinates and the star field.
	float arm = angle*3.+r*.125+t*1.59;
	float flow = sin(arm)+.41*sin(2.*arm+r*.24-t*.81)+.21*cos(arm*5.+r*.65);
	float fold = r + flow*4.;
	float wisp = smoothstep(.3,1.52,flow);
	float thread = smoothstep(.875,1.,sin(fold*1.07+t*3.3))*wisp;
	float rim = exp(-max(0.,edge)*.21);
	float core = exp(-r*.075);
	float orbit = 1.-smoothstep(.15,1.75,abs(fold-29.));
	float spark = step(.993,fract(sin(dot(p,vec2(34.56,17.74)))*1329.))*(.5+.5*cos(r+t*3.));
	float depth = floor((.06+.44*wisp+.24*thread+.27*orbit+.37*rim)*13.)/13.;
	vec3 c = vec3(.015,.021,.078)+mix(vec3(.09,.62,.94),vec3(.39,.21,.97),dungeon)*depth;
	c += vec3(.56,1.,1.)*(core*1.85+orbit*.27+thread*.44+spark);
	c += vec3(.64,.83,1.)*smoothstep(.67,1.,core);
	return vec4(c,step(0.,edge)*smoothstep(0.,6.,-p.y));
}

// The 1200-wide live render stores palette coordinates and camera depth.
void fragment() {
	if (textureSize(TEXTURE,0).x == 1200) {
		vec4 code = texture(TEXTURE,UV);
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec4 left = texture(TEXTURE,UV-vec2(px.x,0.));
		vec4 right = texture(TEXTURE,UV+vec2(px.x,0.));
		vec4 above = texture(TEXTURE,UV-vec2(0.,px.y));
		vec4 below = texture(TEXTURE,UV+vec2(0.,px.y));
		vec4 neighbors = vec4(left.a,right.a,above.a,below.a);
		if (tint.r<.001) {
			if (code.a<.5) discard;
			vec3 env = texture(light_field,(plan(world)-map_origin)/map_span).rgb;
			float sun = sky_field(world,time_of_day).x*(1.-env.r);
			vec3 incident = radiance(world,0.,vec2(0.));
			float spill = max(incident.r,max(incident.g,incident.b))+env.b+pulse*max(0.,1.-length(world-flare_at)*.006);
			COLOR = vec4(.035,.043,.095,tint.a*(.26+1.54*sun+.8*min(1.,spill)));
		} else {
			bool ink = code.a<.5;
			if (ink && dot(neighbors,vec4(1.))<.5) discard;
			bool split = tint.a>.79 && tint.a<.91;
			float h = max(0.,pivot_y-world.y);
			if (split) {
				float z = ((code.b-.5)*384.-.5*h)*.4;
				float slice = ink ? 2. : step(-25.,z)+step(-9.,z)+step(9.,z)+step(25.,z);
				if (abs(tint.a-(.81+.02*slice))>.009) discard;
			}
			int ramp = clamp(int(code.r*10.+.5),0,8);
			int tone = clamp(int(code.g*7.+.5),0,6);
			vec3 base = ink ? vec3(.035,.035,.071) : texelFetch(livery,ivec2(tone,ramp),0).rgb;
			vec2 normal = vec2(neighbors.x-neighbors.y,neighbors.z-neighbors.w);
			// Depth runs toward the eye. Use centered differences only on
			// continuous surfaces to turn the local light around the helm,
			// metal, feathers, and sleeves without brightening deep seams.
			vec4 dz = vec4(left.b,right.b,above.b,below.b)-code.b;
			vec4 same_plate = neighbors*(1.-smoothstep(vec4(.012),vec4(.026),abs(dz)));
			dz *= same_plate;
			vec2 slope = vec2(dz.x-dz.y,dz.z-dz.w);
			normal += clamp(slope*31.,vec2(-.39),vec2(.39));
			// Single-pixel recesses along depth breaks define the layered
			// armor even where two adjacent plates use the same metal.
			float overlap = max(max(left.b,right.b),max(above.b,below.b))-code.b;
			float recess = step(.021,overlap);
			base = mix(base,vec3(.046,.044,.086),.81*recess);
			float polish = ramp<3 ? .79 : (ramp==3 ? .40 : .06);
			vec2 finish = ink ? vec2(0.) : vec2(polish,float(tone)/6.);
			vec3 col = tint.g<.001 ? base : shade_actor(base,finish,normal,h)*tint.rgb;
			if (tint.g>.001) {
				col *= 1.-.30*recess;
				col -= .25*max(col-.62,vec3(0.));
				if (ink) col *= .66;
			}
			COLOR = vec4(col,split ? 1. : tint.a);
		}
	}
	else if (textureSize(TEXTURE,0).x == 2176) {
		float kind = round(relief.x);
		// Only the inward-facing return is visible from a given side.
		if ((kind==1. && relief.y<=0.) || (kind==2. && relief.y>=0.)) discard;
		vec2 tc = UV/TEXTURE_PIXEL_SIZE;
		// Narrow reconstruction at pixel boundaries keeps carvings sharp
		// without flashing between adjacent texels on a fractional pan.
		vec2 edge = clamp(fwidth(tc)*.38,vec2(.13),vec2(.5));
		vec2 frac = smoothstep(.5-edge,.5+edge,fract(tc-.5));
		vec2 sample_at = (floor(tc-.5)+.5+frac)*TEXTURE_PIXEL_SIZE;
		if (kind==3.) {
			float wind = sin(world.x*.022 + world.y*.018 - time_of_day*3.);
			float flick = sin(world.x*.06+time_of_day*4.);
			sample_at += vec2(wind,flick)*TEXTURE_PIXEL_SIZE*.67;
		}
		vec4 stone = texture(relief_sheet,sample_at);
		if (stone.a<.02) discard;
		vec2 n = vec2(kind==1. ? -1. : (kind==2. ? 1. : 0.),0.);
		vec3 base = stone.rgb*relief.z;
		vec3 c = skylight(base,world,time_of_day,dungeon);
		vec3 lamps_here = radiance(world,1.,n)+flare_color*pulse*max(0.,1.-length(world-flare_at)*.006);
		c += lamps_here*(.17+.59*base);
		if (kind==3.) {
			float drift = sin(time_of_day*1.7+world.x*.046+world.y*.022);
			c *= 1.07+.085*drift;
		}
		if (kind==6.) c *= vec3(.48,.65,.82);
		if (kind==7.) {
			float torch = texture(light_field,(plan(world)-map_origin)/map_span).b;
			float glimmer = sin(world.x*.14+world.y*.36+time_of_day*2.);
			float tide = smoothstep(102.,161.,(local.y+.625*local.x)-36.);
			c *= 1.-.33*tide;
			c += base*vec3(.13,.41,.58)*tide*(.71+.36*glimmer);
			c += vec3(1.,.48,.13)*torch*(.38+.08*glimmer)*(.12+base);
		}
		if (tint.a<.99) stone.a *= mix(tint.a,1.,smoothstep(54.,128.,length((world-hero_at+vec2(0.,48.))*vec2(1.16,.83))));
		COLOR = vec4(c,stone.a);
	}
	else if (textureSize(TEXTURE,0).x == 2048) {
		// Aurelis. The baked facets remain crisp as the sun moves over
		// the tile roofs. Only bright gilding and amber panes catch a glint.
		vec4 stone = texture(TEXTURE,UV);
		if (stone.a<.02) discard;
		vec3 base = stone.rgb;
		vec3 c = skylight(base,world,time_of_day,dungeon);
		float amber = smoothstep(.18,.46,base.r-base.b)*smoothstep(.59,.91,base.r);
		float enamel = smoothstep(.27,.58,base.b-base.r)*smoothstep(.54,.91,base.b);
		float gleam = sin(world.x*.027-world.y*.019+time_of_day*.68);
		c += amber*vec3(1.,.71,.31)*(.08+.21*smoothstep(.86,1.,gleam));
		c += enamel*vec3(.21,.76,1.)*(.09+.18*smoothstep(.88,1.,-gleam));
		float flash = pulse*max(0.,1.-length(world-flare_at)*.006);
		c += (.17+.59*base)*(radiance(world,1.,vec2(0.,.26))+flare_color*flash);
		if (tint.a<.99) {
			float dist = length((world-hero_at+vec2(0.,48.))*vec2(1.16,.83));
			stone.a *= mix(tint.a,1.,smoothstep(54.,128.,dist));
		}
		COLOR = vec4(c,stone.a);
	}
	else if (textureSize(TEXTURE,0).x == 1920 && tint.b<.5) {
		COLOR = passage(local,time_of_day);
	}
	else if (textureSize(TEXTURE,0).x == 1920) {
		// Grass bends about its root in grove.gd.
		vec4 leaf = meadow && tint.r<.25 ? texture(TEXTURE,UV) : texture(grove_sheet,UV);
		if (meadow && tint.r>.25 && tint.r<.75) {
			float front = sin(pivot_y*.026-world.x*.014+time_of_day*2.35);
			leaf.rgb *= 1.+front*.14*smoothstep(3.,43.,-local.y);
		}
		float flare = max(0.,1.-length(world-flare_at)*.006)*pulse;
		leaf.rgb = skylight(leaf.rgb,world,time_of_day,dungeon);
		leaf.rgb *= meadow ? .94 : 1.05;
		// Meadow red identifies gate bars (0), grain (.5) and buildings (1). Green marks burned grass, blue frost.
		leaf.rgb = mix(leaf.rgb,leaf.rgb*vec3(.31,.17,.12),1.-tint.g);
		leaf.rgb = mix(leaf.rgb,vec3(.55,.82,1.)*(.28+leaf.g*.84),2.*(1.-tint.b));
		leaf.rgb += (.23+leaf.g*.53)*(radiance(world,1.,vec2(0.,.26))+flare_color*flare);
		// Foreground crowns part around the player while their outer edges
		// remain solid. Preserve the silhouette of nearby melee targets.
		if (tint.a<.99) {
			float dist = length((world-hero_at+vec2(0.,48.))*vec2(1.16,.83));
			leaf.a *= mix(tint.a,1.,smoothstep(60.,126.,dist));
		}
		COLOR = leaf;
	}
}
