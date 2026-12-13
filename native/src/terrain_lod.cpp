// The far ground of a streamed surface (stream_surface, the backyard): past the full-detail
// ring round the player, the whole map's surface band drawn coarse. A coarse block is a merged
// block's span (ChunkClusters::SPAN chunks a side) built at SPAN times the voxel size with the
// same builder and density (the structures, the materials and the edits on its samples), with
// no collision; coarse blocks are stitched LOD_PIECE a side into pieces, a draw call each.
// Built in the background once play is on, nearest first, a batch at a time; a dig marks the
// coarse blocks it reaches stale and they are built again once it has been left alone. The
// pieces draw in a copy of the ground's material that cuts away everything within the
// full-detail ring (view_cut.gdshaderinc's draw_from, set by LotStreamer), in every pass, so
// the coarse ground neither shows nor shades there.
#include "chunked_terrain_world.h"

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/worker_thread_pool.hpp>

namespace godot {

void ChunkedTerrainWorld::LodJob::run_element(void *p_userdata, uint32_t p_index) {
	LodJob *job = static_cast<LodJob *>(p_userdata);
	job->results[p_index] = ChunkMeshBuilder::build_chunk(job->coordinates[p_index], job->settings);
}

bool ChunkedTerrainWorld::lod_wanted() const {
	return lod_enabled && surface_streaming() && !Engine::get_singleton()->is_editor_hint() && is_playable_world;
}

Vector3i ChunkedTerrainWorld::lod_piece_of(const Vector3i &p_block) {
	return Vector3i(Math::floor((double)p_block.x / LOD_PIECE), Math::floor((double)p_block.y / LOD_PIECE),
			Math::floor((double)p_block.z / LOD_PIECE));
}

Ref<TerrainSettings> ChunkedTerrainWorld::lod_settings() {
	Ref<TerrainSettings> settings = _make_thread_settings_snapshot();
	double span = ChunkClusters::SPAN;
	// A coarse block's corner is where its first chunk's is: the builder puts chunk 0 at minus
	// half the grid in chunks times the chunk's size, so the origin moves by what SPAN times
	// the size adds to that.
	settings->world_origin += Vector3((real_t)settings->chunks_x, (real_t)settings->chunks_y, (real_t)settings->chunks_z) *
			(real_t)(settings->chunk_world_size * (span - 1.0) * 0.5);
	settings->chunk_world_size *= span;
	settings->voxel_size *= span;
	settings->keep_field = false;
	settings->rebuild_collision = false;
	settings->liquids_enabled = false;
	settings->loose_rock_voxels = 0;
	settings->cached_field.unref();
	return settings;
}

Vector3 ChunkedTerrainWorld::lod_block_middle(const Vector3i &p_block) const {
	double extent = chunk_size * ChunkClusters::SPAN;
	Vector3 grid_corner = _chunk_corner_local(Vector3i(), Ref<TerrainSettings>());
	return grid_corner + Vector3(p_block) * (real_t)extent + Vector3(1, 1, 1) * (real_t)(extent * 0.5);
}

void ChunkedTerrainWorld::lod_start() {
	lod_started = true;
	lod_queue.clear();
	if (band_floor.empty()) {
		return;
	}
	// Every coarse block a column's band (and its extras) reaches.
	HashMap<Vector3i, bool> wanted;
	for (int column_z = 0; column_z < stream_grid.z; column_z++) {
		for (int column_x = 0; column_x < stream_grid.x; column_x++) {
			int index = column_x + column_z * stream_grid.x;
			for (int nth = 0; nth < band_layer_count(index); nth++) {
				Vector3i chunk_coordinate(column_x, band_layer(index, nth), column_z);
				wanted[Vector3i(chunk_coordinate.x / ChunkClusters::SPAN, chunk_coordinate.y / ChunkClusters::SPAN,
						chunk_coordinate.z / ChunkClusters::SPAN)] = true;
			}
		}
	}
	Vector3 focus = lod_focus();
	LocalVector<Vector3i> order;
	LocalVector<double> distances;
	for (const KeyValue<Vector3i, bool> &entry : wanted) {
		lod_blocks.insert(entry.key, LodBlock());
		order.push_back(entry.key);
	}
	// Nearest first (a plain insertion sort over a few thousand is a few milliseconds once).
	for (const Vector3i &block : order) {
		Vector3 middle = lod_block_middle(block);
		distances.push_back((double)Vector2(middle.x - focus.x, middle.z - focus.z).length());
	}
	for (uint32_t index = 1; index < order.size(); index++) {
		Vector3i block = order[index];
		double distance = distances[index];
		int64_t at = (int64_t)index - 1;
		while (at >= 0 && distances[at] > distance) {
			order[at + 1] = order[at];
			distances[at + 1] = distances[at];
			at--;
		}
		order[at + 1] = block;
		distances[at + 1] = distance;
	}
	for (const Vector3i &block : order) {
		lod_queue.push_back(block);
		lod_blocks[block].queued = true;
	}
	lod_total = (int)order.size();
}

Vector3 ChunkedTerrainWorld::lod_focus() const {
	// Where the local player stands, in the terrain's own space (the middle of the map without).
	TypedArray<Node> fighters = get_tree()->get_nodes_in_group("fighter");
	for (int index = 0; index < fighters.size(); index++) {
		Node3D *body = Object::cast_to<Node3D>(fighters[index]);
		if (body != nullptr && body->is_inside_tree() && is_local_body(body)) {
			return body->get_global_position() - get_global_position();
		}
	}
	return Vector3();
}

void ChunkedTerrainWorld::lod_tick() {
	if (!lod_wanted()) {
		return;
	}
	if (!lod_started) {
		// Once the play ground stands: the full-detail ground first.
		if (world_building || band_floor.empty()) {
			return;
		}
		lod_start();
	}
	uint64_t now = Time::get_singleton()->get_ticks_msec();
	if (lod_job.task_id >= 0 && WorkerThreadPool::get_singleton()->is_group_task_completed(lod_job.task_id)) {
		WorkerThreadPool::get_singleton()->wait_for_group_task_completion(lod_job.task_id);
		lod_job.task_id = -1;
		for (uint32_t index = 0; index < lod_job.coordinates.size(); index++) {
			Vector3i block = lod_job.coordinates[index];
			if (!lod_blocks.has(block)) {
				continue;
			}
			LodBlock &entry = lod_blocks[block];
			Ref<ChunkBuildResult> result = lod_job.results[index];
			entry.mesh = result.is_valid() ? result->mesh_result : Ref<TerrainMeshResult>();
			if (!entry.built) {
				lod_done += 1;
			}
			entry.built = true;
			// A dig since this build began leaves it stale still.
			if (entry.dirty && entry.dirty_msec < lod_job.started_msec) {
				entry.dirty = false;
			}
			lod_pieces_stale[lod_piece_of(block)] = now;
		}
		lod_job.coordinates.clear();
		lod_job.results.clear();
		lod_job.settings.unref();
	}
	// Coarse blocks a dig left stale, once it has been left alone.
	for (KeyValue<Vector3i, LodBlock> &entry : lod_blocks) {
		if (entry.value.dirty && !entry.value.queued && now - entry.value.dirty_msec >= LOD_EDIT_SETTLE_MSEC) {
			entry.value.queued = true;
			lod_queue.push_back(entry.key);
		}
	}
	if (lod_job.task_id < 0 && lod_queue_at < lod_queue.size()) {
		lod_job.settings = lod_settings();
		while (lod_queue_at < lod_queue.size() && lod_job.coordinates.size() < (uint32_t)LOD_BATCH) {
			Vector3i block = lod_queue[lod_queue_at];
			lod_queue_at++;
			if (!lod_blocks.has(block)) {
				continue;
			}
			lod_blocks[block].queued = false;
			lod_job.coordinates.push_back(block);
		}
		if (lod_queue_at >= lod_queue.size()) {
			lod_queue.clear();
			lod_queue_at = 0;
		}
		lod_job.results.resize(lod_job.coordinates.size());
		if (!lod_job.coordinates.is_empty()) {
			lod_job.started_msec = now;
			// Low priority: the full-detail ground's builds come first.
			lod_job.task_id = WorkerThreadPool::get_singleton()->add_native_group_task(&LodJob::run_element, &lod_job,
					(int)lod_job.coordinates.size(), -1, false, "Far ground");
		}
	}
	lod_stitch_pieces(now);
}

void ChunkedTerrainWorld::lod_stitch_pieces(uint64_t p_now) {
	if (lod_pieces_stale.is_empty()) {
		return;
	}
	uint64_t started = Time::get_singleton()->get_ticks_usec();
	LocalVector<Vector3i> done;
	bool stitched_one = false;
	for (const KeyValue<Vector3i, uint64_t> &entry : lod_pieces_stale) {
		if (stitched_one && Time::get_singleton()->get_ticks_usec() - started > ChunkClusters::STITCH_BUDGET_USEC) {
			break;
		}
		if (p_now - entry.value < LOD_PIECE_SETTLE_MSEC) {
			continue;
		}
		done.push_back(entry.key);
		lod_stitch_piece(entry.key);
		stitched_one = true;
	}
	for (const Vector3i &piece : done) {
		lod_pieces_stale.erase(piece);
	}
}

void ChunkedTerrainWorld::lod_stitch_piece(const Vector3i &p_piece) {
	LocalVector<Ref<TerrainMeshResult>> meshes;
	LocalVector<Vector3> offsets;
	for (int block_x = 0; block_x < LOD_PIECE; block_x++) {
		for (int block_y = 0; block_y < LOD_PIECE; block_y++) {
			for (int block_z = 0; block_z < LOD_PIECE; block_z++) {
				Vector3i block = p_piece * LOD_PIECE + Vector3i(block_x, block_y, block_z);
				if (!lod_blocks.has(block) || !lod_blocks[block].built) {
					continue;
				}
				// A built mesh is round its block's middle.
				meshes.push_back(lod_blocks[block].mesh);
				offsets.push_back(lod_block_middle(block));
			}
		}
	}
	Ref<ArrayMesh> mesh = ChunkClusters::stitch_meshes(meshes, offsets);
	MeshInstance3D *node = lod_pieces.has(p_piece) ? lod_pieces[p_piece] : nullptr;
	if (mesh.is_null()) {
		if (node != nullptr) {
			node->set_visible(false);
		}
		return;
	}
	if (node == nullptr) {
		node = memnew(MeshInstance3D);
		node->set_name("Lod_" + itos(p_piece.x) + "_" + itos(p_piece.y) + "_" + itos(p_piece.z));
		node->set_mesh(mesh);
		add_child(node);
		lod_pieces.insert(p_piece, node);
	} else {
		node->set_mesh(mesh);
	}
	node->set_material_override(get_lod_material());
	node->set_visible(true);
}

Ref<Material> ChunkedTerrainWorld::get_lod_material() {
	if (lod_material.is_null()) {
		Ref<Material> ground = _effective_material();
		if (ground.is_valid()) {
			lod_material = ground->duplicate();
		}
	}
	return lod_material;
}

void ChunkedTerrainWorld::lod_mark_edited(const AABB &p_bounds) {
	if (!lod_started) {
		return;
	}
	double extent = chunk_size * ChunkClusters::SPAN;
	Vector3 corner = get_global_position() + _chunk_corner_local(Vector3i(), Ref<TerrainSettings>());
	Vector3 low = ((p_bounds.position - corner) / (real_t)extent).floor();
	Vector3 high = ((p_bounds.get_end() - corner) / (real_t)extent).floor();
	uint64_t now = Time::get_singleton()->get_ticks_msec();
	for (int block_x = (int)low.x; block_x <= (int)high.x; block_x++) {
		for (int block_y = (int)low.y; block_y <= (int)high.y; block_y++) {
			for (int block_z = (int)low.z; block_z <= (int)high.z; block_z++) {
				Vector3i block(block_x, block_y, block_z);
				if (!lod_blocks.has(block)) {
					continue;
				}
				LodBlock &entry = lod_blocks[block];
				entry.dirty = true;
				entry.dirty_msec = now;
			}
		}
	}
}

void ChunkedTerrainWorld::lod_wait() {
	if (lod_job.task_id >= 0) {
		WorkerThreadPool::get_singleton()->wait_for_group_task_completion(lod_job.task_id);
		lod_job.task_id = -1;
	}
}

void ChunkedTerrainWorld::lod_clear() {
	lod_wait();
	lod_job.coordinates.clear();
	lod_job.results.clear();
	lod_job.settings.unref();
	for (const KeyValue<Vector3i, MeshInstance3D *> &entry : lod_pieces) {
		if (entry.value != nullptr && entry.value->get_parent() == this) {
			remove_child(entry.value);
			entry.value->queue_free();
		}
	}
	lod_pieces.clear();
	lod_pieces_stale.clear();
	lod_blocks.clear();
	lod_queue.clear();
	lod_queue_at = 0;
	lod_started = false;
	lod_total = 0;
	lod_done = 0;
}

bool ChunkedTerrainWorld::is_lod_ready() const {
	return lod_started && lod_total > 0 && lod_done >= lod_total;
}

} // namespace godot
