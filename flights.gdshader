shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://orthograph.gdshaderinc"
#include "res://enamel.gdshaderinc"

// A page contains visible and shadow impressions from the same
// MultiMesh. Each projection has its own padded rectangle on that page.
uniform vec2 pixel;
varying flat vec2 paint;
varying vec3 grain;
varying vec3 sample_at;
varying flat vec2 temper;
varying float margin;

void vertex() {
	mat3 rig=mat3(MODEL_MATRIX);
	vec3 p=rig*VERTEX;
	vec3 anchor=MODEL_MATRIX[3].xyz;
	bool cast=INSTANCE_CUSTOM.x<.5;
	vec2 at=vec2(p.x,.695*p.y);
	if (cast) {
		at+=vec2(.48,.31)*p.z;
		at*=.5;
	} else {
		at.y-=p.z;
	}
	// Cable eyes in one stamp interlock in three dimensions. At a
	// given screen point the higher of two eyes is always the nearer.
	bool link=UV2.y>14.5;
	float z=link ? anchor.z+p.z : (cast ? p.z : p.y+.695*p.z);
	POSITION=vec4((at+anchor.xy)*pixel-vec2(1.),z/INK_RANGE,1.);
	// Inverse transpose, with the determinant removed.
	grain=mat3(cross(rig[1],rig[2]),cross(rig[2],rig[0]),cross(rig[0],rig[1]))*NORMAL;
	paint=vec2(UV.y,UV2.y);
	sample_at=vec3(UV2.x,-VERTEX.x,z);
	temper=INSTANCE_CUSTOM.yz;
	// Reveal a shaft from its tip back and bury a blade below the
	// same stone that catches its shadow.
	margin=min(p.z+anchor.z+.04,VERTEX.x+INSTANCE_CUSTOM.w*256.);
}

void fragment() {
	if (margin<.0) { discard; }
	vec3 tone=enamel(grain,vec2(.695,1.),paint,sample_at.x,sample_at.y,temper.x,
			temper.y*2.,sample_at.z,1.);
	if (paint.y>14.5) { tone.g=(64.+round(clamp(sample_at.z,.0,191.)))/255.; }
	ALBEDO=tone;
}
