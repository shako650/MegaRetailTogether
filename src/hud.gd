extends Control
const Copy = preload("res://src/hud_copy.gd")
const MEDIUM = preload("res://art/type/OpenSans-Semibold.ttf")
const BOLD = preload("res://art/type/OpenSans-Bold.ttf")
const BRAND = preload("res://art/signs/brand.png")
const NAMES = ["А   Сдержанный","Б   Рябина","В   Погружение"]
const PAPER = Color("fff3d4")
const CHERRY = Color("742733")
const COAL = Color("212a2a")
const WHITE = Color("fffef9")
const HONEY = Color("ffda96")
const LINE = Color("cda97a")
const SHADE = Color("111617e8")
const LIFT = Color("070c10a0")

var mobile := false
var mode := 0
var day := ""
var hours := ""
var cash := ""
var state := ""
var queue := ""
var queue_warning := ""
var prep := false
var minute := -1
var target := {}
var prompt := {}
var dirty := true
var corner := GradientTexture2D.new()
var panels := {}

func _ready():
	corner.width = 256
	corner.height = 128
	corner.gradient = Gradient.new()
	corner.gradient.offsets = PackedFloat32Array([0.0,0.44,0.73,1.0])
	corner.gradient.colors = PackedColorArray([Color("0d1318ed"),Color("10171bd1"),Color("151a1e65"),Color("151a1e00")])
	corner.fill = GradientTexture2D.FILL_RADIAL
	corner.fill_from = Vector2.ZERO
	corner.fill_to = Vector2.RIGHT
	resized.connect(queue_redraw)

func sync(model,style:int):
	mode = style
	var s:Dictionary = model.s
	day = "День %d" % s.day
	state = Copy.phase(s)
	prep = s.phase=="prep"
	cash = Copy.rubles(s.cash)
	queue = "В очереди   %d" % s.queue.size() if s.queue else ""
	set_time(int(s.minutes))
	dirty = true
	queue_redraw()

func set_time(value:int):
	if minute==value: return
	minute = value
	hours = Copy.clock(value)
	if mode!=2: queue_redraw()

func focus(model,hit:Dictionary):
	if not dirty and target==hit: return
	target = hit
	dirty = false
	prompt = Copy.describe(model,hit)
	queue_redraw()

func _width(t:String,px:int,bold:=false) -> float:
	var font:Font = BOLD if bold else MEDIUM
	return ceilf(font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)

# All text positions are left edge and vertical centre, in canvas units.
func _text(t:String,x:float,y:float,px:int,col:=WHITE,bold:=false,shade:=false) -> float:
	var font:Font = BOLD if bold else MEDIUM
	var at := Vector2(roundf(x),roundf(y+(font.get_ascent(px)-font.get_descent(px))*0.5))
	if shade:
		draw_string(font,at+Vector2(0,2),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,LIFT)
	draw_string(font,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)
	return _width(t,px,bold)

func _panel(rect:Rect2,color:Color,radius:=5,stroke:=Color.TRANSPARENT,shadow:=false):
	var id := [color,radius,stroke,shadow]
	if not panels.has(id):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		if stroke.a>0:
			style.border_color = stroke
			style.set_border_width_all(1)
		if shadow:
			style.shadow_size = 6
			style.shadow_offset = Vector2(0,3)
			style.shadow_color = Color("00000045")
		panels[id] = style
	draw_style_box(panels[id],rect)

