#include "chunk_clusters.h"

#include <godot_cpp/classes/time.hpp>

namespace godot {

Vector3i ChunkClusters::block_of(const Vector3i &p_chunk_coordinate) {
	return Vector3i(Math::floor((double)p_chunk_coordinate.x / SPAN), Math::floor((double)p_chunk_coordinate.y / SPAN),
			Math::floor((double)p_chunk_coordinate.z / SPAN));
}

void ChunkClusters::chunk_changed(TerrainChunk *p_chunk, uint64_t p_now) {
	if (owner == nullptr || p_chunk == nullptr) {
		return;
	}
	Vector3i block_coordinate = block_of(p_chunk->chunk_coordinate);
	if (!blocks.has(block_coordinate)) {
		blocks.insert(block_coordinate, Block());
	}
	Block &block = blocks[block_coordinate];
	block.members[p_chunk->chunk_coordinate] = p_chunk;
	unpack(block_coordinate, block, p_now);
}

void ChunkClusters::chunk_removed(const Vector3i &p_chunk_coordinate, uint64_t p_now) {
	if (owner == nullptr) {
		return;
	}
	Vector3i block_coordinate = block_of(p_chunk_coordinate);
	if (!blocks.has(block_coordinate)) {
		return;
	}
	Block &block = blocks[block_coordinate];
	if (!block.members.erase(p_chunk_coordinate)) {
		return;
	}
	unpack(block_coordinate, block, p_now);
}

void ChunkClusters::unpack(const Vector3i &p_block_coordinate, Block &r_block, uint64_t p_now) {
	r_block.changed_msec = p_now;
	waiting[p_block_coordinate] = true;
	if (!r_block.packed) {
		return;
	}
	r_block.packed = false;
	if (r_block.node != nullptr) {
		r_block.node->set_visible(false);
	}
	for (const KeyValue<Vector3i, TerrainChunk *> &entry : r_block.members) {
		entry.value->set_packed(false);
	}
}

void ChunkClusters::clear() {
	for (const KeyValue<Vector3i, Block> &entry : blocks) {
		if (entry.value.node != nullptr && owner != nullptr && entry.value.node->get_parent() == owner) {
			owner->remove_child(entry.value.node);
			entry.value.node->queue_free();
		}
	}
	blocks.clear();
	waiting.clear();
}

void ChunkClusters::tick(uint64_t p_now, const Ref<Material> &p_material) {
	if (owner == nullptr || waiting.is_empty()) {
		return;
	}
	uint64_t started = Time::get_singleton()->get_ticks_usec();
	LocalVector<Vector3i> done;
	bool stitched_one = false;
	for (const KeyValue<Vector3i, bool> &entry : waiting) {
		if (stitched_one && Time::get_singleton()->get_ticks_usec() - started > STITCH_BUDGET_USEC) {
			break;
		}
		if (!blocks.has(entry.key)) {
			done.push_back(entry.key);
			continue;
		}
		Block &block = blocks[entry.key];
		if (p_now - block.changed_msec < SETTLE_MSEC) {
			continue;
		}
		done.push_back(entry.key);
		if (block.members.is_empty()) {
			if (block.node != nullptr && block.node->get_parent() == owner) {
				owner->remove_child(block.node);
				block.node->queue_free();
			}
			blocks.erase(entry.key);
			continue;
		}
		stitch(entry.key, block, p_material);
		stitched_one = true;
	}
	for (const Vector3i &block_coordinate : done) {
		waiting.erase(block_coordinate);
	}
}

Ref<ArrayMesh> ChunkClusters::stitch_meshes(
		const LocalVector<Ref<TerrainMeshResult>> &p_meshes, const LocalVector<Vector3> &p_offsets) {
	int64_t vertex_total = 0;
	int64_t index_total = 0;
	for (const Ref<TerrainMeshResult> &drawn : p_meshes) {
		if (drawn.is_valid() && !drawn->indices.is_empty()) {
			vertex_total += drawn->vertices.size();
			index_total += drawn->indices.size();
		}
	}
	if (vertex_total == 0) {
		return Ref<ArrayMesh>();
	}
	PackedVector3Array vertices;
	PackedVector3Array normals;
	PackedColorArray colors;
	PackedInt32Array indices;
	vertices.resize(vertex_total);
	normals.resize(vertex_total);
	colors.resize(vertex_total);
	indices.resize(index_total);
	Vector3 *vertex_out = vertices.ptrw();
	Vector3 *normal_out = normals.ptrw();
	Color *color_out = colors.ptrw();
	int32_t *index_out = indices.ptrw();
	int64_t vertex_at = 0;
	int64_t index_at = 0;
	for (uint32_t member = 0; member < p_meshes.size(); member++) {
		const Ref<TerrainMeshResult> &drawn = p_meshes[member];
		if (drawn.is_null() || drawn->indices.is_empty()) {
			continue;
		}
		Vector3 offset = p_offsets[member];
		int64_t count = drawn->vertices.size();
		const Vector3 *vertex_in = drawn->vertices.ptr();
		const Vector3 *normal_in = drawn->normals.ptr();
		bool colored = drawn->colors.size() == count;
		const Color *color_in = colored ? drawn->colors.ptr() : nullptr;
		for (int64_t index = 0; index < count; index++) {
			vertex_out[vertex_at + index] = vertex_in[index] + offset;
			normal_out[vertex_at + index] = normal_in[index];
			color_out[vertex_at + index] = colored ? color_in[index] : Color(1, 1, 1, 1);
		}
		int64_t triangle_corners = drawn->indices.size();
		const int32_t *index_in = drawn->indices.ptr();
		for (int64_t index = 0; index < triangle_corners; index++) {
			index_out[index_at + index] = index_in[index] + (int32_t)vertex_at;
		}
		vertex_at += count;
		index_at += triangle_corners;
	}
	Array arrays;
	arrays.resize(Mesh::ARRAY_MAX);
	arrays[Mesh::ARRAY_VERTEX] = vertices;
	arrays[Mesh::ARRAY_NORMAL] = normals;
	arrays[Mesh::ARRAY_COLOR] = colors;
	arrays[Mesh::ARRAY_INDEX] = indices;
	Ref<ArrayMesh> mesh;
	mesh.instantiate();
	mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, arrays);
	return mesh;
}

