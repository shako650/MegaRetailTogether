extends Control
# The HUD and the touch surface share one set of contextual verbs.
const FONT = preload("res://art/type/OpenSans-Bold.ttf")
const COMMANDS = {"ЛКМ":"primary","ЛКМ / E":"primary","ПКМ":"drop","E":"use","F":"pin","G":"move","R":"straighten"}
const SHORT = {"Удерживать для ряда":"Выложить","Найти швабру на складе":"Найти швабру","Открыть планшет":"Планшет","Вернуть на склад":"Вернуть швабру"}
signal action(op:String)
signal look(delta:Vector2)
var buttons := {}
var fingers := {}
var axes := Vector2.ZERO
var origin := Vector2.ZERO
var last_prompt := {}
var marked := false
var inset := 48.0
var bottom := 44.0
var primary_down := false

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)
	_layout()

func reset():
	fingers.clear()
	axes = Vector2.ZERO
	primary_down = false
	queue_redraw()

func sync(prompt:Dictionary,has_mark:bool):
	if is_same(prompt,last_prompt) and marked==has_mark: return
	last_prompt = prompt
	marked = has_mark
	_layout()

func _add(op:String,title:String,x:float,y:float,w:float,h:float):
	buttons[op] = {"title":title,"rect":Rect2(x,y,w,h)}

func _layout():
	reset_stick_origin()
	buttons.clear()
	var edge := size.x-inset
	_add("tablet","Планшет",edge-286,120,168,78)
	_add("pause","Пауза",edge-108,120,108,78)
	if marked: _add("clear","Снять метку",edge-286,208,286,70)
	_add("jump","Прыжок",edge-150,size.y-bottom-78,150,78)
	var row := 0
	for pair in last_prompt.get("actions",[]):
		var op:String = COMMANDS.get(pair[0],"")
		if op.is_empty() or buttons.has(op): continue
		var title:String = SHORT.get(pair[1],pair[1])
		if op=="primary":
			_add(op,title,edge-276,size.y-bottom-196,276,104)
		else:
			_add(op,title,edge-254,size.y-bottom-282-row*84,254,74)
			row += 1
	queue_redraw()

func reset_stick_origin():
	if not fingers.values().has("stick"):
		origin = Vector2(inset+144,size.y-bottom-148)

func handle(event:InputEvent):
	if event is InputEventScreenTouch:
		var id:int = event.index
		if not event.pressed or event.canceled:
			var old:String = fingers.get(id,"")
			fingers.erase(id)
			if old=="stick":
				axes = Vector2.ZERO
				reset_stick_origin()
			if old=="primary": primary_down = false
			queue_redraw()
			return
		var point:Vector2 = event.position
		for op in buttons:
			if not buttons[op].rect.has_point(point): continue
			if fingers.values().has(op): return
			fingers[id] = op
			if op=="primary": primary_down = true
			queue_redraw()
			action.emit(op)
			return
		if point.x<size.x*0.42 and point.y>size.y*0.36:
			if not fingers.values().has("stick"):
				fingers[id] = "stick"
				origin = point.clamp(Vector2(inset+95,122),Vector2(size.x*0.42,size.y-bottom-95))
				queue_redraw()
		elif not fingers.values().has("look"):
			fingers[id] = "look"
	elif event is InputEventScreenDrag:
		match fingers.get(event.index,""):
			"stick":
				var raw:Vector2 = (event.position-origin)/110.0
				axes = raw.normalized()*clampf((raw.length()-0.12)/0.88,0,1.0)
				queue_redraw()
			"look": look.emit(event.relative)
			"primary":
				if not buttons.has("primary") or not buttons.primary.rect.grow(32).has_point(event.position):
					primary_down = false
					queue_redraw()

func _draw():
	var pressed := fingers.values()
	draw_circle(origin,105,Color("16212866"),true,-1,true)
	draw_arc(origin,105,0,TAU,64,Color("fff3d4a0"),3,true)
	draw_circle(origin+axes*76,43,Color("f4be78ef" if "stick" in pressed else "fff3d49a"),true,-1,true)
	for op in buttons:
		var r:Rect2 = buttons[op].rect
		var key := StyleBoxFlat.new()
		var hot:bool = op=="primary"
		key.bg_color = Color("f6c184ef" if hot else "19262ee0")
		if op in pressed: key.bg_color = key.bg_color.lightened(0.23)
		key.set_corner_radius_all(23)
		key.set_border_width_all(2)
		key.border_color = Color("fff3d459")
		draw_style_box(key,r)
		var title:String = buttons[op].title
		var px := 27 if hot else 22
		while px>16 and FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x-20: px -= 1
		var baseline := r.get_center().y+(FONT.get_ascent(px)-FONT.get_descent(px))*0.5
		draw_string(FONT,Vector2(r.position.x,baseline),title,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,px,Color("202727") if hot else Color.WHITE)
