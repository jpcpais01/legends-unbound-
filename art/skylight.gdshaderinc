uniform bool meadow = false;
uniform vec4 to_plan = vec4(1.,0.,0.,1.);
uniform vec2 plan_offset;
vec2 plan(vec2 p) {
	return mat2(to_plan.xy,to_plan.zw)*p+plan_offset;
}
// The same world-space shafts fall across stone, water and overhanging boughs.
// Cool skylight in the umbra, amber rim in the sun, silver in the vault.
// x is direct irradiance and y is the light scattered in the shaft.
vec2 sky_field(vec2 pos, float time) {
	float x = pos.x-.57*pos.y-310.;
	float drift = sin(x*.013+time*.33);
	float opening = sin(x*.0091+.83+drift*.51)+.45*sin(pos.y*.012-x*.003+time*.16);
	float gap = smoothstep(-.63,.93,opening);
	float streak = sin(x*.042+drift*.74) + .36*sin(x*.085-time*.11);
	float shaft = smoothstep(.18,1.12,streak);
	float thread = smoothstep(.77,1.27,sin(x*.119+.4*drift)+.39*streak);
	float beam = gap*(.56+.35*shaft+.18*thread);
	if (meadow) {
		float clouds = .5+.5*sin(pos.x*.004+pos.y*.008+time*.29);
		return vec2(.37+.32*beam+.29*clouds, gap*(.02+.039*shaft));
	}
	return vec2(beam, (.015+.075*shaft+.04*thread)*gap);
}

vec3 sky_key(float night) {
	return mix(vec3(1.,.79,.49),vec3(.42,.69,1.),night);
}

vec3 skylight(vec3 base, vec2 pos, float time, float night) {
	vec2 field = sky_field(pos,time);
	vec3 ambient = mix(vec3(.48,.62,.78),vec3(.57,.59,.79),night);
	vec3 key = sky_key(night);
	if (meadow) ambient = vec3(.56,.64,.78);
	vec3 direct = base*(ambient + field.x*key*.83);
	return direct + key*field.y + vec3(.009,.014,.026);
}
