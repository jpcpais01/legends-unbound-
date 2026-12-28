// The colour table is small enough to stay resident for every costume.
// Preserve a one-pixel silhouette even when the edge turns towards us.
uniform sampler2D enamels : source_color, filter_nearest, repeat_disable;

// Steel uses ramps 0..23. Body layers use 0..11 and 24..31.
// Their packed high ramps can occupy the same channel without waste.
bool is_silk(vec4 p) {
	return p.b>223.5/255.;
}

int component_id(vec4 p) {
	return (int(p.b*255.+.5)-64)/10;
}

int enamel_index(vec4 p) {
	int k=max(0,int(p.r*255.+.5)-64);
	return k>=96 && component_id(p)>=4 ? k+96 : k;
}

float contour(vec4 c, vec4 a, bool feather) {
	// Ink the *far* side of a step. An overlap in the same piece
	// still catches a fine engraved line, e.g. behind a raised stud.
	float rise=(a.g-c.g)*255.;
	float piece=step(.5,abs(float(component_id(c)-component_id(a))));
	float cut=smoothstep(1.42,5.91,rise);
	float lip=smoothstep(.33,3.8,rise);
	float edge=step(.5,abs(floor(c.r*31.875+.0625)-floor(a.r*31.875+.0625)));
	// Hide and flight feathers have overlapping edges only a few
	// millimetres deep. A broad bevel would swallow the barbs. Put
	// a broken stroke behind the raised fold, never on its bright lip.
	float shade=max(cut*(.54+.46*piece),lip*edge*.49);
	if (feather) {
		float seam=smoothstep(1.09,3.54,rise);
		float layer=max(piece,edge);
		shade=max(shade,seam*(.72+.29*layer));
		shade=max(shade,layer*step(.5,rise)*.607);
	}
	return (is_silk(a) && !feather ? 0. : a.a*shade);
}

// Keep the built-in canvas sampler in the fragment entry point. The
// lighting and reflection materials share the exact same five samples.
#define MINIATURE(q,h,row) trace_ink(texture(TEXTURE,q), texture(TEXTURE,(q)+vec2((h).x,0.)), texture(TEXTURE,(q)-vec2((h).x,0.)), texture(TEXTURE,(q)+vec2(0.,(h).y)), texture(TEXTURE,(q)-vec2(0.,(h).y)), row)
vec4 trace_ink(vec4 c, vec4 a, vec4 b, vec4 d, vec4 e, int row) {
	if (c.a<.5) {
		float solid=max(max(a.a,b.a),max(d.a,e.a));
		return vec4(.024,.017,.068,solid);
	}
	if (is_silk(c) && row==209) {
		// Slots 96..191 are otherwise reserved for steel. The mantle
		// keeps its original pixels when it folds behind the bridle.
		int stamp=96+int(c.r*255.+.5)-64;
		vec4 stars=texelFetch(enamels,ivec2(stamp,row),0);
		float light=.726+float(int(c.b*255.+.5)-224)/63.;
		stars.rgb*=vec3(light,.19+.86*light,.31+.75*light);
		return stars;
	}
	if (is_silk(c)) {
		ivec2 thread=ivec2(c.rg*255.+.5)-ivec2(64,57);
		vec4 silk=texelFetch(enamels,thread,0);
		float light=.54+float(int(c.b*255.+.5)-224)/32.;
		silk.rgb*=vec3(light,light,.57+.464*light);
		if (row==6) { silk.rgb*=vec3(1.11,.48,.715); }
		return silk;
	}
	vec4 ink=texelFetch(enamels,ivec2(enamel_index(c),row),0);
	bool feather=row>=202 && row<211;
	float seam=max(max(contour(c,a,feather),contour(c,b,feather)),max(contour(c,d,feather),contour(c,e,feather)));
	ink.rgb=mix(ink.rgb,vec3(.031,.018,.081),.85*seam);
	return ink;
}
