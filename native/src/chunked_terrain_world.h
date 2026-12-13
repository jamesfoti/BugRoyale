// Shared chunked voxel terrain orchestration for the open and boxed-in worlds: the map's
// build behind the game (every chunk once, at full detail, the ground round the player
// first), the underground streamed round the bodies, the holds that keep a body off ground
// not built yet, the brush and its rebuilds, and the edits as saved and shared.
//
// With stream_surface the surface streams too: no chunk is built for good. The ground stands
// within surface_view of the local player (past where the haze closes), round every other
// body and round each spot a spawn asked for, and is freed once well out of reach; what was dug
// or built comes back with it (the edits are kept apart from the chunks, and disturbed water is
// kept by TerrainLiquids). The map's "build" then ends once the ground round the player stands.
// A map of any size costs the same to load and to hold.
#pragma once

#include "chunk_clusters.h"
#include "chunk_mesh_builder.h"
#include "terrain_chunk.h"
#include "terrain_edits.h"
#include "terrain_liquids.h"
#include "world_density.h"

#include <godot_cpp/classes/material.hpp>
#include <godot_cpp/classes/node3d.hpp>

#include <deque>
#include <memory>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace godot {

class ChunkedTerrainWorld : public Node3D {
	GDCLASS(ChunkedTerrainWorld, Node3D)

protected:
	static void _bind_methods();
	void _notification(int p_what);

public:
	using CoordSet = std::unordered_set<Vector3i, Vector3iHash>;
	template <typename T>
	using CoordMap = std::unordered_map<Vector3i, T, Vector3iHash>;

	static constexpr int REBUILD_THREADS = 4;
	static constexpr int FIELD_CACHE_CHUNKS = 512;
	static constexpr double FIGHTER_CLEARANCE = 0.1;
	static constexpr int CAPSULE_SAMPLES = 6;
	static constexpr int PLACE_BUDGET_USEC = 8000;
	static constexpr int BUILD_TASK_SAMPLES = 40000;
	static constexpr double DEEP_MARGIN = 8.0;
	static constexpr double STREAM_MARGIN = 32.0;
	static constexpr double STREAM_VIEW = 48.0;
	static constexpr double STREAM_BODY = 16.0;
	static constexpr double STREAM_KEEP = 16.0;
	static constexpr int STREAM_EVERY = 10;
	static constexpr double STREAM_URGENT = 8.0;
	static constexpr int STREAM_TASKS_BEFORE_PLAY = 2;
	static constexpr double GROUND_HOLD_REACH = 2.0;
	static constexpr int ORDER_EVERY = 120;
	// The ground's shadows follow the local player once it has moved this far (metres).
	static constexpr double SHADOW_STEP = 16.0;
	// Surface streaming: the ground round a body that is not the local player, how far past its
	// reach ground is kept before it is freed, and how long a spawn's ask holds ground.
	static constexpr double SURFACE_BODY = 32.0;
	static constexpr double SURFACE_KEEP = 96.0;
	// A column's band reaches this far over its highest ground; over that only the chunks a solid
	// (a house's walls and roof) or a build passes through join it: the sky, and the air in a
	// house's rooms, stand only round the bodies, however tall the map.
	static constexpr double SKY_MARGIN = 48.0;
	// Round other bodies ground is kept only this far past their reach (a wandering body with
	// the player's margin left a trail of kept ground behind it).
	static constexpr double SURFACE_BODY_KEEP = 32.0;
	static constexpr int FOCUS_MSEC = 20000;
	// Surface streaming gives the surface band collision only near the bodies (collision is
	// most of a standing chunk's memory, and the main thread's cost to place it): within
	// COLLISION_VIEW of the local player (its shots, the rain round it), COLLISION_BODY of
	// other bodies and round the spots asked for, kept COLLISION_KEEP further. A chunk coming
	// into reach gets it on the brush's lane, at most COLLISION_ADDS_PER_LOOK a look.
	static constexpr double COLLISION_VIEW = 200.0;
	static constexpr double COLLISION_BODY = 32.0;
	static constexpr double COLLISION_KEEP = 32.0;
	static constexpr int COLLISION_ADDS_PER_LOOK = 48;

	// Tasks of the map's build on the pool at once (set from the processor count).
	static int world_build_in_flight();

