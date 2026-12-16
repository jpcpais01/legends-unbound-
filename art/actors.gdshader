shader_type canvas_item;
#include "res://art/pose_depth.gdshaderinc"
#include "res://art/radiance.gdshaderinc"
#include "res://art/skylight.gdshaderinc"
uniform sampler2D grove_sheet : source_color, filter_linear, repeat_disable;
uniform sampler2D houses : source_color, filter_linear, repeat_disable;
uniform sampler2D civic : source_color, filter_linear, repeat_disable;
uniform sampler2D headland : source_color, filter_linear, repeat_disable;
uniform sampler2D livery : source_color, filter_nearest, repeat_disable;
uniform sampler2D relief_sheet : source_color, filter_linear, repeat_disable;
uniform vec2 eye;
uniform vec2 south;
uniform vec2 magic_texel;
varying vec3 relief;
varying float canopy_depth;
varying float receiver_height;
uniform vec2 origin;
uniform vec2 hero_at;
uniform bool measuring = false;
uniform float combat_view;
uniform vec4 fighters[8];
uniform float waterline;
uniform float water_time;
uniform float time_of_day;
varying vec2 local;
uniform float dungeon = 0.0;
uniform float pulse = 0.0;
uniform vec2 flare_at;
uniform vec3 flare_color;

float impact_light(vec2 point) {
	if (pulse<=0.) return 0.;
	vec2 offset = point-flare_at;
	float d = dot(offset,offset);
	return d<27778. ? pulse*max(0.,1.-sqrt(d)*.006) : 0.;
}

varying vec4 tint;
varying vec2 world;

// The same silhouettes used to shade the path, stored at quarter scale.
// Red is coverage, green is premultiplied blocker height, blue is brazier spill.
varying float pivot_y;
varying vec3 blade_gain;
varying vec3 blade_fill;

// Shade upper courses from the same sky sample as the ray's landing
// point. The small height bias keeps a face from shading itself.
vec3 masonry_light(vec3 base, vec2 point, float height, float bias) {
	vec3 field = sky_sample(point+height*FLOOR_RAY,time_of_day);
	vec2 sky = vec2(field.r+.18*field.g,field.g*.065);
	vec3 c = sky_color(base,sky,dungeon);
	float shade = cover_at(point,height,bias)*cast_weight(sky.x);
	return mix(c,vec3(.035,.043,.095),shade)+vec3(.009,.065,.080)*field.b*(base+.18);
}

vec2 environment_at(vec2 point, float height) {
	// Intersect the ray through the raised pixel with the floor. A short
	// obstruction below the receiving surface cannot shade that surface.
	float shade = cover_at(point,height,1.);
	float fire = texture(light_field,(plan(point+vec2(0.,height))-map_origin)/map_span).b;
	return vec2(1.-.94*shade,fire);
}

vec3 shade_actor(vec3 base, vec2 finish, vec2 normal, float height) {
	vec3 field = sky_sample(world+height*FLOOR_RAY,time_of_day);
	vec2 sky = vec2(field.r+.18*field.g,field.g*.065);
	vec2 env = environment_at(world,height);
	// Preserve the separation between a sunlit plane and reflected fill.
	float direct = sky.x*env.x;
	if (!vault_night && !city && !coast && !meadow) {
		direct *= .78+.27*smoothstep(.22,.80,direct);
	}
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
	// A strip of cool sky catches upward edges in canopy shadow. Warm
	// sandstone bounce keeps the sunless folds of the cloak distinct.
	bool knight = tint.a>.79 && tint.a<.91;
	float shadow_fill = (1.-smoothstep(.0,.73,direct))*(knight ? 1. : .45);
	float hem = clamp(abs(normal.x)*.69+max(-normal.y,0.),0.,1.);
	col += shadow_fill*(base*vec3(.31,.22,.15)*(.53+.47*face)
		+ vec3(.23,.29,.39)*hem*(.37+.53*polish));
	if (knight) col += vec3(.078,.06,.035)*reflection*face;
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
		float fire = env.y*(wind_light ? .95+.05*sin(time_of_day*6.) : .95);
		col += vec3(1.,.41,.10)*fire*(.29+.68*face+.93*fire_edge);
	}
	// Local light stays visible under tree cover, including on the dark rim.
	float flare = impact_light(world);
	// A polished facet responds with a narrow specular lobe to passing
	// projectiles. Cloth absorbs more of the spill and holds its dye.
	vec3 local_light = radiance(world,1.,normal);
	// A pool at boot level reaches the lower cape while high trim
	// catches the actual lantern. Cool bank light lifts downward faces.
	vec3 near_light = fixture_light(world,1.,normal);
	col += near_light*(.23+base*.61+.18*reflection);
	col += vec3(.018,.119,.162)*field.b*(.25+polish)*(.35+max(normal.y,0.));
	vec3 emission = flare_color*flare*.84 + local_light*(.56+.22*face);
	col += min(vec3(.30),local_light*local_light*reflection*.15);
	col += emission*(.23+dot(base,vec3(.27,.58,.15)));
	// Compress bright facets without flattening the dark engraved seams.
	vec3 excess = max(col-.78,vec3(0.));
	return min(col,vec3(.78)) + excess/(1.+excess*3.7);
}

