shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://orthograph.gdshaderinc"

// An independent oblique projection of the very same joint matrices.
// The light falls down and to the right in screen space, even at a turn.
uniform vec4 bones[69];
#include "res://mantle.gdshaderinc"
uniform vec2 facing;
uniform vec2 ray = vec2(.48,.31);
uniform vec4 aperture;
varying float height;

void vertex() {
	int n=int(UV.x+.5)*3;
	VERTEX=hem_position(VERTEX,n);
	vec4 v=vec4(VERTEX,1.);
	vec3 p=vec3(dot(bones[n],v),dot(bones[n+1],v),dot(bones[n+2],v));
	vec2 x=vec2(facing.x,-facing.y);
	vec2 at=vec2(dot(x,p.xy),.695*dot(facing.yx,p.xy))+p.z*ray;
	height=p.z;
	POSITION=vec4((at-aperture.xy)*aperture.zw,p.z/INK_RANGE,1.);
}

void fragment() {
	if (height < -.04) { discard; }
	ALBEDO=vec3(1.);
}
