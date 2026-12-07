#include "water_seal.h"

#include "lake_map.h"
#include "river_map.h"
#include "world_density.h"

namespace godot {

Ref<WaterSeal> WaterSeal::build(const WorldDensity &p_density) {
	Ref<WaterSeal> seal;
	seal.instantiate();
	WaterSeal *map = seal.ptr();
	const LakeMap *lakes = p_density.lakes.is_valid() && p_density.lakes->get_lake_count() > 0 ? p_density.lakes.ptr() : nullptr;
	const RiverMap *rivers =
			p_density.rivers.is_valid() && p_density.rivers->get_river_count() > 0 ? p_density.rivers.ptr() : nullptr;
	if (!p_density.open_terrain_enabled || (lakes == nullptr && rivers == nullptr)) {
		return seal;
	}
	Vector3 low = p_density.bounds_center - p_density.bounds_half;
	map->origin_x = (double)low.x;
	map->origin_z = (double)low.z;
	map->width = MAX(tmath::ceili((double)p_density.bounds_half.x * 2.0 / CELL), 1);
	map->depth = MAX(tmath::ceili((double)p_density.bounds_half.z * 2.0 / CELL), 1);
	int count = map->width * map->depth;
	// The cells with water: a lake's level there (its shore too, a little over the level) or a
	// river's water.
	LocalVector<uint8_t> wet;
	wet.resize(count);
	for (int z = 0; z < map->depth; z++) {
		for (int x = 0; x < map->width; x++) {
			double world_x = map->origin_x + ((double)x + 0.5) * CELL;
			double world_z = map->origin_z + ((double)z + 0.5) * CELL;
			bool water = lakes != nullptr && lakes->level_at(world_x, world_z) > -tmath::INF_D;
			if (!water && rivers != nullptr) {
				water = rivers->water_depth_at(world_x, world_z) > 0.0;
			}
			wet[x + z * map->width] = water ? 1 : 0;
		}
	}
	// Grown by the reach: along the rows, then along the columns.
	int reach = tmath::ceili(REACH / CELL);
	LocalVector<uint8_t> rows;
	rows.resize(count);
	for (int z = 0; z < map->depth; z++) {
		for (int x = 0; x < map->width; x++) {
			uint8_t any = 0;
			for (int near_x = MAX(x - reach, 0); near_x <= MIN(x + reach, map->width - 1) && any == 0; near_x++) {
				any = wet[near_x + z * map->width];
			}
			rows[x + z * map->width] = any;
		}
	}
	map->sealed.resize(count);
	for (int z = 0; z < map->depth; z++) {
		for (int x = 0; x < map->width; x++) {
			uint8_t any = 0;
			for (int near_z = MAX(z - reach, 0); near_z <= MIN(z + reach, map->depth - 1) && any == 0; near_z++) {
				any = rows[x + near_z * map->width];
			}
			map->sealed[x + z * map->width] = any;
			map->sealed_cells += any;
		}
	}
	return seal;
}

Ref<WaterSeal> WaterSeal::build_for(const Ref<WorldDensity> &p_density) {
	if (p_density.is_null()) {
		Ref<WaterSeal> none;
		none.instantiate();
		return none;
	}
	return build(**p_density);
}

bool WaterSeal::sealed_at(double p_world_x, double p_world_z) const {
	if (sealed_cells == 0) {
		return false;
	}
	int x = tmath::floori((p_world_x - origin_x) / CELL);
	int z = tmath::floori((p_world_z - origin_z) / CELL);
	if (x < 0 || z < 0 || x >= width || z >= depth) {
		return false;
	}
	return sealed[x + z * width] != 0;
}

void WaterSeal::_bind_methods() {
	ClassDB::bind_static_method("WaterSeal", D_METHOD("build", "density"), &WaterSeal::build_for);
	ClassDB::bind_method(D_METHOD("sealed_at", "world_x", "world_z"), &WaterSeal::sealed_at);
	ClassDB::bind_method(D_METHOD("get_sealed_cells"), &WaterSeal::get_sealed_cells);
}

} // namespace godot
