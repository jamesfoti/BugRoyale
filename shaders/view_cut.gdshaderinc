// The streamed view's edge (LotStreamer sets these on the backyard's ground and plants): past
// draw_distance metres from draw_origin (the local camera, set every frame) nothing is drawn,
// where the streamed ground ends and the haze is total. Only in passes drawn from that camera:
// a shadow pass (drawn from the sun) keeps everything, or a roof past the view stops shading
// the floor under it. 0: all of it drawn.
//
// The far ground (ChunkedTerrainWorld's coarse pieces) is the other way round: nothing within
// draw_from metres of draw_origin, where the full-detail ground is, and that in every pass, so
// it neither shows nor shades there. 0: none cut.
uniform float draw_distance = 0.0;
uniform float draw_from = 0.0;
uniform vec3 draw_origin = vec3(0.0);

bool past_view(vec3 world_position, vec3 camera_position) {
	float from_origin = distance(world_position, draw_origin);
	if (draw_from > 0.0 && from_origin < draw_from) {
		return true;
	}
	return draw_distance > 0.0 && distance(camera_position, draw_origin) < 8.0
		&& from_origin > draw_distance;
}