	ChunkedTerrainWorld();
	~ChunkedTerrainWorld();

	// --- Exported settings ---
	double chunk_size = 12.0;
	int chunk_resolution = 1;
	double voxel_size = 1.0;
	bool noise_enabled = true;
	int noise_seed = 42;
	double noise_frequency = 0.008;
	double noise_amplitude = 3.0;
	int noise_octaves = 3;
	double noise_lacunarity = 2.0;
	double noise_gain = 0.5;
	bool caves_enabled = false;
	double iso_level = 0.0;
	bool generate_collision = true;
	int loose_rock_voxels = 8;
	Ref<Material> terrain_material;
	bool is_playable_world = true;
	bool rebuild_on_ready = true;
	// Main-thread time a frame may spend placing the world build's finished chunks. The loading
	// screen lowers it once the game is on, so the rest of the map builds behind play without
	// costing frames (streaming keeps PLACE_BUDGET_USEC).
	int place_budget_usec = PLACE_BUDGET_USEC;
	bool auto_rebuild_in_editor = false;
	bool use_threaded_rebuild = true;
	int max_concurrent_rebuild_tasks = 4;
	double play_ring = 96.0;
	bool stream_underground = false;
	// Stream the surface too (see the top of this file), within this many metres of the player.
	bool stream_surface = false;
	double surface_view = 672.0;
	// The ground casts the sun's shadows only within this many metres (x/z) of the local player:
	// further out they are lost in the haze, and every chunk drawn into every cascade costs a
	// frame. 0 casts everywhere.
	double shadow_reach = 0.0;
	// Water in the caves, and liquid that flows when the ground is dug (`TerrainLiquids`).
	bool liquids_enabled = true;

	AABB edit_bounds;
	Array solids;
	Callable edit_gate;

	// --- Hooks a kind of world overrides ---
	virtual void _ensure_world_defaults() {}
	virtual void _register_playable_groups() {}
	virtual Vector3i _get_grid_dimensions() const { return Vector3i(3, 3, 3); }
	virtual String _get_world_log_name() const { return "Terrain"; }
	virtual void _apply_world_specific_settings(const Ref<TerrainSettings> &settings) {}
	virtual String _world_summary(const Ref<TerrainSettings> &settings) { return ""; }
	virtual Ref<WorldDensity> _build_world_density(const Ref<TerrainSettings> &settings);
	virtual double get_surface_datum_y() const { return get_global_position().y; }
	virtual Ref<Material> _effective_material() const { return terrain_material; }
	virtual void _request_rebuild();
	virtual void rebuild_all();
	virtual void on_ready();

	// --- The build ---
	void destroy_all();
	void rebuild_all_editor() { rebuild_all(); }
	bool is_building() const { return world_building; }
	void focus_build_at(const Vector3 &world_position, double radius = 0.0, bool primary = false);
	bool is_ground_ready_around(const Vector3 &world_position, double radius = 0.0);
	bool play_ground_ready();
	double get_built_reach(const Vector3 &world_position) const;
	void begin_build();
	bool ground_missing_under(Node3D *body);

	// --- Measures ---
	int get_chunk_count() const { return (int)chunks.size(); }
	int get_total_vertex_count() const;
	int get_total_triangle_count() const;
	int get_edited_voxel_count() const { return edits->get_override_count(); }
	Vector3i get_grid_dimensions() const { return _get_grid_dimensions(); }
	int get_base_cells_per_axis() const;
	int get_cells_per_axis() const { return get_base_cells_per_axis() * chunk_resolution; }
	int get_voxels_per_chunk() const;
	double get_chunk_world_extent() const { return chunk_size; }
	double get_world_step() const { return chunk_size / (double)get_cells_per_axis(); }
	double get_voxel_size() const { return get_world_step(); }
	Vector3 get_world_extents() const;
	double get_bedrock_y() const;
	Dictionary footing(const Vector3 &center, double half_x, double half_z, double top_y) const;
	Ref<TerrainSettings> get_settings_snapshot() { return _make_settings_snapshot(); }
	Ref<TerrainEdits> get_terrain_edits() const { return edits; }
	Vector3 get_grid_world_origin() const { return get_global_position() + get_grid_origin_local(); }
	Vector3 snap_to_sample(const Vector3 &world_position) const;
	Vector3 get_grid_origin_local() const { return -get_world_extents() * 0.5f; }

