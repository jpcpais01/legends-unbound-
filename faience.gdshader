shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://orthograph.gdshaderinc"
#include "res://enamel.gdshaderinc"

uniform vec4 bones[144];
uniform vec2 facing;
uniform vec2 pixel;
uniform vec3 visible;
uniform vec3 sundial;
uniform bool reflecting=false;
uniform vec3 loom;
varying flat vec2 paint;
varying flat int mask;
varying vec3 grain;
varying vec4 point;

void vertex() {
	int n=int(UV.x+.5)*3;
	vec3 right=bones[n].xyz;
	vec3 ahead=bones[n+1].xyz;
	vec3 up=bones[n+2].xyz;
	vec4 source=vec4(VERTEX,1.);
	vec3 p=vec3(dot(bones[n],source),dot(bones[n+1],source),dot(bones[n+2],source));
	vec2 depth=vec2(facing.y,facing.x);
	vec2 side=vec2(facing.x,-facing.y);
	float far=dot(depth,p.xy);
	vec2 screen=vec2(dot(side,p.xy),.695*far);
	// Iona's second impression meets the pool from below. All other
	// figures use that instance for their oblique cast on the paving.
	mask=INSTANCE_ID==0 ? 0 : (reflecting ? 2 : 1);
	vec3 projection=mask==0 ? visible : sundial;
	float slope=mask==2 ? -.695 : .695;
	float z=far+slope*p.z;
	if (mask==1) {
		screen+=vec2(.48,.31)*p.z;
	} else {
		// Inverse-transpose axes retain the shape of the facets as
		// the chest expands or a row of primaries folds closed.
		vec3 normal=vec3(dot(cross(ahead,up),NORMAL),dot(cross(up,right),NORMAL),dot(cross(right,ahead),NORMAL));
		grain=vec3(dot(side,normal.xy),dot(depth,normal.xy),normal.z);
		screen.y=slope*far-p.z;
		paint=vec2(UV.y,UV2.y);
	}
	point=vec4(z,p.z,UV2.x,VERTEX.x);
	POSITION=vec4((screen*projection.z+projection.xy)*pixel,z/INK_RANGE,1.);
}

void fragment() {
	if (point.y<-.12) { discard; }
	if (mask==1) {
		ALBEDO=vec3(1.);
	} else {
		float mat=paint.x;
		float glow=mat==10. ? .158*loom.x : .0;
		if (mat==9. || mat==31.) {
			float seam=1.-smoothstep(.0,.11,abs(point.w*.05-loom.y));
			glow=-.068+.08*loom.x+.065*seam;
		}
		ALBEDO=enamel(grain,vec2(mask==2 ? -.695 : .695,1.),paint,point.z+glow,point.w,loom.x,loom.y,point.x,loom.z);
	}
}
