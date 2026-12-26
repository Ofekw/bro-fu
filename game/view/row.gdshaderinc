// Rows of scenery that go on for ever. INSTANCE_CUSTOM.x is the width a row repeats over, and
// of all its copies only the one nearest the camera is drawn.

// How far to move this one along its row to get there, once it has drifted that far. A row runs at
// right angles to its own way up, which goes over with the canyon.
vec3 row_skip(mat4 place, vec3 eye, float width, float drifted) {
	vec2 up = normalize(place[1].xy);
	vec2 along = vec2(up.y, -up.x);
	return vec3(along * (drifted + round((dot(eye.xy - place[3].xy, along) - drifted) / width) * width), 0.0);
}
