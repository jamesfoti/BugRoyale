#include "river_map.h"

#include "world_density.h"

namespace godot {

namespace {

struct DrainPoint {
	float level = 0.0f;
	int index = 0;
};

// A binary heap on the lowest level.
class DrainQueue {
public:
	bool is_empty() const { return points.is_empty(); }

	void push(float p_level, int p_index) {
		DrainPoint point;
		point.level = p_level;
		point.index = p_index;
		points.push_back(point);
		uint32_t child = points.size() - 1;
		while (child > 0) {
			uint32_t parent = (child - 1) / 2;
			if (points[parent].level <= points[child].level) {
				break;
			}
			swap(parent, child);
			child = parent;
		}
	}

	DrainPoint pop() {
		DrainPoint lowest = points[0];
		points[0] = points[points.size() - 1];
		points.resize(points.size() - 1);
		uint32_t parent = 0;
		while (true) {
			uint32_t first = parent * 2 + 1;
			uint32_t second = first + 1;
			uint32_t smallest = parent;
			if (first < points.size() && points[first].level < points[smallest].level) {
				smallest = first;
			}
			if (second < points.size() && points[second].level < points[smallest].level) {
				smallest = second;
			}
			if (smallest == parent) {
				break;
			}
			swap(parent, smallest);
			parent = smallest;
		}
		return lowest;
	}

private:
	LocalVector<DrainPoint> points;