void vertex() {
	relief = vec3(0.);
	canopy_depth = 0.;
	receiver_height = 0.;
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
			receiver_height = lift*MODEL_MATRIX[1].y;
			float slope = MODEL_MATRIX[0].y/MODEL_MATRIX[0].x;
			angle = vec2(south.x,south.y-slope*south.x);
			bias = 0.;
		} else if (depth==0. && kind!=5.) {
			bias = 0.;
		}
		// Tree profiles reuse the channel for the left/right face test.
		float profile = angle.x;
		if (kind==3. || kind==5.) {
			// A negative depth lies behind the trunk. Project each branch
			// through one common eye so its outer leaves keep their spacing.
			bool needle = flex>.9;
			// A stem leans with the camera above its first root joint.
			depth *= smoothstep(22.,48.,lift);
			profile = needle ? 0. : mod(dot(round(foot*16.),vec2(3.,7.)),5.);
			float crown = smoothstep(34.,needle ? 225. : 300.,lift);
			float edge = min(1.,abs(VERTEX.x)*.0053);
			float reach = smoothstep(22.,136.,lift);
			angle = clamp((foot-eye)/vec2(1380.,2600.),vec2(-.52,-.16),vec2(.52,.16));
			bias = 9.*crown;
			float phase = time_of_day*1.52-foot.x*.018+foot.y*.005;
			float gust = sin(phase+VERTEX.y*.017);
			float ripple = sin(phase*1.61+flex*6.28+depth*.033+VERTEX.x*.012);
			// Poplar, willow, copper beech, silver birch and old oak.
			if (profile==1.) {
				VERTEX.x *= .84-.35*crown;
				VERTEX.y -= 28.*crown;
				depth *= .63;
			} else if (profile==2.) {
				VERTEX.y += reach*(47.*edge+14.*crown);
				VERTEX.x += edge*reach*gust*3.;
			} else if (profile==3.) {
				VERTEX.y += 65.*crown;
				VERTEX.x += crown*19.;
			} else if (profile==4.) {
				VERTEX.x = VERTEX.x*(.52+.22*crown)-crown*37.;
				VERTEX.y -= reach*18.;
				depth *= .78;
			}
			float motion = crown*(needle ? .72 : 1.);
			VERTEX.x += motion*(2.15*gust+.52*ripple);
			if (kind==3.) {
				VERTEX.x += motion*(gust+ripple)*(needle ? .66 : 1.53);
				VERTEX.y += motion*(.82*ripple+gust*VERTEX.x*.0054);
			}
			// Turn lateral roots down into the small, stone-lined tree
			// beds in Aurelis. Keep the trunk and all forks above intact.
			if (city && kind==5.) {
				float reach_x = VERTEX.x / 39.;
				VERTEX.x *= mix(inversesqrt(1.+reach_x*reach_x),1.,smoothstep(10.,66.,lift));
			}
			// The larger bole flares just above its original socket. Keep
			// ground roots low and the bases inside the city planting beds.
			if (kind==5.) {
				float trunk = smoothstep(0.,needle ? 38. : 88.,lift);
				VERTEX.x *= mix(city ? .50 : .62,1.,trunk);
				VERTEX.y *= mix(.58,1.,trunk);
			}
			canopy_depth = depth*.011;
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
		relief = vec3(kind,profile,COLOR.g*255./160.);
	}
	// The bearing is bolted into the front plane of the tower. Its
	// projection must follow the masonry even at the edge of the screen.
	if (abs(TEXTURE_PIXEL_SIZE.x-1./2048.)<.000001 && abs(TEXTURE_PIXEL_SIZE.y-1./964.)<.000001) {
		if (abs(COLOR.r-194./255.)<.003) {
			float turn = clamp((MODEL_MATRIX[3].x-origin.x-eye.x)/1050.,-.76,.76);
			float lift = max(0.,-VERTEX.y-.625*VERTEX.x);
			receiver_height = lift*MODEL_MATRIX[1].y;
			VERTEX.x += turn*lift*.021;
			relief = vec3(9.,COLOR.g,0.);
		} else {
			relief = vec3(10.,0.,0.);
		}
	}
	// Project each textured return around its own wall seam. Lock the
	// footings to baked steps and contact shadows as the camera travels.
	if (all(lessThan(abs(TEXTURE_PIXEL_SIZE-magic_texel),vec2(.0000001)))) {
		relief.x = 11.;
	} else if (abs(COLOR.r-210./255.)<.003 && (abs(TEXTURE_PIXEL_SIZE.x-1./1024.)<.000001 || abs(TEXTURE_PIXEL_SIZE.x-1./2048.)<.000001 || abs(TEXTURE_PIXEL_SIZE.x-1./1920.)<.000001)) {
		float turn = clamp((MODEL_MATRIX[3].x-origin.x-eye.x)/1050.,-.76,.76);
		float lift = COLOR.b*1150.;
		receiver_height = lift*MODEL_MATRIX[1].y;
		float side = COLOR.g*768.-639.;
		// Cap the visual shift of distant piers without shortening
		// the depth used for lighting on a long aisle.
		float sway = side*inversesqrt(1.+side*side/(125.*125.));
		VERTEX.x += turn*(lift*.021+sway*.058*smoothstep(0.,96.,lift));
		relief = vec3(8.,side,lift);
		COLOR.rgb = vec3(1.);
	}
	pivot_y = MODEL_MATRIX[3].y - origin.y;
	tint = COLOR;
	local = VERTEX;
	blade_gain = vec3(1.);
	blade_fill = vec3(0.);
	bool stalk = abs(TEXTURE_PIXEL_SIZE.x-1./1920.)<.000001 && tint.r>.25 && tint.r<.75;
	if (stalk && tint.r<.43) {
		vec2 foot = MODEL_MATRIX[3].xy-origin;
		float shear;
		if (meadow) {
			float gust = sin(time_of_day*2.35-foot.x*.014+foot.y*.026)+.34*sin(time_of_day*4.3+foot.x*.018+foot.y*.04);
			shear = -.11+.138*gust;
		} else {
			float gust = sin(time_of_day*2.7-foot.x*.014+foot.y*.021)+.4*sin(time_of_day*5.2-foot.x*.032);
			shear = .105*gust+.045*sin(foot.x*.26+foot.y*.13);
		}
		VERTEX.x -= shear*(VERTEX.y+dungeon*.625*VERTEX.x);
	}
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - origin;
	// Hundreds of overlapping sprays share broad sunlight. Interpolate
	// at the corners, keeping blade texture and local spell light per pixel.
	if (stalk) {
		float h = max(0.,pivot_y-world.y);
		vec2 field = sky_field(world+h*FLOOR_RAY,time_of_day);
		float shade = cover_at(world,h,2.)*cast_weight(field.x);
		vec3 key = sky_key(dungeon);
		vec3 ambient = sky_ambient(dungeon);
		blade_gain = (ambient + field.x*key*.83)*(1.-shade);
		blade_fill = key*field.y*(1.-shade) + vec3(.035,.043,.095)*shade + vec3(.009,.014,.026) + .36*fixture_light(world,0.,vec2(0.));
	}
}

