shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://orthograph.gdshaderinc"
#include "res://enamel.gdshaderinc"

// Three rows per joint. The tang, guard, jewels and leading edge have the
// same basis. The last row of the transform is always (0,0,0,1).
uniform vec4 bones[69];
#include "res://mantle.gdshaderinc"
uniform vec2 facing = vec2(1.,0.);
uniform vec2 lens = vec2(.695,1.);
uniform vec4 aperture; // centre XY and scale into clip space
uniform float flare;
uniform float time_of_day;
varying flat vec2 paint;
varying vec3 grain;
varying float distance_to_eye;
varying float station;
varying float burnish;
varying float height;
uniform bool on_deck = true;
uniform bool prismatic = false;
uniform float stature = 1.;

void vertex() {
	int n=int(UV.x+.5)*3;
	VERTEX=hem_position(VERTEX,n);
	vec3 right=bones[n].xyz;
	vec3 ahead=bones[n+1].xyz;
	vec3 up=bones[n+2].xyz;
	vec3 p=vec3(dot(bones[n],vec4(VERTEX,1.)),dot(bones[n+1],vec4(VERTEX,1.)),dot(bones[n+2],vec4(VERTEX,1.)));
	vec3 normal=vec3(dot(right,NORMAL),dot(ahead,NORMAL),dot(up,NORMAL));
	// The vanes narrow independently as the windows unfold. Use
	// cofactors to rotate the surface normal even during that stretch.
	if (prismatic) {
		normal=vec3(dot(cross(ahead,up),NORMAL),dot(cross(up,right),NORMAL),dot(cross(right,ahead),NORMAL));
	}
	vec2 depth=vec2(facing.y,facing.x);
	vec2 side=vec2(facing.x,-facing.y);
	float far=dot(depth,p.xy);
	vec2 screen=vec2(dot(side,p.xy),lens.x*far-lens.y*p.z);
	distance_to_eye=far*lens.y+p.z*lens.x;
	// In the compatibility renderer near is +1 and far is -1.
	POSITION=vec4((screen-aperture.xy)*aperture.zw,distance_to_eye/INK_RANGE,1.);
	grain=vec3(dot(side,normal.xy),dot(depth,normal.xy),normal.z);
	paint=vec2(UV.y,UV2.y);
	burnish=UV2.x;
	station=VERTEX.x;
	height=p.z;
}

void fragment() {
	// Sunburst plants a solid blade in the floor. Keep the portion
	// below the paving out of both the visible and shadow passes.
	if (on_deck && height < -.04) { discard; }
	ALBEDO=enamel(grain,lens,paint,burnish,station,flare,time_of_day,distance_to_eye,stature);
}
