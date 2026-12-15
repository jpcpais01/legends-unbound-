shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Count the live equipment and body pixels once, even where several trees
// overlap. The mask stores how many of the five depth slices each face hides.
uniform sampler2D hero_pose : filter_nearest, repeat_disable;
uniform sampler2D blockers : filter_nearest, repeat_disable;
uniform vec2 tile;

void fragment() {
	ivec2 corner = ivec2(FRAGCOORD.xy)*15;
	ivec2 counts = ivec2(0);
	for (int y=0;y<15;y++) {
		for (int x=0;x<15;x++) {
			ivec2 p = corner + ivec2(x,y);
			vec4 code = texelFetch(hero_pose,ivec2(tile)+p,0);
			if (code.a<.5) continue;
			counts.y++;
			float z = ((code.b-.5)*384.-.5*max(0.,197.5-float(p.y)))*.4;
			float slice = step(-25.,z)+step(-9.,z)+step(9.,z)+step(25.,z);
			float layers = round(texelFetch(blockers,p,0).r*5.);
			if (slice<layers) counts.x++;
		}
	}
	// 15 by 15 keeps both counters lossless in ordinary RGBA8.
	COLOR = vec4(vec2(counts)/255.,0.,1.);
}
