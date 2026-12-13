shader_type spatial;
render_mode cull_back, fog_disabled;

// Terrarium ground: dark potting soil with moss creeping over the flatter, higher spots and
// bare slate on steep faces, like a planted glass garden.
uniform vec4 soil_color : source_color = vec4(0.4, 0.28, 0.18, 1.0);
uniform vec4 soil_dark_color : source_color = vec4(0.24, 0.16, 0.1, 1.0);
uniform vec4 moss_color : source_color = vec4(0.3, 0.52, 0.2, 1.0);
uniform vec4 moss_bright_color : source_color = vec4(0.5, 0.7, 0.24, 1.0);
uniform vec4 rock_color : source_color = vec4(0.44, 0.46, 0.48, 1.0);
uniform vec4 rock_dark_color : source_color = vec4(0.3, 0.3, 0.33, 1.0);
// Meters per noise cell for the moss patches and the finer soil grain.
uniform float moss_patch_size : hint_range(1.0, 40.0) = 9.0;
uniform float soil_grain_size : hint_range(0.1, 10.0) = 1.3;
// How much of the ground the moss covers (0 = bare soil, 1 = all moss).
uniform float moss_coverage : hint_range(0.0, 1.0) = 0.55;
// Bare ground (no moss) inside this world rectangle: min x, min z, max x, max z. The backyard's
// crawlspace, where nothing grows under the house. Empty (zero size) leaves the moss everywhere.
uniform vec4 bare_rect = vec4(0.0);
// Surface normal Y below which the ground turns to rock (steep faces), with a soft edge.
uniform float rock_slope_start : hint_range(0.0, 1.0) = 0.45;
uniform float rock_slope_end : hint_range(0.0, 1.0) = 0.7;
// Strata on the rock: a dark band every strata_spacing metres of altitude, bent up and
// down by strata_wander metres of slow noise (strata_wander_size metres per cell) so the
// layers tilt and fold like real beds instead of ruling the cliff with lines.
// strata_contrast is how dark the bands get (0 none).
uniform float strata_spacing : hint_range(0.5, 10.0) = 2.5;
uniform float strata_wander : hint_range(0.0, 10.0) = 2.0;
uniform float strata_wander_size : hint_range(5.0, 100.0) = 30.0;
uniform float strata_contrast : hint_range(0.0, 1.0) = 0.45;
// How wide the cel-shading terminators are on the ground, as a multiple of the crisp default
// every other surface uses, and how far the soil grain shifts them. Softened and wandering,
// the lit and half-lit bands blend across rolling ground instead of stair-stepping along the
// 2 m mesh grid, whose normals are all the lighting has to go on.
uniform float band_softness : hint_range(1.0, 8.0) = 4.0;
uniform float band_jitter : hint_range(0.0, 0.5) = 0.12;
// Fine grain (metres per cell) that pushes the moss and rock edges about, and how far. The
// slope those edges follow is interpolated between vertices a voxel apart, so without it they
// sawtooth along the triangles.
uniform float edge_grain_size : hint_range(0.1, 5.0) = 0.7;
uniform float edge_jitter : hint_range(0.0, 0.5) = 0.3;

// Past draw_distance metres from draw_origin (the local camera, set every frame by the map's
// LotStreamer) the ground is not drawn: the streamed view's edge, where the haze is total. The
// ground is drawn in blocks of chunks (ChunkedTerrainWorld.CLUSTER_SPAN) too big to cut off
// whole there. Only in passes drawn from that camera: a shadow pass (drawn from the sun) keeps
// it all, or a roof past the view stops shading the floor under it. 0: all of it.
uniform float draw_distance = 0.0;
uniform vec3 draw_origin = vec3(0.0);

varying vec3 world_vertex;
varying vec3 world_normal;
// Terminator shift for this fragment, read by the light pass.
varying float band_shift;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	return value_noise(p) * 0.55 + value_noise(p * 2.17 + vec2(13.7, 9.2)) * 0.3
		+ value_noise(p * 4.83 + vec2(4.1, 21.5)) * 0.15;
}

void vertex() {
	world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (draw_distance > 0.0 && distance(CAMERA_POSITION_WORLD, draw_origin) < 8.0
			&& distance(world_vertex, draw_origin) > draw_distance) {
		discard;
	}
	vec2 ground = world_vertex.xz;
	float grain = fbm(ground / soil_grain_size);
	vec3 soil = mix(soil_dark_color.rgb, soil_color.rgb, grain);
	band_shift = (grain - 0.5) * band_jitter;

	// Fine grain, sheared along y so vertical faces get a pattern rather than streaks.
	vec2 fine = ground + world_vertex.y * vec2(0.61, 0.37);
	float edge = (fbm(fine / edge_grain_size) - 0.5) * edge_jitter;

	// Moss likes flat ground: patches from large-scale noise, thinned out on slopes.
	float up = clamp(world_normal.y, 0.0, 1.0) + edge;
	float patch = fbm(ground / moss_patch_size);
	float moss_threshold = 1.0 - moss_coverage;
	float moss = smoothstep(moss_threshold - 0.12, moss_threshold + 0.12, patch) * smoothstep(0.55, 0.85, up);
	vec3 moss_shade = mix(moss_color.rgb, moss_bright_color.rgb, fbm(ground / (soil_grain_size * 2.0)));
	vec2 inside = step(bare_rect.xy, ground) * step(ground, bare_rect.zw);
	float bare = inside.x * inside.y;
	moss *= 1.0 - bare;
	vec3 base = mix(soil, moss_shade, moss);

	// Steep faces show slate, in strata: the altitude, bent by a slow noise, picks the
	// band, and each band's edge is soft.
	float rock = 1.0 - smoothstep(rock_slope_start, rock_slope_end, up);
	float bent = world_vertex.y + (fbm(ground / strata_wander_size) - 0.5) * 2.0 * strata_wander;
	float layer = fract(bent / strata_spacing + edge);
	float stratum = smoothstep(0.3, 0.45, layer) * (1.0 - smoothstep(0.7, 0.85, layer));
	vec3 slate = mix(rock_color.rgb, rock_dark_color.rgb, stratum * strata_contrast);
	base = mix(base, slate * (0.85 + 0.3 * grain), rock);

	// Ground the player built from a placed material (dirt, stone, sand...) carries that
	// material's colour in the vertex colour with alpha 0; natural ground (and a mesh with no
	// vertex colours at all) is white with alpha 1.
	// On bare ground only a placed material shows: the land's climate tint stays outside.
	float tint = 1.0 - COLOR.a;
	tint *= mix(1.0, step(0.9, tint), bare);
	base = mix(base, COLOR.rgb * (0.88 + 0.24 * grain), tint);

	ALBEDO = base;
	ROUGHNESS = 1.0;
}

#define TOON_BAND_SOFTNESS band_softness
#define TOON_BAND_SHIFT band_shift
#include "res://shaders/toon_lighting.gdshaderinc"
