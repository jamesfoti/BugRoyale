// Rivers on a map's ground. A priority flood over the surface's heights on a `CELL` grid, from
// the map's edges inwards, gives every point the neighbour its water runs to (over a hollow's
// lip when it is in one), so the points make a drainage tree with the edges as its mouths. Each
// point gathers the rain of everything upstream of it (rain from the climate's wetness: little
// in a desert); where that catchment passes `CATCHMENT` (divided by the map's river amount) the
// point is a river, wider and deeper as its catchment grows, and its channel is carved into the
// ground with sloping banks and filled part way with still water. The grid is read through a slow
// warp, so a channel meanders instead of running along the grid's lines. Built once a map on the
// main thread, from the ground before the rivers cut it, and shared by every chunk build.
#pragma once

#include "common.h"

#include <godot_cpp/templates/local_vector.hpp>

namespace godot {

class WorldDensity;

class RiverMap : public RefCounted {
	GDCLASS(RiverMap, RefCounted)

protected:
	static void _bind_methods();

public:
	static constexpr double CELL = 4.0;
	// The catchment in square metres (of full rain) a river starts from.
	static constexpr double CATCHMENT = 25000.0;
	// A river's width at its start and its widest, how deep it cuts for its width, how far its
	// banks slope out, and how full of water its channel is.
	static constexpr double MIN_WIDTH = 2.0;
	static constexpr double MAX_WIDTH = 9.0;
	static constexpr double DEPTH_PER_WIDTH = 0.35;
	static constexpr double BANK_PER_DEPTH = 1.5;
	static constexpr double WATER_FILL = 0.6;
	// How far the warp bends a channel off its grid line, and how long its bends are.
	static constexpr double MEANDER = 8.0;
	static constexpr double MEANDER_LENGTH = 70.0;

	// The map's rivers; `p_amount` scales how many there are (0: none).
	static Ref<RiverMap> build(const WorldDensity &p_density, double p_amount);
	static Ref<RiverMap> build_for(const Ref<WorldDensity> &p_density, double p_amount);

	// How deep the channels cut the ground at a point (0 away from them).
	double carve_at(double p_world_x, double p_world_z) const;
	// How deep the river's water stands over its cut bed at a point (0 where there is none).
	double water_depth_at(double p_world_x, double p_world_z) const;
	int get_river_count() const { return river_count; }
	double get_length() const { return length; }
	String summary() const;

private:
	double origin_x = 0.0;
	double origin_z = 0.0;
	int width = 0;
	int depth = 0;
	LocalVector<float> carve;
	LocalVector<float> water;
	TNoise meander_x;
	TNoise meander_z;

	// A point read through the warp, in grid units from the first cell's middle.
	Vector2 warped_grid(double p_world_x, double p_world_z) const;
	int river_count = 0;
	double length = 0.0;
};

} // namespace godot
