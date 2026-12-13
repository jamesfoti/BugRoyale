// One meshed chunk: its mesh, its pools' sheet as a child, and its collision.
#pragma once

#include "chunk_mesh_builder.h"

#include <godot_cpp/classes/mesh_instance3d.hpp>

namespace godot {

class TerrainChunk : public MeshInstance3D {
	GDCLASS(TerrainChunk, MeshInstance3D)

protected:
	static void _bind_methods();

public:
	Vector3i chunk_coordinate;

	void rebuild(const Ref<TerrainSettings> &settings);
	// Takes a built mesh, and the collision for it unless this is the editor (nothing in the
	// editor walks on the ground, and every editor collision shape is drawn twice over).
	void apply_build_result(const Ref<ChunkBuildResult> &result, bool rebuild_collision);
	void update_collision();
	// Whether the chunk has its collision now, and whether it has ground to collide with but no
	// collision for it (a streamed map leaves far ground without: ChunkedTerrainWorld).
	bool is_collided() const { return collided; }
	bool lacks_collision() const { return !collided && wants_collision(); }
	void clear_collision();

	void set_chunk_coordinate(const Vector3i &v) { chunk_coordinate = v; }
	Vector3i get_chunk_coordinate() const { return chunk_coordinate; }

	// The mesh as built (its arrays, kept for its block to stitch: ChunkClusters).
	Ref<TerrainMeshResult> get_drawn() const { return drawn; }
	// Packed into its block: the chunk draws nothing and casts no shadow (its block's mesh does
	// both); its mesh stays for its collision.
	void set_packed(bool p_packed);
	bool is_packed() const { return packed; }
	// Whether it casts the sun's shadow when it draws itself (unpacked).
	void set_drawn_shadow(bool p_casts);

private:
	bool collided = false;
	bool packed = false;
	bool shadow_wanted = true;
	Ref<TerrainMeshResult> drawn;

	void apply_drawing();

	void apply_water(const Ref<TerrainMeshResult> &water_mesh_result);
	bool wants_collision() const;
	void create_trimesh_collision(const PackedVector3Array &faces);
};

} // namespace godot
