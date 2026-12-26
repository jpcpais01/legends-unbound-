shader_type canvas_item;
render_mode unshaded;

// The real packed pose is projected from the heel line onto the pond.
// Vary surface coverage in strips rather than shifting texture coordinates
// through the edge of a cropped cel into a neighbouring pose.
uniform sampler2D field : filter_linear, repeat_disable;
uniform sampler2D waves : filter_linear, repeat_enable;
uniform sampler2D swatches : source_color, filter_nearest, repeat_disable;
uniform vec2 span;
uniform vec2 offset;
uniform float phase;
uniform int costume;
varying vec4 tint;
varying float height;
varying flat float silk;

void vertex() {
	tint=COLOR;
	height=-VERTEX.y;
	silk=step(.004,TEXTURE_PIXEL_SIZE.x);
	float w=min(1.,abs(height)*.019);
	VERTEX.x+=w*(3.*sin(height*.21+phase)+2.*cos(height*.64+phase*.75));
}
void fragment() {
	vec2 at = SCREEN_UV * span + offset;
	float mask = texture(field,at).r;
	vec2 line = vec2(floor(at.x*544.)*.004,floor(at.y*272.)*.008);
	vec3 flow = texture(waves,line+vec2(.0,phase*.012)).rgb;
	float depth = clamp(height / 140., 0., 1.);
	vec4 sample_ink = texture(TEXTURE,UV);
	if (silk < .5) {
		sample_ink = texelFetch(swatches,ivec2(int(sample_ink.r*255.+.5),costume),0);
	}
	float gloss = clamp(.24+.54*flow.r-.18*flow.g,0.,.56);
	float strength = smoothstep(1.,24.,height)*(1.-smoothstep(.76,1.,depth));
	vec3 dyed = vec3(.14,.41,.42)*.18 + sample_ink.rgb*tint.rgb*vec3(.76,.94,.98);
	COLOR=vec4(dyed,tint.a*sample_ink.a*mask*gloss*strength);
}
