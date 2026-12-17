BugRoyale
=========

Battle of the bugs: a third-person shooter where you are an inch tall. Every map is a slice
of the human world at bug scale, built procedurally on a voxel terrain you can dig and climb:
the game in GDScript, the terrain's generation, meshing and build in a C++ extension
(`native/`). Made with Godot 4.7.

- [Play](#play)
- [Run](#run)
- [Build](#build)
- [Tests](#tests)
- [Release](#release)
- [Tools](#tools)
- [Credits](#credits)

Play
----

- **Bugs:** Ant Warrior, Termite Soldier, Wasp (flies), Trapdoor Spider, Rhinoceros Beetle
  (its shell turns a third of every hit), Praying Mantis, Centipede, Cockroach, Butterfly
  (flies) and Moth (flies). All ten are playable; as enemies each has a trick of its own
  (`ai/bestiary.gd`): the spider's web slows you, the beetle charges and rams you off your
  feet, the mantis leaps ten metres and strikes hard on landing, the centipede's bite leaves
  venom, the cockroach scuttles off when hurt and mends if left alone, the butterfly never
  attacks but mends the bugs under it, and the moth goes for whoever carries a lit torch
  while its wing dust chokes everything near it.
- **The Backyard, Burrow's one world.** The garden, the crawlspace and the terrarium put
  together around one house, on one terrain (`scenes/backyard.tscn`). The house is planned
  from the world's seed (`HousePlan`): a one-storey ranch house of one to three bedrooms and
  one bathroom up to one for each bedroom, about 7 by 7.5 m (1 bed, 1 bath) to 8 by 14.5 m
  (3 and 3). A living room with the kitchen in it runs the depth of one end, with the door
  out to the garden up a concrete stoop and steps; a hall leads down the rest between two strips of bedrooms and
  bathrooms, each with a doorway onto the hall and a window, and furniture against the
  walls (beds, dressers and desks; toilets, sinks and tubs; counters, a couch, a TV and a
  dining table). The map is laid out round the house before it builds: the terrain holds
  house in its middle with the same yard on all four sides, 6.4 to 7.2 m rolled per world
  (the ground streams round the player, so a bigger lot costs no more to hold), the
  crawlspace is its footprint, and the garden is the whole lot
  round the house, fenced along its edge: beds (more of them on a bigger lot, a path kept
  round the house), the lawn's grass and the trees on all four sides, and a game starts on
  one of them. Rain falls everywhere but on and under the house. A hatch at the
  foot of the house leads in under it, into the crawlspace: dim and dusty, with the joists
  overhead, the piers, ducts and pipes, and more debris under a bigger house. A strip of
  subfloor has rotted away along the living room's back wall, so a bug that climbs the
  foundation's inside face comes up through it onto the floor of the house. Beside it a
  terrarium stands on a table: climb a leg, then the glass, and drop in over the rim onto
  its own small terrain of moss, ferns, mushrooms and trees. The yard,
  the crawlspace and the house each have a look of their own: the light and the haze
  change as you go in and out (`Atmosphere`'s zones). Lakes and rivers keep out from under
  the house (the terrain's **Dry Areas**), and a game starts in the yard.
- **What is built digs like the ground.** The house, the crawlspace and the garden's beds are
  made of the terrain itself (`TerrainStructures`): each builder hands the terrain its pieces
  as solids before its first build (boxes, turned boxes, boxes cut by planes or with holes
  through them, hollow stadium walls), each with a building material and a tint. The house's
  walls (siding over drywall, the windows and doors cut through, wooden doors), inside walls,
  ceiling, gable roof of shingles, skirt and concrete steps; the crawlspace's subfloor,
  joists, beams, posts, piers and foundation walls; the beds' sheet-metal walls; the
  furniture and the terrarium's table (`InteriorFurnitureBuilder.solids`); and the fence's
  posts and top rail all dig with the pickaxe. A dig takes out the structure's own material
  (wood, concrete, brick, drywall, shingles, sheet metal, fabric, porcelain: new kinds in the
  inventory, placeable like the rest), and the harder ones dig at a slower stroke rate
  (`TerrainMaterials.dig_share`). What a pickaxe meets that is not the terrain but has
  `pickaxe_strike` breaks instead: a pipe cracks and bursts as if shot, then breaks away
  (`UtilityPipe`), and a bay of the fence's chain-link breaks out (`FencePanel`); the aim
  looks through the fence's invisible barrier. Still plain objects: window glass and trim,
  vent screens, ducts, the crawlspace's debris and mushrooms, and the trellises. The map
  is made tall enough for the roof (`make_room_above`); only the chunks a structure passes
  through stand over the ground's band, so the air in the rooms and the sky cost nothing
  until a bug is near. Nothing falls yet: dig out every pier and the house stays up.
- **Maps for Hold Out and Slayer:** Backyard Garden, Crawlspace, Terrarium, each on its own,
  and a smaller 320 m cut of each (Garden Patch, Crawlspace Corner, Terrarium Tank) for
  quicker matches; the small ones come up for Solo and Skirmish. The three full maps are the
  same size (512 m
  across, a kilometre deep, dug at 1 m voxels in 16 m chunks), and every match's seed carves a new underworld into them
  (CaveCarver): worm tunnels from a few metres down, caverns from twenty, a few sinkholes
  open to the sky, on half the seeds ravines cut into the surface with leaning walls, and
  bedrock at the bottom; over the noise, regions of riddled and solid rock, depth bands
  parted by seams, bedding floors, shafts and, far down, halls. The terrarium is a 5 m tank on a coffee
  table in a room scaled to match. Every match's seed lays the garden out afresh: four to
  eight raised beds of random sizes, round and long, set down where each keeps a gardener's
  spacing (a 3 ft path on two sides, at least 1 ft on the others) and out of the ponds,
  with every staple crop (beans, lettuce, peppers) in one; and the trees outside the fence,
  clear of the house. The soil in the beds is terrain too, dug and built on like the lawn. Whatever stands on the dirt (the crawlspace's piers
  and furnace, the garden's beds) has a footing of solid ground from bedrock up, so it
  stands firm whether the underside is solid with caves or, with the terrain's **Solid
  Underside** off, a sponge of 3D noise. Where a footing shows over the dirt it wears the
  ground's own tint, the land kind's there.
- **Three modes on the menu.** Burrow (survival as the colony's soldier: you carry the
  queen's egg, a crowned egg on your back, and set it down on level ground wherever you
  choose; bring it six
  food and the queen hatches there at the next dawn, and from then on lays an egg a day for
  every six food, each hatching a worker at the following dawn; in the open she is hornet
  prey, under earth you dug she is safe and mends; dig by day and build with what you carve
  while you, and then the workers, forage crumbs, seeds and sugar to the entrance; the room
  you dig below ground caps how many the colony can be, a fallen worker is gone for good,
  hornets hunt by day and by night, trapdoor spiders and mantises lurk among the food with
  butterflies mending them, hold the burrow after dark against husks, raiding ants,
  cockroaches, centipedes, moths and, from the fourth night, a beetle, and keep the queen
  alive, because the colony
  dies with her; the deeper you dig the darker it gets, so carry the torch;
  the map is saved as you go), Hold Out (you and 3 AI
  squadmates against waves of every bug there is: hornets and cockroaches from the first
  wave, husks and spiders from the second, then armed ants, centipedes, moths, mantises,
  butterflies, beetles, termites and wasps, each announced with what to watch for on its
  first wave) and Slayer (deathmatch, Solo,
  Skirmish 4v4, Colony 12v12 or Big Colony 24v24, bots filling every empty slot).
- **Burrow saves as you go**, under `user://worlds`, and the world is there next time, with a
  Start over button on the map page to wipe it.
- **Seeds to plant in Burrow.** Seeds about the size of a bug lie about the map (beside the
  garden's beds, and about the colony): sunflower, bean, pumpkin, clover (not on dry land) and
  cactus fruit (only there). Walk over one to carry it on your back (on top of the queen's egg
  if that is there too), and press R to plant it in open ground: the terrain's own, under the sky,
  level enough, dry and clear of other plants (the game says why not). It grows over a day to
  three of the day cycle, and once grown: a sunflower is a 34 m stalk to climb for a lookout
  and drops a seed and two food every morning; a bean is a vine to climb and drops three food
  a morning and a seed every other; a pumpkin holds 18 food, hands out four a morning, then
  leaves two seeds; a clover patch (7 m) hides any bug in it from the hornets; a cactus
  pricks any enemy at its foot (10 a second) and spares the colony. None of it waits for the
  egg to be set down, and neither do the food, the spiders among it and the raiders: before
  there is an entrance they gather round the egg, and food carried then is handed in once
  there is one. Every plant may leave a seed when it is dug or blasted out: a planted crop
  always does (two once grown), and the map's own plants now and then, a seed of their kin
  (a marigold or a tree a sunflower, a bean a bean, a pepper a pumpkin, leafy growth clover,
  or cactus on dry land). Plants and seeds are saved with the world (`modes/burrow_farm.gd`,
  `props/crops/`).
- **What the ground is made of.** Under the topsoil the ground is stone with veins of sand,
  clay and gravel, and pockets of ore: 42 chemical elements, every one that is dug out of the
  Earth's crust as an ore or found native in it (no gases, nothing made only in a reactor).
  Each lies from a depth of its own, carbon, sulfur, calcium and the like from two metres down,
  iron, copper, lead and tin from seven, silver and tungsten from fourteen, gold, platinum and
  uranium from twenty, and the pickaxe pays out whatever it cuts through. Every dug material,
  element or ground, is then something to build with: the inventory lists an element the first
  time you hold some, and the Dug panel shows what is in hand.
- **The bucket.** Beside the pickaxe in the inventory: **Bucket — scoop liquid** takes up the
  water, sewage or hot water round where you aim while you hold the left button, one liquid at
  a time, up to 24 m³; **Bucket — pour it out** lets it out where you aim, and it flows from
  there. The liquid round a scoop flows in to fill it, so a lake goes down only a little; the
  rows show what the bucket holds (`TerrainBrush`, `TerrainLiquids.take_liquid`).

Controls are listed under Settings in the main and pause menus. F4 is debug fly, for getting round a map
quickly: the bug takes off as a winged one does (the same flight as the hornets), at 35 m/s
(140 with Shift), up with Space and down with C, and stays up when it touches the ground until
F4 again lets it drop.

Every mode is played against bots today. The plan is to take them online; see the wishlist.

Wishlist
--------

The road to online multiplayer, roughly in order. Each step is also an improvement to the
single-player game, and the bots stay as backfill for lobbies that do not fill.

- [x] One body for every fighter: a human, a bot and (later) a remote player pilot the same
  player scene through a `FighterInput` snapshot. Bots no longer have their own movement or
  shooting code; they walk, climb and fire exactly as a player does.
- [x] Modes work on a list of fighters, not one human plus bots, so a mode never assumes who is
  at the keyboard except to decide what this screen shows.
- [x] Seeded map generation: the whole map builds from one match seed
  (`LoadingScreen.pending_terrain_seed`), so every peer gets identical ground and props.
- [x] Headless smoke test (`tools/smoke_test.tscn`) that runs any map and mode without a window
  and reports whether the bots move, shoot and die.
- [x] In-game bug reports: Report a bug in the pause menu freezes the game and saves a
  screenshot, the match's seed and state, and the log to a folder the player can attach
  anywhere.
- [x] Host-ready plumbing: the human's aim and yaw travel in the input snapshot with a tick
  number; one authority gate (`Authority`) on all damage; terrain edits go through one logged
  entry point with export/import for late joiners and clearance checked against every fighter;
  fighters have stable ids and the mode places every spawn; modes split deciding (host only)
  from showing (a state snapshot plus announcements).
- [ ] Listen server with Godot's high-level multiplayer (ENet): one player hosts, others join.
  A lobby screen with the mode, map, class and a join code or address.
- [ ] Replicate fighters: spawn remote bodies with a network pilot, send each peer's
  `FighterInput` to the host, and synchronise transforms and animation state back.
- [ ] Terrain edits as an ordered log from the host: clients request a brush or block stamp,
  the host validates it (player clearance against every fighter), broadcasts it, and late
  joiners receive the full override set.
- [ ] Host-authoritative combat and mode state: damage, deaths, scores, hornet waves
  and husk conversions all decided once and replicated. Clients show
  shot visuals immediately and accept the verdict.
- [ ] Bots run only on the host and are replicated like any other fighter; lobbies fill with
  bots when short of players.
- [ ] Interest management: a client only receives the bodies inside its bubble, so big
  colony counts stay affordable over the wire.
- [ ] Per-mode stats that survive a restart (best hornet wave per map, nights survived,
  colony records) shown on the mode picker.
- [ ] A pass through every mode on every map and format before any release.
- [ ] Store text that says plainly which modes are online and which are versus AI.
- [ ] NAT traversal (a relay, or Steam networking via GodotSteam) once the game logic is
  replicated over plain ENet on a LAN.

Art from Blender, once the gameplay is settled (everything is built in code until then). The
models must stay destructible like the rest of the terrain:

- [ ] A Blender add-on that previews a model at the terrain's voxel size (Voxel Remesh at
  0.0125 m, one game metre at the 1:80 scale) and checks it before export: a closed mesh, real
  size in metres, origin at the base, materials named after terrain materials (Wood, Stone,
  Plastic...).
- [ ] An import step that bakes each model into a grid of distances to its surface, and a unit
  test that every model in the art folder bakes cleanly.
- [ ] A new terrain solid that reads a baked grid. The chunks build the model with the ground
  around it, so it digs, burns and holds water like the house walls, with no seam to the
  ground. Gaps thinner than a voxel close up.
- [ ] The Blender mesh drawn over its terrain body with its own textures, with the terrain's
  surface showing only where it has been dug.
- [ ] Characters stay animated meshes while alive (baked hit zones, parts that break off), and
  a dead body is baked into the terrain where it fell: a carcass to tunnel into.

Run
---

To play without Godot, grab the Windows exe or the macOS zip from the
[Releases page](https://github.com/jamesfoti/BugRoyale/releases).

To run from source:

1. Install [Godot 4.7](https://godotengine.org/download) (the standard build, not .NET).
2. Clone this repository. The terrain extension's Windows libraries are committed in `bin/`,
   so nothing needs compiling to run on Windows; on macOS or Linux, build the extension first
   (see [Terrain extension](#terrain-extension)).
3. Open Godot, click **Import**, choose the `project.godot` file in the clone, then
   **Import & Edit**. The first open takes a minute while Godot imports the models and
   textures.
4. Press **F5** (or the Play button, top right) to start at the main menu. **F6** runs
   whatever scene is open instead, which is handy for jumping straight into a map such as
   `scenes/garden.tscn`.

Build
-----

```powershell
powershell -ExecutionPolicy Bypass -File tools/export_desktop.ps1
```

Exports `builds/windows/BugRoyale.exe` with the terrain extension's DLL beside it, and
`builds/macos/BugRoyale.zip` (the .app), downloading the Godot export templates on first run.
Pass `-WindowsOnly` or `-MacOSOnly` for one platform. Windows and macOS are the only supported
platforms; the builds folder is not committed. The export stops if the platform's terrain
library is missing from `bin/` (a game without it starts with no ground), which on macOS means
building the extension on a Mac first.

### Terrain extension

The terrain is a GDExtension, one library holding every class of it: the density
(`WorldDensity`, `DensitySampler`, `CaveCarver`, `CaveSystems`, the biome patches), the edits
(`TerrainEdits`), the loose rock pass, the mesher and its blocks and pools
(`FlyingEdgesMesher`, `ChunkMeshBlocks`, `CaveWaterMesher`), the chunk builder, and the nodes
(`ChunkedTerrainWorld`, `OpenTerrain`, `BoxedInTerrain`, `TerrariumTerrain`, `TerrainChunk`).
The scenes use them as node types, scripts call them as before, and the editor builds with
them (the terrain lab, the inspector's Build Terrain). What stays in GDScript is the data a
designer edits: `Biome` resources, `TerrainMaterials` (read once by the extension for its
colours and ore depths), the terrarium's room, and `OpenTerrainPreset`. The sources are in
`native/src`, one pair of files per class; `native/godot-cpp` is the C++ binding (a git
submodule at 10.0.0); FastNoiseLite comes from the engine's own copy, so every seed builds
the same ground it did in GDScript.

To build, on Windows with Visual Studio 2022's C++ tools, Python 3 and SCons
(`python -m pip install scons`):

```powershell
git submodule update --init
cd native
python -m SCons target=template_debug     # the editor and debug runs
python -m SCons target=template_release   # exported games
```

The libraries land in `bin/` (`terrain.gdextension` lists them) and are committed for
Windows. The editor runs a copy of the library, so building with it open is fine; restart it
to pick up the new one. The extension is not reloadable on purpose: in the editor Godot
tracks every object of a reloadable extension in a set without a lock, and the terrain's
threaded build makes those objects on many threads at once, which crashed the editor on
Build Terrain. On a Mac, with the Xcode command line tools
and the same Python and SCons, `python3 -m SCons platform=macos arch=universal` with each
target builds `bin/libterrain.macos.<target>.framework`, which is what a macOS export needs;
Linux is `platform=linux`. The C++ was checked against the GDScript it replaced by building
the same chunks from six worlds (the garden, the crawlspace and the terrarium at their real
settings, a sponge underside, a boxed-in world and a plain one), on the surface, in caves,
in the sky and through a pool, with digs, a built block and the brush's partial rebuilds:
every density sample, vertex, normal, colour, collision face and dug tally matched exactly,
and the rebuild log's summary of each seed word for word. A chunk builds in about 2 ms
against 58 in GDScript.

Tests
-----

Three layers: a style check against the GDScript style guide, unit tests for the rules and
arithmetic, and a headless smoke test that plays a whole bot match per mode. All three run
without a window and exit non-zero on failure, so they can gate a release.

### Reporting a bug

Pause (Esc) and choose Report a bug. The game freezes over the frame you were looking at
and asks what happened. There is no hot key: F9 is the Godot editor's own key for
suspending a running game, and pressed over one it froze it. "Save report" writes a folder under the user data
directory (`%APPDATA%\Godot\app_userdata\BugRoyale\bug_reports\` on Windows) with that frame
as `screenshot.png`, a `report.json` holding the game version, map, mode, seed, your position,
the mode's status line, frame times and the last terrain edits, and the tail of the engine log
as `log.txt`. "Open folder" shows it so the whole folder can be attached to an issue or a
message. Esc closes the form. The autoload is `gui/bug_reporter.tscn`.

To play a report's world again, type its seed in the **World seed** box under the game modes
(Play). Every mode then builds that world, and Play Again keeps it; empty, each match rolls a
fresh one. One seed is the whole world: the loading screen seeds the engine's shared random
numbers from it too, so the garden's and the crawlspace's furniture, the spawn points (Burrow's
egg, the colonies' landings) and the birds come out the same. What happens once the match runs
(the bots' choices, later waves) still drifts with timing. A seeded Burrow is a one-off: the saved colony was dug on other ground, so it is
neither loaded nor saved over. The seed of the match you are in shows in the debug HUD (F3).

### Style

Every script follows the official
[GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html),
checked with `gdlint` and `gdformat` from
[gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) (a Python package):

```powershell
python -m pip install "gdtoolkit==4.*"
powershell -ExecutionPolicy Bypass -File tools/lint.ps1        # check
powershell -ExecutionPolicy Bypass -File tools/lint.ps1 -Fix   # reformat, then check
```

`gdlintrc` holds the settings: the guide's rules, with gdlint's own limits on returns per
function, public methods per class and lines per file switched off. The formatter fixes
indentation, spacing and line wrapping on its own. Two things it cannot fix are done by hand:
member order (`class_name`, `extends`, docstring, signals, enums, constants, static vars,
`@export`s, public then private vars, `@onready` vars, functions, inner classes last) and
lines over 100 columns inside comments or strings. Scripts under `addons/` are not ours and
are not checked.

### Unit tests

Written with [GUT](https://github.com/bitwes/Gut) 9.6.1, vendored in `addons/gut` and enabled
as an editor plugin. Suites live in `test/unit`:

| Suite | Covers |
|---|---|
| `test_terrain_edits.gd` | The voxel edit layer: sphere and box stamps, the one-voxel shell, placed materials, carving, no-change detection, the lattice origin, export/import, bounds |
| `test_block_snapping.gd` | Where the block tool lands a block for a hit: ground, stacked faces, side faces, odd and one-voxel sizes, 2 m voxels with an offset origin |
| `test_mode_state.gd` | Every mode's state snapshot survives a round trip onto a fresh mode (what a client will show the match from) |
| `test_damageable.gd` | Health rules: team immunity, the no-team case, dying once, kill credit, the host-only authority gate, revive |
| `test_horde_director.gd` | The noise meter: what fills it, how it fades, bot shots at a fraction, hordes on a full meter, after a lull and during a finale, growth up to the cap |
| `test_material_stock.gd` | The pickaxe stock: a carve pays out by material, a build spends it (the map's ground is dirt), never negative, and a build needs half its voxels in hand |
| `test_fire.gd` | Fire in the vegetation: the fuel grid finds what is in reach and forgets what is spent, a fire walks through plants standing close, takes its time and does not jump a gap, the wind drives a fire downwind, nothing catches in the rain and the rain puts a fire out but not under a roof, and what burnt comes back from a save |
| `test_weather.gd` | The weather: a world's forecast is the same for the same seed and moment and starts dry, showers build and fade inside their spells with about half the spells wet and some showers storms, rain water runs downhill to the bottom of a hollow, and the wind changes smoothly, is windy now and then and blows hard in a storm |
| `test_day_cycle.gd` | The day cycle's clock: daylight by the hour, twilight, dusk and dawn crossings, the time to the next change, where the sun stands |
| `test_world_save.gd` | Worlds on disk: a save round-trips with its voxel keys, seed and summary; delete removes it; nothing is written while saving is off |
| `test_queen_ant.gd` | The queen in her egg: a crowned egg with her body hidden, set down for good it hatches once after its time on the spot it was put, a dropped egg lies where it was put, and the queen mends only under earth |
| `test_elements.gd` | The elements in the ground: the table lists each once with its symbol, number, depth and colour; under the topsoil the stone has ore pockets, each element only from its own depth down and the pockets a share of the stone; a seed always draws the same ore; a dug element lands in the stock and builds |
| `test_cave_carver.gd` | The seeded underworld: a seed always carves the same caves and every number lands in range; under a solid open terrain the surface is still the surface, the ground is metres below it wherever no cave is near, there is air in the tunnels but the ground is mostly ground, and bedrock is solid; lean regions stay solid, seams part the bands, floors cut the caverns but not the tunnels, shafts run vertical and halls open only in the deep band |
| `test_terraces.gd` | The seeded terraces: a seed always rolls the same ones and every number lands in range, never means the plain surface, always means the heights sit on the treads, and the sponge underside is scaled to metres |
| `test_surface_character.gd` | The seeded surface character: a seed always rolls the same one and every number lands in its range, neutral values are the plain noise exactly, a power above 1 lowers the ground and keeps it within the amplitude, a warp moves the hills within the amplitude, and a ridged mix lifts the crests |
| `test_sky_chunks.gd` | The chunk builder's short cut: a chunk wholly above the ground is filled from its column heights without a voxel pass, a chunk the surface crosses is not, and a placed solid or a built edit in the sky brings the voxel pass back; after a brush stroke a chunk's field is resampled only inside the stroke's box and matches one built whole |
| `test_mesh_blocks.gd` | A chunk meshed in blocks of eight cells merges into the surface the whole mesher makes, and after a brush stroke only the blocks the stroke's samples touched are meshed again, the rest kept, with the same surface as a fresh build |
| `test_footings.gd` | The footings under structures: solid from bedrock to the dirt where a 3D-noise underside is a sponge, kept clear of the caves under a solid one, dug as the map's own ground where a bed's soil digs as dirt, and sized by the terrain from its own bedrock to cover a footprint's corners |
| `test_cave_systems.gd` | The carved cave systems: a seed always rolls the same ones and as many as the map's area says, every mouth sits on the surface inside the bounds and opens the ground, the passages go down and are air along their centre lines, a prepared region sees only the segments in reach, and far from every passage there is nothing |
| `test_cave_water.gd` | The aquifers: a column's level is steady and in range or dry, about the rolled share of the map is wet, a wall of rock stands on the border between two cells of different levels and nowhere with the water off, and a chunk's water sheet lies at its columns' levels in cave air only |
| `test_terrain_liquids.gd` | The liquids on chunks seeded by hand: liquid falls to the floor and spreads level without losing volume, a wall holds a pool until a door is dug in it and the sides even out, a cell filled in pushes its liquid up, `liquid_at` gives the depth and the liquid, liquid waits at a chunk not built yet and runs in once it is, a dry chunk far from liquid is not kept, and the mesh is coloured by liquid |
| `test_crops.gd` | Seeds and plants in Burrow: every kind has its numbers, a seed and both looks; a plant grows over its days and its stalk with it; plants keep their spacing; wild seeds suit the land; grown clover hides a bug from the hornets while it is in it; a grown cactus pricks an enemy and spares the colony |
| `test_backyard.gd` | The backyard: Burrow plays it and the match modes the separate maps (full size and small); the ceiling over a point is the lowest covering it; the subfloor leaves the rotted gap by the back wall and covers the rest; the gap comes up between the vents nearest the spot the house asks for, within the living room's stretch of wall; the lighting zones carry every part of their look |
| `test_house_plan.gd` | The house's floor plan: every mix from 1 bed and 1 bath to 3 and 3 comes up, never more bathrooms than bedrooms; the rooms fill the house without overlapping; every bedroom and bathroom has one doorway onto the hall and a window; the openings fit their walls with one door out from the living room; the furniture stands in its rooms clear of doorways, the table, the floor gap and one another, with a bed in every bedroom and a toilet in every bathroom |
| `test_surface_streaming.gd` | Surface streaming: play's ground stands round the player while the far end of the map is not built; the haze stops at the built edge; walking to the far end builds it there, with a hole dug there before it was ever built; the ground left behind is freed; and only ground near a body has collision, gained and lost as the player walks |
| `test_lakes.gd` | The lakes: a bowl in a wet climate holds one lake just under its rim, half full at half the amount, none in a dry climate or at nothing, a chunk's seed fills the open cells under the lake's level and leaves those over it dry, no column down a pit's cliff stands dry under the water beside it, and caves made to open everywhere keep out of the top metres under the lake |
| `test_liquid_gameplay.gd` | The liquids in play on a small wet map: a `LiquidSource` pours its volume into the lake, `LiquidHazards` hurts in sewage and not in water, a head under the lake runs out of breath, and `MapInfo` counts a point under it as under water |
| `test_natural_terrain.gd` | The ground's natural shapes: a wet sloping valley drains into one river down its floor, cut into the ground and filled part way, none dry or at nothing; a seed rolls the same landform each time and every one turns up over the seeds, a basin sinks its middle by its depth and leaves the ground beyond it; erosion changes the surface and keeps it in range; caves keep to districts with solid rock between, the rock layers tilt, canyons add air under the tunnels, rooms open only beside a passage, shafts wander, and the underground is mostly rock |
| `test_loose_rock.gd` | The loose rock pass on a chunk's field: a lone solid sample with air all round it is cleared and a lump over the limit kept, a lump on a chunk seam is judged the same from both sides, rock built with the brush stays while rock a dig thinned goes, a row of cave chunks loses only rock and agrees on every shared face, and the limit travels in the settings |

GUT and `test/` are excluded from both export presets, so nothing test-related ships.

**From the command line** (the usual way, and what CI or the release script would run):

```powershell
powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1
```

The script runs the style check first (skip it with `-SkipLint` on a machine without Python),
then the unit tests. It looks for a Godot console executable in `-Godot <path>`, then the
`GODOT` environment variable, then the 4.7.2 editor installed beside the project, then `godot`
on the PATH. Underneath it runs GUT's own runner, which you can also call directly, for example
to run one suite:

```powershell
godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json -gexit -gselect=test_block_snapping
```

`.gutconfig.json` holds the defaults (test folder, `test_` prefix, exit when done).

**From the editor** (Godot 4.6 or newer): the GUT panel sits in the bottom dock once the
project is open. Run All runs every suite; the script and inner-class pickers run one. The
panel needs Godot 4.6+ for its dock API; on an older editor the command line still works.

**Writing a test:** add `test_<thing>.gd` under `test/unit`, `extends GutTest`, and give it
functions named `test_...` using `assert_eq`, `assert_true`, `assert_almost_eq` and friends.
`before_each` runs before every test. Nodes created in a test go through `autofree` or
`add_child_autofree` so they are cleaned up. Do not give test scripts a `class_name`: that
would put them in the exported class cache. Keep tests to logic that needs no running match;
anything that needs a map belongs in the smoke test.

### Smoke test

`tools/smoke_test.tscn` loads a map with a mode exactly as the main menu would, lets it run for
a number of physics frames, and reports how far each fighter moved, how many shots it fired,
who died, whether the mode's state survives a snapshot round trip, and whether the terrain edit
log refuses an edit that would bury a fighter. Pass `-Smoke` to `tools/run_tests.ps1` to run
one match per mode, or run a single combination yourself:

```powershell
godot --headless --path . res://tools/smoke_test.tscn -- map=crawlspace mode=burrow frames=1800 clock=20
```

`tools/screenshot.tscn` is the same launcher with a window: it waits for the match to start,
then saves what the camera sees to a PNG and quits, for checking a look without playing to it.
`cam=x,h,z look=x,h,z` places a free camera (h metres above the ground there) and `hud=0`
hides the HUD:

```powershell
godot --path . res://tools/screenshot.tscn --resolution 1152x648 -- map=crawlspace mode=burrow frames=120 hud=0 cam=-60,20,-60 look=-30,0,-20 out=C:/temp/floor.png
```

`tools/cave_slice.gd` paints a seed's underworld as a vertical slice, one pixel a metre,
white where the cave carver puts air, without building a chunk: the fast way to see what
a seed's caves are made of. Headless, a second a seed:

```powershell
godot --headless --path . --script res://tools/cave_slice.gd -- seed=7 out=C:/temp/slice.png
```

Map ids: `battlefield`, `terrarium`, `crawlspace`.
Mode ids: `burrow`, `hold_out`, `slayer`. Slayer takes
`format=solo|skirmish|colony|big_colony` (skirmish otherwise). Add `drive=1` to
work the local player's controls as well. The result line starts with `SMOKE RESULT`. Headless
Godot cannot capture the mouse, so the local player's trigger is the one thing it never fires.

**Scaling runs.** The same harness measures how the game copes with crowds. `fighters=<n>`
overrides how many fighters the colony and solo formats spawn, and `brains=0`
switches the bots' AI off once the match starts. The result line carries `physics_ms` and
`process_ms` as average/worst frame times in milliseconds after a warm-up:

```powershell
godot --headless --path . res://tools/smoke_test.tscn -- map=battlefield mode=slayer format=colony frames=600 seed=7 fighters=96
```

Bots cost less the farther they are from every human: beyond 40 m their physics steps every
third frame, beyond 60 m they stop animating and casting shadows, and beyond 160 m they are
not drawn.

### Terrain lab

`scenes/terrain_lab.tscn` is a map-sized open terrain (16 by 16 chunks of 32 m, three
deep, at 4 m voxels so a seed builds in a few seconds, with the noise rolled from the
seed) for seeing how procedural the ground and its caves are without loading a map. Open
it in the editor, select `TerrainWorld` and press **Build
Terrain** at the top of the inspector (the Terrain Editor plugin), then change anything:
with **Auto Rebuild In Editor** on, every toggle (caves, solid underside, noise, seed,
grid size, terraces) rebuilds the chunks on the spot, and **New Seed** beside the build
button rolls a new seed and builds it, on any terrain node (Ctrl+Z brings the old seed
back). **Randomize** goes further on an open terrain: it rolls a seed and draws the
Noise sliders from the Noise Roll ranges, writing the values into the inspector with
Noise Roll set to Fixed, so the sliders show exactly what built and can be nudged from
there; the grid, chunk and voxel sizes stay. The caves' numbers come the same way:
**Biomes** on the node is two lists of `Biome` resources, **Land Biomes** and **Cave
Biomes**, the kinds in `biomes/` (grassland, savanna, desert, wetland, forest and tundra
on top; plain, mossy, dripstone, fungal and crystal below). The land is cut into patches of
a jittered grid, **Land Patch Size** metres across with borders bent by a slow noise, and
each patch draws its kind from the list by the kinds' weights: a weight is how likely a
patch is that kind against the others (3 against 1 is three patches in four), 0 is never,
one kind alone is everywhere. Land kinds also have a climate, as real biomes do: a
**Warmth** and a **Wetness** range, each from 0 to 1. The map's climate is two slow noises a
few patches across (`WorldDensity.climate_at`), and a patch draws only among the kinds
whose ranges hold the climate at its middle (the nearest kind when none does; a kind whose
ranges are the whole 0 to 1 fits anywhere). The six kinds tile the climate: tundra where it
is cold (warmth under 0.3); grassland, forest and wetland where it is mild, dry to wet;
desert, savanna and wetland where it is warm. **Warmth Shift** and **Wetness Shift** on the
node push a whole map's climate (a desert map, a marsh map). With climates the rebuild line
counts the kinds over the map instead of quoting their weights. A resource holds the kind's name, weight, tint (white at alpha 1 is the ground
as the shader draws it; a colour at alpha 0.5 is blended half over it), and for the caves
the depths it holds between (mossy 0 to 40 m, the deep kinds 40 m down, the first kind in
the list that holds standing in elsewhere), whether its rooms stand on pillars, and how
much of the seed's ceiling jag and floor rubble they get.
**Features** are what stands, grows or lives in a biome: one `BiomeFeature` resource in
`features/` says what the thing is (termite mounds' spire and dome sizes, say), a land
kind's **Features** list says how often it shows there (a `BiomeFeatureEntry`: the feature
and a density from 0 to 1), so one feature can be in many kinds at different densities, and
the node's **Biome Features** lists the features the map raises at all (a feature a kind
lists but the map does not is left out). Termite mounds (`features/termite_mounds.tres`, a
`TermiteMoundFeature`) are in savanna at 0.45, grassland 0.15, desert 0.12 and forest 0.06
(termites need warmth: none in tundra or wetland), and so far only
the terrain lab lists them. `TermiteMounds` puts one site in every 64 m square, grown into a
mound when its hash falls under the density of the kind it stands in and the ground there
is not too steep, inside the
map. A mound is ground like any other (dug the same way): a leaning
spire (20 to 34 m tall by default) or a lumpy dome (10 to 18 m), flared into the ground, with holes round
its foot into a chimney up the spire or a dome's hollow heart, and a shaft down to a nest
8 to 12 m under the ground whose honeycomb rooms open into each other through round
doorways. It is clay red whatever kind it stands in. Its tunnels are about 3 m across, so
the interior only shows at 1 or 2 m voxels.
Creatures are features too (`CreatureFeature`): `features/termites.tres` is termite
soldiers whose **Home** is the termite mounds, listed at density 1 in the same kinds, so a
group of two to four comes out round every mound's foot once the ground is built
(`BiomeCreatures`, which a mode attaches on the host and the terrain lab when run as a
scene; it prints how many came out). They wander near home, neutral: bots leave them out
of their hunt (`FighterRegistry` skips the `neutral_creature` group), they draw amber on
the minimap, and they are no mode's fighters (no team, score or respawn). A hit turns the
one hurt and its kin within the **Call Radius** on the attacker for **Anger Seconds**, with
a bite (`CreatureBrain`); kin never hurt each other.
Plants are features too (`PlantFeature`, in `features/plants/`): grass, dry grass, flowers,
ferns, shrubs, boulders, reeds, cacti, trees, savanna trees and mushrooms, each a built-in
shape (`PlantMeshes`, built in code with the colours in the vertices) or a mesh of its own,
with a colour, a height range, a spacing, the steepest ground it grows on and a draw
distance. `BiomePlants` grows them over the built ground in 32 m tiles, one MultiMesh per
plant and tile: each plant's cell of its spacing has one jittered spot, grown when its hash
falls under the density the biome there gives the plant, on open ground (not up a termite
mound or a ledge) not too steep; a tile grows again when its ground is dug. Each biome lists
its own (grassland grass and flowers, savanna dry grass and wide trees, desert cacti and
boulders, wetland reeds, forest trees, ferns and mushrooms, tundra boulders and sparse
grass). Only the terrain lab lists them so far; there they grow in the editor as well.
Plants are looks only: nothing collides with them.
The rebuild line counts the termite mounds. A new kind is a new resource, no code; add it to a list, or remove and reorder the kinds, in the inspector. The rebuild
line gives both lists as shares.
**Cave Roll** on the node is Seeded (rolled from the seed, as the maps do, with the
near-surface numbers drawn from the **Cave Range** pairs beside it: the tunnels' start
depth, their ramp and the shallow cutoff, each a least and most, one value forcing it on
every seed) or Fixed (the
Cave Roll sliders as set: tunnel and cavern band, frequency and depth, regions, bands,
seams, floors, halls, shafts, ravines, warp), and Randomize writes the roll into the
sliders either way, leaving the switch as it is: on Seeded the sliders show what the
seed built, and switching to Fixed carves that roll and lets it be nudged. The rebuild
line in the Output panel says what the seed rolled:
its terraces, if any, and its caves and ravines.

Every seed also rolls a **Character** for the surface, so seeds differ in kind and not only
in where the hills are (plain noise draws every world from one distribution, which is why
generated ground comes to feel predictable): a redistribution power between 0.7 and 1.6
(above 1 the valleys flatten into plains and the hills grow fewer and taller, below 1
plateaus), on half the seeds a domain warp of 10 to 40 m that stretches the round blobs of
noise into curved ridges and bays, and on a third a ridged mix that puts sharp crests along
lines. The ranges and chances are under **Character** on the `TerrainWorld` node; **Plain**
turns it all off, and a chance of 1 with a narrow range forces one trait to study it. The
rebuild line names what the seed rolled. These come from the techniques in Red Blob Games'
terrain-from-noise notes. The character also **wears** the surface (0.15 to 0.55, the **Character Erosion** range): each
octave of the height noise counts for less where the coarser octaves already slope
steeply, while the broad shape keeps its height (Inigo Quilez's eroded noise), so ridges stay sharp and valleys come out smooth and
branching, as water wears real ground.

Every seed also rolls a **Landform** (Biomes group; Seeded, or pick one): rolling ground
three times in ten, else a **basin** (a wide hollow a third to three quarters of the map
across, sunk about the noise's amplitude with a wandering shore, its lake filled as if the climate
were wetter), a
**mesa** (taller ground stepped by sharp cliffs into plateaus), **ridges** (a strong ridged
mix, well worn), a **canyon** (taller, well worn, its rivers cutting two to three times as
deep) or **ponds** (lower, pitted with hollows 30 to 60 m apart that fill as if wetter).
The crawlspace keeps rolling ground. The rebuild line names the landform and the wear.

**Rivers** (`RiverMap`, the terrain's **Rivers** amount, 0 to 1): a priority flood over the
heights on a 4 m grid gives every point the neighbour its water runs to, and each point
gathers the rain of everything upstream (rain from the climate's wetness, little in a
desert). Where the catchment passes 25000 m² of full rain the point is a river, 2 to 9 m
wide as its catchment grows, cut about a third as deep with banks sloping out, deeper on a
taller map, and filled 0.6 full with still water that runs once disturbed. However flat the
map, a channel is at least 3 voxels wide and 2.5 deep, so the ground shows the cut and the
water stands about a voxel deep in it (thinner, it showed as slabs and broken pieces). The
water is read as smoothly as the cut, filling it wherever it is deeper than the banks' share,
so it follows the channel unbroken. The grid is read through a slow warp, so a channel
meanders up to 8 m off the grid's lines. The rivers cut
the ground before the lakes are found, so a lake's outflow notches its rim; the crawlspace
has none. Land kinds no longer meet on a smooth line: the border wanders up to 10 m off it in
bends about 45 m long and finer, and the two kinds' tints fade into each other over 10 m either
side of it (half and half on the border itself, and each kind counts where three meet).

Over that, a seed layers more, each layer a group on the `TerrainWorld` node with a
switch, a chance and ranges, and each named in the rebuild line:

- **Noise Roll** (off by default; the lab turns it on): **Seeded** ignores the Noise
  sliders and draws the frequency, amplitude, octaves, lacunarity and gain from ranges,
  so one seed's hills are 250 m across and smooth and another's 100 m and craggy. The
  garden and the crawlspace keep **Fixed**: their lawn and dirt are tuned by hand.
- **Regions**: a very slow noise (one swell 500 to 900 m across, so a map holds one or
  two) says where the lowlands and the highlands are. The lowlands keep a tenth to a
  third of the amplitude, the highlands turn ridged and carry finer detail, and the warp
  grows with the mask, so one seed is a plain with a range in the corner and the next a
  ridge through the middle. With it comes a height curve: on six seeds in ten a hard
  floor fills the valleys flat like sediment (GPU Gems 3's hard floor), and on half a
  cliff band puts the climb into a steep span with flat spans below and above, plains
  and a plateau, the way Minecraft's terrain splines do. Both keep the height rising
  with the noise, so a hill is still a hill, reshaped.
- **Relief**: on six seeds in ten, 3D noise added to the density within a few metres of
  the surface on faces steeper than about 30 degrees, so cliffs get lips, undercuts and
  overhangs that a height alone can never make (GPU Gems 3's density terrains). It fades
  out with distance from the surface and on gentle ground, so nothing is hollowed and
  nothing floats. With it, two to four **flat spots**: landings 8 to 14 m across where
  the ground is blended level, fading into the land over 10 m; colony nests go on them.
- The caves' noises are read through a slow **warp** of 4 to 10 m on every seed, so the
  tunnels bend and the ravines wander instead of following the noise's own lines.
- Noise alone carves the same sponge everywhere, so the seed lays structure over the
  caves too. **Regions**: a 3D noise 150 to 400 m across says where the rock is riddled
  and where it is lean, solid on half the seeds and sparse on the rest, so a map has
  cave country and dead rock. **Depth bands**, Terraria's layers: burrow ground, then
  tunnels, coming in by count rather than width (at their start depth, 6 to 12 m down,
  they run only in a few patches of a slow map, and the patches spread over the next 20
  to 40 m until the tunnels run everywhere, so the top of the ground is mostly ground),
  then caverns, then from 120 to 260 m down a deep band where the tunnels thin
  and the rooms grow, with **seams** of near-solid rock a few metres thick between the
  bands, bent by a slow wave so they undulate like beds. The tunnels themselves are few
  and wide on purpose, 40 to 70 m apart and several metres across from a single octave
  of noise: with two octaves and 20 to 45 m apart a vertical slice crossed over two
  hundred of them, seven in ten crawls under 2 m wide, and the ground read as a sponge;
  the retune cut that to a quarter at the same share of air. A **thickness** noise
  swells the tunnels into chambers and pinches them to crawls along their length
  (Minecraft's spaghetti thickness). The caverns are wider than they are tall and, on six seeds in
  ten, cut by **bedding floors** every 24 to 48 m, so the rooms have floors to stand on;
  the tunnels run through them. **Halls**: a very slow noise opens a chamber or two a
  world in the deep band, far bigger than any cavern. **Shafts**: in spots a map picks,
  pits run from the tunnels to bedrock through the seams, tying the bands
  together, wandering 3 to 8 m this way and that as they go down. **Districts**, as
  real caves keep to the rock that dissolves: a slow noise 180 to 340 m across gives
  35 to 50 in a hundred of the underground caves at all, and the tunnels, rooms, halls and shafts
  fade out at a district's edge, so solid rock stands between them and only the carved
  systems cross it. **Layers**: the tunnels run low and wide, 1.4 to 2.1 times as wide as
  tall, along rock layers tilted 2 to 10 in a hundred in a direction of the seed's, so they
  follow the bedding instead of wandering in every direction. **Canyons**: under some
  tunnels (a share of the map by a slow noise) a tall slot a third as wide runs 4 to 9 m
  down from the tunnel's floor, where a stream once cut down. **Rooms by passages**: a
  cavern opens only within 4 to 9 m of a tunnel or carved passage, where water widened
  it, so no room stands sealed in the rock. All of these are rolled from a generator of
  their own, so every earlier number a seed rolled stays the same; on Fixed they are
  sliders like the rest (Room Reach 0 lets rooms open anywhere). **Carved systems**, Minecraft's old carver beside its noise caves: a seed's
  handful of passages (ten to twenty-four a square kilometre) each start at a mouth on
  the steepest ground of a few candidates, a hillside or cliff face, and worm down as a
  random walk of capsules that curves with a persistent lean, swells and pinches,
  branches now and then and ends in a chamber, cutting through bands, seams and regions
  alike. Noise cannot give an entrance that leads somewhere, a passage with a direction
  or a dead end; these do. **Ceilings and floors** differ, as in a real cave: fine noise
  hangs from a room's ceiling in points and folds, 0.8 to 2 m deep by the seed, and scree
  bumps its floor, which side being read from the cavern noise's own slope. **Biomes**,
  Minecraft's lush and dripstone caves: patches 250 m across say what kind of cave
  the rock is in, mossy or plain within 40 m of the surface and plain, dripstone, fungal
  or crystal below, and the walls take the biome's tint half-blended over the shader's
  rock; dripstone rooms stand on pillars a metre thick. Which biome a patch is comes
  from the weights on the node (BiomePatches), so a map can be mostly plain with the odd
  crystal cave, or all fungal. **Aquifers**, Minecraft's: the
  map is cut into cells 120 to 220 m across, four to eight in ten holding water to a level
  of their own between bedrock and 15 m under the surface, and any cave air below the
  level starts as a pool; between two cells of
  different levels a wall of rock 3 m thick keeps the pools apart, as Minecraft's aquifer
  barriers do. The pools are real water: see **Liquids** below. On faces steeper than about 30
  degrees the tunnels run right up to the surface and open on it, so cliffs and steep
  hillsides have **cave mouths** where you expect them, while flat ground keeps its burrow
  depth. Where two features meet, their air blends over 2 m, so a tunnel joins a room
  or crosses a floor in a rounded mouth instead of leaving a sliver of wall thinner than
  a voxel (the floating pieces those made: at 1 m voxels the blend takes five in six of
  them away). What still floats is mostly the grid's own, a wall thinner than two voxels
  sampled into a lone solid cell, and the chunk builder clears it before meshing: **Loose
  Rock Voxels** under Meshing on the node (8 by default, 0 for none) is the biggest lump
  of rock with air all round it that goes, unless the brush built it. A lump on a chunk
  seam is judged the same from both sides, so the meshes never part, which means a lump
  reaching more than a voxel past a seam stays. On the lab's slab at 4 m it takes 71 of
  79 floating pieces, at 2 m 74 of 77, for a twentieth of the sampling time; what a dig
  cuts loose and leaves under the limit vanishes too, uncredited to the stock. The
  rebuild line names every number, and `tools/cave_slice.gd` paints a seed's slice in a
  second to see them.
- The ground shader draws **strata** on the rock faces: a dark band every 2.5 m of
  altitude, bent by a slow noise so the beds tilt and fold.

For a deep world, **Surface Layer** on the `TerrainWorld` node moves the surface from the
box's centre (the maps, half sky and half ground) to the middle of a chosen chunk layer
counted from the top, so every layer added below is ground. The caves' widening with
depth stops at 50 m (1.3 times their size, the maps' own bottom), so the deep layers are no
emptier than that. To
see the underground in cross-section, set the grid to 16 by 16 by 3, Surface Layer 2 and
Boxed Edges off: the slab's sides are open cuts, and the editor camera off to one side
sees the caves sliced through.

The layers cost little per column, but a tall seed spreads the surface through every
chunk layer, so none are sky and the cave pass runs everywhere: a 512 m seed with
everything on builds in about 0.3 s at 4 m voxels, 1.3 s at 2 m and 9 s at 1 m,
headless.

The inspector sliders under **Noise** stop at the ranges a map may be randomised over,
the values that still make good ground: frequency 0.004 to 0.01 (hills 250 m to 100 m
across), amplitude 0 to 40 m, one to five octaves, gain 0.3 to 0.65 (smooth swells to
craggy detail), lacunarity 1.8 to 2.6, and the surface offset 8 m either way. Frequency
and amplitude set the slope together: 12 m on 200 m hills is a 20 degree roll, 36 m a 45
degree mountainside, and past that at 2 m voxels the shape goes blocky, so raise one and
lower the other. Nothing is built above the top chunk, so amplitude plus offset must stay
under the sky over the surface (half the box in the lab, where the surface sits at its
centre; 48 m on the maps, Surface Layer 3 less 8 m) or the peaks come out flat-topped. Code may still set any value; the ranges bind the
sliders, not the setters.

Terraces are a seeded feature of every open terrain, under **Terraces** on the
`TerrainWorld` node: by default two seeds in five step their hills into shelves, with a
tread height, a strength (soft benches to flat treads with steep risers) and a phase of
their own, over about half the ground, a slow noise choosing which half. **Always** forces a
seed's terraces on to see them, **Never** turns them off. They are drawn in the height
function, so structures, footings and spawns stand on the shelves. The ground is a true
distance field on both sides of the surface, so these are the only terraces: the voxel
stair-steps that steep slopes used to show were the mesher interpolating between a capped
value inside the ground and metres outside it. Fly the editor camera below the surface to see the tunnels and caverns: terrain
faces only draw from the air side, so rock is see-through from inside. At 4 m voxels the
tunnels (4 to 8 m across) resolve coarsely and their thin ends drop out; 2 m is
the honest cross-section, or `tools/cave_slice.gd` for the raw field in a second. The built chunks
are dropped before the scene is saved and rebuilt after, so the file stays small.

### Liquids

Water, sewage and hot water live in the terrain's own voxel grid (`TerrainLiquids`, a node
inside every `ChunkedTerrainWorld` with **Liquids Enabled**, on by default): one cell a
sample, each holding how full it is (0 to 1) and which liquid. A chunk's build hands its
cells over (`LiquidSeed`): which are solid, and the aquifers' water it starts with. Thirty
times a second liquid falls into the open cell under it and spreads to lower neighbours a
quarter of the difference at a time, but only in the cells that are awake (that moved, or
whose neighbour did), so a still lake costs nothing; the flow gets 1.5 ms of a frame and a
big flood carries on next frame instead of holding the game up. A dig rebuilds its chunks,
their new seeds say which cells opened or filled in, and the cells round them wake: the
water runs into the hole and the level it left drops, and liquid in a cell that is filled
in is pushed up out of the ground. Liquid reaching a chunk the terrain has not built (deep
underground, streamed) asks for that chunk's cells, built on a worker, and waits at its
face until they come. There is no pressure: water finds its level through an open side, but
never climbs a U-bend. Each chunk with liquid is meshed as the zero crossing of a field
made from how full its cells are (a thin falling stream drawn as a column), coloured by
liquid with the terrarium's water shader. `liquid_at(point)` on the terrain gives the liquid
there and how far under its surface the point is; `add_liquid(point, cubic metres, kind)`
pours some in.

**Lakes.** On an open terrain every hollow of the ground fills with a lake (`LakeMap`): a
priority flood over the surface's heights on a 2 m grid, from the map's edges inwards, raises
each point to the level its water would spill out at, and each hollow fills part way to that
by the climate's wetness at its deepest point (none under 0.35, brimming from 0.75), 0.3 m
under the rim it found so a notch between its points does not let it out. The terrain's
**Lakes** amount (Biomes group, 0 to 1) scales every hollow's share; the crawlspace sets it to
0. A hollow holds no lake under 300 m² or 0.75 m deep. A chunk's seed fills the open cells of a
lake's columns from its level down to the ground; a column takes the highest lake of the four
grid points round it, so one down a cliff under a rim point is not left dry beside the water.
The caves keep out of the top 4 m under and within 4 m of the lakes' and rivers' water
(`WaterSeal`, marked on a 2 m grid once the water is known), as Minecraft's carvers keep out of
its lakes: a cave's mouth opened by a river stood dry beside a wall of still water.
The map's own water, lakes and aquifers alike, stays as it was made until something disturbs
it, as a Minecraft lake does: a dig beside a lake lets it run into the hole, and a lake whose
rim the dig breaks drains down to the gap. The rebuild line counts the lakes and their area.
Plants keep out of water deeper than their **Max Water Depth** (reeds stand in 1.5 m).

**In play.** A bug whose feet are 0.55 m deep swims (`GroundPlayer`, Swimming group): it floats
with its feet 0.7 m under, swims at 0.55 of its pace, rises with Jump (a jump at the surface
climbs out) and dives with Descend; shallower than that it wades at 0.75. `Breath` counts a head
under any of the terrain's liquids as under water, so a player drowns in a lake as in the
terrarium's pool, and `MapInfo.is_underwater` sees them too, so nobody spawns or wanders into
a lake. A burst pipe in the crawlspace pours its sewage, hot or cold water into the terrain
(`LiquidSource`: what a pool of its old radius would hold a quarter metre deep, over the same
seconds), so the spill runs over the dirt, down any hole dug and pools in the hollows; gas
still burns as a `FluidPool`. `LiquidHazards`, added by the mode on the host, hurts fighters
standing in sewage (6 a second) or hot water (8) in half-second pulses. The flow runs on each
machine by itself: peers see the same digs and spills but their water may differ a little.

**Weather.** Burrow's world has rain and storms (`Weather`). The forecast comes from the world's
seed and its clock alone: time is cut into 4-minute spells, and each spell (after the first, which
is always dry) draws whether a shower comes (45%), how hard, and when; four in ten showers are
storms, with lightning. Every machine works the same weather out from the same clock. Cloud
comes ahead of the rain and greys the sky, the sun and the light (the `DayCycle`'s overcast and
flash), the air thickens to a grey haze (the `Atmosphere`), and rain streaks fall round the
camera and stop on whatever they hit, but not under the house, in the crawlspace or underground.
On the host the rain is water: at its heaviest 10 m³ a second falls in the yard within 140 m of
the player, each drop run downhill over the ground's shape to where it would settle and poured
there, so puddles gather in the dips, the hollows fill and the lakes rise; a drop over a dug hole
falls in, and the water runs on down the tunnel. A pour on ground that has never held water asks
for its liquid cells and waits a few seconds for them. Once the rain stops the pools dry over
about seven minutes. The terrain does not keep its liquids, so the pools go into the world's save
and are poured back when it loads. The wind comes from the seed and clock too: its way drifts
round over minutes, its strength rises and falls (calm more often than not) with gusts on top,
and a shower brings wind with it, a storm a near gale. The rain streaks lean with it, and it
drives fire in the open. The status line says Rain, Storm or Windy.

**Fire.** Vegetation burns (`FireSystem`, in every match). What can burn is filed by its owner
on a grid (`FuelGrid`): the garden's plants and lawn grass, the terrarium's moss, ferns, nerve
plants and tree leaves (not its mushrooms, rocks or logs), and Burrow's crops. Things alight
light the fuel in their reach now and then: a lit torch held into a plant, a burning gas jet or
gas pool, and an explosive shot (grenade or rocket) sets alight what stands round its crater,
out to twice its blast. A plant that catches is charred at once (black, burnt down to a stub)
and burns for 5 to 8 seconds under a flame its own size. After a second and a half burning up,
it now and then sets alight the plants whose flames nearly touch its own (within two and a half
times the smaller flame's radius of its edge), so a fire walks through a lawn or a bed and dies
where the plants stand apart; a crop that burns is destroyed and leaves its seeds. In the open
the wind drives it: up to three times as far and faster downwind, hardly at all upwind, and in a
strong wind embers carry it three to eight plant-sizes downwind. On the backyard six fires in
still air burn about 30 plants in 25 seconds; in a gale about 110 over 45. Bugs in a flame burn
(8 a second). While it rains nothing in the open catches and what burns there goes out within a
second or two; under the house's roof or underground a fire burns on. A plant standing in water
does not burn. The flames run on every machine, the burns are the host's, and Burrow saves what
burnt.

### Loading a map

In the game a map's terrain builds behind the loading screen without holding up a frame,
and every chunk is built once, at full detail: nothing is laid rough first and replaced, so
no seam opens where two kinds of chunk meet and nothing set on the ground has to follow a
surface that moved. The chunks go to the engine's worker pool as native tasks of several
chunks each (`BUILD_TASK_SAMPLES`, since the pool is refilled once a frame and a task shorter
than a frame leaves its thread idle), as many at a time as the processor has cores less four,
between four and twelve (`WORLD_BUILD_IN_FLIGHT`). The ground round the spawn stands about
0.6 s in and the whole map about 2 s in headless, 3 to 5 s with a window, where the main
thread's mesh uploads and collision shapes are the rest of the cost.
They come in by groups (`_sort_world_build_queue`): the surface 96 m each way round the
player's spawn (`play_ring`), the caves under that, the surface of the rest of the map
nearest the player, and the rest of the caves last; once play has begun the order follows
the local player wherever it goes (`ORDER_EVERY`). The sky layers of a map cost nothing,
the surface band is a third of the build at most and the cave layers the rest, and nobody
sees the caves until they dig; a chunk is deep when its top lies 8 m under the lowest
surface of its column. Every fighter's placement is a focus of the build
(`focus_build_at`); the local player's is the primary one the order is measured from, and
a respawn moves it. The loading screen leaves once the ground round the player's spawn
stands (`play_ground_ready`): the surface band of the ring and, chunk by chunk, whatever
the body stands in, which is more than the band for a spawn below it (a saved spot
underground gets its cave chunks, queued first with the ring). Where no chunk stands yet
there is no ground at all. A body placed while the map builds holds still, no physics,
until the ground round it stands with no rebuild of those chunks queued, since a saved
world's edits go in on the brush's lane and before them a chunk is yesterday's ground
(`is_ground_ready_around`); then it seats itself on that ground with a probe from just
over its head, not from the sky, whose first ground over a cave is the roof; a body with
nothing under it at all is inside ground the height it was put down from knows nothing of
(a raised bed baked into the map), and takes the first ground under the sky as before. A
body that walks or falls toward ground not built yet stops where it is, its velocity
kept, until it stands (`ground_missing_under`, `hold_for_ground`). An edit made at a chunk
not yet placed waits for it. Above ground the haze closes in short of the nearest ground not
built yet (`get_built_reach`, at least 60 m off), so the edge of the built ground never
shows, and opens out as the build spreads; once the map is built the air above ground is
clear.

**Chunks drawn in blocks.** Every chunk is its own mesh, for its collision and for its
rebuilds (a dig rebuilds the chunks it touches, not the map), but a chunk is drawn as part of
its block: 4 x 4 x 4 chunks stitched into one mesh (`ChunkClusters`, `merge_chunks`), so the
ground is a few hundred draw calls, not thousands (seed 7: at the spawn 1,736 draw calls and
3.4 ms a frame before, 392 and 2.0 ms after; in the house 4,531 and 7.7 ms before, 414 and
2.4 ms after). Any change to a block's chunks (built, dug, freed) unpacks it the same frame,
its chunks drawing themselves as before, and a block left alone for 1.5 s is stitched again,
a few a frame. On the backyard the ground's shader stops drawing past the view from the
camera (`draw_distance`, `draw_origin`, set by `LotStreamer`), since a block is too big to cut
off whole at the view's edge; shadow passes keep it all.

**The far ground.** Past the full-detail ring (`surface_view`), a streamed surface draws the
rest of the map coarse (`lod_enabled`, terrain_lod.cpp): the whole map's surface band, in
blocks of 4 x 4 x 4 chunks built at four times the voxel size by the same builder and
density (so the house, the beds and big digs are in it), with no collision, stitched four
blocks a side into pieces, one draw call each. It builds in the background once play is on,
nearest first (seed 7: 2,686 blocks in about 4 s, 133 pieces); a dig marks the blocks it
reaches stale, built again 3 s after the digging stops. The pieces draw in a copy of the
ground's material (`get_lod_material`) that leaves out everything within the full-detail
ring, in every pass (`draw_from`, set by `LotStreamer` 4 m inside the ring), so it neither
shows nor shades there. With it built, the haze opens to clear air (`get_built_reach` is
the nearest hole in the full-detail ring, or none): from inside the house its far end is
drawn, not a haze. Seed 7: the spawn 2.0 ms a frame (521 draw calls), in the house 3.3 ms.
Structures thinner than a coarse voxel are thickened in the coarse build only (a bed's wall
inwards, a box round its middle), or the far beds showed their soil through. The far water is
the lakes' and rivers' surfaces from their plans (`LakeMap.level_at`, `RiverMap`), a sheet of
4 m cells a piece's column, in a copy of the liquids' material cut the same way. The far
grass is the garden's plants again, one in three at 1.6 times the size, in 256 m tiles with
their own material and no shadow (`TiledMultiMesh`'s far share, the `far_detail` group); a
dig or a fire reaches the far copy too. Not in it: the other objects past the ring.

**Surface streaming.** A map with `stream_surface` on (the backyard) keeps no chunk for good:
the surface streams as the underground does. Its ground stands within `surface_view` (672 m
by default, 256 m on the backyard, where the haze closes; every chunk standing is a draw call
and a shadow caster, and at 672 m the backyard's house drew at 30 fps) of the local player, within 32 m of every other body and round
each spot a spawn asked for (for 20 s, till the body stands there), and is freed 96 m beyond
that; the underground below each column's surface band still streams round the bodies. The
map's "build" is then only the wait for the ground round the player's spawn: on a 3-bed
backyard play starts 2.9 s in with about 300 chunks standing, and at most 14,000 to 20,000
stand at once of the 529,000 in its grid (the map built in full stood 48,000). What was dug
or built comes back with the ground, since the edits are kept apart from the chunks, and
water that was disturbed (rain, a dig, a flow) is kept by the liquids when its chunk goes.
The band is wanted and kept by whole columns, so a look costs a pass over the columns, not
an entry for each of tens of thousands of chunks; the haze's reach is the nearest column with
band chunks missing. Only ground near a body has collision, which was four fifths of a
standing chunk's memory: within 200 m of the local player (its shots, the rain round it),
32 m of other bodies and round the spots a spawn asked for, dropped 32 m beyond; a chunk
coming into reach gets it on the brush's lane, and ground without it does not count as ready
to stand on (`is_ground_ready_around`, `ground_missing_under`). Other bodies keep their
ground 32 m past their reach, the player 96 m. Measured on a 2 km square map with the
backyard's settings, windowed: one player's full view stands about 37,500 chunks in 0.8 GB
(2.8 GB with collision on all of it), 60 FPS; 50 bodies scattered over the whole map add
about 12 MB each (their ground's collision and the underground round them), and play waits
7.4 s instead of 3.8 for every body's ground. A map of any size costs the same to load and to
hold; flying faster than the ground builds (debug fly at 140 m/s) shows it filling in.
The terrarium's ground builds the same way: its room spawns the terrain a frame after
the scene goes in and starts the build (`begin_build`), the loading screen takes the
terrain in when it appears (`MapInfo.terrain_worlds`), the room forwards the build's
questions to it for the bodies that hold, and the plants grow once the ground round the
player stands: on the built ground where it stands and from the ground's heights where it
does not yet. Each chunk reports its box as it stands (`ground_placed`), and every plant and
prop seated in it is probed again a physics step later, moved onto the surface or cleared
where that is more than 4 m away (a cave mouth the heights did not show). The maps dig in
16 m chunks, 6,144 a map: a stroke rebuilds the chunks it touches, and the work done over
a whole chunk, the loose-rock pass, the merge of its blocks and its collision, is an eighth
of a 32 m chunk's. The chunks a box touches are read off the grid
(`_get_chunk_coordinates_intersecting_aabb`), since a test of every chunk's box costs
6 ms a call at that count and the brush asks every frame.

The maps are a kilometre deep: 66 chunk layers, the surface on the seam 48 m under the
top (Surface Layer 3, Surface Height Offset -8) and bedrock a kilometre under it. Their
build makes only the band down to 32 m under the lowest surface of each column
(`STREAM_MARGIN`), everything a body on the surface sees into, about 6,000 chunks; the
chunks below are streamed (`stream_underground`). Every few physics frames the world looks
where the bodies are: the streamed chunks within 48 m of the local player (what it sees in
a cave) and 16 m of any other body are built, nearest first, and those more than 16 m
beyond that are freed. The local player is told by `FighterBody.is_local`: every body's
scene is in the "player" group. Above ground the air is clear once the map is built (the
haze is only there while the build spreads); under a roof of rock the air blends to a black fog that is total by
40 m, inside the 48 m the underground stands round the player, and the ambient light drops
(`Atmosphere`, attached with the player, on a copy of the scene's environment, so the
editor's view is untouched). A scene with a fog of its own keeps it above ground instead of
the haze (the crawlspace's dim air under the house), and underground that fog thickens to
the same dark. Edits live apart from the chunks, so a dug tunnel comes back as
it was left. Until play can begin a streamed chunk gets a pool place only when it lies
within 8 m of a body; after, they go before the map's own chunks. Dropped down a 150 m
shaft, the player is held under a second in all and lands alive at the bottom. The
builders stand their structures on the surface's datum (`get_surface_datum_y`), the
crawlspace's foundation walls reach 48 m under it as before, and the terrarium's pool keeps
its height and depth under the surface (`TerrariumWater.POOL_REFERENCE_HEIGHT`), so the deep
caves are dry. Saved worlds of the 96 m maps do not load (WorldSave version 3).
`tools/smoke_test.tscn` prints the chunk count every five seconds and when play's ground is
ready.

### Mode tuning

Each mode is a one-node scene in `modes/` (`burrow.tscn`, `hold_out.tscn`, `slayer.tscn`)
carrying the mode script, and the loading screen instantiates that scene onto the map. Every
number a mode runs on is an exported property of that node: open the scene, select the root,
and the inspector shows them in groups (Burrow: Match, Hornets, Husks, Raiders, Spiders,
Prowlers, Colony, Founding, Food, Eggs; Hold Out: squad size, build timers, approaches; Slayer and the
competitive base: team names and colours, the clock, respawn and kill limits), each with its
doc comment as the tooltip. The script holds the default; the scene saves only the values
that differ, and the inspector's reset arrow goes back to the script's number. Identifiers
stay constants in the code: team numbers, group names, the found-colony action, scene paths.

Release
-------

Downloads live on the [Releases page](https://github.com/jamesfoti/BugRoyale/releases).
To publish one, bump `config/version` in `project.godot`, commit, then:

```powershell
powershell -ExecutionPolicy Bypass -File tools/release.ps1
```

This builds both platforms, tags the commit `v<version>` and creates a GitHub release
(via the `gh` CLI) with the Windows build (the exe and its terrain DLL, zipped) and the macOS
zip attached.

Tools
-----

Bug models are generated in Blender by `tools/blender/create_bugs.py`.

Which bugs a co-op mode sends, and what each does, is one table: `ai/bestiary.gd`. An entry
names the class, its bite or gun, its ability (`BotBrain.ability`), and its schedules: from
which wave of Hold Out and how many, and on which days or nights of Burrow. A new enemy is
a new entry there, and both modes get it. Burrow's **Prowler Scale** multiplies every number
in its schedule (0 for none).

Credits
-------

Textures from https://ambientcg.com/  
Sound effects partly from https://sonniss.com/gameaudiogdc
