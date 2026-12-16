// The same five depth slices are used to paint, measure and outline a pose.
float pose_slice(float encoded_depth, float height) {
	float z = ((encoded_depth-.5)*384.-.5*max(0.,height))*.4;
	return step(-25.,z)+step(-9.,z)+step(9.,z)+step(25.,z);
}
