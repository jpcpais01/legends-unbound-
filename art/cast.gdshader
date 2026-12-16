shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float wind;
// Shared by the hero's mantle and crest. x is lateral drag, y is the
// airspeed along the spine and z is the last braking impulse.
uniform vec3 drape;
uniform float footbeat;
uniform float soak;
varying float damp;
uniform float sweep;
varying vec2 metal;
varying float distance_out;

void vertex() {
	vec3 p = VERTEX;
	float tag = floor(UV.x/16.);
	metal = vec2(mod(UV.x,16.),UV.y);
	// Attachment vertices at the neckline and crest stay fixed. Travelling
	// waves in the free edges are evaluated before depth testing.
	damp = 0.;
	if (tag == 1.) {
		// Track the wet seam in the resting cloth, before wind and turns.
		// The scalloped edge and embroidered trim carry the same dye.
		float seam = 73.+p.z+1.4*sin(p.x*.62)+.8*cos(p.x*1.25);
		damp = smoothstep(0.,12.,soak)*smoothstep(-2.,3.,soak-seam);
		float t = clamp(-p.z/62.,0.,1.);
		float v = wind*3.1 - t*4.6 + p.x*.09;
		// Keep the whole cloth on one continuous curve. The receding
		// waterline affects the dye only, never the positions of vertices.
		float drag = clamp(drape.y,0.,1.08);
		float wave = sin(footbeat - t*3.1);
		float curl = drape.x*(.52+.48*t);
		float braking = drape.z*(1.-t*.32);
		float edge = t*t;
		// Arc the cloth around the turn. The outside corner flares,
		// the inside corner tucks, and the neck seam never moves.
		p.z += edge*(drag*(18.+3.7*wave)+1.9*sin(v*1.7)+4.*abs(sweep)
			+ curl*p.x*.27 + braking*6.);
		p.x += t*(sin(v)*3.+sin(v*1.72)*1.6)+edge*(4.+12.*sweep
			+ 19.*curl + 2.8*drag*cos(.5*footbeat-t*1.9));
		p.y -= edge*(3.+4.*cos(v)+6.*abs(sweep)
			+ drag*(28.+3.4*wave) - 6.*braking);
	}
	if (tag == 2.) {
		float t = clamp((-p.y-3.)/26.,0.,1.);
		p.x += t*(2.5*sin(4.*wind-3.*t)+sweep*6.)+t*t*10.*drape.x;
		p.z += t*t*(3.3*sin(5.*wind-4.*t)+drape.y*(9.+3.*sin(footbeat-2.*t))
			+ 4.*drape.z);
	}
	if (tag == 4.) {
		float t = max(0.,1.-p.z/45.);
		p.x += t*3.6*sin(3.*wind+p.y*.19);
		p.y -= t*3.5*(1.+cos(2.*wind+p.x*.18));
	}
	VERTEX = p;
	distance_out = (MODEL_MATRIX*vec4(p,1.)).z;
}

void fragment() {
	// Curved castings have continuous normals, while bevels, gems and
	// cut edges keep a separate normal per face. Quantize after lighting.
	vec3 normal = normalize(NORMAL);
	if (normal.z<0.) normal *= -1.;
	// The large planes take one shadow, midtone or light. Only polished
	// edges facing the key receive the small, brightest highlight.
	vec3 key = normalize(vec3(-.72,.8,.36));
	float sun = dot(normal,key);
	float shine = dot(normal,normalize(vec3(-.48,.46,.78)));
	float band = 1.+step(-.23,sun)+step(.26,sun)+step(.73,sun);
	float polish = step(metal.x,2.1);
	float light = band + metal.y + polish*(step(.92,shine)+step(.982,shine));
	// Color keys on the embroidered cloth, eye slit and enamels refer
	// directly to the palette. World light is applied after compositing.
	if (metal.y>=10.) light = metal.y-10.;
	float tone = clamp(floor(light+.5),0.,6.);
	// Three channels carry ramp, shade and depth to the pixel compositor.
	vec3 code = vec3(metal.x/10., tone/7., .5+distance_out/384.);
	// A ramp spans 0.1. Use its low bits for moisture without changing
	// the nearest palette entry or the depth used for occlusion.
	code.r += damp*.039;
	ALBEDO = OUTPUT_IS_SRGB ? code : pow(code,vec3(2.2));
}
