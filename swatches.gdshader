shader_type canvas_item;
render_mode unshaded;

// Pick the ink material once per vertex. A single canvas can draw
// alternating layers of silk, metal, skin and scenery at native depth.
uniform sampler2D pigment : source_color, filter_nearest, repeat_disable;
uniform sampler2D fracture : filter_nearest, repeat_enable;
uniform sampler2D incidence : filter_linear, repeat_disable;
uniform vec4 court;
uniform vec4 wick;
uniform vec3 edge_ink;
varying vec2 bevel_uv;
uniform vec2 omen_page;
uniform sampler2D swatches : source_color, filter_nearest, repeat_disable;
uniform int costume;
uniform vec2 relief_page;
uniform vec2 spell_page;
uniform float aerial;
uniform sampler2D yoke_witness : filter_nearest, repeat_disable;
uniform vec4 sail_box;
uniform vec4 sail_eye;
uniform vec3 sail_pivot;
uniform vec2 fire_page;
uniform sampler2D fire_ink : source_color, filter_nearest, repeat_disable;
uniform vec4 view_span;
uniform vec2 eye_line;
uniform vec4 actor_pins;
uniform float overlap;
uniform float study_scale=1.257;
uniform float study_floor=999.;
uniform sampler2D witness : filter_nearest, repeat_disable;
uniform sampler2D twin : filter_nearest, repeat_disable;
uniform vec2 twin_foot;
#include "res://miniature.gdshaderinc"
varying flat float foreground;
varying flat float shelter;
uniform vec4 bystander_a;
uniform vec4 bystander_b;
uniform vec4 lantern;
uniform vec4 prism;
uniform vec4 strike;
uniform vec3 strike_color;
uniform float observatory;
uniform float emphasis;
uniform float draught;
varying flat float lookup;
varying flat int species;
varying vec4 tint;

bool matches_page(vec2 texel, vec2 extent) {
	// Leave room for reduced-precision reciprocal sizes on mobile. The
	// art build reserves this small band around each indexed page.
	return all(lessThan(abs(texel * extent - vec2(1.0)), vec2(0.0015)));
}