	// --- The brush and edits ---
	void begin_continuous_edit() { continuous_edit_depth += 1; }
	void end_continuous_edit();
	void prepare_edit_around(const Vector3 &world_position, double radius);
	bool is_solid_at(const Vector3 &world_position);
	// The TerrainMaterials kind of the structure (a solid with a "material") at a point; 0 for
	// none: how hard it is to dig.
	int structure_material_at(const Vector3 &p_world_position);
	// Whether a structure solid holds the point or a point p_reach * 0.7 out along an axis.
	bool touches_structure(const Vector3 &p_center, double p_reach);
	double density_at(const Vector3 &world_position, const Variant &sample_cache = Variant());
	bool can_edit_at(const Vector3 &world_position) const;
	void apply_brush(const Vector3 &world_position, double radius, bool add_solid, int material = 0);
	void apply_box(const Vector3 &center, const Vector3 &half_extents, bool add_solid, int material = 0);
	static Dictionary sphere_edit(const Vector3 &world_position, double radius, bool add_solid, int material);
	static Dictionary box_edit(const Vector3 &center, const Vector3 &half_extents, bool add_solid, int material);
	bool apply_edit(Dictionary edit);
	bool allows_edit(const Dictionary &edit) const;
	static int estimate_voxels(const Dictionary &edit, double p_voxel_size);
	TypedArray<Dictionary> get_edit_log() const;
	Dictionary export_edit_state() const;
	void import_edit_state(const Dictionary &state);
	bool buries_fighter(const Dictionary &edit);

	// --- Liquids ---
	TerrainLiquids *get_liquids() const { return liquids; }
	Dictionary liquid_at(const Vector3 &p_world_position) const;
	double liquid_depth_at(const Vector3 &p_world_position) const;
	int liquid_kind_at(const Vector3 &p_world_position) const;
	double add_liquid(const Vector3 &p_world_position, double p_volume, int p_kind);
	Dictionary take_liquid(const Vector3 &p_world_position, double p_radius, double p_volume, int p_kind);
	static double fighter_clearance() { return FIGHTER_CLEARANCE; }

	// --- Internals the scripts and tests reach ---
	Ref<TerrainSettings> _make_settings_snapshot();
	Ref<TerrainSettings> _make_thread_settings_snapshot();
	Ref<WorldDensity> _get_bake_density();
	void _invalidate_bake_density();
	Ref<TerrainSettings> _build_settings();
	Vector3 _chunk_corner_local(const Vector3i &chunk_coordinate, const Ref<TerrainSettings> &settings) const;
	AABB _get_chunk_world_aabb(const Vector3i &chunk_coordinate, const Ref<TerrainSettings> &settings) const;
	bool _is_streamed(const Vector3i &chunk_coordinate) const;
	bool _stands(const Vector3i &chunk_coordinate) const;
	TypedArray<Vector3i> _chunks_touching_bound(const Vector3 &world_position, double radius);
	TypedArray<Vector2i> _columns_touching_bound(const Vector3 &world_position, double radius);
	Vector3 _grid_corner() const;
	void _queue_chunk_rebuild(const Vector3i &chunk_coordinate, const AABB &bounds);
	void _dispatch_pending_rebuilds();
	Dictionary _ground_round_bound(const Vector3 &world_position, double radius);
	int _build_group(const Vector3i &chunk_coordinate) const;
	TypedArray<Vector3i> _get_chunk_coordinates_intersecting_aabb_bound(const AABB &bounds);
	TypedArray<Vector3i> _get_chunk_coordinates_intersecting_sphere_bound(const Vector3 &center, double radius);
	String _world_summary_bound(const Ref<TerrainSettings> &settings) { return _world_summary(settings); }
	Ref<WorldDensity> _build_world_density_bound(const Ref<TerrainSettings> &settings) { return _build_world_density(settings); }
	Vector3i _get_grid_dimensions_bound() const { return _get_grid_dimensions(); }

