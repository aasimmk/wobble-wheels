class_name LandmarkMeshes
## Builds Landmark meshes by kind (content plan A4). The city and world sets
## live next to this file, one folder each (game/tracks/landmarks/paris/ and so
## on); shared water, glass and glow pieces are in shared/water_kit.gd.
##
## Each builder returns a Dictionary:
##   "rank"        Landmark.Rank
##   "near"        ArrayMesh, flat-shaded with sRGB vertex colours
##   "far"         optional simpler ArrayMesh (second LOD level, heroes)
##   "footprints"  Array of Vector3 (x, z, radius) in the landmark's own space
##   "clearance"   optional: lowest part spanning the road band, metres
##   "extras"      optional: [{"name", "mesh", "material"}] for water and glass;
##                 "position" (a pivot) and "spin" (radians a second about Y)
##                 make it turn, as the toy train and the whales do;
##                 "path" [from, to] with "period" and "phase" make it glide
##                 back and forth, as Rio's cable-car cabins do
##   "life_anchors" optional: [{"at" (Vector3, own space), "radius", "dir",
##                 "length"}] where ambient life may live: water to leap or
##                 sail in (a boat goes `length` either way along `dir`), a
##                 desk top; Landmark.place() drops spots on the road band
##   "crosses_road" optional: true for a river, crater or tunnel the road
##                 passes over or through;
##                 Landmark.place() drops the footprints that land on the road
##
## `clear` (from Landmark.place) answers whether a circle in the landmark's
## own space, (x, z) and radius, stays off the road band. Builders that lay
## things out round the road, such as a park on a corner, use it.

const KINDS: Array[StringName] = [
	&"iron_tower", &"triumph_arch", &"hill_basilica", &"river",
	&"lighthouse", &"pier",
	&"waterfall", &"rope_bridge", &"stone_heads",
	&"glass_dome", &"rocket_pad", &"big_crater",
	&"ice_cave", &"frozen_lake",
	&"clock_tower", &"bascule_bridge", &"observation_wheel", &"city_river",
	&"torch_statue", &"suspension_bridge", &"lit_plaza", &"harbour_park",
	&"canyon", &"plank_bridge", &"ghost_town",
	&"volcano_peak", &"lava_river", &"lava_bridge",
	&"donut_tunnel", &"wafer_bridge", &"gingerbread_village", &"soda_pond",
	&"bed", &"desk", &"rug", &"room_walls",
	&"lattice_tower", &"torii_row", &"scramble_plaza", &"snow_peak",
	&"shell_hall", &"arch_bridge", &"surf_beach",
	&"arena", &"aqueduct", &"fountain_piazza",
	&"pyramids", &"river_boats", &"market_gate", &"dunes",
	&"train_set",
	&"neck_bridge", &"dino_lake", &"far_volcano",
	&"sunken_ship", &"glass_tunnel", &"whales", &"light_rays",
	&"needle_tower", &"palm_causeway", &"pebble_hotel",
	&"white_dome", &"reflecting_pool", &"riverside",
	&"gateway_arch", &"rail_terminus",
	&"granite_peak", &"bay_dome", &"wave_promenade",
	&"red_bridge", &"flower_street",
]


