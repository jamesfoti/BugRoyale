// Where the caves keep to solid rock for the map's own water. Generated water (lakes, rivers)
// stays still until something disturbs it, so a cave opened under or beside it would stand dry
// beside a wall of still water (a river ran past a cave's mouth on the garden). Marked on a
// `CELL` grid from the lakes and rivers once they are built: every cell with water, grown by a
// reach; the open terrain's density does not carve caves within `DEPTH` of the surface in a
// marked cell, as Minecraft's carvers keep out of its lakes. Built once a map on the main thread
// and shared by every chunk build.
#pragma once

#include "common.h"

#include <godot_cpp/templates/local_vector.hpp>

namespace godot {

class WorldDensity;

class WaterSeal : public RefCounted {
	GDCLASS(WaterSeal, RefCounted)

protected:
	static void _bind_methods();

public:
	static constexpr double CELL = 2.0;
	// How far beside the water and how deep under the surface the rock stays whole.
	static constexpr double REACH = 4.0;
	static constexpr double DEPTH = 4.0;

	// The seal for a density's lakes and rivers (empty when it has neither).
	static Ref<WaterSeal> build(const WorldDensity &p_density);
	static Ref<WaterSeal> build_for(const Ref<WorldDensity> &p_density);

	// Whether the caves keep out of the ground near the surface at a column.
	bool sealed_at(double p_world_x, double p_world_z) const;
	int get_sealed_cells() const { return sealed_cells; }

private:
	double origin_x = 0.0;
	double origin_z = 0.0;
	int width = 0;
	int depth = 0;
	LocalVector<uint8_t> sealed;
	int sealed_cells = 0;
};

} // namespace godot