// Only combat softens the scenery. Exploration uses a separate
// pose-sized contour pass after the last foreground surface.
vec4 foreground(vec4 surface) {
	if (measuring) {
		// Red records the last hero depth slice drawn below this pixel.
		if (surface.a<.5) discard;
		return vec4(tint.a*2.,0.,0.,1.);
	}
	if (tint.a>=.99) return surface;
	// Alpha stores the number of attacking creatures already drawn.
	// An upper-half tag means this surface is still behind the knight.
	bool front = tint.a<.5;
	int count = clamp(int(round(fract(tint.a*2.)*16.))-1,0,8);
	vec2 relative = world-hero_at-vec2(0.,waterline);
	float reveal = 0.;
	if (front && combat_view>0.) {
		vec2 d = (relative+vec2(0.,42.))*vec2(1.1,1.04);
		reveal = combat_view*(1.-smoothstep(55.,111.,length(d)));
	}
	for (int i=0;i<count;i++) {
		vec4 actor = fighters[i];
		float r = length((world-actor.xy)*vec2(1.05,1.))*actor.z;
		reveal = max(reveal,actor.w*(1.-smoothstep(51.,109.,r)));
	}
	if (reveal>0.) {
		// Leaves have several overlapping return faces. Give the
		// stonework a little more body than an individual branch.
		float fade = round(relief.x)==3. ? .94 : (round(relief.x)==5. ? .85 : .80);
		surface.a *= 1.-reveal*fade;
	}
	return surface;
}

