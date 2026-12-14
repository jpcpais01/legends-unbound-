shader_type canvas_item;
#include "res://art/radiance.gdshaderinc"
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform vec2 origin;
uniform float dungeon = 0.0;
uniform float pulse = 0.0;
uniform vec2 flare_at;
uniform vec3 flare_color;
varying vec4 tint;
varying vec2 world;

void vertex() {
	tint = COLOR;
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
			vec2 near_lamp = abs(world-vec2(480.,270.));
			float fire = max(0.,1.-length(near_lamp-vec2(220.,153.))*.007);
			float flare = max(0.,1.-length(world-flare_at)*.006)*pulse;
			vec3 light = key*(.075 + rim*.39) + vec3(.12,.23,.33)*cold_edge
				+ vec3(1.,.36,.055)*fire*fire*.72 + flare_color*flare*.94;
			vec3 spectral = radiance(world,1.);
			light += spectral*(.41 + .75*rim + .54*cold_edge);
			COLOR = vec4(tex.rgb*tint.rgb + light*(.23+luma),tex.a*tint.a);
		}
	}
}
