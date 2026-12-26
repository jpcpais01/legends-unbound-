shader_type canvas_item;
render_mode unshaded;

uniform vec2 origin=vec2(0.361,0.574);
uniform vec2 shape=vec2(1.7778,1.);
uniform float reveal=0.;
uniform bool soft=false;

void fragment() {
	vec4 c=COLOR;
	if (reveal>0.) {
		vec2 p=(UV-origin)*shape;
		float t=smoothstep(.03,1.,reveal);
		float limit=length(max(vec2(1.)-origin,origin)*shape);
		float flight=(length(p)+.053*min(abs(p.x),abs(p.y))-.032*max(abs(p.x),abs(p.y)))/limit;
		float outer=mix(-.11,1.31,t);
		float d=flight-outer;
		float fade=smoothstep(-.226,.091,d);
		float light=1.-smoothstep(.0,.19,abs(d));
		float gold=1.-smoothstep(.0,.038,abs(d));
		float tone=soft ? .23 : 1.;
		c.rgb+=tone*(vec3(.123,.167,.32)*light+vec3(.27,.172,.07)*gold);
		c.a=fade;
	}
	COLOR=c;
}
