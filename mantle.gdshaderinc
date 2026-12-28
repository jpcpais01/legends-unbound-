// The cloth's wave runs through the stitched design, shoulder seam
// and ragged hem together. Both camera and sun see the same folds.
uniform vec3 breeze;

vec3 hem_position(vec3 position,int joint) {
	if (joint==60 && breeze.z>.5) {
		float drop=clamp(-position.z*.0095,0.,1.);
		float phase=breeze.x-5.8*drop+position.y*.062;
		position.x+=sin(phase)*breeze.y*drop;
		position.y+=cos(phase*.83)*breeze.y*drop*.68;
		position.z+=sin(phase*.65)*breeze.y*drop*.37;
	}
	return position;
}
