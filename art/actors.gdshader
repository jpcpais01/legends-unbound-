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

void vertex() {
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
			COLOR = vec4(.04,.04,.095,tex.a*tint.a);
		} else {
			vec2 edge = TEXTURE_PIXEL_SIZE * vec2(.95,1.);
			float rim = step(texture(TEXTURE,UV-edge).r, .001);
			float cold_edge = step(texture(TEXTURE,UV+vec2(edge.x,-edge.y)).r,.001);
			float luma = dot(tex.rgb,vec3(.27,.58,.15));
			vec3 key = mix(vec3(1.,.79,.45),vec3(.43,.69,1.),dungeon);
			float flare = max(0.,1.-length(world-flare_at)*.006)*pulse;
			vec3 light = key*(.075 + rim*.39) + vec3(.12,.23,.33)*cold_edge
				+ flare_color*flare*.94;
			vec2 normal = vec2(0.);
			if (lamp_count>0 || wave.w>0.) {
				// Derivatives follow rotated armor, boots and held items.
				vec2 dx = normalize(dFdx(UV)/TEXTURE_PIXEL_SIZE)*TEXTURE_PIXEL_SIZE;
				vec2 dy = normalize(dFdy(UV)/TEXTURE_PIXEL_SIZE)*TEXTURE_PIXEL_SIZE;
				normal.x = step(.001,texture(TEXTURE,UV-dx).r)-step(.001,texture(TEXTURE,UV+dx).r);
				normal.y = step(.001,texture(TEXTURE,UV-dy).r)-step(.001,texture(TEXTURE,UV+dy).r);
			}
			light += radiance(world,1.,normal)*.74;
			COLOR = vec4(tex.rgb*tint.rgb + light*(.23+luma),tex.a*tint.a);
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
