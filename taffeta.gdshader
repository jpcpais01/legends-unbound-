shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://orthograph.gdshaderinc"

// One shared strip, 25 pairs of battens. Depth uses the identical
// plane as the hood, fingers, strap and sword in repousse.gdshader.
uniform vec4 hem[50];
uniform vec3 clasp;
uniform vec2 lens = vec2(.695,1.);
uniform vec4 aperture;
uniform int style;
uniform sampler2D threads : source_color, filter_nearest, repeat_disable;
varying vec2 pattern;
varying float value;
varying float height;

void vertex() {
	int k=int(VERTEX.x+.5);
	int prev=max(0,k-2);
	int next=min(48,k+2);
	vec3 fore=hem[next].xyz+hem[next+1].xyz;
	vec3 back=hem[prev].xyz+hem[prev+1].xyz;
	vec3 normal=normalize(cross(fore-back,hem[k+1].xyz-hem[k].xyz));
	vec4 rib=mix(hem[k],hem[k+1],VERTEX.z);
	vec3 p=clasp+rib.xyz+normal*UV.x;
	vec2 screen=vec2(p.x,lens.x*p.y-lens.y*p.z);
	POSITION=vec4((screen-aperture.xy)*aperture.zw,(lens.y*p.y+lens.x*p.z)/INK_RANGE,1.);
	pattern=VERTEX.yz*vec2(152.,32.);
	value=rib.w+.052*UV.x;
	height=p.z;
}

void fragment() {
	ivec2 stitch=clamp(ivec2(pattern),ivec2(0),ivec2(151,31));
	stitch.y+=32*style;
	if (height<.0 || texelFetch(threads,stitch+ivec2(0,7),0).a<.5) { discard; }
	// The range above the last enamel component (15) is unused.
	float sheen=round(clamp((value-.54)*32.,0.,31.));
	ALBEDO=vec3(vec2(stitch)+64.,224.+sheen)/255.;
}
