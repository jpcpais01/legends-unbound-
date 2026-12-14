// Four local emitters, shared by the stone and character passes.
// xy is the foot of the effect, z the inverse radius, w the source height.
uniform vec4 lamps[4];
uniform vec4 hues[4];
uniform int lamp_count = 0;

vec3 radiance(vec2 point, float elevation) {
	vec3 light = vec3(0.);
	for (int i=0; i<lamp_count; i++) {
		vec4 lamp = lamps[i];
		vec2 delta = point - lamp.xy;
		delta.y = (delta.y + lamp.w * elevation) * (1.55 - .64 * elevation);
		delta *= lamp.z;
		float f = max(0., 1. - dot(delta,delta));
		light += hues[i].rgb * (hues[i].w*f*f);
	}
	return min(light, vec3(1.25));
}