void vertex() {
	// Live pose buffers have a fixed resolution, independent of the
	// physical display. The wedding vignette uses its illustrated page.
	lookup = float(matches_page(TEXTURE_PIXEL_SIZE,vec2(1408.,512.)));
	if (matches_page(TEXTURE_PIXEL_SIZE,vec2(324.,352.)) ||
		matches_page(TEXTURE_PIXEL_SIZE,vec2(460.,440.)) ||
		matches_page(TEXTURE_PIXEL_SIZE,vec2(460.,504.))) { lookup=1.25; }
	if (matches_page(TEXTURE_PIXEL_SIZE,vec2(208.,144.))) { lookup=1.5; }
	if (matches_page(TEXTURE_PIXEL_SIZE, relief_page)) { lookup = 2.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, fire_page)) { lookup = 3.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(256.0, 4096.0))) { lookup = 3.25; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(384.0)) ||
		matches_page(TEXTURE_PIXEL_SIZE, vec2(256.0)) ||
		matches_page(TEXTURE_PIXEL_SIZE, spell_page)) { lookup = 4.0; }
	// Both 256 px stamps are on the same page. Tiny rectangular sparks
	// use only the white texel at (128,128) and keep their original ink.
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(512.,256.)) &&
			distance(UV,vec2(.25,.5))>.01) { lookup = 4.0; }
	// Exact order of the ink rows in tools/pigment.py.
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(424.,418.))) { lookup = 6.125; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(744.,696.))) { lookup = 6.25; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(392.,468.))) { lookup = 6.375; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(448.,328.))) { lookup = 6.5; }
	if (matches_page(TEXTURE_PIXEL_SIZE, omen_page)) { lookup = 7.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(512., 2912.))) { lookup = 8.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(1152., 1392.))) { lookup = 9.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(1264.,630.))) { lookup = 10.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(1280.,2584.))) { lookup = 11.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(1536.,1576.))) { lookup = 12.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(1152.,2304.))) { lookup = 13.0; }
	if (matches_page(TEXTURE_PIXEL_SIZE, vec2(2016.,2044.))) { lookup = 14.0; }
	// Painted companions share the bevel field from catchlight.py.
	bevel_uv = vec2(0.);
	tint = COLOR;
	species = -1;
	if (matches_page(TEXTURE_PIXEL_SIZE,vec2(768.,512.)) && tint.r>=16.) {
		lookup=6.625;
		species=int(floor(tint.r/16.))-1;
		tint.r-=16.*float(species+1);
		bevel_uv=VERTEX;
	}
	// A full-colour mobile creature is already lit and outlined.
	// Keep the encounter effects but never decode its alpha via a palette.
	ivec2 page=ivec2(round(vec2(1.)/TEXTURE_PIXEL_SIZE));
	if (page.x%32==3 && (page.y%32==1 || page.y%32==7)) {
		lookup=6.625;
		species=page.y%32==7 ? 17 : 16;
		bevel_uv=VERTEX;
	}
	// A sweep is a small strip of triangles, not a billboard. Carry
	// optical depth per vertex to the composite. Keep the two duelists'
	// wells separate even when their hands cross on the same pixel.
	if (lookup == 4. && matches_page(TEXTURE_PIXEL_SIZE,vec2(384.)) && tint.r < .003) {
		bool mirror=tint.b>.698;
		bool study=!mirror && tint.b>.436;
		lookup=mirror ? 4.25 : 4.125;
		vec2 local=VERTEX-(mirror ? twin_foot : actor_pins.zw);
		bevel_uv=study ? VERTEX*study_scale+vec2(230.,278.) : local+vec2(162.,219.);
		float lining=fract(tint.b*4.)*8.;
		vec3 hue=mix(vec3(1.28,1.29,1.25),vec3(1.14,1.18,1.19),lining);
		if (mirror) { hue*=vec3(1.67,.42,.53); }
		COLOR=vec4(hue,tint.a);
	}
	// Mark only the parts that actually sort in front of the Courier.
	// Peel this off before multiplying the brightness of moving silk.
	foreground = float((lookup == 2. || (lookup > 6. && lookup <= 7.)) && tint.r > 5.);
	tint.r -= foreground * 6.;
	if (lookup == 2. && tint.g > 5.) {
		bevel_uv.x = floor(tint.g/6.);
		tint.g -= 6.*bevel_uv.x;
	}
	if (lookup == 2. && tint.b > 5.) {
		float fork = step(10.,tint.b);
		tint.b -= 6.+6.*fork;
		// Local y is measured along the down thread, from a sloping
		// bronze rod. Keep the whole row of hooks pinned to the spar.
		float x = VERTEX.x;
		float y = VERTEX.y+238.+.18*x;
		float height = clamp((y-19.)/175.,0.,1.);
		float free_edge = height*height*(2.-height);
		float side = sign(MODEL_MATRIX[0].x);
		vec2 foot = MODEL_MATRIX[3].xy+view_span.zw;
		float gust = 2.18*draught - dot(foot,vec2(.0046,.002));
		float coil = gust + .04*x*side - .049*y;
		float eddy = sin(gust*.714 - .071*x - .015*y);
		float split = fork*smoothstep(.57,.96,height)*smoothstep(.0,21.,abs(x));
		float swing = sin(gust*.87-.021*y);
		vec2 d = foot-vec2(0.,126.)-strike.xy;
		float buffeting = max(.0,1.-dot(d,d)*.000014)*clamp(strike.w,0.,1.);
		float draft = 1.+.26*sin(gust*.435)+.62*buffeting;
		float ripple = sin(coil)+.31*eddy;
		VERTEX.x += side*free_edge*(5.1+draft*(9.*swing + 3.9*ripple) + 3.78*split*eddy);
		VERTEX.y += free_edge*(4.4*cos(coil+.61)+1.4*eddy-2.6*draft-4.*split*(1.+eddy));
		tint.rgb *= 1. + (.1*ripple+.05*sin(.16*x+coil*.64))*smoothstep(0.,.39,height);
	}
	shelter = float(((lookup > 6. && lookup <= 7.)) && tint.g > 5.);
	tint.g -= shelter * 6.;
}

