shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://art/pose_depth.gdshaderinc"

// Resolve the occluded part of the actual pose once, after depth ordering.
// Both inputs are in tile pixels, independent of screen DPI and camera offset.
uniform highp sampler2D hero_pose : filter_nearest, repeat_disable;
uniform highp sampler2D blockers : filter_nearest, repeat_disable;
uniform highp sampler2D coverage : filter_nearest, repeat_disable;
uniform highp vec2 tile;
uniform float combat_view;

void fragment() {
	if (texelFetch(coverage,ivec2(0),0).r<.5) discard;
	ivec2 p = ivec2(UV*300.);
	ivec2 uv = ivec2(tile)+p;
	vec4 figure = texelFetch(hero_pose,uv,0);
	if (figure.a<.5) discard;
	float slice = pose_slice(figure.b,197.5-float(p.y));
	float layers = round(texelFetch(blockers,p,0).r*5.);
	if (slice>=layers) discard;
	float side = texelFetch(hero_pose,uv+ivec2(1,0),0).a+texelFetch(hero_pose,uv-ivec2(1,0),0).a;
	float vert = texelFetch(hero_pose,uv+ivec2(0,1),0).a+texelFetch(hero_pose,uv-ivec2(0,1),0).a;
	bool edge = side+vert<3.5;
	// A warm interior rim keeps the edge legible against bright leaves.
	vec3 ink = mix(vec3(.047,.065,.097),vec3(.99,.68,.26),figure.g*.78);
	if (!edge) {
		float rim = texelFetch(hero_pose,uv+ivec2(2,0),0).a+texelFetch(hero_pose,uv-ivec2(2,0),0).a
			+texelFetch(hero_pose,uv+ivec2(0,2),0).a+texelFetch(hero_pose,uv-ivec2(0,2),0).a;
		if (rim<3.5) ink = mix(ink,vec3(1.,.61,.14),.65);
	}
	vec2 d = (vec2(p)+.5-vec2(150.,156.))*vec2(1.1,1.04);
	float reveal = combat_view*(1.-smoothstep(55.,111.,length(d)));
	COLOR = vec4(edge ? vec3(1.,.91,.56) : ink,(edge ? 1. : .94)*(1.-reveal));
}
