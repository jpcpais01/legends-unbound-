shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
#include "res://art/skylight.gdshaderinc"
uniform sampler2D grove_sheet : source_color, filter_linear, repeat_disable;
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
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
	vec2 mask = texture(light_field,(floor_point-map_origin)/map_span).rg;
	float blocker = mask.g*382.5/max(.01,mask.r);
	float shade = mask.r*smoothstep(-8.,12.,blocker-height);
	float fire = texture(light_field,(point+vec2(0.,height)-map_origin)/map_span).b;
	return vec2(1.-.94*shade,fire);
}

vec3 shade_actor(vec3 base, vec2 finish, vec2 normal, float height) {
	vec2 sky = sky_field(world,time_of_day);
	vec2 env = environment_at(world,height);
	float direct = sky.x*env.x;
	float glint = smoothstep(.60,1.05,direct);
	vec3 key = sky_key(dungeon);
	vec3 ambient = mix(vec3(.58,.68,.86),vec3(.46,.57,.84),dungeon);
	float lit_edge = max(0.,-dot(normal,vec2(.55,.83)));
	float bounce = max(0.,normal.x*.68-normal.y*.34);
	float polish = finish.r;
	float face = finish.g;
	// Painted facets carry the relief even on the interior of a breastplate.
	// Open edges get warm rim light on the upper left and cool reflected sky.
	float facing = .58+.58*face+.29*lit_edge;
	float reflection = polish*smoothstep(.28,.86,face);
	vec3 col = base*(ambient+key*direct*facing);
	col += vec3(.057,.12,.20)*bounce*(.48+polish);
	col += key*(direct*lit_edge*(.23+.46*polish) + reflection*(.13*direct+.43*glint));
	// The narrow, bright filaments also scatter across the dark inlay.
	col += key*sky.y*env.x*(.81+.57*face+.46*glint);
	col += key*glint*(.045+.08*polish)*smoothstep(.0,.48,face);
	if (env.y>.002) {
		// Follow the local gradient of the baked pool, so the warm rim
		// changes sides when a character walks past a brazier.
		vec2 fire_uv = (world+vec2(0.,height)-map_origin)/map_span;
		vec2 step_uv = vec2(10.)/map_span;
		vec2 slope = vec2(texture(light_field,fire_uv+vec2(step_uv.x,0.)).b,
			texture(light_field,fire_uv+vec2(0.,step_uv.y)).b)-env.y;
		float fire_edge = max(0.,dot(normal,slope)*inversesqrt(.0005+dot(slope,slope)));
		float fire = env.y*(.95+.05*sin(time_of_day*6.));
		col += vec3(1.,.41,.10)*fire*(.29+.68*face+.93*fire_edge);
	}
	// Local light stays visible under tree cover, including on the dark rim.
	float flare = max(0.,1.-length(world-flare_at)*.006)*pulse;
	vec3 emission = flare_color*flare*.94 + radiance(world,1.,normal)*.74;
	col += emission*(.23+dot(base,vec3(.27,.58,.15)));
	// Compress bright facets without flattening the dark engraved seams.
	vec3 excess = max(col-.78,vec3(0.));
	return min(col,vec3(.78)) + excess/(1.+excess*3.7);
}

