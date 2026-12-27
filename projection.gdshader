shader_type canvas_item;
render_mode unshaded;

// The deck mask and its luma are baked from the very same surface as the
// pavement. Only the small quads for shadows and ground magic sample it.
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 span;
uniform vec2 offset;
uniform bool silhouette = false;
uniform vec2 omen_page;
uniform sampler2D pigment : source_color, filter_nearest, repeat_disable;
varying flat float omen;
varying vec4 tint;

void vertex() {
	omen = float(all(lessThan(abs(TEXTURE_PIXEL_SIZE * omen_page - vec2(1.0)), vec2(.0015))));
	if (all(lessThan(abs(TEXTURE_PIXEL_SIZE * vec2(1536.,1576.) - vec2(1.)), vec2(.0015)))) { omen = 10.; }
	if (all(lessThan(abs(TEXTURE_PIXEL_SIZE * vec2(1088.,2176.) - vec2(1.)), vec2(.0015)))) { omen = 14.; }
	tint = COLOR;
}

void fragment() {
	vec2 deck = texture(field, SCREEN_UV * span + offset).rg;
	if (silhouette) {
		// The Courier and Oryn carry painted, one-channel shadows.
		// Moving enemies use isolated tiles of the live silhouette.
		float shade = COLOR.r*COLOR.a;
		if (tint.g>5.) {
			// A travelling harpoon shares the ray's palette index page.
			shade=step(.002,texture(TEXTURE,UV).r)*tint.a;
		} else if (tint.g>3.) {
			vec2 d=TEXTURE_PIXEL_SIZE*.72;
			float a=texture(TEXTURE,UV+d).a+texture(TEXTURE,UV-d).a;
			d.y=-d.y;
			float b=texture(TEXTURE,UV+d).a+texture(TEXTURE,UV-d).a;
			shade=COLOR.a*.28+(a+b)*.18*tint.a;
		}
		COLOR=vec4(.026,.016,.067,shade);
	} else if (omen > 0.5) {
		// Painted roots and sword sockets sit in the same layer as
		// the floor pulse. They share the actors' lossless ink.
		int slot = int(texture(TEXTURE, UV).r * 255.0 + .5);
		COLOR = tint * texelFetch(pigment, ivec2(slot, int(omen)), 0);
	}
	COLOR.a *= deck.r;
	// Keep the material visible through bright etched lines. Do not
	// brighten normal contact shadows in the seams.
	COLOR.rgb *= mix(0.73, 1.15, smoothstep(0.07, 0.39, deck.g));
}
