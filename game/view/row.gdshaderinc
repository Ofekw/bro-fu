// Rows of scenery that go on for ever. INSTANCE_CUSTOM.x is the width a row repeats over, and
// of all its copies only the one nearest the camera is drawn.

// While the view whips round: how far things trail behind, for every unit that they're away, and to
// which side.
global uniform float look_whip;

// How far to move this one along its row to get there, once it has drifted that far. A row runs at
// right angles to its own way up, which goes over with the canyon.
vec3 row_skip(mat4 place, vec3 eye, float width, float drifted) {
	vec2 up = normalize(place[1].xy);
	vec2 along = vec2(up.y, -up.x);
	return vec3(along * (drifted + round((dot(eye.xy - place[3].xy, along) - drifted) / width) * width), 0.0);
}

// What the whip does to a corner. The side that trails is left behind, at each height as far as it
// likes, which draws the thing out into streaks. Corners that meet share a height, so nothing tears.
vec3 row_trail(mat4 place, vec3 corner, vec3 eye) {
	if (look_whip == 0.0) {
		return vec3(0.0);
	}
	vec3 spot = (place * vec4(corner, 1.0)).xyz;
	float depth = eye.z - spot.z;
	float roll = fract(sin(floor(spot.y / (depth * 0.018)) * 12.9898) * 43758.5453);
	float trails = smoothstep(0.0, 0.004 * depth, (spot.x - place[3].x) * sign(look_whip));
	return vec3(look_whip * depth * trails * (0.2 + 0.8 * roll), 0.0, 0.0);
}
