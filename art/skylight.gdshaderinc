uniform bool meadow = false;
uniform bool city = false;
uniform vec4 to_plan = vec4(1.,0.,0.,1.);
uniform vec2 plan_offset;
vec2 plan(vec2 p) {
	return mat2(to_plan.xy,to_plan.zw)*p+plan_offset;
}
// The same world-space shafts fall across stone, water and overhanging boughs.
// Cool skylight in the umbra, amber rim in the sun, silver in the vault.
// x is direct irradiance and y is the light scattered in the shaft.
vec2 sky_field(vec2 pos, float time) {
	if (city) {
		// Low sun between the tall roofs. Broad patches of warm stone
		// contain sharp slits from the tracery and soft drifting haze.
		float lane = pos.x-.78*pos.y;
		float veil = sin(lane*.008+pos.y*.006+time*.21);
		float gap = smoothstep(-.66,.86,sin(lane*.0076+.94)+veil*.43);
		float rays = sin(lane*.038+.31*veil)+.39*sin(lane*.074-time*.14);
		float shaft = smoothstep(.02,1.27,rays);
		float filigree = smoothstep(.76,1.19,sin(lane*.134+veil*.43)+.28*rays);
		float sun = gap*(.45+.32*shaft+.15*filigree);
		return vec2(.14+sun,.008+gap*(.019+.061*shaft+.035*filigree));
	}
	float x = pos.x-.57*pos.y-310.;
	float drift = sin(x*.013+time*.33);
	float opening = sin(x*.0091+.83+drift*.51)+.45*sin(pos.y*.012-x*.003+time*.16);
	float gap = smoothstep(-.63,.93,opening);
	float streak = sin(x*.042+drift*.74) + .36*sin(x*.085-time*.11);
	float shaft = smoothstep(.18,1.12,streak);
	float thread = smoothstep(.77,1.27,sin(x*.119+.4*drift)+.39*streak);
	// Thin breaks through the canopy drift over the broad light field
	// at a slightly faster pace. Keep this phase common to all receivers.
	float penumbra = sin(x*.027-time*.46+drift+streak*.32);
	float beam = gap*(.56+.35*shaft+.18*thread+.07*penumbra);
	if (meadow) {
		float clouds = .5+.5*sin(pos.x*.004+pos.y*.008+time*.29);
		return vec2(.31+.33*beam+.35*clouds, gap*(.018+.032*shaft+.014*thread));
	}
	return vec2(beam, (.015+.075*shaft+.04*thread)*gap);
}

vec3 sky_key(float night) {
	if (city) return vec3(1.,.724,.39);
	return mix(vec3(1.,.79,.49),vec3(.42,.69,1.),night);
}

vec3 skylight(vec3 base, vec2 pos, float time, float night) {
	vec2 field = sky_field(pos,time);
	vec3 ambient = mix(vec3(.48,.62,.78),vec3(.57,.59,.79),night);
	vec3 key = sky_key(night);
	if (city) ambient = vec3(.588,.658,.788);
	if (meadow) ambient = vec3(.56,.64,.78);
	vec3 direct = base*(ambient + field.x*key*.83);
	// Gently roll bright grain and silver bevels into the highlights
	// instead of losing the brightest warm and cool palette steps.
	vec3 result = direct + key*field.y + vec3(.009,.014,.026);
	vec3 excess = max(result-.81,vec3(0.));
	return min(result,vec3(.81)) + excess/(1.+excess*3.1);
}