	void swap(uint32_t p_first, uint32_t p_second) {
		DrainPoint held = points[p_first];
		points[p_first] = points[p_second];
		points[p_second] = held;
	}
};

const int NEIGHBOUR_X[8] = { 1, -1, 0, 0, 1, 1, -1, -1 };
const int NEIGHBOUR_Z[8] = { 0, 0, 1, -1, 1, -1, 1, -1 };
// Each step over a flat (a filled hollow) rises this much, so the water still finds its way out.
const float FLAT_STEP = 0.001f;

} // namespace

Ref<RiverMap> RiverMap::build(const WorldDensity &p_density, double p_amount, double p_voxel) {
	Ref<RiverMap> rivers;
	rivers.instantiate();
	RiverMap *map = rivers.ptr();
	if (!p_density.open_terrain_enabled || p_amount <= 0.0) {
		return rivers;
	}
	Vector3 low = p_density.bounds_center - p_density.bounds_half;
	map->origin_x = (double)low.x;
	map->origin_z = (double)low.z;
	map->meander_x = TNoise::make(p_density.get_land_seed() + 6701, TNoise::SIMPLEX, 1.0 / MEANDER_LENGTH, 2);
	map->meander_z = TNoise::make(p_density.get_land_seed() + 6702, TNoise::SIMPLEX, 1.0 / MEANDER_LENGTH, 2);
	map->width = MAX(tmath::ceili((double)p_density.bounds_half.x * 2.0 / CELL), 1);
	map->depth = MAX(tmath::ceili((double)p_density.bounds_half.z * 2.0 / CELL), 1);
	int count = map->width * map->depth;
	LocalVector<float> heights;
	LocalVector<int> drains_to;
	LocalVector<int> order;
	LocalVector<uint8_t> closed;
	heights.resize(count);
	drains_to.resize(count);
	closed.resize(count);
	map->carve.resize(count);
	map->freeboard.resize(count);
	for (int z = 0; z < map->depth; z++) {
		for (int x = 0; x < map->width; x++) {
			int index = x + z * map->width;
			heights[index] = (float)p_density.planning_height(map->origin_x + ((double)x + 0.5) * CELL,
					map->origin_z + ((double)z + 0.5) * CELL);
			drains_to[index] = -1;
			closed[index] = 0;
			map->carve[index] = 0.0f;
			map->freeboard[index] = (float)DRY_FREEBOARD;
		}
	}
	// The flood: lowest first from the edges, each point draining to the one it was reached from.
	DrainQueue queue;
	for (int z = 0; z < map->depth; z++) {
		for (int x = 0; x < map->width; x++) {
			if (x == 0 || z == 0 || x == map->width - 1 || z == map->depth - 1) {
				int index = x + z * map->width;
				closed[index] = 1;
				queue.push(heights[index], index);
			}
		}
	}
	while (!queue.is_empty()) {
		DrainPoint point = queue.pop();
		order.push_back(point.index);
		int x = point.index % map->width;
		int z = point.index / map->width;
		for (int neighbour = 0; neighbour < 8; neighbour++) {
			int next_x = x + NEIGHBOUR_X[neighbour];
			int next_z = z + NEIGHBOUR_Z[neighbour];
			if (next_x < 0 || next_z < 0 || next_x >= map->width || next_z >= map->depth) {
				continue;
			}
			int next = next_x + next_z * map->width;
			if (closed[next] != 0) {
				continue;
			}
			closed[next] = 1;
			drains_to[next] = point.index;
			queue.push(MAX(heights[next], point.level + FLAT_STEP), next);
		}
	}
	// The catchments: each point's rain, passed down the tree from the far ends.
	double cell_area = CELL * CELL;
	LocalVector<double> catchment;
	LocalVector<uint8_t> fed;
	catchment.resize(count);
	fed.resize(count);
	for (int index = 0; index < count; index++) {
		double world_x = map->origin_x + ((double)(index % map->width) + 0.5) * CELL;
		double world_z = map->origin_z + ((double)(index / map->width) + 0.5) * CELL;
		double wetness = (double)p_density.climate_at(world_x, world_z).y + p_density.lake_wetness;
		// Rain on a dry area runs off it but feeds no river.
		catchment[index] = p_density.is_dry(world_x, world_z) ? 0.0 : tmath::smoothstep(0.1, 0.7, wetness) * cell_area;
		fed[index] = 0;
	}
	for (int position = (int)order.size() - 1; position >= 0; position--) {
		int index = order[position];
		if (drains_to[index] >= 0) {
			catchment[drains_to[index]] += catchment[index];
		}
	}
	// The channels, carved with sloping banks; a deeper map cuts deeper rivers.
	double start = CATCHMENT / tmath::clampd(p_amount, 0.05, 1.0);
	double scale = tmath::clampd(p_density.noise_amplitude / 4.0, 0.4, 1.5) * p_density.river_scale;
	double least_width = tmath::maxd(MIN_WIDTH, p_voxel * LEAST_VOXELS_ACROSS);
	double least_cut = p_voxel * LEAST_VOXELS_DEEP;
	for (int index = 0; index < count; index++) {
		if (catchment[index] >= start && drains_to[index] >= 0) {
			fed[drains_to[index]] = 1;
		}
	}
	// How far each point is from the channel whose water it holds: the nearest one sets how far
	// under its banks the water stands.
	LocalVector<float> water_distance;
	water_distance.resize(count);
	for (int index = 0; index < count; index++) {
		water_distance[index] = std::numeric_limits<float>::infinity();
	}
	for (int index = 0; index < count; index++) {
		if (catchment[index] < start) {
			continue;
		}
		if (fed[index] == 0) {
			map->river_count += 1;
		}
		map->length += CELL;
		double river_width = tmath::maxd(
				tmath::clampd(MIN_WIDTH * std::sqrt(catchment[index] / start), MIN_WIDTH, MAX_WIDTH), least_width);
		double cut = tmath::maxd(tmath::clampd(river_width * DEPTH_PER_WIDTH, 0.8, 3.0) * scale, least_cut);
		double half = river_width * 0.5;
		double reach = half + cut * BANK_PER_DEPTH + CELL * 0.5;
		double dry_bank = cut * (1.0 - WATER_FILL);
		int x = index % map->width;
		int z = index / map->width;
		int span = tmath::ceili(reach / CELL);
		for (int offset_z = -span; offset_z <= span; offset_z++) {
			for (int offset_x = -span; offset_x <= span; offset_x++) {
				int near_x = x + offset_x;
				int near_z = z + offset_z;
				if (near_x < 0 || near_z < 0 || near_x >= map->width || near_z >= map->depth) {
					continue;
				}
				double distance = std::sqrt((double)(offset_x * offset_x + offset_z * offset_z)) * CELL;
				if (distance > reach) {
					continue;
				}
				int near = near_x + near_z * map->width;
				if (p_density.is_dry(map->origin_x + ((double)near_x + 0.5) * CELL,
							map->origin_z + ((double)near_z + 0.5) * CELL)) {
					continue;
				}
				double profile = 1.0 - tmath::smoothstep(half, reach, distance);
				map->carve[near] = MAX(map->carve[near], (float)(cut * profile));
				if ((float)distance < water_distance[near]) {
					water_distance[near] = (float)distance;
					map->freeboard[near] = (float)dry_bank;
				}
			}
		}
	}
	return rivers;
}

Ref<RiverMap> RiverMap::build_for(const Ref<WorldDensity> &p_density, double p_amount, double p_voxel) {
	if (p_density.is_null()) {
		Ref<RiverMap> none;
		none.instantiate();
		return none;
	}
	return build(**p_density, p_amount, p_voxel);
}

Vector2 RiverMap::warped_grid(double p_world_x, double p_world_z) const {
	double world_x = p_world_x + meander_x.get_2d(p_world_x, p_world_z) * MEANDER;
	double world_z = p_world_z + meander_z.get_2d(p_world_x, p_world_z) * MEANDER;
	return Vector2((real_t)((world_x - origin_x) / CELL - 0.5), (real_t)((world_z - origin_z) / CELL - 0.5));
}

double RiverMap::carve_at(double p_world_x, double p_world_z) const {
	if (width <= 0 || river_count == 0) {
		return 0.0;
	}
	return read(carve, p_world_x, p_world_z);
}

double RiverMap::read(const LocalVector<float> &p_grid, double p_world_x, double p_world_z) const {
	Vector2 grid = warped_grid(p_world_x, p_world_z);
	double grid_x = (double)grid.x;
	double grid_z = (double)grid.y;
	int x = tmath::floori(grid_x);
	int z = tmath::floori(grid_z);
	double share_x = grid_x - (double)x;
	double share_z = grid_z - (double)z;
	double total = 0.0;
	for (int corner = 0; corner < 4; corner++) {
		int corner_x = tmath::clampi(x + (corner & 1), 0, width - 1);
		int corner_z = tmath::clampi(z + (corner >> 1), 0, depth - 1);
		double weight = ((corner & 1) != 0 ? share_x : 1.0 - share_x) * ((corner >> 1) != 0 ? share_z : 1.0 - share_z);
		total += (double)p_grid[corner_x + corner_z * width] * weight;
	}
	return total;
}

double RiverMap::water_depth_at(double p_world_x, double p_world_z) const {
	if (width <= 0 || river_count == 0) {
		return 0.0;
	}
	double cut = read(carve, p_world_x, p_world_z);
	if (cut <= 0.0) {
		return 0.0;
	}
	return tmath::maxd(cut - read(freeboard, p_world_x, p_world_z), 0.0);
}

String RiverMap::summary() const {
	if (river_count == 0) {
		return "no rivers";
	}
	return itos(river_count) + (river_count == 1 ? " river" : " rivers") + " (" + itos(tmath::roundi(length)) + " m)";
}

void RiverMap::_bind_methods() {
	ClassDB::bind_static_method("RiverMap", D_METHOD("build", "density", "amount", "voxel"), &RiverMap::build_for, DEFVAL(0.0));
	ClassDB::bind_method(D_METHOD("carve_at", "world_x", "world_z"), &RiverMap::carve_at);
	ClassDB::bind_method(D_METHOD("water_depth_at", "world_x", "world_z"), &RiverMap::water_depth_at);
	ClassDB::bind_method(D_METHOD("get_river_count"), &RiverMap::get_river_count);
	ClassDB::bind_method(D_METHOD("get_length"), &RiverMap::get_length);
	ClassDB::bind_method(D_METHOD("summary"), &RiverMap::summary);
}

} // namespace godot