// A hair of reflected light travels across the cut, one plane at
// a time. Use the same signed facet slope that catches the sword.
// Keep the quiet body of the stone visible either side of the glint.
vec3 mineral(vec3 raw, vec2 world, vec2 bevel) {
	float violet = step(raw.r,raw.b);
	float color = mix(raw.r-raw.b,raw.b-raw.g,violet);
	float mask = smoothstep(.16,.41,color) * smoothstep(.4,.86,max(raw.r,raw.b));
	float plane = dot(bevel,vec2(.31,-.23))+.23*raw.g;
	float tide = dot(world,vec2(.41,.82)) + plane*74.;
	float window = abs(fract((tide+draught*92.)/694.)-.5)*694.;
	float glint = max(.0,1.-window*.042);
	float edge = clamp(dot(bevel,bevel),.0,1.);
	float mirror = glint*glint*(.076+.28*edge);
	vec3 sky = mix(vec3(1.,.8,.47),vec3(.69,.85,1.),violet);
	vec3 light = sky*mirror;
	if (bevel_uv.x > 1.5) {
		// The bearing is bolted into the clock below the glass.
		// A shock travels from that socket up each quartz pillar.
		vec2 local = world-prism.xy;
		float height = -local.y+.23*abs(local.x)-.27*local.x;
		float crest = height+17.*plane-(prism.z-.64)*316.;
		float wave = 1.-smoothstep(3.,43.,abs(crest));
		float day = smoothstep(44.,113.,height);
		mask *= day;
		light += vec3(.32,.68,.78)*wave*mix(.48,.97,edge);
		light += vec3(.08,.169,.207)*edge*prism.w;
	}
	return mask*light;
}

// Estimate a wrapped edge and a tight specular line from the same
// quantised facet. Costs no extra texture reads or screen copies.
float glancing(vec2 normal, vec2 ray, float reach) {
	float q = dot(ray, ray) * reach;
	float falloff = max(0.0, 1.0 - q);
	float cosine = max(0.0, dot(normal, ray) * inversesqrt(dot(ray, ray) + 3600.0));
	float shimmer = cosine * cosine;
	return falloff * falloff * (0.13 + cosine * 0.53 + shimmer * shimmer * 0.71);
}

// Signed irradiance of the luminous flowers, fungi and windows. Keep the
// two axes separate so opposite light sources can cast different colors.
vec3 field(vec2 world, vec2 n) {
	vec2 at = clamp((world + court.xy) * court.zw, vec2(.003), vec2(.997));
	at.x *= .5;
	vec3 rx = texture(incidence, at).rgb;
	vec3 ry = texture(incidence, at + vec2(.5,0.)).rgb;
	vec3 light = max(vec3(0.), ((rx-.50196)*n.x+(ry-.50196)*n.y)*2.02);
	float peak = max(light.r,max(light.g,light.b));
	// Keep amber reflections copper-colored, even across a blue costume.
	return max(vec3(0.),1.32*light-.32*peak);
}

// A small light on the sharpened edge follows the real cel, not the
// bearing. During a spell the light gathers at the tip of the blade.
vec3 relight(vec3 ink, vec2 n, float metal, vec2 pixel) {
	vec2 world = pixel * view_span.xy + view_span.zw;
	vec3 rim = mix(vec3(.104,.163,.27), vec3(.27,.161,.093),observatory);
	vec3 sky = rim*max(0.,dot(n,vec2(-.61,-.79)));
	vec3 wash = field(world,n) * .98;
	wash += strike_color * glancing(n,strike.xy-world,strike.z) * strike.w * 1.6;
	wash += edge_ink * glancing(n,wick.xy-world,wick.z) * wick.w;
	float crest = max(ink.r,max(ink.g,ink.b));
	// Keep the black keyline, the bright embroidery and the edge of the
	// sword. Catch less light on velvet than on the brass and steel.
	float spread = smoothstep(.074,.236,crest) * (1.-.88*smoothstep(.72,1.1,crest));
	float luster = (.167+.236*crest) * spread * metal;
	return ink + luster * (sky+wash*(vec3(1.)+.38*ink));
}