bool ChunkClusters::stitch(const Vector3i &p_block_coordinate, Block &r_block, const Ref<Material> &p_material) {
	LocalVector<Ref<TerrainMeshResult>> meshes;
	LocalVector<Vector3> offsets;
	for (const KeyValue<Vector3i, TerrainChunk *> &entry : r_block.members) {
		// Chunk meshes are in the chunk's own space; the block's is the terrain's.
		meshes.push_back(entry.value->get_drawn());
		offsets.push_back(entry.value->get_position());
	}
	Ref<ArrayMesh> mesh = stitch_meshes(meshes, offsets);
	if (mesh.is_null()) {
		// Nothing to draw (all air): its chunks draw nothing either, and stay as they are.
		if (r_block.node != nullptr) {
			r_block.node->set_visible(false);
		}
		return false;
	}
	if (r_block.node == nullptr) {
		r_block.node = memnew(MeshInstance3D);
		r_block.node->set_name("Cluster_" + itos(p_block_coordinate.x) + "_" + itos(p_block_coordinate.y) + "_" +
				itos(p_block_coordinate.z));
		r_block.node->set_mesh(mesh);
		owner->add_child(r_block.node);
	} else {
		r_block.node->set_mesh(mesh);
	}
	if (p_material.is_valid()) {
		r_block.node->set_material_override(p_material);
	}
	cast_block_shadow(r_block);
	r_block.node->set_visible(true);
	for (const KeyValue<Vector3i, TerrainChunk *> &entry : r_block.members) {
		entry.value->set_packed(true);
	}
	r_block.packed = true;
	return true;
}

void ChunkClusters::set_shadows(bool p_cast, double p_reach, const Vector2 &p_focus, bool p_focus_set) {
	cast_shadows = p_cast;
	shadow_reach = p_reach;
	shadow_focus = p_focus;
	shadow_focus_set = p_focus_set;
	for (KeyValue<Vector3i, Block> &entry : blocks) {
		if (entry.value.node != nullptr) {
			cast_block_shadow(entry.value);
		}
	}
}

void ChunkClusters::cast_block_shadow(Block &r_block) const {
	bool casts = cast_shadows;
	if (casts && shadow_reach > 0.0 && shadow_focus_set) {
		AABB bounds = r_block.node->get_aabb();
		Vector3 middle = r_block.node->get_global_transform().xform(bounds.get_center());
		real_t half = Vector2(bounds.size.x, bounds.size.z).length() * 0.5f;
		casts = Vector2(middle.x, middle.z).distance_to(shadow_focus) <= shadow_reach + half;
	}
	GeometryInstance3D::ShadowCastingSetting setting =
			casts ? GeometryInstance3D::SHADOW_CASTING_SETTING_ON : GeometryInstance3D::SHADOW_CASTING_SETTING_OFF;
	if (r_block.node->get_cast_shadows_setting() != setting) {
		r_block.node->set_cast_shadows_setting(setting);
	}
}

int ChunkClusters::get_packed_count() const {
	int count = 0;
	for (const KeyValue<Vector3i, Block> &entry : blocks) {
		count += entry.value.packed ? 1 : 0;
	}
	return count;
}

} // namespace godot