	Dictionary _get_chunks_dict() const;
	Dictionary _get_deep_dict() const { return set_to_dict(deep); }
	Dictionary _get_placed_dict() const;
	Dictionary _get_async_jobs_dict() const;
	Dictionary _get_play_columns_dict() const;
	Dictionary _get_play_chunks_dict() const { return set_to_dict(play_chunks); }
	Dictionary _get_stream_loaded_dict() const { return set_to_dict(stream_loaded); }
	Dictionary _get_stream_inflight_dict() const { return set_to_dict(stream_inflight); }
	Dictionary _get_inflight_dict() const { return set_to_dict(inflight_chunk_coordinates); }
	Dictionary _get_pending_rebuilds_dict() const;
	Dictionary _get_field_cache_dict() const;
	Dictionary _get_world_build_tasks_dict() const;
	TypedArray<Vector3i> _get_world_build_queue() const;
	TypedArray<Vector3i> _get_stream_queue() const;
	int _get_world_build_placed() const { return world_build_placed; }
	int _get_world_build_total() const { return world_build_total; }
	int _get_running_async_tasks() const { return running_async_tasks; }
	int _get_async_jobs_count() const { return (int)async_jobs.size(); }
	bool _get_held_waiting() const { return play_waiting; }

	// --- Property accessors ---
	void set_chunk_size(double v);
	double get_chunk_size() const { return chunk_size; }
	void set_chunk_resolution(int v);
	int get_chunk_resolution() const { return chunk_resolution; }
	void set_voxel_size(double v);
	double get_voxel_size_setting() const { return voxel_size; }
	void set_noise_enabled(bool v);
	bool get_noise_enabled() const { return noise_enabled; }
	void set_noise_seed(int v);
	int get_noise_seed() const { return noise_seed; }
	void set_noise_frequency(double v);
	double get_noise_frequency() const { return noise_frequency; }
	void set_noise_amplitude(double v);
	double get_noise_amplitude() const { return noise_amplitude; }
	void set_noise_octaves(int v);
	int get_noise_octaves() const { return noise_octaves; }
	void set_noise_lacunarity(double v);
	double get_noise_lacunarity() const { return noise_lacunarity; }
	void set_noise_gain(double v);
	double get_noise_gain() const { return noise_gain; }
	void set_caves_enabled(bool v);
	bool get_caves_enabled() const { return caves_enabled; }
	void set_iso_level(double v);
	double get_iso_level() const { return iso_level; }
	void set_generate_collision(bool v);
	bool get_generate_collision() const { return generate_collision; }
	void set_loose_rock_voxels(int v);
	int get_loose_rock_voxels() const { return loose_rock_voxels; }
	void set_terrain_material(const Ref<Material> &v) { terrain_material = v; }
	Ref<Material> get_terrain_material() const { return terrain_material; }
	void set_is_playable_world(bool v) { is_playable_world = v; }
	bool get_is_playable_world() const { return is_playable_world; }
	void set_rebuild_on_ready(bool v) { rebuild_on_ready = v; }
	bool get_rebuild_on_ready() const { return rebuild_on_ready; }
	void set_place_budget_usec(int p_value) { place_budget_usec = MAX(p_value, 500); }
	int get_place_budget_usec() const { return place_budget_usec; }
	void set_auto_rebuild_in_editor(bool v) { auto_rebuild_in_editor = v; }
	bool get_auto_rebuild_in_editor() const { return auto_rebuild_in_editor; }
	void set_use_threaded_rebuild(bool v) { use_threaded_rebuild = v; }
	bool get_use_threaded_rebuild() const { return use_threaded_rebuild; }
	void set_max_concurrent_rebuild_tasks(int v) { max_concurrent_rebuild_tasks = v; }
	int get_max_concurrent_rebuild_tasks() const { return max_concurrent_rebuild_tasks; }
	void set_play_ring(double v) { play_ring = v; }
	double get_play_ring() const { return play_ring; }
	void set_stream_underground(bool v) { stream_underground = v; }
	bool get_stream_underground() const { return stream_underground; }
	void set_stream_surface(bool p_value) { stream_surface = p_value; }
	bool get_stream_surface() const { return stream_surface; }
	void set_surface_view(double p_value) { surface_view = MAX(p_value, 16.0); }
	double get_surface_view() const { return surface_view; }
	// The far ground (terrain_lod.cpp).
	void set_lod_enabled(bool p_value) { lod_enabled = p_value; }
	bool get_lod_enabled() const { return lod_enabled; }
	Ref<Material> get_lod_material();
	// The far water's copy of the liquids' material.
	Ref<Material> get_lod_water_material();
	int get_lod_water_count() const { return (int)lod_water.size(); }
	bool is_lod_ready() const;
	Vector2i get_lod_progress() const { return Vector2i(lod_done, lod_total); }
	int get_lod_piece_count() const { return (int)lod_pieces.size(); }
	void set_merge_chunks(bool p_value) { merge_chunks = p_value; }
	bool get_merge_chunks() const { return merge_chunks; }
	int get_cluster_count() const { return clusters.get_block_count(); }
	int get_packed_cluster_count() const { return clusters.get_packed_count(); }
	void set_shadow_reach(double p_value);
	double get_shadow_reach() const { return shadow_reach; }
	void set_liquids_enabled(bool p_value);
	bool get_liquids_enabled() const { return liquids_enabled; }
	void set_edit_bounds(const AABB &v) { edit_bounds = v; }
	AABB get_edit_bounds() const { return edit_bounds; }
	void set_solids(const Array &v);
	TypedArray<Dictionary> get_solids() const;
	void set_edit_gate(const Callable &v) { edit_gate = v; }
	Callable get_edit_gate() const { return edit_gate; }

protected:
	// Setters call this: the density caches are stale and a rebuild may be due.
	void settings_changed();
	static Dictionary set_to_dict(const CoordSet &set);
	std::vector<Vector3i> _chunks_touching(const Vector3 &world_position, double radius);
	std::vector<Vector2i> _columns_touching(const Vector3 &world_position, double radius);
	CoordSet _ground_round(const Vector3 &world_position, double radius);
	std::vector<Vector3i> _get_chunk_coordinates_intersecting_aabb(const AABB &bounds);

