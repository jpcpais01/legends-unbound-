shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform vec2 origin;
uniform vec2 hero_at;
uniform float time_of_day;
varying float elevation;
uniform float dungeon = 0.0;
uniform float pulse = 0.0;
uniform vec2 flare_at;
uniform vec3 flare_color;
varying vec4 tint;
varying vec2 world;

void vertex() {
	tint = COLOR;
	elevation = -VERTEX.y;
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - origin;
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
			vec3 spectral = radiance(world,1.);
			light += spectral*(.41 + .75*rim + .54*cold_edge);
			COLOR = vec4(tex.rgb*tint.rgb + light*(.23+luma),tex.a*tint.a);
		}
	}
	else if (textureSize(TEXTURE,0).x == 1920) {
		// The grove sheet is anchored at the roots. A wind front travels
		// across the tops, with a much smaller high-frequency flutter.
		float sway = smoothstep(97.,250.,elevation);
		float wind = sin(world.x*.022 + world.y*.018 - time_of_day*3.);
		vec2 flick = vec2(wind,sin(world.x*.06+time_of_day*4.));
		vec4 leaf = texture(TEXTURE,UV+floor(flick*sway*1.35+.5)*TEXTURE_PIXEL_SIZE);
		float flare = max(0.,1.-length(world-flare_at)*.006)*pulse;
		leaf.rgb *= .953 + .091*wind*sway;
		leaf.rgb += (.23+leaf.g*.53)*(radiance(world,1.)+flare_color*flare);
		// Foreground crowns part around the player while their outer edges
		// remain solid. Preserve the silhouette of nearby melee targets.
		if (tint.a<.99) {
			float dist = length((world-hero_at+vec2(0.,48.))*vec2(.86,1.));
			leaf.a *= mix(tint.a,1.,smoothstep(100.,196.,dist));
		}
		COLOR = leaf;
	}
}
