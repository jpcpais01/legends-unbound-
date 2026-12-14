shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float wind;
uniform float pace;
uniform float sweep;
varying vec2 metal;
varying vec3 grain;
varying float distance_out;

void vertex() {
	vec3 p = VERTEX;
	grain = p;
	float tag = floor(UV.x/16.);
	metal = vec2(mod(UV.x,16.),UV.y);
	// Attachment vertices at the neckline and crest stay fixed. Travelling
	// waves in the free edges are evaluated before depth testing.
	if (tag == 1.) {
		float t = clamp(-p.z/62.,0.,1.);
		float v = wind*3.1 - t*4.6 + p.x*.09;
		float drag = pace*t*t;
		p.x += t*(sin(v)*3.+sin(v*1.72)*1.6)+t*t*(4.+12.*sweep);
		p.y -= drag*29.+t*t*(3.+4.*cos(v)+6.*abs(sweep));
		p.z += drag*18.+t*t*(1.9*sin(v*1.7)+4.*abs(sweep));
	}
	if (tag == 2.) {
		float t = clamp((-p.y-3.)/22.,0.,1.);
		p.x += t*(2.5*sin(4.*wind-3.*t)+sweep*6.);
		p.z += t*t*(3.3*sin(5.*wind-4.*t)+10.*pace);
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
	vec3 normal = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if (normal.z<0.) normal *= -1.;
	float sun = dot(normal,normalize(vec3(-.69,.67,.46)));
	float spec = pow(max(0.,dot(normal,normalize(vec3(-.46,.36,.83)))),12.);
	// Tiny, object-space flecks break up the larger facets. They stay
	// anchored to the material through turns and camera movement.
	vec3 cell = floor(grain*.78);
	float patina = fract(dot(cell,vec3(.317,.583,.709)));
	float texture_bias = step(.87,patina)*.77-step(patina,.22)*.86;
	float light = 1.95 + 1.86*sun + 1.33*spec + metal.y + texture_bias;
	if (metal.x==0. || metal.x==6.) light = min(4.4,light);
	float tone = clamp(floor(light+.5),0.,6.);
	// Three channels carry ramp, shade and depth to the pixel compositor.
	vec3 code = vec3(metal.x/10., tone/7., .5+distance_out/384.);
	ALBEDO = OUTPUT_IS_SRGB ? code : pow(code,vec3(2.2));
}
