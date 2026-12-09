extends RefCounted
## Patrol waypoints use the same map-local coordinates as the swimmers.

var points: PackedVector2Array
var speed: float
var radius: float
var penalty_seconds: float
var position: Vector2
var heading := Vector2.RIGHT
var target := 1
var direction := 1


func _init(path: PackedVector2Array, pixels_per_second: float, hit_radius: float, penalty: float) -> void:
	for point in path:
		if points.is_empty() or not points[-1].is_equal_approx(point):
			points.append(point)
	speed = pixels_per_second
	radius = hit_radius
	penalty_seconds = penalty
	position = points[0] if not points.is_empty() else Vector2.ZERO


func advance(delta: float) -> void:
	if points.size() < 2 or speed <= 0.0:
		return
	var budget := speed * delta
	while budget > 0.0:
		var distance := position.distance_to(points[target])
		if distance > 0.0:
			heading = position.direction_to(points[target])
		position = position.move_toward(points[target], budget)
		if distance > budget:
			break
		budget -= distance
		if target == points.size() - 1 or target == 0:
			direction = -direction
		target += direction


func hits(previous_fish: Vector2, fish: Vector2, previous_shark: Vector2) -> bool:
	var from := previous_fish - previous_shark
	var to := fish - position
	var nearest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to)
	return nearest.length_squared() <= radius * radius
