// The terrain's chunks drawn a block at a time: SPAN x SPAN x SPAN chunks' meshes stitched into
// one, so the ground is a few hundred draw calls, not thousands. Each chunk keeps its own mesh
// for its collision and its edits; while its block is packed it draws nothing (TerrainChunk::
// set_packed) and the block's mesh draws it.
//
// Any change to a block's chunks (a chunk built, rebuilt by a dig, or freed) unpacks it at
// once: the block's mesh hides and its chunks draw themselves, as before blocks, so a dig
// shows the same frame. A block quiet for SETTLE_MSEC is stitched again and packed, a few
// blocks a frame (STITCH_BUDGET_USEC). Held digging keeps its block unpacked, so strokes cost
// what they did.
#pragma once

#include "terrain_chunk.h"

#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/classes/material.hpp>
#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <godot_cpp/templates/hash_map.hpp>
#include <godot_cpp/templates/local_vector.hpp>

namespace godot {

class ChunkClusters {
public:
	// Chunks a side of a block.
	static constexpr int SPAN = 4;
	// How long a block's chunks must be left alone before it is stitched again (milliseconds).
	static constexpr uint64_t SETTLE_MSEC = 1500;
	// How long stitching may run in a frame once it has stitched one block (microseconds).
	static constexpr uint64_t STITCH_BUDGET_USEC = 3000;

	// Blocks hang under p_owner (the terrain), named Cluster_x_y_z.
	void set_owner(Node3D *p_owner) { owner = p_owner; }
	bool is_enabled() const { return owner != nullptr; }

	// A chunk's mesh is new (built or rebuilt): its block unpacks.
	void chunk_changed(TerrainChunk *p_chunk, uint64_t p_now);
	// A chunk is about to be freed: out of its block, which unpacks.
	void chunk_removed(const Vector3i &p_chunk_coordinate, uint64_t p_now);
	// Every block freed (the chunks are going too).
	void clear();
	// Stitches and packs the blocks left alone long enough, within the frame's budget.
	void tick(uint64_t p_now, const Ref<Material> &p_material);
	// The sun's shadows: off for a world without them; with p_reach > 0, cast only by blocks
	// within p_reach (x/z) of p_focus.
	void set_shadows(bool p_cast, double p_reach, const Vector2 &p_focus, bool p_focus_set);

	// Meshes (each in its own space, p_offsets[i] from the result's) stitched into one; null
	// when they hold nothing. The terrain's coarse far ground uses it too.
	static Ref<ArrayMesh> stitch_meshes(
			const LocalVector<Ref<TerrainMeshResult>> &p_meshes, const LocalVector<Vector3> &p_offsets);

	int get_block_count() const { return (int)blocks.size(); }
	int get_packed_count() const;

private:
	struct Block {
		MeshInstance3D *node = nullptr;
		HashMap<Vector3i, TerrainChunk *> members;
		bool packed = false;
		uint64_t changed_msec = 0;
	};

	Node3D *owner = nullptr;
	HashMap<Vector3i, Block> blocks;
	// Blocks unpacked and waiting to settle.
	HashMap<Vector3i, bool> waiting;
	bool cast_shadows = true;
	double shadow_reach = 0.0;
	Vector2 shadow_focus;
	bool shadow_focus_set = false;

	static Vector3i block_of(const Vector3i &p_chunk_coordinate);
	void unpack(const Vector3i &p_block_coordinate, Block &r_block, uint64_t p_now);
	// Stitches the block's chunks into its mesh and packs it; false when it holds nothing to draw.
	bool stitch(const Vector3i &p_block_coordinate, Block &r_block, const Ref<Material> &p_material);
	void cast_block_shadow(Block &r_block) const;
};

} // namespace godot
