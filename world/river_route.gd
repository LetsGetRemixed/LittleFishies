extends RefCounted
## Use the skiff's clearance model for the dotted map route and rowing hints.
## The grid is built on first use and rebuilt when a boat shelter is added.
# One cell per metre keeps the passage beside Petal Pool connected.
var grid := AStarGrid2D.new()
var slip := Vector2.INF


func prepare(river):
	if not grid.region.has_area() or river.slip != slip:
		slip = river.slip
		grid.region = Rect2i(-36, -int(river.END), 73, int(river.END - river.START) + 1)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		for y in range(grid.region.position.y, grid.region.end.y):
			for x in range(grid.region.position.x, grid.region.end.x):
				var cell := Vector2i(x, y)
				var gap: float = river.gap(Vector2(cell))
				grid.set_point_solid(cell, gap < river.CLEARANCE + .1)
				grid.set_point_weight_scale(cell, 1. + maxf(0., 7. - gap) * .21)


func nearby(p: Vector2) -> Vector2i:
	var center := Vector2i(p.round())
	var best := INF
	var result := center
	for y in range(-3, 4):
		for x in range(-3, 4):
			var id := center + Vector2i(x, y)
			if not grid.is_in_boundsv(id) or grid.is_point_solid(id):
				continue
			var distance := p.distance_squared_to(Vector2(id))
			if distance < best:
				best = distance
				result = id
	return result


func plot(river, destination: Vector2) -> PackedVector2Array:
	prepare(river)
	var path := grid.get_point_path(nearby(river.pos), nearby(destination))
	if path.is_empty():
		return path
	path.insert(0, river.pos)
	path.append(destination)
	return path


static func distance(path: PackedVector2Array) -> float:
	var length := 0.
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
	return length