// Match the sculpted inner voussoirs in tools/relief.py. Narrow
// streams of light rise out of a continuous sill, following the arch.
vec4 passage(vec2 pos,float t) {
	vec2 p = floor(pos)+.5;
	float h = -p.y;
	float u = max(0.,(h-165.)/81.6);
	float span = 60.*(1.-u*u);
	float edge = min(span-abs(p.x),h);
	float x = p.x/max(22.,span);
	float ripple = sin(h*.049-t*1.78+x*3.)+sin(h*.021-t*.74+x*5.);
	float veil = x*13.+ripple*.91+t*.68;
	float band = .5+.5*sin(veil+.61*sin(veil*.57-h*.04));
	float thread = pow(band,12.)*(.54+.46*sin(h*.054-t*2.+x*5.));
	float rays = pow(.5+.5*cos(veil*2.6+h*.015),11.);
	float core = exp(-abs(x+.047*ripple)*6.);
	float border = exp(-max(edge,0.)*.29);
	float foot = exp(-h*.041);
	vec3 dye = mix(vec3(.12,.58,.72),vec3(.39,.19,.86),dungeon);
	if (city) dye = vec3(.96,.41,.13);
	vec3 gold = mix(vec3(.98,.89,.53),vec3(.42,.91,1.),dungeon);
	float field = .18+.27*band+.36*core+.56*thread+.11*rays+.55*foot;
	vec3 c = vec3(.026,.05,.106)+dye*floor(field*23.)/23.;
	c += gold*(.9*border+.31*thread+.64*foot+.56*core*core);
	float mask = smoothstep(-.4,.65,edge);
	return foreground(vec4(c,mask));
}

// Keep a solid pixel core on beams, grout and stained glass. Blend only
// at the subpixel boundary swept out by the moving perspective mesh.
vec2 facade_uv(vec2 uv, vec2 pixel) {
	vec2 tc = uv/pixel;
	vec2 edge = clamp(fwidth(tc)*.33,vec2(.12),vec2(.46));
	vec2 f = smoothstep(.5-edge,.5+edge,fract(tc-.5));
	return (floor(tc-.5)+.5+f)*pixel;
}