// Split the puppet into chips in the material's own space. The b channel
// has headroom in canvas modulate. Only a falling part ever encodes a
// surface number and a burn fraction here. Preserve coverage on thin silk.
vec4 shed(vec4 pigment_ink, vec4 shade, vec2 st) {
	float kind = floor((shade.b-3.)*.5);
	float ash = shade.b-3.-kind*2.;
	vec3 rim = vec3(.79,.39,1.);
	if (kind==1. || kind==4.) rim=vec3(1.,.51,.115);
	if (kind==2.) rim=vec3(.63,1.,.27);
	if (kind==3.) rim=vec3(1.,.44,.85);
	if (kind==5.) rim=vec3(.24,1.,.81);
	if (kind==6.) rim=vec3(1.,.68,.22);
	if (kind>=7.) rim=vec3(.31,.77,1.);
	float cut=texture(fracture,st/256.).r-ash*1.14+.063;
	float blaze=1.-smoothstep(-.012,.084,cut);
	float bright=1.-smoothstep(.0,.029,cut);
	vec3 dye=pigment_ink.rgb*vec3(shade.rg,shade.g);
	dye=mix(dye,dye*vec3(.45,.39,.61),ash);
	dye=mix(dye,rim+bright*vec3(.48,.44,.49),blaze*.91);
	return vec4(dye,pigment_ink.a*shade.a*smoothstep(-.027,.007,cut));
}

// Exact coverage of the visible pose, even straight down the blade.
float in_front(vec2 world) {
	ivec2 p=ivec2(floor(world-actor_pins.zw))+ivec2(162,219);
	if (p.x<0 || p.y<0 || p.x>=324 || p.y>=352) { return 0.; }
	vec4 hit=texelFetch(witness,p,0);
	// A trailing ribbon must not cut a window through a stone pier.
	return is_silk(hit) ? 0. : hit.a;
}

// The head, glove and boots move independently through a lunge. A
// feathered opening follows all three without moving the player up a
// depth plane. Outer sleeves and the tip can still pass behind a foe.
float seam(vec2 p, vec2 a, vec2 b, vec2 width) {
	vec2 ab=b-a;
	float u=clamp(dot(p-a,ab)/max(dot(ab,ab),1.),0.,1.);
	vec2 d=p-mix(a,b,u);
	float w=mix(width.x,width.y,u);
	return dot(d,d)/(w*w);
}

float fold_away(vec2 p) {
	vec2 belt=mix(eye_line,actor_pins.zw,.475);
	vec2 base=actor_pins.zw-vec2(0.,8.);
	float cut=seam(p,eye_line,base,vec2(48.,41.));
	cut=min(cut,seam(p,belt,actor_pins.xy,vec2(43.,28.)));
	return 1.-smoothstep(.13,2.1,cut);
}

// Let several independently sorted arches, moving bells or stems overlap.
// Apply a soft aperture to the floor before testing the exact pose. The
// matte keeps the gauntlet and the planted boot clear across layered art.
float passage(vec2 world, float strength) {
	vec2 gap=world-actor_pins.zw;
	if (abs(gap.x)>168. || gap.y>86. || gap.y< -207.) { return 1.; }
	vec2 d=gap*vec2(.81,1.14);
	float floor_light=1.-smoothstep(446.,4060.,dot(d,d));
	float fold=max(fold_away(world),floor_light);
	float clear=1.-.91*fold*strength;
	if (fold>.014) {
		clear *= 1.-.931*smoothstep(.014,.49,fold)*in_front(world);
	}
	return clear;
}

