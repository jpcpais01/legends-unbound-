// Four local emitters, shared by the stone and character passes.
// xy is the foot of the effect, z the inverse radius, w the source height.
uniform vec4 lamps[4];
uniform vec4 hues[4];
uniform int lamp_count = 0;
uniform vec3 gate;
uniform vec3 threshold_hue;
uniform vec4 wave;
uniform vec3 wave_color;

// Analytic light bounds from lamplight.gd. A zero grid also allows
// isolated materials to draw without the arena's spatial index.
uniform highp int light_bins[28];
uniform highp vec4 light_grid;
int candidates(vec2 point) {
	if (light_grid.z<=0.) return 65535;
	ivec2 cell = ivec2(clamp((point-light_grid.xy)*light_grid.zw,vec2(0.),vec2(15.,11.)));
	return light_bins[cell.x] & light_bins[16+cell.y];
}

// Surface normals point out of a sprite's silhouette in screen space.
// The floor receives a wider pool as a light rises above it.
vec3 radiance(vec2 point, float elevation, vec2 normal) {
	vec3 light = vec3(0.);
	int active_bits = lamp_count>0 ? (candidates(point) & 15) : 0;
	for (int i=0; i<lamp_count && active_bits!=0; i++) {
		bool present = (active_bits & 1)!=0;
		active_bits = active_bits >> 1;
		if (!present) continue;
		vec4 lamp = lamps[i];
		vec2 delta = point - lamp.xy;
		delta.y = (delta.y + lamp.w * elevation) * (1.55 - .64 * elevation);
		float h = lamp.w*lamp.z*(1.-elevation);
		float d = dot(delta,delta);
		float f = 1. - d*lamp.z*lamp.z/(1.+h*h);
		if (f<=0.) continue;
		float edge = max(0.,dot(normal,-delta)*inversesqrt(d+36.));
		light += hues[i].rgb * (hues[i].w*f*f*(1.+2.35*edge)/(1.+h*h));
	}
	if (gate.z>0. && elevation>0.) {
		vec2 delta = point-gate.xy;
		delta.y = (delta.y+88.)*.64;
		float d = dot(delta,delta);
		float f = max(0.,1.-d/31684.);
		float edge = max(0.,dot(normal,-delta)*inversesqrt(d+36.));
		light += threshold_hue*(f*f*(.40+.91*edge));
	}
	if (wave.w>0. && elevation>0.) {
		vec2 delta = point-wave.xy+vec2(0.,39.);
		delta.y *= 1.754;
		float inner = max(0.,wave.z-76.);
		float outer = wave.z+76.;
		float dist_sq = dot(delta,delta);
		if (dist_sq>=inner*inner && dist_sq<=outer*outer) {
			float gap = length(delta)-wave.z;
			float wrap = 1.-smoothstep(4.,76.,abs(gap));
			light += wave_color*wave.w*wrap*(.61+.82*max(0.,normal.y));
		}
	}
	return min(light, vec3(2.1));
}

// Architectural emitters have their own budget, independent of spells.
// Broad pools spread with height. A lamp grazes raised surfaces at its
// projected centre and catches the edge facing it on a passing figure.
uniform vec4 fixtures[12];
uniform vec4 tints[12];
uniform int fixture_count = 0;
vec3 fixture_light(vec2 point, float elevation, vec2 normal) {
	vec3 sum = vec3(0.);
	int active_bits = fixture_count>0 ? (candidates(point) >> 4) : 0;
	for (int i=0; i<fixture_count && active_bits!=0; i++) {
		bool present = (active_bits & 1)!=0;
		active_bits = active_bits >> 1;
		if (!present) continue;
		vec4 source = fixtures[i];
		vec2 d = point-source.xy;
		d.y = (d.y+source.w*elevation)*(1.43-.52*elevation);
		float h = source.w*source.z*(1.-elevation);
		float r2 = dot(d,d);
		float falloff = 1.-r2*source.z*source.z/(1.+h*h);
		if (falloff<=0.) continue;
		float facet = max(0.,dot(-d,normal)*inversesqrt(r2+81.));
		sum += tints[i].rgb*(tints[i].a*falloff*falloff*(1.+facet*1.52)/(1.+h*h));
	}
	return min(sum,vec3(1.15));
}
