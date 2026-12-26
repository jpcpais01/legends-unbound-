shader_type canvas_item;
render_mode unshaded;

// Only the Courier's L8 pages use the ink table. Select them once per
// vertex, keeping the regular draw order for the blade, cloak and scenery.
uniform sampler2D swatches : source_color, filter_nearest, repeat_disable;
uniform int costume;
uniform vec2 first_page;
uniform vec2 second_page;
uniform vec2 third_page;
uniform vec2 relief_page;
uniform vec2 fire_page;
uniform sampler2D fire_ink : source_color, filter_nearest, repeat_disable;
uniform vec4 view_span;
uniform vec2 eye_line;
uniform vec4 lantern;
uniform vec4 strike;
uniform vec3 strike_color;
uniform float observatory;
varying flat float lookup;
varying vec4 tint;

bool matches_page(vec2 texel, vec2 extent) {
	// Leave room for reduced-precision reciprocal sizes on mobile. The
	// art build reserves this small band around each indexed page.
	return all(lessThan(abs(texel * extent - vec2(1.0)), vec2(0.0015)));
}

void vertex() {
	lookup = float(matches_page(TEXTURE_PIXEL_SIZE, first_page) ||
				   matches_page(TEXTURE_PIXEL_SIZE, second_page) ||
				   matches_page(TEXTURE_PIXEL_SIZE, third_page));
	if (matches_page(TEXTURE_PIXEL_SIZE, relief_page)) { lookup = 2.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, fire_page)) { lookup = 3.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(384.0))) { lookup = 4.0; }
	tint = COLOR;
}

// Estimate a wrapped edge and a tight specular line from the same
// quantised facet. Costs no extra texture reads or screen copies.
float glancing(vec2 normal, vec2 ray, float reach) {
	float q = dot(ray, ray) * reach;
	float falloff = max(0.0, 1.0 - q);
	float incidence = max(0.0, dot(normal, ray) * inversesqrt(dot(ray, ray) + 3600.0));
	float shimmer = incidence * incidence;
	return falloff * falloff * (0.13 + incidence * 0.53 + shimmer * shimmer * 0.71);
}

void fragment() {
	if (lookup > 3.5) {
		// Silk has already been separated in front of and behind the
		// spine. Keep a little light in front of the mask at grazing
		// angles, where a foreshortened stroke can cross both eyes.
		vec2 d = (SCREEN_UV * view_span.xy + view_span.zw - eye_line) * vec2(1.0, .867);
		COLOR.a *= .19 + .81 * smoothstep(59., 1225., dot(d,d));
	} else if (lookup > 2.5) {
		// Red is the phase between two consecutive cels on the fire
		// strip. Mix heat before looking up the color of the flame.
		vec2 next_uv = vec2(UV.x, fract(UV.y + 1.0 / 21.0));
		float heat = mix(texture(TEXTURE, UV).r, texture(TEXTURE, next_uv).r, tint.r);
		int slot = clamp(int(heat * 255.0 + 0.5), 0, 13);
		vec4 ember = texelFetch(fire_ink, ivec2(slot, 0), 0);
		COLOR = vec4(ember.rgb, ember.a * tint.a);
	} else if (lookup > 1.5) {
		vec4 surface = texture(TEXTURE, UV);
		float code = max(0.0, floor(surface.a * 255.0 + 0.5) - 1.0);
		vec3 dye = surface.rgb * tint.rgb;
		if (view_span.x > 0.0) {
			float row = floor(code / 15.0);
			vec2 n = (vec2(code - 15.0 * row, row) - vec2(7.0)) / 7.0;
			n.x *= sign(dFdx(UV.x));
			vec2 world = SCREEN_UV * view_span.xy + view_span.zw;
			float light = max(dye.r, max(dye.g, dye.b));
			float emit = smoothstep(0.61, 0.97, light);
			float sky = max(0.0, dot(n, vec2(0.44, -0.897)));
			vec3 moon = mix(vec3(0.055, 0.106, 0.174), vec3(0.19, 0.101, 0.064), observatory);
			vec3 bounce = moon * sky * sky;
			bounce += vec3(0.15, 0.58, 0.91) * glancing(n, lantern.xy - world, lantern.z) * lantern.w;
			bounce += strike_color * glancing(n, strike.xy - world, strike.z) * strike.w;
			// Leave creases dark and let polished edges pick up the sky.
			dye += (0.15 + 0.46 * light) * smoothstep(0.025, 0.15, light) * bounce;
			dye += (dye + vec3(0.22)) * emit * 0.105;
		}
		COLOR = vec4(dye, tint.a * step(0.002, surface.a));
	} else if (lookup > 0.5) {
		int slot = int(texture(TEXTURE, UV).r * 255.0 + 0.5);
		COLOR = tint * texelFetch(swatches, ivec2(slot, costume), 0);
	}
}
