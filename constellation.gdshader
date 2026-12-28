shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://orthograph.gdshaderinc"

uniform sampler2D constellation : filter_nearest, repeat_disable;
uniform vec2 facing;
uniform vec2 pixel;
uniform vec3 visible;
uniform vec3 sundial;
uniform vec3 loom;
varying flat int mask;
varying vec3 point;

void vertex() {
	vec2 across=vec2(facing.x,-facing.y);
	vec2 depth=vec2(facing.y,facing.x);
	float far=dot(depth,VERTEX.xy);
	float z=far+.695*VERTEX.z;
	vec2 screen=vec2(dot(across,VERTEX.xy),.695*far);
	mask=INSTANCE_ID;
	vec3 projection=visible;
	if (mask!=0) {
		projection=sundial;
		screen+=vec2(.48,.31)*VERTEX.z;
	} else {
		screen.y-=VERTEX.z;
	}
	point=vec3(screen,z);
	POSITION=vec4((screen*projection.z+projection.xy)*pixel,z/INK_RANGE,1.);
}

void fragment() {
	vec3 grain=cross(dFdx(point),dFdy(point));
	float slot=round(texture(constellation,UV).r*255.);
	if (slot<.5) { discard; }
	if (mask!=0) {
		ALBEDO=vec3(1.);
	} else {
		vec3 n=normalize(grain)*sign(grain.z);
		float light=dot(n,vec3(-.562,-.703,.424));
		float shine=clamp(floor(15.87+light*11.+loom.x*4.),.0,31.);
		float z=clamp(round(point.z*(.70/loom.z))+143.,64.,255.);
		ALBEDO=vec3(64.+slot,z,224.+shine)/255.;
	}
}
