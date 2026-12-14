extends Control
# A voluntary, transient marker. It follows one item, not an arbitrary slot.
const FONT = preload("res://art/type/OpenSans-Bold.ttf")
var item := {}
var at := Vector2.ZERO
var distance := 0
var angle := 0.0
var edge := false

func clear():
	item = {}
	hide()

func track(model,eye:Camera3D):
	if item.is_empty() or not model.task_active(item):
		clear()
		return
	var point:Vector3 = item.point
	var local := eye.to_local(point)
	var half := size*0.5
	var dir := eye.unproject_position(point)-half
	if local.z>=-0.01:
		dir = Vector2(signf(local.x) if absf(local.x)>0.01 else 1.0,0)*size.x
	angle = dir.angle()
	var limit := maxf(absf(dir.x)/(half.x-72),absf(dir.y)/(half.y-114))
	edge = limit>1.0
	at = half+dir/maxf(1,limit)
	distance = maxi(1,ceili(eye.global_position.distance_to(point)))
	show()
	queue_redraw()

func _draw():
	if not item: return
	var centre := at if edge else at-Vector2(0,47)
	var a := angle if edge else PI/2
	draw_set_transform(centre,a)
	draw_colored_polygon(PackedVector2Array([Vector2(16,-11),Vector2(34,0),Vector2(16,11)]),Color("ffdc87"))
	draw_set_transform(Vector2.ZERO,0)
	draw_circle(centre,23,Color("ffdc87"),true,-1,true)
	draw_circle(centre,20,Color("263a3a"),true,-1,true)
	draw_string(FONT,centre+Vector2(-19,5),"%d м" % distance,HORIZONTAL_ALIGNMENT_CENTER,38,13,Color.WHITE)
