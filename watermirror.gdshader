shader_type canvas_item;
render_mode unshaded;

// A view from under the water, with the same metal, cloth and depth
// tests as above. Distortion stays in the pool and dies out at contact.
uniform sampler2D field : filter_linear, repeat_disable;
uniform sampler2D waves : filter_linear, repeat_enable;
#include "res://miniature.gdshaderinc"
uniform vec2 span;
uniform vec2 offset;
uniform float phase;
uniform int costume;
varying vec4 tint;
varying float height;
varying flat int bank;

void vertex() {
	tint=COLOR;
	height=-VERTEX.y;
	bank=costume;
	if (tint.r>=16.) {
		int species=int(floor(tint.r/16.));
		bank=201+species;
		tint.r-=16.*float(species);
	}
}
void fragment() {
	vec2 at=SCREEN_UV*span+offset;
	float mask=texture(field,at).r;
	vec2 line=vec2(floor(at.x*544.)*.004,floor(at.y*272.)*.008);
	vec3 flow=texture(waves,line+vec2(.0,phase*.012)).rgb;
	float d=clamp(height/162.,0.,1.);
	float w=smoothstep(.0,.43,d);
	float dx=w*(1.72*sin(height*.21+phase)+1.02*cos(height*.64+phase*.75)+1.96*(flow.g-.5));
	vec2 px=TEXTURE_PIXEL_SIZE;
	vec2 q=UV-vec2(dx*px.x,0.);
	vec4 raw=texture(TEXTURE,q);
	vec4 sample_ink=trace_ink(raw, texture(TEXTURE,q+vec2(px.x,0.)),texture(TEXTURE,q-vec2(px.x,0.)),
			texture(TEXTURE,q+vec2(0.,px.y)),texture(TEXTURE,q-vec2(0.,px.y)),bank);
	// The underside stores eye depth, so we can recover true height
	// above the pool. A point dipped beside a boot should stay clear
	// even when it projects a long way in front of it.
	float z=(height-.695*((raw.g*255.-143.)/.70))/(1.+.695*.695);
	float altitude=raw.a<.5 || is_silk(raw) ? d : clamp(z/162.,0.,1.);
	float strength=1.-smoothstep(.19,1.,mix(altitude,d,.21));
	float glint=bank<7 && raw.a>.5 && component_id(raw)==2 ? .085 : .0;
	float gloss=clamp(.268+glint+.54*flow.r-.141*flow.g,.155,.613);
	vec3 dyed=vec3(.14,.41,.42)*.16+sample_ink.rgb*tint.rgb*vec3(.79,.963,1.);
	COLOR=vec4(dyed,tint.a*sample_ink.a*mask*gloss*strength);
}
