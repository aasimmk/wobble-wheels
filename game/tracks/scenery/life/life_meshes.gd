class_name LifeMeshes
## Meshes for ambient life (ambient life plan, A4), by kind id. Creatures are
## in LifeCreatures, vehicles in LifeVehicles; anything else falls through to
## PropMeshes (the bird, butterfly, balloon, sailboat and fish that came
## before the life system).
##
## Contract every life mesh keeps, so the motion shaders can move it:
##   - flat faces with sRGB vertex colours, built with PropMeshes' helpers;
##   - the nose faces -Z;
##   - flyers (circle), swimmers (leap) and vehicles have their origin at the
##     middle of the body; walkers (wander) stand with their feet at y = 0;
##     boats (sail) float with the waterline at y = 0;
##   - UV.x is the part that moves: -1..1 from the left to the right wing tip
##     for flappers (circle, hover), 0..1 for a waving arm, wagging tail or
##     pecking head on walkers and swimmers (wander, leap); 0 holds still;
##   - UV.y above 0 glows with a constant light (PropMeshes.glow): lit windows
##     and lamps at night, fireflies and embers. Nothing blinks;
##   - triangle budgets (A4): tiny (flocks, hoverers) 40, small (leapers,
##     walkers) 200, vehicles and big creatures 600. BUDGETS lists the group
##     of every kind; life_smoke checks them.

const TINY := 40
const SMALL := 200
const BIG := 600

static var _cache := {}


## A mesh for `kind`, shared between every user of the same kind.
static func get_mesh(kind: String) -> Mesh:
	if _cache.has(kind):
		return _cache[kind]
	var mesh: Mesh = LifeCreatures.get_mesh(kind)
	if mesh == null:
		mesh = LifeVehicles.get_mesh(kind)
	if mesh == null:
		mesh = PropMeshes.get_mesh(kind)
	_cache[kind] = mesh
	return mesh


## Triangle budget for `kind` (A4): tiny, small or big.
static func budget(kind: String) -> int:
	var b: int = LifeCreatures.BUDGETS.get(kind, LifeVehicles.BUDGETS.get(kind, -1))
	if b > 0:
		return b
	match kind:
		"bird", "butterfly", "fish": return TINY
		"balloon", "sailboat": return BIG
	return BIG


static func triangle_count(mesh: Mesh) -> int:
	var n := 0
	if mesh == null:
		return 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.size() > 0:
			n += idx.size() / 3
		else:
			n += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n