float window_at(vec2 p, vec4 watch) {
	vec2 d = (p-watch.xy)*vec2(.94,.69);
	return watch.w*(1.-smoothstep(.18,1.96,dot(d,d)*watch.z));
}

// One point can lie beneath the two wings, a chain, the collar and both
// tail streamers. Reducing opacity by a fixed amount per layer would
// leave an opaque patch. Open the fabric over the moving silhouette.
vec4 airborne_ink(vec4 pigment_ink, vec2 world) {
	vec2 gap=world-actor_pins.zw;
	if (abs(gap.x)>180. || gap.y>96. || gap.y< -207.) { return pigment_ink; }
	float feather=fold_away(world);
	float body=in_front(world);
	float opacity=mix(1.-.779*feather,.05-.039*feather,body);
	pigment_ink.rgb*=1.-.34*feather*aerial;
	pigment_ink.a*=mix(1.,opacity,aerial);
	return pigment_ink;
}

// The summons uses the same solid rig. Dark ink cracks into gold
// along a single fold while the paper is burning away.
vec4 unsent(vec4 ink, vec2 normal, vec2 world) {
	float base=tint.g*8192.-4096.;
	float formed=tint.r-7.;
	float z=base-world.y;
	float crease=abs(fract(world.x/39.)-.5)*20.;
	float fold=z+.52*crease+3.*sin(world.x*.25);
	float dist=min(-109.+formed*360.-fold,fold+105.-tint.b*352.);
	float seam=1.-smoothstep(1.,23.,abs(dist));
	float burn=smoothstep(-4.,2.,dist);
	ink.rgb=mix(ink.rgb,vec3(1.,.87,.42),seam*seam);
	ink.rgb+=vec3(.236,.027,.049)*max(.0,dot(normal,vec2(-.61,-.79)));
	ink.a*=tint.a*burn;
	vec2 gap=world-actor_pins.zw;
	if (abs(gap.x)<161. && gap.y<98. && gap.y> -188.) {
		ink.a*=1.-.91*in_front(world);
		ink.a*=.19+.81*smoothstep(12.,51.,length(world-eye_line));
	}
	return ink;
}

// Both projections use y = .695 * ground - height, with optical
// depth = ground + .695 * height. Recover height on the common ray.
float above_sail(vec2 point, float high) {
	vec2 local=(point-sail_eye.xy)/sail_eye.z;
	vec2 at=local*sail_pivot.z+sail_pivot.xy;
	if (min(at.x,at.y)<0. || any(greaterThanEqual(at,sail_box.zw))) { return 1.; }
	vec4 wing=texture(yoke_witness,(at+sail_box.xy)/vec2(textureSize(yoke_witness,0)));
	if (wing.a<.5) { return 1.; }
	float depth=(wing.g*255.-143.)*sail_eye.w/.70;
	float level=(.695*depth-local.y)/(1.+.695*.695);
	return 1.-step(high+.67,level*sail_eye.z);
}

float clear_of_actor(vec2 point, float high) {
	vec2 gap=point-actor_pins.zw;
	ivec2 p=ivec2(floor(gap))+ivec2(162,219);
	if (p.x<0 || p.y<0 || p.x>=324 || p.y>=352) { return 1.; }
	vec4 raw=texelFetch(witness,p,0);
	if (raw.a<.5) { return 1.; }
	if (is_silk(raw)) { return smoothstep(.0,13.,high+gap.y-21.); }
	float depth=(raw.g*255.-143.)/.70;
	float level=(.695*depth-gap.y)/(1.+.695*.695);
	// A bright metal link must never hide the hand or the sword point.
	return .19*smoothstep(-1.,3.,high-level);
}