	CoordMap<TerrainChunk *> chunks;
	TerrainLiquids *liquids = nullptr;
	// The chunks drawn a block at a time (off in the editor, or with merge_chunks off).
	ChunkClusters clusters;
	bool merge_chunks = true;

	// The far ground: the surface band past the full-detail ring, built coarse (terrain_lod.cpp).
	// Coarse blocks a side of a piece (one draw call), how many build at a time, how long a dig's
	// coarse blocks wait before they are built again, how long a piece waits for more of its
	// blocks before it is stitched (milliseconds).
	static constexpr int LOD_PIECE = 4;
	static constexpr int LOD_BATCH = 24;
	static constexpr uint64_t LOD_EDIT_SETTLE_MSEC = 3000;
	static constexpr uint64_t LOD_PIECE_SETTLE_MSEC = 500;
	struct LodBlock {
		Ref<TerrainMeshResult> mesh;
		bool built = false;
		bool queued = false;
		bool dirty = false;
		uint64_t dirty_msec = 0;
	};
	struct LodJob {
		LocalVector<Vector3i> coordinates;
		LocalVector<Ref<ChunkBuildResult>> results;
		Ref<TerrainSettings> settings;
		int64_t task_id = -1;
		uint64_t started_msec = 0;
		static void run_element(void *p_userdata, uint32_t p_index);
	};
	HashMap<Vector3i, LodBlock> lod_blocks;
	HashMap<Vector3i, MeshInstance3D *> lod_pieces;
	HashMap<Vector3i, uint64_t> lod_pieces_stale;
	LocalVector<Vector3i> lod_queue;
	uint32_t lod_queue_at = 0;
	LodJob lod_job;
	Ref<Material> lod_material;
	// The far water: the lakes' and rivers' surfaces past the ring, a sheet a piece's column
	// (its x and z), made from the water plans (LakeMap, RiverMap) a few columns a frame.
	HashMap<Vector2i, MeshInstance3D *> lod_water;
	LocalVector<Vector2i> lod_water_queue;
	uint32_t lod_water_at = 0;
	Ref<Material> lod_water_material;
	bool lod_enabled = true;
	bool lod_started = false;
	int lod_total = 0;
	int lod_done = 0;
	bool lod_wanted() const;
	static Vector3i lod_piece_of(const Vector3i &p_block);
	Ref<TerrainSettings> lod_settings();
	Vector3 lod_block_middle(const Vector3i &p_block) const;
	Vector3 lod_focus() const;
	void lod_start();
	void lod_tick();
	void lod_stitch_pieces(uint64_t p_now);
	void lod_stitch_piece(const Vector3i &p_piece);
	void lod_mark_edited(const AABB &p_bounds);
	void lod_build_water(const Vector2i &p_column);
	void lod_wait();
	void lod_clear();
	bool rebuild_queued = false;
	Ref<TerrainEdits> edits;
	std::vector<Dictionary> edit_log;
	int next_edit_sequence = 1;
	int continuous_edit_depth = 0;
	Ref<WorldDensity> bake_density;
	Ref<WorldDensity> density_prototype;
	Vector3 prototype_origin;
	CoordMap<AABB> pending_rebuilds;
	std::vector<Vector3i> pending_order;
	struct ChunkCache {
		Ref<SignedDensityField> field;
		Ref<ChunkMeshBlocks> blocks;
	};
	CoordMap<ChunkCache> field_cache;
	std::deque<Vector3i> field_cache_order;
	bool pending_rebuild_collision = false;
	bool async_rebuild_requested = false;
	std::vector<std::unique_ptr<BuildJob>> async_jobs;
	int running_async_tasks = 0;
	CoordSet inflight_chunk_coordinates;

