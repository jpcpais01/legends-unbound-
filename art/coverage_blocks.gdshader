shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://art/pose_depth.gdshaderinc"

// Count the live equipment and body pixels once, even where several trees
// overlap. The mask stores how many of the five depth slices each face hides.
uniform highp sampler2D hero_pose : filter_nearest, repeat_disable;
uniform highp sampler2D blockers : filter_nearest, repeat_disable;
uniform highp vec2 tile;

void fragment() {
	ivec2 corner = ivec2(UV*20.)*15;
	highp vec2 counts = vec2(0.);
	for (int y=0;y<15;y++) {
		for (int x=0;x<15;x++) {
			ivec2 p = corner + ivec2(x,y);
			vec4 code = texelFetch(hero_pose,ivec2(tile)+p,0);
			float solid = step(.5,code.a);
			float slice = pose_slice(code.b,197.5-float(p.y));
			float layers = round(texelFetch(blockers,p,0).r*5.);
			counts += vec2(solid*step(slice+.5,layers),solid);
		}
	}
	// 15 by 15 keeps both counters lossless in ordinary RGBA8.
	COLOR = vec4(counts/255.,0.,1.);
}
