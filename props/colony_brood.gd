class_name ColonyBrood
extends RefCounted
## What the colony lives on, and grows by: the food its foragers carry to the entrance, the
## eggs the queen lays from it (one a day at most, each costing FOOD_PER_EGG), the room dug
## for them under the ground, and the workers the eggs become. An egg laid by day hatches at
## the next dawn if it is still there; the colony's size (workers up plus eggs waiting) never
## exceeds what the room allows: four to start with, plus one per ROOM_PER_WORKER_M3 dug below
## the surface once the colony is founded. Before any of that the queen's own egg is fed:
## QUEEN_FOOD of the first food goes to it, and it hatches at a dawn once it has had it
## (hatch_queen). Pure numbers: Burrow owns one, the tests another.

## The numbers changed (a delivery, an egg, a hatching, a loss, new room).
signal changed

const STARTING_WORKERS: int = 4
const QUEEN_FOOD: int = 6
const FOOD_PER_EGG: int = 6
const EGGS_PER_DAY: int = 1
const ROOM_PER_WORKER_M3: float = 40.0

## The numbers this colony runs on, the constants above unless Burrow hands it the ones set
## in the editor.
var starting_workers: int = STARTING_WORKERS
var queen_food: int = QUEEN_FOOD
var food_per_egg: int = FOOD_PER_EGG
var eggs_per_day: int = EGGS_PER_DAY
var room_per_worker_m3: float = ROOM_PER_WORKER_M3

## Food at the entrance, not yet turned into an egg.
var food: int = 0
## Eggs in the chamber, waiting for dawn.
var eggs: int = 0
## Eggs laid since the last dawn.
var laid_today: int = 0
## Cubic metres dug below the surface since the colony was founded.
var room_m3: float = 0.0


## How many the colony may be: workers up plus eggs waiting.
func capacity() -> int:
	return starting_workers + int(room_m3 / room_per_worker_m3)


## Whether the queen can lay now, with this many workers up.
func can_lay(workers_alive: int) -> bool:
	return food >= food_per_egg and laid_today < eggs_per_day and workers_alive + eggs < capacity()


## Lays an egg from the food in store; false (and nothing spent) when she cannot.
func lay(workers_alive: int) -> bool:
	if not can_lay(workers_alive):
		return false
	food -= food_per_egg
	eggs += 1
	laid_today += 1
	changed.emit()
	return true


## Whether the queen's egg has had its food and can hatch.
func can_hatch_queen() -> bool:
	return food >= queen_food


## The queen's egg hatches on the food in store; false (and nothing spent) when it has not had
## enough.
func hatch_queen() -> bool:
	if not can_hatch_queen():
		return false
	food -= queen_food
	changed.emit()
	return true


## Food carried to the entrance.
func deliver(count: int) -> void:
	if count <= 0:
		return
	food += count
	changed.emit()


## Dawn: every egg waiting hatches, and the queen may lay again. Returns how many hatched.
func dawn() -> int:
	var hatched: int = eggs
	eggs = 0
	laid_today = 0
	if hatched > 0:
		changed.emit()
	return hatched


## Food taken from the store (a mouse at the entrance): at most what there is. Returns how much
## was taken.
func take_food(count: int) -> int:
	var taken: int = clampi(count, 0, food)
	if taken > 0:
		food -= taken
		changed.emit()
	return taken


## An egg destroyed in the chamber.
func lose_egg() -> void:
	if eggs <= 0:
		return
	eggs -= 1
	changed.emit()


## Ground dug out below the surface, in cubic metres.
func add_room(cubic_metres: float) -> void:
	if cubic_metres <= 0.0:
		return
	room_m3 += cubic_metres
	changed.emit()


## "Food 4  ·  Eggs 1" for the status line.
func text() -> String:
	return "Food %d  ·  Eggs %d" % [food, eggs]


func export_state() -> Dictionary:
	return {"food": food, "eggs": eggs, "laid_today": laid_today, "room_m3": room_m3}


func import_state(state: Dictionary) -> void:
	food = int(state.get("food", food))
	eggs = int(state.get("eggs", eggs))
	laid_today = int(state.get("laid_today", laid_today))
	room_m3 = float(state.get("room_m3", room_m3))
	changed.emit()