	bool world_building = false;
	std::vector<Vector3i> world_build_queue;
	std::vector<std::unique_ptr<BuildJob>> world_build_tasks;
	Ref<TerrainSettings> world_build_settings;
	// The world build's summary for its log line, worked out when it starts (behind the loading
	// screen): working it out at the end sampled the whole map in one frame of play.
	String world_build_summary;
	Vector3i world_build_grid;
	int world_build_total = 0;
	int world_build_placed = 0;
	int64_t world_build_started_msec = 0;
	std::vector<Vector4> build_focus;
	// When each build focus was asked for (surface streaming lets them go after FOCUS_MSEC).
	std::vector<uint64_t> build_focus_msec;
	std::vector<Vector4> primary_focus;
	std::vector<Vector4> order_focus;
	int order_tick = 0;
	bool queue_stale = false;
	std::vector<uint8_t> play_columns;
	int play_column_count = 0;
	CoordSet play_chunks;
	CoordSet deep;
	CoordSet placed;
	// The order the map's build placed its chunks in (the scripts' _placed kept it).
	std::vector<Vector3i> placed_order;
	std::vector<int> column_missing;

	std::vector<int> stream_floor;
	// Each column's surface band starts at this layer (under it, the streamed underground), and
	// with surface streaming how many of the band's chunks do not stand.
	std::vector<int> band_floor;
	std::vector<int> band_missing;
	// And it stops under this layer, but for the layers over it listed (in order) in band_extra:
	// those a structure stands in.
	LocalVector<int> band_top;
	LocalVector<LocalVector<int>> band_extra;
	// The surface band is wanted and kept by whole columns (a chunk each would be tens of
	// thousands of entries every look): how near its nearest asker wants a column (INF: not
	// wanted), and whether any keeps it.
	std::vector<double> column_want;
	std::vector<uint8_t> column_keep;
	// Per column, whether its band wants collision (2), may keep it (1) or drops it (0); and
	// the chunks that have collision.
	std::vector<uint8_t> column_collide;
	CoordSet collided;
	Vector3i stream_grid;
	CoordSet stream_loaded;
	CoordSet stream_inflight;
	std::vector<std::unique_ptr<BuildJob>> stream_tasks;
	CoordMap<double> stream_wanted;
	CoordSet stream_keep;
	std::vector<Vector3i> stream_queue;
	int stream_tick = 0;
	bool play_waiting = true;

