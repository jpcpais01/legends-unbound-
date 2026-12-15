shader_type canvas_item;
render_mode unshaded;

uniform highp float time;
uniform float gust;
uniform vec2 breath;
uniform float strength = 1.0;
varying float facing;
varying float rim;

// Separate grids for the crest and mantle. Carry a travelling bend from
// each fastening out along the cloth. The ragged ends trail the top seam.
void vertex() {
	vec2 p = VERTEX;
	bool crest = p.y < 64.;
	float u = clamp((p.x-120.)/(crest ? 114. : 210.),0.,1.);
	float v = clamp((p.y-84.)/117.,0.,1.);
	float slack = crest ? u : min(1.,u+.17*v*v);
	float phase = time*(crest ? 6.5 : 4.25)-u*(crest ? 6.8 : 8.6)-v*1.52;
	float roll = sin(phase)+.29*sin(phase*1.84+time*.88);
	float swell = .38+.74*gust;
	float amplitude = strength*slack*(crest ? 7.5 : 22.);
	float lift = gust+(roll-.19)*swell;
	// Pull the free edge back as the folds deepen. Neither fastening
	// moves relative to its socket on the breathing knight.
	VERTEX.y += breath.y-amplitude*lift;
	VERTEX.x += breath.x+slack*strength*((crest ? 6. : 12.)*(gust-.76)+4.8*cos(phase));
	facing = slack*strength*(cos(phase)+.36*cos(phase*1.84+time*.88));
	rim = slack*gust;
}

void fragment() {
	vec2 p = UV/TEXTURE_PIXEL_SIZE;
	vec2 edge = clamp(fwidth(p)*.39,vec2(.16),vec2(.5));
	vec2 sample_at = floor(p-.5)+.5+smoothstep(.5-edge,.5+edge,fract(p-.5));
	vec4 thread = texture(TEXTURE,sample_at*TEXTURE_PIXEL_SIZE);
	thread.rgb *= 1.+.29*facing;
	thread.rgb += vec3(.24,.081,.017)*pow(max(0.,facing*.84),4.)*rim;
	COLOR = thread;
}
