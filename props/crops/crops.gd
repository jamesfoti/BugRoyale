class_name Crops
extends RefCounted
## What can be planted in Burrow, and what each grows into. A seed is about the size of a bug
## (a sunflower seed is about 1.2 cm, and the garden is built 1:80); planted in open ground it
## grows over a few in-game days into a plant with a job of its own:
##   sunflower: a tall stalk to climb for a lookout, and a seed and some food every morning;
##   bean: a vine to climb, and food every morning (and now and then a seed);
##   pumpkin: one big fruit, a store of food handed out a few pieces a morning, then two seeds;
##   clover: a low patch the hornets cannot see into;
##   cactus: a spiny plant that hurts any enemy who walks into it.

enum Kind { SUNFLOWER, BEAN, PUMPKIN, CLOVER, CACTUS }

## Per kind:
##   name, seed: what to call the plant and what it grows from;
##   days: in-game days (DayCycle.CYCLE_SECONDS each) from planted to grown;
##   spacing: metres it wants clear of any other plant;
##   height, radius: the grown plant's height and the radius of its solid part (0: none);
##   seed_every: mornings between the seeds it drops once grown (0: none);
##   food: pieces of food it drops each morning once grown;
##   store: food a pumpkin holds, handed out `food` a morning; spent, it drops `spent_seeds`
##     seeds and withers;
##   cover: radius it hides bugs in from the hornets (0: none);
##   thorns: radius it pricks enemies in, and the damage a second (0: none);
##   job: a line for the player on what it is for.
const DATA: Dictionary = {
	Kind.SUNFLOWER:
	{
		"name": "sunflower",
		"seed": "sunflower seed",
		"days": 3.0,
		"spacing": 5.0,
		"height": 34.0,
		"radius": 0.8,
		"seed_every": 1,
		"food": 2,
		"store": 0,
		"spent_seeds": 0,
		"cover": 0.0,
		"thorns": 0.0,
		"thorn_damage": 0.0,
		"job": "a stalk to climb for a lookout, and a seed and food every morning",
	},
	Kind.BEAN:
	{
		"name": "bean",
		"seed": "bean",
		"days": 2.0,
		"spacing": 4.0,
		"height": 26.0,
		"radius": 0.9,
		"seed_every": 2,
		"food": 3,
		"store": 0,
		"spent_seeds": 0,
		"cover": 0.0,
		"thorns": 0.0,
		"thorn_damage": 0.0,
		"job": "a vine to climb, and food every morning",
	},
	Kind.PUMPKIN:
	{
		"name": "pumpkin",
		"seed": "pumpkin seed",
		"days": 3.0,
		"spacing": 9.0,
		"height": 4.5,
		"radius": 2.4,
		"seed_every": 0,
		"food": 4,
		"store": 18,
		"spent_seeds": 2,
		"cover": 0.0,
		"thorns": 0.0,
		"thorn_damage": 0.0,
		"job": "a store of food, a few pieces every morning, then seeds",
	},
	Kind.CLOVER:
	{
		"name": "clover",
		"seed": "clover seed head",
		"days": 1.0,
		"spacing": 8.0,
		"height": 3.0,
		"radius": 0.0,
		"seed_every": 2,
		"food": 0,
		"store": 0,
		"spent_seeds": 0,
		"cover": 7.0,
		"thorns": 0.0,
		"thorn_damage": 0.0,
		"job": "a patch the hornets cannot see into",
	},
	Kind.CACTUS:
	{
		"name": "cactus",
		"seed": "cactus fruit",
		"days": 2.0,
		"spacing": 4.0,
		"height": 6.0,
		"radius": 1.0,
		"seed_every": 3,
		"food": 0,
		"store": 0,
		"spent_seeds": 0,
		"cover": 0.0,
		"thorns": 2.8,
		"thorn_damage": 10.0,
		"job": "spines that hurt any enemy who walks into it",
	},
}

## Land kinds too dry for clover, and the only ones a cactus grows wild in.
const DRY_LANDS: Array[String] = ["desert", "savanna"]


static func info(kind: Kind) -> Dictionary:
	return DATA[kind]


static func name_of(kind: Kind) -> String:
	return str(DATA[kind]["name"])


static func seed_name(kind: Kind) -> String:
	return str(DATA[kind]["seed"])


## Seconds from planted to grown.
static func grow_seconds(kind: Kind) -> float:
	return float(DATA[kind]["days"]) * DayCycle.CYCLE_SECONDS


## The plant too close to a spot for a new one of a kind to go in there (null: none is).
## Each plant is a Dictionary-like node with `kind` and `global_position`.
static func crowding(kind: Kind, at: Vector3, plants: Array) -> Node3D:
	for plant: Node3D in plants:
		var room: float = maxf(
			float(DATA[kind]["spacing"]), float(DATA[plant.get("kind")]["spacing"])
		)
		if plant.global_position.distance_to(at) < room:
			return plant
	return null


## Which seeds lie wild on land of a kind: no clover on dry land, cactus only there.
static func wild_kinds(land: String) -> Array[Kind]:
	var dry: bool = land in DRY_LANDS
	var kinds: Array[Kind] = [Kind.SUNFLOWER, Kind.BEAN, Kind.PUMPKIN]
	kinds.append(Kind.CACTUS if dry else Kind.CLOVER)
	return kinds
