uniform bool meadow = false;
uniform bool city = false;
uniform bool vault_night = false;
uniform bool coast = false;
uniform bool wind_light = true;
uniform sampler2D clerestory : filter_linear, repeat_disable;
uniform float sky_row;
uniform sampler2D light_field : filter_linear, repeat_disable;
uniform vec2 map_origin;
uniform vec2 map_span;
uniform vec4 to_plan = vec4(1.,0.,0.,1.);
uniform vec2 plan_offset;
vec2 plan(vec2 p) {
	return mat2(to_plan.xy,to_plan.zw)*p+plan_offset;
}
// Each region has its own cloud breaks and finite openings. Only those
// openings catch suspended mist. The blue channel carries river bounce.
vec3 sky_sample(vec2 pos,float time) {
	vec2 uv = (plan(pos)-map_origin)/map_span;
	vec2 drift = vec2(0.);
	if (wind_light && !vault_night) {
		drift = vec2(sin(time*.16+pos.y*.003),sin(time*.12+pos.x*.005))*(meadow ? .022 : .002);
	}
	vec2 cell = clamp(uv+drift,vec2(.002),vec2(.998));
	vec3 field = texture(clerestory,vec2(cell.x,(cell.y+sky_row)/6.)).rgb;
	// Painted limestone and white sand need room for the brighter
	// reflections from glass and flames. Keep them below the sunlit sky.
	if (city || coast) field.r *= .82;
	float dust = wind_light ? .91+.09*sin(time*.45+pos.x*.023-pos.y*.007) : 1.;
	return vec3(field.r,field.g*dust,field.b);
}
// The shared ray projects from a raised screen pixel to the receiver.
// Heights in the light map are premultiplied by silhouette coverage.
const vec2 FLOOR_RAY = vec2(.38,1.38);
float cover_at(vec2 point, float height, float bias) {
	vec2 uv = (plan(point+height*FLOOR_RAY)-map_origin)/map_span;
	vec2 mask = texture(light_field,uv).rg;
	float blocker = mask.g*1020./max(.0039,mask.r);
	return mask.r*smoothstep(bias-5.,bias+8.,blocker-height);
}

// Match the opacity of a knight's projected silhouette. Lamp and spell
// light are added separately, after removing directional light.
float cast_weight(float sun) {
	return clamp(.165+.455*sun,.165,.58);
}

vec2 sky_field(vec2 pos,float time) {
	vec3 light = sky_sample(pos,time);
	return vec2(light.r+.18*light.g,light.g*.065);
}

vec3 sky_key(float night) {
	if (city) return vec3(1.,.766,.466);
	if (coast) return vec3(1.,.876,.676);
	return mix(vec3(1.,.806,.514),vec3(.445,.722,1.),night);
}

vec3 sky_ambient(float night) {
	if (city) return vec3(.606,.674,.804);
	if (meadow) return vec3(.590,.659,.775);
	if (coast) return vec3(.596,.695,.803);
	return mix(vec3(.526,.655,.785),vec3(.557,.593,.810),night);
}

vec3 sky_color(vec3 base,vec2 field,float night) {
	vec3 key = sky_key(night);
	vec3 result = base*(sky_ambient(night)+field.x*key*.83) + key*field.y + vec3(.009,.014,.026);
	vec3 excess = max(result-.81,vec3(0.));
	return min(result,vec3(.81)) + excess/(1.+excess*3.1);
}

vec3 skylight(vec3 base,vec2 pos,float time,float night) {
	vec3 field = sky_sample(pos,time);
	vec3 result = sky_color(base,vec2(field.r+.18*field.g,field.g*.065),night);
	return result+vec3(.009,.065,.080)*field.b*(base+.18);
}
