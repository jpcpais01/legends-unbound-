shader_type canvas_item;
render_mode unshaded;
uniform highp float time;
uniform float reveal;
uniform sampler2D clouds : repeat_enable, filter_linear;

void fragment() {
	vec2 at = UV * vec2(1560.,720.) - vec2(300.,90.);
	vec2 point = UV;
	float depth = smoothstep(354.,460.,at.y);
	// The loading close-up shows mostly sky and stone. Skip the water
	// trigonometry above the shore, including on high-density screens.
	float ripple = 0.;
	if (at.y > 354.) {
		ripple = sin(at.y*1.72 + time*2.7 + at.x*.043)
			+ .64*sin(at.x*.09 - time*1.8 + at.y*.67);
		point.x += depth * ripple*.0026;
		point.y += depth * sin(at.y*.76+time*1.35+at.x*.013)*.0019;
	}
	vec4 land = texture(TEXTURE,point);
	vec3 c = land.rgb;
	vec2 ray = at - vec2(605.,157.);
	float d = length(ray);
	// The sky has a separate density field. Its sunlit rim changes as
	// cloud banks pass the sun, without moving the peaks or the solar disc.
	if (land.a < .999 && at.y < 285.) {
		vec2 uv = (at + vec2(300.,90.))/vec2(1400.,392.);
		uv.x -= time * (.0112 - .0032 * UV.y);
		uv.y += .005*sin(uv.x*34.+time*.45);
		// Two independent banks drift across the far peaks.
		vec2 wisp = uv*vec2(1.42,1.8)+vec2(.34-time*.009,.13);
		float bank = mix(texture(clouds,uv).r,texture(clouds,wisp).r,.30);
		float rim = max(0.,bank-mix(texture(clouds,uv+vec2(.0,.012)).r,texture(clouds,wisp+vec2(0.,.019)).r,.30));
		float near_sun = exp(-d*d/81225.);
		float density = (bank-.502)*4.9-.1-(at.y-70.)/184.-near_sun*.74;
		float opacity = clamp(density*3.,0.,1.) * (1.-land.a)*1.6;
		opacity *= smoothstep(90.,143.,d)*(1.-smoothstep(220.,285.,at.y));
		vec3 shade = mix(vec3(.055,.105,.21),vec3(.60,.27,.41),clamp((at.y+25.)/258.,0.,1.));
		shade = mix(shade,vec3(1.,.675,.38),near_sun*.68);
		shade = mix(shade,vec3(1.,.85,.49),clamp(rim*6.*near_sun,0.,1.));
		c = mix(c,shade,opacity*.88);
	}
	if (land.a < .99 && d > 70. && d < 335.) {
		float a = atan(ray.y,ray.x);
		float beam = max(0.,cos(a*22.+sin(a*9.+time*.22)*1.8));
		c += vec3(.12,.086,.038)*pow(beam,6.)*smoothstep(70.,120.,d)*(1.-smoothstep(125.,335.,d));
	}
	c += vec3(.042,.031,.013)*(.5+.5*sin(time*1.4))*(1.-smoothstep(70.,195.,d));
	// A shallow band of rippled reflections softens the painted bank.
	// Limit the two extra samples to the lip of the lake.
	if (abs(at.y-354.) < 9.) {
		float wave = sin(at.x*.13 + time*1.35) + .55*sin(at.x*.31-time*1.85);
		vec2 shore = vec2(point.x,444./720.);
		vec3 rock = texture(TEXTURE,shore-vec2(0.,.004)).rgb;
		vec3 lake = texture(TEXTURE,shore+vec2(wave*.003,.005)).rgb;
		float delta = at.y-354.+wave;
		c = mix(mix(rock,lake,smoothstep(-3.,4.,delta)),c,smoothstep(0.,8.,abs(delta)));
	}
	if (abs(at.y-345.) < 40.) {
		float haze = texture(clouds, vec2(at.x*.0018-time*.018,at.y*.009)).r;
		float mist = 1.-smoothstep(0.,31.,abs(at.y-347.+10.*(haze-.5)));
		c += vec3(.23,.165,.136)*(.23+.77*smoothstep(.22,.79,haze))*mist
			*(1.-smoothstep(155.,335.,abs(at.x-630.)));
	}
	c += vec3(.34,.26,.13)*depth*max(0.,ripple)*smoothstep(.42,.82,c.r);
	// Gold diffuses along the reflection of the gate. Short, travelling
	// glints break the vertical column along the surface of the lake.
	if (at.y>354.) {
		// Fine wave crests travel shoreward across the sky reflection.
		float wave = sin(at.y*.47+time*2.18+sin(at.x*.031-time*1.45));
		float crest = smoothstep(.72,1.,wave)*smoothstep(.48,1.5,ripple);
		c += vec3(.34,.24,.14)*crest*smoothstep(.03,.38,c.r)*depth;
		float surface = floor(at.y*.7);
		float drift = sin(surface*1.7+time*1.14)+sin(surface*.51-time*1.9);
		float path = abs(at.x-638.+drift*(4.+12.*depth));
		float glitter = smoothstep(.62,1.56,drift+ripple*.5);
		float falloff = 1.-smoothstep(0.,12.+65.*depth,path);
		c += vec3(.52,.28,.052)*falloff*(.16+glitter)*(1.-depth*.48)*smoothstep(354.,361.,at.y);
	}
	// The cold haze of the opening dissolves as the camera draws back.
	float dawn = (1.-smoothstep(.0,.68,reveal))*smoothstep(66.,325.,d);
	c = mix(c,c*vec3(.72,.84,1.05)+vec3(.007,.019,.052),dawn);
	float shade = 1.-smoothstep(287.,538.,at.x);
	c = mix(c,vec3(.014,.04,.10),reveal*shade*(.53+.29*smoothstep(0.,125.,at.y)));
	COLOR = vec4(c,1.);
}