// The 1200-wide live render stores palette coordinates and camera depth.
void fragment() {
	if (textureSize(TEXTURE,0).x == 1200) {
		vec4 code = texture(TEXTURE,UV);
		if (tint.r<.001) {
			if (code.a<.5) discard;
			vec3 env = texture(light_field,(plan(world)-map_origin)/map_span).rgb;
			// Each silhouette receives one projection. Only a secondary
			// shadow needs the local lamps, only a primary one needs sky.
			float weight;
			if (tint.b>.5) {
				vec3 incident = radiance(world,0.,vec2(0.));
				incident += fixture_light(world,0.,vec2(0.));
				float spill = max(incident.r,max(incident.g,incident.b))+env.b+impact_light(world);
				weight = .36*min(1.,spill);
			} else {
				weight = cast_weight(sky_field(world,time_of_day).x)*(1.-env.r);
			}
			COLOR = vec4(.035,.043,.095,weight*tint.a/.34);
		} else {
			bool ink = code.a<.5;
			bool split = tint.a>.79 && tint.a<.91;
			float h = max(0.,pivot_y-world.y);
			// Reject the other four depth layers before fetching neighbors.
			// The central layer alone owns the one-pixel exterior outline.
			if (split) {
				float slice = ink ? 2. : pose_slice(code.b,h);
				if (abs(tint.a-(.81+.02*slice))>.009) discard;
			}
			vec2 px = TEXTURE_PIXEL_SIZE;
			vec4 left = texture(TEXTURE,UV-vec2(px.x,0.));
			vec4 right = texture(TEXTURE,UV+vec2(px.x,0.));
			vec4 above = texture(TEXTURE,UV-vec2(0.,px.y));
			vec4 below = texture(TEXTURE,UV+vec2(0.,px.y));
			vec4 neighbors = vec4(left.a,right.a,above.a,below.a);
			if (ink && dot(neighbors,vec4(1.))<.5) discard;
			int ramp = clamp(int(code.r*10.+.5),0,8);
			int tone = clamp(int(code.g*7.+.5),0,6);
			// Reuse the silhouette taps to keep highlights in joined pixel
			// clusters. Only suppress a lone two-step spike surrounded by
			// the same continuous material. Preserve ink, tiny jewels,
			// eyes, woven trim and specular lines along an edge.
			bool modeled = code.g*7.-float(tone)>.16;
			if (modeled && !ink) {
				vec4 ramps = vec4(left.r,right.r,above.r,below.r)*10.;
				vec4 steps = round(vec4(left.g,right.g,above.g,below.g)*7.);
				vec4 support = neighbors*(1.-step(vec4(.5),abs(ramps-float(ramp))));
				support *= 1.-step(vec4(.018),abs(vec4(left.b,right.b,above.b,below.b)-code.b));
				vec4 spike = steps-float(tone);
				if (dot(support,step(vec4(1.5),spike))>=3.) tone++;
				else if (dot(support,step(vec4(1.5),-spike))>=3.) tone--;
			}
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
			if (modeled && !ink) {
				// Cool ink in the recessed side of a joint, warm reflected
				// light just inside the leading edge. Keep these discrete.
				float facing_edge = step(.5,max(normal.x*-1.,-normal.y));
				base += facing_edge*vec3(.053,.038,.019)*step(2.,float(tone));
				base = mix(base,base*vec3(.29,.34,.48)+vec3(.024,.017,.041),recess);
			} else {
				base = mix(base,vec3(.046,.044,.086),.81*recess);
			}
			float polish = ramp<3 ? .79 : (ramp==3 ? .40 : .06);
			vec2 finish = ink ? vec2(0.) : vec2(polish,float(tone)/6.);
			vec3 col = tint.g<.001 ? base : shade_actor(base,finish,normal,h)*tint.rgb;
			if (tint.g>.001) {
				col *= 1.-.30*recess;
				col -= .25*max(col-.62,vec3(0.));
				if (ink) col *= .66;
			}
			float alpha = split ? 1. : tint.a;
			if (split) {
				float damp = clamp((code.r-float(ramp)*.1-.003)*28.,0.,1.);
				col = mix(col,col*vec3(.44,.55,.69)+vec3(.002,.021,.044),damp);
				if (waterline>0.) {
					// Undo the boot rig's orthographic projection. Each leg
					// intersects the water at its own depth, even in stride.
					float front = ink ? max(max(left.b,right.b),max(above.b,below.b)) : code.b;
					float height = (-local.y+.75*(front-.5)*384.)/1.375;
					float wavelet = sin(local.x*.36+water_time*4.)+.58*sin(local.x*.61-water_time*3.);
					float level = height-waterline+wavelet;
					float hit = smoothstep(0.,5.,waterline);
					float cover = hit*(1.-smoothstep(-2.,.8,level));
					vec3 aqua = mix(vec3(.055,.41,.42),vec3(.068,.18,.37),dungeon);
					col = mix(col,aqua,.64*cover);
					alpha *= 1.-cover*(.45+.49*smoothstep(0.,21.,-level));
					col += vec3(.55,.93,1.)*hit*(1.-smoothstep(.3,2.1,abs(level)))*(.74+.21*wavelet);
				}
			}
			COLOR = vec4(col,alpha);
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
			sample_at += vec2(wind,flick)*TEXTURE_PIXEL_SIZE*.36;
		}
		vec4 stone = texture(relief_sheet,sample_at);
		if (stone.a<.02) discard;
		vec2 n = vec2(kind==1. ? -1. : (kind==2. ? 1. : 0.),0.);
		vec3 base = stone.rgb*relief.z;
		if (kind==3. || kind==5.) {
			float tree = round(relief.y);
			float leaves = kind==3. ? 1. : smoothstep(95.,175.,-local.y);
			float value = max(base.r,max(base.g,base.b));
			if (tree==1.) base = mix(base,vec3(.87,1.,.51)*value,.56*leaves);
			if (tree==2.) base = mix(base,vec3(.55,1.,.87)*value,.46*leaves);
			if (tree==3.) base = mix(base,vec3(1.35,.69,.38)*value,.78*leaves);
			if (tree==4.) {
				vec3 silver = vec3(.87,.86,.81)*smoothstep(.06,.53,value);
				vec3 lime = vec3(.96,1.22,.55)*value;
				base = mix(base,mix(silver,lime,leaves),.72);
			}
		}
		// Horizontal bridge decks receive shade at road height.
		vec3 c;
		if (kind<3. || kind==4.) c = masonry_light(base,world,receiver_height,13.);
		else c = skylight(base,world,time_of_day,dungeon);
		vec3 lamps_here = fixture_light(world,1.,n)+radiance(world,1.,n)+flare_color*impact_light(world);
		c += lamps_here*(.17+.59*base);
		if (kind==3.) {
			float drift = sin(time_of_day*1.7+world.x*.046+world.y*.022);
			// Cool sky fills the far boughs. Sun catches the tips on the
			// near side, especially where a moving shaft crosses the crown.
			float near_side = smoothstep(-.76,.86,canopy_depth);
			c *= mix(vec3(.84,.94,1.08),vec3(1.13,1.09,1.02),near_side)+.052*drift;
			c += sky_key(dungeon)*smoothstep(.42,.91,max(base.r,base.g))*(.045+.058*drift);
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
		COLOR = foreground(vec4(c,stone.a));
	}
	else if (relief.x==11.) {
		// Self-lit spell art shares the width of the civic atlas. Use
		// the authored color and opacity, never the masonry cover tags.
		COLOR = texture(TEXTURE,UV)*tint;
	}
	else if (relief.x==10.) {
		// The summoned Vespers bell retains its relief under the spell light.
		vec4 icon = texture(TEXTURE,UV);
		float value = dot(icon.rgb,vec3(.32,.54,.14));
		COLOR = vec4(icon.rgb*.48+tint.rgb*(.18+value*.92),icon.a*tint.a);
	}
	else if (textureSize(TEXTURE,0).x == 2048 || relief.x>7.5) {
		// Aurelis. The baked facets remain crisp as the sun moves over
		// the tile roofs. Only bright gilding and amber panes catch a glint.
		vec2 sample_at = facade_uv(UV,TEXTURE_PIXEL_SIZE);
		vec4 stone;
		if (measuring || relief.x!=8.) stone = texture(TEXTURE,UV);
		else if (textureSize(TEXTURE,0).x==1920) stone = texture(grove_sheet,sample_at);
		else if (textureSize(TEXTURE,0).x==1024) stone = texture(houses,sample_at);
		else if (textureSize(TEXTURE,0).y==753) stone = texture(headland,sample_at);
		else stone = texture(civic,sample_at);
		if (stone.a<.02) discard;
		vec3 base = stone.rgb;
		vec3 c = masonry_light(base,world,receiver_height,24.);
		if (relief.x==9.) {
			c += base*vec3(.22,.15,.09)+relief.y*vec3(.52,.39,.2)*base;
		}
		float amber = smoothstep(.18,.46,base.r-base.b)*smoothstep(.59,.91,base.r);
		float enamel = smoothstep(.27,.58,base.b-base.r)*smoothstep(.54,.91,base.b);
		float gleam = sin(world.x*.027-world.y*.019+time_of_day*.68);
		c += amber*vec3(1.,.71,.31)*(.08+.21*smoothstep(.86,1.,gleam));
		c += enamel*vec3(.21,.76,1.)*(.09+.18*smoothstep(.88,1.,-gleam));
		float flash = impact_light(world);
		c += (.18+.22*base)*fixture_light(world,1.,vec2(0.,.26));
		c += (.17+.59*base)*(radiance(world,1.,vec2(0.,.26))+flare_color*flash);
		vec3 excess = max(c-.75,vec3(0.));
		c = min(c,vec3(.75))+excess/(1.+excess*3.6);
		COLOR = foreground(vec4(c,stone.a));
	}
	else if (textureSize(TEXTURE,0).x == 1920 && tint.b<.5) {
		COLOR = passage(local,time_of_day);
	}
	else if (textureSize(TEXTURE,0).x == 1920) {
		// Grass bends about its root in grove.gd.
		bool grass = tint.r>.25 && tint.r<.75;
		vec2 blade = UV;
		float root = local.y + dungeon*.625*local.x;
		float tips = smoothstep(2.,meadow ? 39. : 23.,-root);
		if (grass) {
			// A second, finer ripple only moves the ends of the blades.
			float ripple = sin(time_of_day*5.2-world.x*.18+pivot_y*.07);
			blade.x += ripple*tips*.79*TEXTURE_PIXEL_SIZE.x;
		}
		vec4 leaf = meadow && !grass ? texture(grove_sheet,facade_uv(UV,TEXTURE_PIXEL_SIZE)) : texture(grove_sheet,blade);
		if (grass) {
			if (leaf.a<.02) discard;
			float front = sin(pivot_y*.026-world.x*.014+time_of_day*2.35);
			float gleam = meadow ? 1. : mix(.47,.16,dungeon);
			leaf.rgb *= mix(meadow ? .64 : .79,.96+(.18+front*.15)*gleam,tips);
			leaf.rgb += vec3(.064,.061,.032)*tips*tips*(1.+front)*gleam;
			// The shortest shoots pick up the soil colour at their heel.
			if (!meadow) leaf.a *= 1.-.78*smoothstep(-5.,3.,root);
		}
		float flare = impact_light(world);
		if (grass) {
			vec3 lit = leaf.rgb*blade_gain+blade_fill;
			vec3 excess = max(lit-.81,vec3(0.));
			leaf.rgb = min(lit,vec3(.81))+excess/(1.+excess*3.1);
		} else leaf.rgb = skylight(leaf.rgb,world,time_of_day,dungeon);
		leaf.rgb *= meadow ? .94 : (grass ? mix(.92,.74,dungeon) : 1.05);
		// Meadow red identifies gate bars (0), grain (.5) and buildings (1). Green marks burned grass, blue frost.
		leaf.rgb = mix(leaf.rgb,leaf.rgb*vec3(.31,.17,.12),1.-tint.g);
		leaf.rgb = mix(leaf.rgb,vec3(.55,.82,1.)*(.28+leaf.g*.84),2.*(1.-tint.b));
		leaf.rgb += (.23+leaf.g*.53)*(radiance(world,1.,vec2(0.,.26))+flare_color*flare);
		if (tint.a<.99) leaf = foreground(leaf);
		COLOR = leaf;
	}
}