	void process_frame();
	void configure_liquids(const Ref<TerrainSettings> &p_settings, const Vector3i &p_grid);
	void physics_frame();
	void abandon_world_build();
	void reset_stream();
	void clear_chunks();
	void rebuild_all_sync(const Ref<TerrainSettings> &settings, const Vector3i &grid_dimensions);
	void build_chunk_at(const Vector3i &chunk_coordinate, const Ref<ChunkBuildResult> &result,
			const Ref<TerrainSettings> &settings);
	void log_rebuild_complete(int chunk_count, const Ref<TerrainSettings> &settings, const Vector3i &grid_dimensions,
			int64_t elapsed_ms, const String &p_summary);
	void deferred_rebuild();
	bool use_threaded() const;
	void queue_every_chunk();
	void mark_deep_chunks(const Ref<TerrainSettings> &settings, const Vector3i &grid);
	void count_missing_columns();
	void poll_world_build();
	void place_built_chunk(BuildJob *job, int index);
	void note_placed_chunk(const Vector3i &chunk_coordinate);
	void fill_world_build();
	int pool_load() const { return (int)(world_build_tasks.size() + stream_tasks.size()) + running_async_tasks; }
	int build_task_chunks() const;
	void sort_world_build_queue();
	double focus_distance(const Vector2 &column_centre) const;
	void chunk_span(const Vector3 &world_position, double radius, Vector3i &low, Vector3i &high);
	CoordSet play_ground();
	void add_surface_band(const Vector2i &column, CoordSet &out) const;
	bool ground_complete(const CoordSet &set) const;
	void emit_build_progress();
	void follow_local_player();
	// Shadow reach: which chunks cast, round where the local player stands.
	Vector2 shadow_focus;
	bool shadow_focus_set = false;
	int shadow_tick = 0;
	void follow_shadows();
	void cast_chunk_shadow(TerrainChunk *p_chunk, const Vector3i &p_chunk_coordinate) const;
	bool streaming() const;
	int streamed_below(const Vector2i &column) const;
	void look_for_streamed_chunks();
	void want_round(const Vector3 &point, double reach, double surface_reach, CoordMap<double> &wanted,
			CoordSet &keep, double surface_keep = SURFACE_KEEP);
	bool stream_kept(const Vector3i &chunk_coordinate) const;
	void mark_collision(const Vector3 &point, double reach);
	bool collision_wanted(const Vector3i &chunk_coordinate) const;
	bool chunk_lacks_collision(const Vector3i &chunk_coordinate) const;
	void note_collision(const Vector3i &chunk_coordinate);
	void update_collision_reach();
	bool surface_streaming() const;
	void note_band(const Vector3i &chunk_coordinate, int change);
	// The layer a column's band stops under (the grid's top without surface streaming), how many
	// layers its band has, and its nth layer from the bottom (the extras after the run).
	int band_top_of(int p_index) const;
	int band_layer_count(int p_index) const;
	int band_layer(int p_index, int p_nth) const;
	bool in_band(const Vector3i &p_chunk_coordinate) const;
	// Over a column's band top and not one of its extras: air, which nothing waits for.
	bool over_band(const Vector3i &p_chunk_coordinate) const;
	// Adds a chunk over its column's band top to the band (missing until it stands).
	void add_band_chunk(const Vector3i &p_chunk_coordinate);
	// Adds the chunks over the band a solid passes through (its distance at a chunk's middle
	// within the chunk's half diagonal), or that a box reaches into.
	void add_solid_to_band(const Dictionary &p_solid);
	void add_box_to_band(const AABB &p_box);
	// The same for every voxel the edits made solid (a saved world's building).
	void add_edits_to_band();
	double surface_built_reach(const Vector3 &world_position) const;
	void free_streamed_chunk(const Vector3i &chunk_coordinate);
	void fill_stream();
	bool stream_waiting() const;
	void poll_stream();
	void hold_bodies_off_missing_ground();
	static bool is_local_body(Node3D *body);
	void prepare_edits();
	void rebuild_changed_chunks();
	void start_single_chunk_async_rebuild(const Vector3i &chunk_coordinate, bool rebuild_collision,
			const AABB &bounds = AABB(), bool prepare_only = false);
	void poll_async_rebuilds();
	void apply_async_job(BuildJob *job);
	void rebuild_chunk_coordinates(const std::vector<Vector3i> &chunk_coordinates, Ref<TerrainSettings> settings);
	bool edit_overlaps_body(const Dictionary &edit, Node3D *body);
	void submit(std::vector<std::unique_ptr<BuildJob>> &tasks, std::unique_ptr<BuildJob> job, const String &description);
	bool job_done(BuildJob *job);
	int column_index(int x, int z) const { return x + z * world_build_grid.x; }
	bool play_column(const Vector2i &column) const;
};

} // namespace godot