void vertex() {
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

// Wide, single-channel sheets use byte indices. UI art and glyphs are RGBA.
void fragment() {
	if (textureSize(TEXTURE, 0).x == 4096 && textureSize(TEXTURE, 0).y != 4096) {
		int idx = int(texture(TEXTURE,UV).r * 255.0 + .5);
		vec4 tex = texelFetch(palette,ivec2(idx,0),0);
		if (tint.r < .001) {
			float opacity = tex.a*tint.a;
			if (tint.g > .5) {
				// Interpolate coverage after decoding indices. Filtering the
				// indices directly would introduce unrelated palette entries.
				vec2 pixel = UV/TEXTURE_PIXEL_SIZE-.5;
				ivec2 cell = ivec2(floor(pixel));
				vec2 w = fract(pixel);
				vec4 taps = vec4(texelFetch(TEXTURE,cell,0).r,
					texelFetch(TEXTURE,cell+ivec2(1,0),0).r,
					texelFetch(TEXTURE,cell+ivec2(0,1),0).r,
					texelFetch(TEXTURE,cell+ivec2(1,1),0).r);
				taps = step(vec4(.001),taps);
				opacity = tint.a*mix(mix(taps.x,taps.y,w.x),mix(taps.z,taps.w,w.x),w.y);
				// Shade only the light the actor actually intercepts. Contact
				// patches are drawn independently and remain in deep shade.
				vec2 sky = sky_field(world,time_of_day);
				vec3 env = texture(light_field,(world-map_origin)/map_span).rgb;
				float sun = sky.x*(1.-env.r);
				vec3 incident = radiance(world,0.,vec2(0.));
				float local_light = max(incident.r,max(incident.g,incident.b));
				local_light += pulse*max(0.,1.-length(world-flare_at)*.006)+env.b;
				opacity *= .26+1.54*sun+.80*min(1.,local_light);
			}
			COLOR = vec4(.035,.043,.095,opacity);
		} else if (tint.g<.001) {
			// Static key for inventory, paper doll and HUD icons.
			COLOR = vec4(tex.rgb*1.08+vec3(.022,.019,.016),tex.a);
		} else {
			// UV derivatives put the silhouette normals in world axes even
			// on rotating equipment and the independently posed leg plates.
			vec2 dx = normalize(dFdx(UV)/TEXTURE_PIXEL_SIZE)*TEXTURE_PIXEL_SIZE;
			vec2 dy = normalize(dFdy(UV)/TEXTURE_PIXEL_SIZE)*TEXTURE_PIXEL_SIZE;
			if (idx==0) { discard; }
			vec2 normal = vec2(0.);
			normal.x = step(.001,texture(TEXTURE,UV-dx).r)-step(.001,texture(TEXTURE,UV+dx).r);
			normal.y = step(.001,texture(TEXTURE,UV-dy).r)-step(.001,texture(TEXTURE,UV+dy).r);
			bool hero = abs(tint.a-.875)<.005;
			float h = max(0.,(hero ? hero_at.y : pivot_y)-world.y);
			vec2 finish = texelFetch(palette,ivec2(idx,1),0).rg;
			vec3 result = shade_actor(tex.rgb,finish,normal,h);
			COLOR = vec4(result*tint.rgb,tex.a*(hero ? 1. : tint.a));
		}
	}
	else if (textureSize(TEXTURE,0).x == 1920 && tint.b<.5) {
		COLOR = passage(local,time_of_day);
	}
	else if (textureSize(TEXTURE,0).x == 1920) {
		// The grove sheet is anchored at the roots. A wind front travels
		// across the tops, with a much smaller high-frequency flutter.
		float sway = (1.-step(.75,tint.r))*smoothstep(130.,260.,-local.y);
		float wind = sin(world.x*.022 + world.y*.018 - time_of_day*3.);
		vec2 flick = vec2(wind,sin(world.x*.06+time_of_day*4.));
		vec4 leaf = texture(grove_sheet,UV+flick*sway*.85*TEXTURE_PIXEL_SIZE);
		float flare = max(0.,1.-length(world-flare_at)*.006)*pulse;
		leaf.rgb = skylight(leaf.rgb,world,time_of_day,dungeon);
		leaf.rgb *= 1.05 + .095*wind*sway;
		// Red marks the trees. Green marks burned grass, blue frost.
		leaf.rgb = mix(leaf.rgb,leaf.rgb*vec3(.31,.17,.12),1.-tint.g);
		leaf.rgb = mix(leaf.rgb,vec3(.55,.82,1.)*(.28+leaf.g*.84),2.*(1.-tint.b));
		leaf.rgb += (.23+leaf.g*.53)*(radiance(world,1.,vec2(0.,.26))+flare_color*flare);
		// Foreground crowns part around the player while their outer edges
		// remain solid. Preserve the silhouette of nearby melee targets.
		if (tint.a<.99) {
			float dist = length((world-hero_at+vec2(0.,48.))*vec2(.86,1.));
			leaf.a *= mix(tint.a,1.,smoothstep(100.,196.,dist));
		}
		COLOR = leaf;
	}
}
