// Five depth slices let the live pose straddle foreground scenery.
float pose_slice(float encoded_depth, float height) {
	float z = ((encoded_depth-.5)*384.-.5*max(0.,height))*.4;
	return step(-25.,z)+step(-9.,z)+step(9.,z)+step(25.,z);
}