void fragment() {
	if (lookup > 6.) {
		if (lookup==6.5) {
			bool chain=tint.r>3.5;
			int row=chain ? 201 : tint.r<.5 ? 0 : 198+int(tint.r+.5);
			vec4 dye=MINIATURE(UV,TEXTURE_PIXEL_SIZE,row);
			COLOR=vec4(dye.rgb*vec3(tint.g,tint.b,1.08),dye.a*tint.a);
			if (view_span.x>.0) {
				vec2 d=(SCREEN_UV*view_span.xy + view_span.zw-eye_line)*vec2(1.,.85);
				COLOR.a*=.16+.84*smoothstep(78.,1340.,dot(d,d));
				if (chain && COLOR.a>.0) {
					vec4 pin=texture(TEXTURE,UV);
					float height=pin.g*255.-64.;
					if (pin.a<.5) {
						height=255.*max(max(texture(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,.0)).g,
							texture(TEXTURE,UV-vec2(TEXTURE_PIXEL_SIZE.x,.0)).g),
							max(texture(TEXTURE,UV+vec2(.0,TEXTURE_PIXEL_SIZE.y)).g,
							texture(TEXTURE,UV-vec2(.0,TEXTURE_PIXEL_SIZE.y)).g))-64.;
					}
					vec2 world=SCREEN_UV*view_span.xy + view_span.zw;
					COLOR.a*=above_sail(world,height)*clear_of_actor(world,height);
				}
			}
		} else if (lookup>6. && lookup<7.) {
			// Live steel uses the same witness and shelter logic as the
			// other creatures, with relief fetched from its actual normal.
			int bank=species>=0 ? 202+species : 199+int((lookup-6.)*8.+.5)-1;
			vec4 dye=texture(TEXTURE,UV);
			if (species<16) { dye=MINIATURE(UV,TEXTURE_PIXEL_SIZE,bank); }
			COLOR=tint*dye;
			if (tint.b>=3.) {
				vec4 burning=tint;
				float amount=fract(burning.b);
				float foot=bank==200 ? .726 : (bank==201 ? .731 : .66);
				float rise=clamp(species>=0 ? -.009*bevel_uv.y : (foot-UV.y)*2.21,0.,1.);
				float ash=clamp((amount-.31*rise)/.69,0.,.999);
				burning.b=floor(burning.b)+ash;
				COLOR=shed(dye,burning,species>=0 ? bevel_uv : UV/TEXTURE_PIXEL_SIZE);
			} else if (species<16 && view_span.x>.0 && dye.a>.5) {
				vec4 raw=texture(TEXTURE,UV);
				int code=species==7 && is_silk(raw) ? 1 : (int(raw.b*255.+.5)-64)%10;
				vec2 n=vec2(float(code%3)-1.,float(code/3)-1.);
				n*=dot(n,n)>1.5 ? .7071 : 1.;
				COLOR.rgb=relight(COLOR.rgb,n,1.08,SCREEN_UV);
			}
		} else {
			int slot = int(texture(TEXTURE, UV).r * 255.0 + 0.5);
			vec4 dye = texelFetch(pigment, ivec2(slot, int(lookup) - 7), 0);
			COLOR = tint * dye;
		}
		if (shelter>.5 && COLOR.a>.01) {
			vec2 pt = SCREEN_UV * view_span.xy + view_span.zw;
			float room = max(window_at(pt,bystander_a), window_at(pt,bystander_b));
			COLOR.a *= 1.-room;
			COLOR.rgb *= 1.-.33*room;
		}
		if (foreground > .5 && COLOR.a>.01) {
			vec2 world = SCREEN_UV * view_span.xy + view_span.zw;
			float feather=fold_away(world);
			float body=in_front(world);
			vec2 foot=(world-actor_pins.zw)*vec2(.8,1.31);
			float ground=1.-smoothstep(80.,1600.,dot(foot,foot));
			COLOR.a *= mix(1.-max(.724*feather,.9*ground),.098-.066*feather,body);
			COLOR.rgb *= 1.-.35*feather;
		} else if (overlap>0. && (lookup>6. && lookup<=7.) && lookup!=6.5) {
			vec2 d=SCREEN_UV*view_span.xy + view_span.zw - mix(actor_pins.zw,eye_line,.63);
			d.y*=.67;
			COLOR.rgb *= 1.-.42*overlap*(1.-smoothstep(580.,4100.,dot(d,d)));
		}
		// In a flyover the near wing remains in front of the boots.
		// Ease the membrane open around the hands and face, leaving
		// the deck and the cast shadow behind the Courier visible.
		if (lookup == 12.) {
			vec2 d = SCREEN_UV * view_span.xy + view_span.zw - eye_line;
			d.y *= .77;
			COLOR.a *= .09 + .91 * smoothstep(142., 1867., dot(d,d));
		} else if (aerial > 0.0 && (species==7 || species==17)) {
			if (COLOR.a>.001) {
				COLOR=airborne_ink(COLOR,SCREEN_UV*view_span.xy + view_span.zw);
			}
		}
	} else if (lookup > 3.5) {
		if (lookup > 4.1) {
			bool mirror=lookup>4.2;
			if (tint.b>.436 && !mirror && study_floor<200.) {
				vec2 p=bevel_uv-vec2(230.,278.-study_floor);
				// Glancing wakes dissolve into the brass frame. The blade
				// itself stays clear of the type at every legal inclination.
				float lower=min(210.-p.y,p.y+190.);
				COLOR.a*=smoothstep(0.,19.,min(221.-abs(p.x),lower));
			}
			ivec2 size=mirror ? textureSize(twin,0) : textureSize(witness,0);
			ivec2 pos=ivec2(floor(bevel_uv));
			if (all(greaterThanEqual(pos,ivec2(0))) && all(lessThan(pos,size))) {
				vec4 ink=mirror ? texelFetch(twin,pos,0) : texelFetch(witness,pos,0);
				if (ink.a>.5 && !is_silk(ink)) {
					float difference=(tint.g-.5)*448.+143.-ink.g*255.;
					float exposure=smoothstep(-1.5,4.5,difference);
					// Keep the sharpened lip legible inside its own flare.
					int component=component_id(ink);
					float light=component<4 ? .47 : (component==5 ? .155 : .78);
					COLOR.a*=exposure*light;
				}
			}
		}
		// Overlapping contact sparks, glass and silk retain their
		// silhouettes but leave the Courier's eyes in view. This is
		// local to world ink. Ground light and the HUD stay unaffected.
		if (view_span.x > 0.0) {
			vec2 d = (SCREEN_UV * view_span.xy + view_span.zw - eye_line) * vec2(1.0, .83);
			COLOR.a *= .065 + .935 * smoothstep(85., 1444., dot(d,d));
		}
	} else if (lookup > 2.5) {
		// Red is the phase between two consecutive cels on the fire
		// strip. Mix heat before looking up the color of the flame.
		float step_y = lookup > 3.1 ? 1.0/32.0 : 1.0/21.0;
		vec2 next_uv = vec2(UV.x, fract(UV.y + step_y));
		float heat = mix(texture(TEXTURE, UV).r, texture(TEXTURE, next_uv).r, tint.r);
		int slot = clamp(int(heat * 255.0 + 0.5), 0, 13);
		vec4 ember = texelFetch(fire_ink, ivec2(slot, 0), 0);
		COLOR = vec4(ember.rgb, ember.a * tint.a);
		if (lookup>3.1 && COLOR.a>.0 && view_span.x>.0) {
			// These flames can rise a full head above the bronze bowl.
			COLOR.a *= passage(SCREEN_UV*view_span.xy+view_span.zw,1.);
		}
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
			// Leave room in the brightest inks for live strikes. The
			// permanent lamps keep their color and the deep cuts stay black.
			float bright = smoothstep(.34,.95,light);
			float amber = smoothstep(.08,.38, min(dye.r,dye.g)-dye.b);
			vec3 tint_loss = vec3(.068,.063,.036) + .113*bright;
			dye *= vec3(1.) - emphasis * (tint_loss - vec3(.094,.048,.0)*amber);
			if (bevel_uv.x>.5 && surface.a>.0) {
				dye+=mineral(surface.rgb,world,n)*(.95-.38*emphasis);
			}
		}
		float opacity=tint.a*step(.002,surface.a);
		if (foreground>.5 && opacity>.0) {
			vec2 world = SCREEN_UV * view_span.xy + view_span.zw;
			float sheet = passage(world,1.-smoothstep(.15,.83,tint.a));
			opacity = min(opacity,sheet);
			// A backlit pane can leave a saturated line through dark clothes.
			dye *= .69+.31*sheet;
		}
		COLOR = vec4(dye, opacity);
	} else if (lookup > 1.4) {
		vec2 local=(UV*vec2(208.,144.)-vec2(119.,56.))*tint.r;
		vec2 disc=local/vec2(174.,47.);
		float marble=1.-smoothstep(.82,1.,dot(disc,disc));
		vec2 step_uv=TEXTURE_PIXEL_SIZE*.763;
		float shade=COLOR.a*.29;
		shade+=(texture(TEXTURE,UV+step_uv).a+texture(TEXTURE,UV-step_uv).a)*.1775*tint.a;
		step_uv.y=-step_uv.y;
		shade+=(texture(TEXTURE,UV+step_uv).a+texture(TEXTURE,UV-step_uv).a)*.1775*tint.a;
		COLOR=vec4(.019,.011,.061,shade*marble);
	} else if (lookup > 1.1) {
		vec4 raw=texture(TEXTURE,UV);
		int code=(int(raw.b*255.+.5)-64)%10;
		vec2 fillet=vec2(float(code%3)-1.,float(code/3)-1.);
		fillet*=dot(fillet,fillet)>1.5 ? .7071 : 1.;
		vec4 dye=MINIATURE(UV,TEXTURE_PIXEL_SIZE,tint.r>6. ? 6 : costume);
		COLOR=dye*tint;
		if (tint.r>6.) {
			COLOR=unsent(dye,fillet,SCREEN_UV*view_span.xy + view_span.zw);
		} else if (is_silk(raw)) {
			COLOR=dye*tint;
		} else if (view_span.x>.0 && raw.a>.5) {
			int k=enamel_index(raw)/8;
			float metal=(k==3 || k==4 || k==6 || (k>=12 && k<=23)) ? 1.48 : .88;
			COLOR.rgb=relight(COLOR.rgb,fillet,metal,SCREEN_UV);
			// A cool key across the upper faces keeps rubies, copper and
			// dark blue distinct from the warm cloth of a nearby opponent.
			float plane = max(0.,dot(fillet,vec2(-.61,-.79)));
			float value = max(COLOR.r,max(COLOR.g,COLOR.b));
			float seam_light = smoothstep(.079,.21,value)*(1.-smoothstep(.59,.91,value));
			COLOR.rgb += vec3(.129,.247,.321)*overlap*seam_light*(.19+plane*plane);
			// Soft silver over a raised shoulder and along the coif.
			COLOR.rgb += vec3(.13,.21,.23)*seam_light*(.17+.28*emphasis)*(.29+plane*plane);
		} else if (raw.a>.5) {
			// Blue skylight falls through the window on the right.
			// Lower facets catch the gold of the two candle stands.
			float bright=max(dye.r,max(dye.g,dye.b));
			float surface=smoothstep(.09,.22,bright)*(1.-smoothstep(.63,.97,bright));
			float moon=max(0.,dot(fillet,vec2(.67,-.74)));
			float flame=max(0.,dot(fillet,vec2(-.82,.57)));
			float metal=component_id(raw)<4 ? .9 : .65;
			COLOR.rgb+=tint.rgb*surface*metal*(vec3(.042,.146,.204)*moon*moon+
							vec3(.21,.094,.019)*flame*flame);
		}
	} else if (lookup > .5) {
		int slot=int(texture(TEXTURE,UV).r*255.+.5);
		COLOR=tint*texelFetch(swatches,ivec2(slot,costume),0);
	}
}
