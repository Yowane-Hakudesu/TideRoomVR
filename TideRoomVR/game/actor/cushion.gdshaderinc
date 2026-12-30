// The animated body takes most of a fall. The last centimetres of fringe,
// shoe and lace fold gently onto the support plane instead of disappearing.
instance uniform vec2 contact_plane : instance_index(1) = vec2(0.);
vec3 support_cloth(vec3 p,mat4 model) {
	if(contact_plane.y > 0.0) {
		vec3 up=vec3(model[0].y,model[1].y,model[2].y);
		float d=dot(p,up)+model[3].y-contact_plane.x;
		float r=.032*contact_plane.y;
		float gap=max(r-d,0.);
		float lift_plane=gap*gap/(gap+r*.88);
		return p+up*(lift_plane/max(.04,dot(up,up)));
	}
	return p;
}

