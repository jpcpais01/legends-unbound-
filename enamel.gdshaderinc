// Both the actor and the spinning weapon use this small linear-light
// miniature. Compose colours only after depth has selected the surface.
vec3 enamel(vec3 grain, vec2 lens, vec2 paint, float burnish, float station,
		float flare, float time_of_day, float distance_to_eye, float stature) {
	vec3 v=normalize(vec3(.0,lens.y,lens.x));
	vec3 n=normalize(grain);
	n*=dot(v,n)<.0 ? -1. : 1.;
	float incidence=clamp(dot(n,v),.0,1.);
	float mat=floor(paint.x+.5);
	float layer=floor(paint.y+.5);
	float steel=float(layer>=1. && layer<=3.);
	float metal=float(mat==3. || mat==4. || mat==6. || mat==9. || (mat>=12. && mat<24.) || mat==28.);
	float edge=1.-incidence;
	vec3 key=normalize(vec3(-.6,.24,.89));
	vec3 left=normalize(vec3(-.81,-.44,.27));
	float sky=max(.0,dot(n,key));
	float rim=max(.0,dot(n,left));
	float bounce=max(.0,dot(n,vec3(.69,.65,-.3)));
	float soft=.151+.296*sky+.08*bounce+.047*n.z;
	float band=dot(n,normalize(vec3(-.31,.68,.72)));
	float flash=smoothstep(.924,.995,band);
	float line=1.-smoothstep(.005,.056,abs(band-.77));
	float spec=.018+flash*.238+.129*line+.074*edge*edge;
	float value=soft+rim*rim*(.29+.035*metal)+metal*spec;
	// Keep the fullers distinct even when they face the key light.
	if (steel>.5) { value-=.54*max(.0,value-.545); }
	value+=burnish;
	// Restrict broad white reflections to the actual lip of the
	// surface and preserve the carved detail in the middle tones.
	float rolled=max(.0,value-.723);
	value-=rolled*.31*(1.-steel);
	if (mat==10. || mat==31.) { value+=.074; }
	float gleam=clamp(1.-abs(station*.0119-time_of_day)*7.,.0,1.);
	value+=steel*(.033+.15*flare+.122*gleam*gleam);
	if (layer==2.) {
		// In the flats, a pair of long reflections slide along the
		// fuller as the sword turns. Keep their two dark shoulders.
		// A broad highlight should never bleach the engraving.
		float x=abs(station)*.0123;
		float tilt=dot(n,vec3(.243,-.108,.095));
		float stripe=abs(x+tilt-.689);
		float shine=1.-smoothstep(.012,.123,stripe);
		float dark=1.-smoothstep(.012,.153,abs(stripe-.177));
		float line_light=1.-smoothstep(.012,.048,abs(x+tilt-.37));
		float tip=smoothstep(.839,1.,x);
		value+=.142*shine+.077*line_light-.109*dark+.075*tip;
		if (mat==15. || mat==18. || mat==23.) {
			value+=.075+.158*flare;
		}
	}
	// The viewport is a tiny ink and depth buffer. Resolve the dye only
	// when painting the scene, so cloth and reflection can share the pose.
	// GLES colour transfer is lossy at the dark end. Keep all data in
	// bytes 64..255. Steel and cloth each use their own upper ramps.
	float ramp=mat>=24. ? mat-12. : mat;
	float ink=64.+ramp*8.+clamp(floor(8.*value),.0,7.);
	float z=clamp(round(distance_to_eye*(.70/stature))+143.,64.,255.);
	vec2 direction=vec2(n.x,(lens.x*n.y-lens.y*n.z)*.825);
	vec2 pen=sign(direction)*step(vec2(.29),abs(direction));
	float relief=pen.x+3.*pen.y+4.;
	return vec3(ink,z,64.+10.*layer+relief)/255.;
}