func _fade(at:Vector2,extent:Vector2,flip_x:bool,flip_y:bool):
	draw_set_transform(at,0,Vector2(-1 if flip_x else 1,-1 if flip_y else 1))
	draw_texture_rect(corner,Rect2(Vector2.ZERO,extent),false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _time_icon(pos:Vector2):
	draw_arc(pos,11,0,TAU,40,WHITE,2,true)
	for hand in [Vector2(0,-5.7).rotated(minute*TAU/720.0),Vector2(0,-8.0).rotated(minute*TAU/60.0)]:
		draw_line(pos,pos+hand,WHITE,2,true)
	draw_circle(pos,1.45,WHITE,true,-1,true)

func _wallet(pos:Vector2):
	var edge := PackedVector2Array([pos+Vector2(17,4),pos+Vector2(17,0),pos+Vector2(1,4)])
	draw_polyline(edge,WHITE,2,true)
	draw_rect(Rect2(pos+Vector2(0,4),Vector2(22,16)),WHITE,false,2,true)
	_panel(Rect2(pos+Vector2(12,8),Vector2(12,8)),COAL,2,WHITE)
	draw_circle(pos+Vector2(16,12),1.2,WHITE)

func _quiet():
	_fade(Vector2.ZERO,Vector2(697,143),false,false)
	_time_icon(Vector2(47,45))
	_text(hours,70,44,28,WHITE,true,true)
	draw_line(Vector2(166,33),Vector2(166,57),Color("ffffff83"),1.5)
	var gap := _text(day,185,45,19,WHITE,false,true)
	draw_circle(Vector2(199+gap,46),3.7,Color("ade4be") if state=="Открыто" else HONEY,true,-1,true)
	_text(state,213+gap,45,18,WHITE,false,true)
	var w := _width(cash,28,true)
	_fade(Vector2(size.x,0),Vector2(maxf(393,w*2+178),190 if queue else 139),true,false)
	_wallet(Vector2(size.x-w-75,34))
	_text(cash,size.x-w-36,44,28,WHITE,true,true)
	if queue: _text(queue,size.x-_width(queue,18)-36,80,18,HONEY,false,true)

func _shop():
	# A small enamel plate, with the actual branch from the store sign.
	var pos := Vector2(30,26)
	var length := maxf(292,138+maxf(_width(day,16)+_width(state,16),_width(hours,24,true)+_width(cash,24,true)))
	var h := 112.0 if queue else 82.0
	_panel(Rect2(pos,Vector2(length,h)),CHERRY,9,Color("51212b"),true)
	_panel(Rect2(pos+Vector2(4,4),Vector2(length-8,h-8)),Color.TRANSPARENT,6,LINE)
	draw_texture_rect_region(BRAND,Rect2(45,42,49,49),Rect2(32,27,186,178))
	draw_line(Vector2(107,42),Vector2(107,91),LINE,1)
	var right := pos.x+length-18
	_text(day,124,48,16,PAPER)
	_text(state,right-_width(state,16),48,16,PAPER)
	_text(hours,124,80,24,PAPER,true)
	_text(cash,right-_width(cash,24,true),80,24,PAPER,true)
	if queue:
		draw_line(Vector2(47,99),Vector2(right,99),LINE,1)
		_text(queue,48,114,17,PAPER)

func _key_width(code:String,small:bool) -> float:
	if code.length()==1: return 23.0 if small else 28.0
	return _width(code,13 if small else 14,true)+16

func _actions_width(actions:Array,small:bool) -> float:
	var w := 0.0
	for pair in actions:
		if w>0: w += 21
		w += _key_width(pair[0],small)+9+_width(pair[1],16 if small else 18)
	return w

func _actions(actions:Array,x:float,y:float,small:=false):
	var ink := COAL if mode==1 else WHITE
	for pair in actions:
		var w := _key_width(pair[0],small)
		var h := 23 if small else 28
		var text_px := 13 if small else 14
		var r := Rect2(x,y-h*0.5,w,h)
		_panel(r,CHERRY if mode==1 else WHITE,4)
		_text(pair[0],x+(w-_width(pair[0],text_px,true))*0.5,y-1,text_px,PAPER if mode==1 else COAL,true)
		x += w+9
		x += _text(pair[1],x,y-1,16 if small else 18,ink,false,mode==0)+21

func _tag():
	var title:String = prompt.title
	var meta:String = prompt.meta
	var alert:String = prompt.alert
	if mobile:
		if not title and not alert: return
		var copy := title+("   ·   "+meta if meta else "")
		var w := minf(size.x-680.0,maxf(_width(copy,22,true),_width(alert,19))+44)
		var h := 86 if alert and copy else 54
		var r := Rect2((size.x-w)*0.5,size.y-h-52,w,h)
		_panel(r,SHADE,10)
		if copy: _text(copy,r.position.x+22,r.position.y+26,22,WHITE,true)
		if alert: _text(alert,r.position.x+22,r.end.y-26,19,HONEY)
		return
	var actions:Array = prompt.actions
	if not title and not alert and not actions:
		if prep and mode!=2:
			if mode==0: _fade(Vector2(0,size.y),Vector2(392,157),false,true)
			else: _panel(Rect2(30,size.y-79,161,48),PAPER,6,CHERRY,true)
			_actions([["Tab","Планшет"]],42,size.y-55)
		return
	if mode==2:
		_minimal(title,meta,alert,actions)
		return
	var branded := mode==1
	var title_w := _width(title,23,true)
	var top_w:float = title_w+(_width(meta,18)+20 if meta else 0)
	var w := maxf(maxf(top_w,_width(alert,18)),_actions_width(actions,false))
	var h := (40 if title else 0)+(32 if alert else 0)+(38 if actions else 0)
	var x := 52 if branded else 37
	var y := size.y-h-(51 if branded else 31)
	if branded:
		var rect := Rect2(x-22,y-12,w+44,h+24)
		_panel(rect,PAPER,8,CHERRY,true)
		_panel(rect.grow(-4),Color.TRANSPARENT,5,LINE)
		if actions and (title or alert):
			draw_dashed_line(Vector2(x,y+h-41),Vector2(x+w,y+h-41),Color("c5ab86"),1.0,4.0)
	else:
		_fade(Vector2(0,size.y),Vector2(maxf(666,(w+75)*1.84),(h+48)*2.12),false,true)
	if title:
		_text(title,x,y+12,23,CHERRY if branded else WHITE,true,not branded)
		if meta: _text(meta,x+title_w+20,y+14,18,COAL if branded else HONEY,false,not branded)
		y += 40
	if alert:
		_text(alert,x,y+7,18,CHERRY if branded else HONEY,false,not branded)
		y += 32
	if actions: _actions(actions,x,y+19)

func _minimal(title:String,meta:String,alert:String,actions:Array):
	# Leave the shelf and the selected slot clear. A secondary key is
	# useful for cartons where taking the box and unpacking it differ.
	var keys := actions.slice(0,1)
	if actions.size()>1 and (actions[1][0]=="E" or actions[0][0]=="E"): keys.append(actions[1])
	var info := title+("   "+meta if meta else "")
	var key_w := _actions_width(keys,true)
	var line_w := key_w+_width(info,16)+(28 if info and keys else 0)
	var w := maxf(line_w,_width(alert,16))
	var h := (28 if alert else 0)+(33 if line_w else 0)
	var y := size.y-h-44
	var mid := size.x/2
	var x := mid-line_w/2
	_panel(Rect2(mid-w/2-14,y-7,w+28,h+14),SHADE,6)
	if alert:
		_text(alert,mid-_width(alert,16)/2,y+12,16,HONEY)
		y += 28
	if keys:
		_actions(keys,x,y+17,true)
		x += key_w+14
		if info:
			draw_line(Vector2(x,y+8),Vector2(x,y+26),Color("ffffff66"),1)
			x += 14
	if info: _text(info,x,y+16,16)

func update_queue_warning(model):
	var remaining:float = model.queue_remaining()
	var next := "Клиент уйдёт через %d с" % ceili(remaining) if model.s.queue and remaining<=model.QUEUE_WARNING else ""
	if next==queue_warning: return
	queue_warning = next
	queue_redraw()

func _draw():
	if minute<0: return
	if mode==0: _quiet()
	elif mode==1: _shop()
	if queue_warning:
		var w := _width(queue_warning,19,true)+34
		var x := (size.x-w)/2
		_panel(Rect2(x,27,w,39),Color("302823ed"))
		_text(queue_warning,x+17,53,19,HONEY,true)
	if not prompt: return
	var centre := size*0.5
	if prompt.focus or mode!=2:
		draw_circle(centre,4 if prompt.focus else 3.1,Color("141a1aa5"),true,-1,true)
		draw_circle(centre,2.7 if prompt.focus else 1.8,WHITE,true,-1,true)
		if prompt.focus and mode!=2:
			draw_arc(centre,8,0,TAU,32,LIFT,3,true)
			draw_arc(centre,8,0,TAU,32,WHITE,1.4,true)
	_tag()