static func build(kind: StringName, size: float, clear := Callable()) -> Dictionary:
	if not clear.is_valid():
		clear = func(_at: Vector2, _radius: float) -> bool: return true
	match kind:
		&"iron_tower": return ParisLandmarks.iron_tower(size)
		&"triumph_arch": return ParisLandmarks.triumph_arch(size)
		&"hill_basilica": return ParisLandmarks.hill_basilica(size)
		&"river": return ParisLandmarks.river(size)
		&"lighthouse": return BeachLandmarks.lighthouse(size)
		&"pier": return BeachLandmarks.pier(size)
		&"waterfall": return JungleLandmarks.waterfall(size)
		&"rope_bridge": return JungleLandmarks.rope_bridge(size)
		&"stone_heads": return JungleLandmarks.stone_heads(size)
		&"glass_dome": return SpaceLandmarks.glass_dome(size)
		&"rocket_pad": return SpaceLandmarks.rocket_pad(size)
		&"big_crater": return SpaceLandmarks.big_crater(size)
		&"ice_cave": return ArcticLandmarks.ice_cave(size)
		&"frozen_lake": return ArcticLandmarks.frozen_lake(size)
		&"clock_tower": return LondonLandmarks.clock_tower(size)
		&"bascule_bridge": return LondonLandmarks.bascule_bridge(size)
		&"observation_wheel": return LondonLandmarks.observation_wheel(size)
		&"city_river": return LondonLandmarks.city_river(size)
		&"torch_statue": return NewYorkLandmarks.torch_statue(size)
		&"suspension_bridge": return NewYorkLandmarks.suspension_bridge(size)
		&"lit_plaza": return NewYorkLandmarks.lit_plaza(size)
		&"harbour_park": return NewYorkLandmarks.harbour_park(size, clear)
		&"canyon": return DesertLandmarks.canyon(size, clear)
		&"plank_bridge": return DesertLandmarks.plank_bridge(size, clear)
		&"ghost_town": return DesertLandmarks.ghost_town(size)
		&"volcano_peak": return VolcanoLandmarks.volcano_peak(size)
		&"lava_river": return VolcanoLandmarks.lava_river(size, clear)
		&"lava_bridge": return VolcanoLandmarks.lava_bridge(size, clear)
		&"donut_tunnel": return CandyLandmarks.donut_tunnel(size)
		&"wafer_bridge": return CandyLandmarks.wafer_bridge(size)
		&"gingerbread_village": return CandyLandmarks.gingerbread_village(size)
		&"soda_pond": return CandyLandmarks.soda_pond(size)
		&"bed": return ToyRoomLandmarks.bed(size)
		&"desk": return ToyRoomLandmarks.desk(size, clear)
		&"rug": return ToyRoomLandmarks.rug(size, clear)
		&"room_walls": return ToyRoomLandmarks.room_walls(size)
		&"lattice_tower": return TokyoLandmarks.lattice_tower(size)
		&"torii_row": return TokyoLandmarks.torii_row(size)
		&"scramble_plaza": return TokyoLandmarks.scramble_plaza(size, clear)
		&"snow_peak": return TokyoLandmarks.snow_peak(size)
		&"shell_hall": return SydneyLandmarks.shell_hall(size, clear)
		&"arch_bridge": return SydneyLandmarks.arch_bridge(size)
		&"surf_beach": return SydneyLandmarks.beach(size, clear)
		&"arena": return RomeLandmarks.arena(size)
		&"aqueduct": return RomeLandmarks.aqueduct(size, clear)
		&"fountain_piazza": return RomeLandmarks.fountain_piazza(size, clear)
		&"pyramids": return CairoLandmarks.pyramids(size)
		&"river_boats": return CairoLandmarks.river_boats(size)
		&"market_gate": return CairoLandmarks.market_gate(size, clear)
		&"dunes": return CairoLandmarks.dunes(size, clear)
		&"train_set": return ToyRoomLandmarks.train_set(size)
		&"neck_bridge": return DinoLandmarks.neck_bridge(size)
		&"dino_lake": return DinoLandmarks.dino_lake(size)
		&"far_volcano": return DinoLandmarks.far_volcano(size)
		&"sunken_ship": return UnderwaterLandmarks.sunken_ship(size)
		&"glass_tunnel": return UnderwaterLandmarks.glass_tunnel(size)
		&"whales": return UnderwaterLandmarks.whales(size)
		&"light_rays": return UnderwaterLandmarks.light_rays(size)
		&"needle_tower": return DubaiLandmarks.needle_tower(size)
		&"palm_causeway": return DubaiLandmarks.palm_causeway(size, clear)
		&"pebble_hotel": return DubaiLandmarks.pebble_hotel(size)
		&"white_dome": return AgraLandmarks.white_dome(size)
		&"reflecting_pool": return AgraLandmarks.reflecting_pool(size, clear)
		&"riverside": return AgraLandmarks.riverside(size)
		&"gateway_arch": return MumbaiLandmarks.gateway_arch(size)
		&"rail_terminus": return MumbaiLandmarks.rail_terminus(size)
		&"granite_peak": return RioLandmarks.granite_peak(size, clear)
		&"bay_dome": return RioLandmarks.bay_dome(size)
		&"wave_promenade": return RioLandmarks.wave_promenade(size, clear)
		&"red_bridge": return SanFranciscoLandmarks.red_bridge(size)
		&"flower_street": return SanFranciscoLandmarks.flower_street(size)
	return {}


## The shared landmark material: vertex colours, flat shading from the mesh.
static func material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.75
	return mat


static func triangle_count(mesh: Mesh) -> int:
	var total := 0
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty():
			total += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		else:
			total += indices.size() / 3
	return total


## A box between two corners turned by `basis` about `centre`.
static func box(st: SurfaceTool, centre: Vector3, half: Vector3, color: Color, basis := Basis()) -> void:
	PropMeshes._box_rotated(st, basis, basis.inverse() * centre, half, color)


## A square-section strut from a to b (4 sides).
static func strut(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	PropMeshes._frustum_between(st, a, b, radius, 4, color)
