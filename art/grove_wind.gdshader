shader_type canvas_item;
render_mode unshaded;
uniform highp float time;
uniform float gust;
uniform float dawn;
uniform bool near_layer;

void fragment() {
	vec2 p = UV*vec2(1560.,720.)-vec2(300.,90.);
	float phase = time*2.25 - p.x*.034;
	float wind = gust*(.6 + sin(phase) + .38*sin(phase*1.6+time*.84+p.y*.052));
	vec2 shift = vec2(0.);
	float shine = 0.;
	if (near_layer) {
		if (p.y < 300.) {
			// Weight bends toward the unsupported ends of the branch.
			float flex = smoothstep(-225.,130.,min(p.x,960.-p.x));
			shift = flex*vec2(9.5*wind,5.6*cos(phase+p.y*.021)*gust+1.6*wind);
			float flutter = sin(p.x*.12+p.y*.09-time*4.4);
			shift += flex*gust*vec2(1.7,-1.3)*flutter;
			shine = .25*flutter*gust;
		} else {
			float h = 448.-max(p.x-858.,0.)*.14-p.y;
			float bend = smoothstep(0.,46.,h);
			shift = vec2(bend*(4.*wind+1.3*sin(phase*4.)),bend*abs(wind)*1.7);
			shine = bend*.3*wind;
		}
	} else {
		// Follow the tree line. Fall off above the rock shelf and the boots.
		float height = p.y+.56*max(470.-p.x,p.x-785.);
		float flex = (1.-smoothstep(375.,490.,height))*(1.-smoothstep(355.,408.,p.y));
		shift.x = flex*(wind*4.6+.65*sin(phase*2.+p.y*.09));
	}
	vec4 plant = texture(TEXTURE, UV-shift*TEXTURE_PIXEL_SIZE);
	// Let the lifted needles along the edge of the pass pick up
	// amber light. Leave blue in the shadow of each layer.
	float exposure = smoothstep(.057,.22,plant.r) * (1.-smoothstep(408.,518.,p.y));
	float facing = 1.-smoothstep(85.,320.,abs(p.x-625.));
	if (near_layer) {
		facing = .38*(1.-smoothstep(160.,238.,p.y));
	}
	vec3 light = vec3(.26,.124,.045)*exposure*facing*(.55+.45*dawn);
	COLOR = vec4((plant.rgb+light)*(1.+shine),plant.a);
}
