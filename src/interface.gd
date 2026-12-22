extends CanvasLayer

const C = preload("res://src/catalog.gd")
const Store = preload("res://src/store.gd")
const INK = "1c262e"
const DEEP = "162128"
const DIM = "53616b"
const PAPER = "edf0f2"
const MILK = "ffffff"
const AQUA = "f4be78"
const SEA = "376963"
const SUN = "f3bf80"
const LINE = "dce3e6"
const NIGHT = "212323ec"
const LOGO = preload("res://art/cart.svg")

signal command(action:String, arg:Variant, extra:Variant)
var model
var mobile := false
var screen := ""
var last_screen := ""
var tablet := preload("res://src/tablet.gd").new()
var locator := preload("res://src/locator.gd").new()
var root := Control.new()
var modal := Control.new()
const Hud = preload("res://src/hud.gd")
const Copy = preload("res://src/hud_copy.gd")
var hud := Hud.new()
var toast:Panel
var toast_text:Label
var ttl := 0.0
var preferences:Dictionary
var lesson:Panel
var lesson_text:Label
const LESSON_HINTS := {
	"order":"Tab   ·   Закажите коробку хлопьев",
	"pickup":"Tab → Порядок → Выкладка",
	"shelf":"ЛКМ   ·   Поставьте хлопья в свой ряд",
	"free_hands":"ПКМ   ·   Освободите руки",
	"open":"Tab   ·   Откройте магазин",
	"wait":"Дождитесь покупателя. Касса справа от входа",
	"register_hands":"ПКМ   ·   Освободите руки для расчёта",
	"checkout":"ЛКМ / E   ·   Пробейте товары и примите оплату",
	"finish":"Tab   ·   Завершите день, когда будете готовы",
}

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for item in [hud,modal]:
		root.add_child(item)
		item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for item in [root,hud,modal]:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(locator)
	locator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	locator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locator.clear()
	lesson = panel(hud,Rect2(32,151,408,40),NIGHT,5)
	panel(lesson,Rect2(0,7,3,26),SUN,1)
	lesson_text = label(lesson,"",Rect2(16,0,380,40),17,MILK)
	lesson.hide()
	root.add_child(tablet)
	toast = panel(root,Rect2(-311,127,622,45),NIGHT,5,0.5)
	toast_text = label(toast,"",Rect2(0,0,622,45),17,MILK,false,1)
	toast.hide()

func skin(color:String,r:int=16,shadow:=0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(color)
	st.set_corner_radius_all(mini(8,r))
	if shadow>0:
		st.shadow_color = Color(0.01,0.12,0.13,0.15)
		st.shadow_size = shadow
		st.shadow_offset = Vector2(0,4)
	return st

func attach(parent:Control,node:Control,rect:Rect2,x:=0.0,y:=0.0):
	parent.add_child(node)
	node.anchor_left = x
	node.anchor_right = x
	node.anchor_top = y
	node.anchor_bottom = y
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.end.x
	node.offset_bottom = rect.end.y
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func panel(parent:Control,rect:Rect2,color:String,r:=16,x:=0.0,y:=0.0,shadow:=0) -> Panel:
	var n := Panel.new()
	attach(parent,n,rect,x,y)
	n.add_theme_stylebox_override("panel",skin(color,r,shadow))
	return n

func label(parent:Control,txt:String,rect:Rect2,size:=19,color:=INK,bold:=false,align:=0) -> Label:
	var n := Label.new()
	n.text = txt
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment = align
	n.add_theme_color_override("font_color",Color(color))
	n.add_theme_font_size_override("font_size",size)
	if bold:
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.57
		n.add_theme_font_override("font",font)
	attach(parent,n,rect)
	return n

func btn(parent:Control,txt:String,rect:Rect2,callback:Callable,bg:=LINE,ink:=INK,size:=19) -> Button:
	var n := Button.new()
	attach(parent,n,rect)
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	n.focus_mode = Control.FOCUS_NONE
	n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	n.text = txt
	n.add_theme_font_size_override("font_size",size)
	for style in ["normal","pressed","hover","disabled"]:
		var color := bg
		if style=="hover": color = Color(bg).lerp(Color("a9bbc4"),0.37).to_html()
		if style=="pressed": color = "a0b2b7"
		if style=="disabled": color = "d3dddb"
		n.add_theme_stylebox_override(style,skin(color,13))
		n.add_theme_color_override("font_"+style+"_color",Color(DIM if style=="disabled" else ink))
	n.add_theme_color_override("font_color",Color(ink))
	n.pressed.connect(callback)
	return n

func _cmd(op:String,a:Variant=null,b:Variant=null):
	command.emit(op,a,b)

func _logo(parent:Control,x:float,y:float,sz:float):
	var icon := TextureRect.new()
	icon.texture = LOGO
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	attach(parent,icon,Rect2(x,y,sz,sz))

func context(hit:Dictionary):
	hud.focus(model,hit)
	_show_lesson(hit)

func time_text() -> String:
	return "День %d     %s" % [model.s.day,Copy.clock(int(model.s.minutes))]

func status() -> String:
	return Copy.phase(model.s)

func update_hud():
	hud.sync(model,preferences.hud)
	var step:String = model.tutorial_step()
	var hint:String = LESSON_HINTS.get(step,"")
	if step=="pickup" and locator.item.get("sku","")==Store.TUTORIAL_SKU:
		hint = "ЛКМ   ·   Возьмите отмеченную коробку"
	if mobile:
		hint = hint.replace("Tab","Планшет").replace("ЛКМ / E   ·   ","").replace("ЛКМ   ·   ","").replace("ПКМ   ·   ","")
	lesson_text.text = hint
	lesson.size.x = lesson_text.get_minimum_size().x+32
	lesson.position.y = [72,151,32][preferences.hud]
	_show_lesson(hud.target)

func _show_lesson(hit:Dictionary):
	var at_register:bool = hit.get("type","")=="till" and model.tutorial_step()=="checkout"
	lesson.visible = not lesson_text.text.is_empty() and not at_register

func show_notice(value:String,duration:=3.2):
	toast_text.text = value
	var width := toast_text.get_minimum_size().x+44
	toast.size.x = width
	toast.position.x = (root.size.x-width)/2
	toast_text.size.x = width
	toast.modulate.a = 1.0
	toast.show()
	ttl = duration

func _process(dt:float):
	if ttl>0:
		ttl -= dt
		toast.modulate.a = clampf(ttl*3.0,0,1)
		if ttl<=0: toast.hide()
	if model!=null and screen=="play":
		hud.set_time(int(model.s.minutes))
		hud.update_queue_warning(model)

func display(next:String):
	if next=="settings" and next!=screen: last_screen = screen
	var arrive := screen!="tablet"
	if next!="tablet": tablet.hide()
	screen = next
	toast.position.y = 88 if next=="play" else 4
	for child in modal.get_children():
		modal.remove_child(child)
		child.queue_free()
	hud.visible = screen=="play"
	modal.visible = not hud.visible
	if screen=="play":
		update_hud()
		return
	if screen=="menu":
		_menu()
		return
	var shade := ColorRect.new()
	modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("0d1822a4")
	match screen:
		"tablet": tablet.open(self,arrive)
		"pause": _pause()
		"settings": _settings()
		"report": _report()

func _menu():
	var veil := TextureRect.new()
	var background := GradientTexture2D.new()
	background.gradient = Gradient.new()
	background.gradient.offsets = PackedFloat32Array([0,0.28,0.62,1])
	background.gradient.colors = PackedColorArray([Color("0d161eff"),Color("111b23ef"),Color("121b223b"),Color("101b2112")])
	background.fill_to = Vector2(1,0)
	veil.texture = background
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	modal.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := panel(modal,Rect2(81,-318,440,636),"00000000",0,0,0.5)
	_logo(p,0,0,52)
	label(p,"СИМУЛЯТОР МАГАЗИНА",Rect2(66,0,339,52),16,"d9dfe1",true)
	label(p,"MEGA",Rect2(-6,75,438,87),88,MILK,true)
	label(p,"RETAIL",Rect2(-6,155,438,87),88,MILK,true)
	panel(p,Rect2(0,261,64,4),SUN,1)
	label(p,"T O G E T H E R",Rect2(83,241,310,42),25,SUN,true)
	var saved := FileAccess.file_exists(Store.continue_path())
	var first := "Продолжить" if saved else "Новая игра"
	var second := "Новая игра" if saved else "Продолжить"
	var new_game := _cmd.bind("new",false,true)
	var resume := _cmd.bind("continue")
	btn(p,first,Rect2(0,327,353,58),resume if saved else new_game,SUN,INK,21).name = "Continue" if saved else "NewGame"
	var secondary := btn(p,second,Rect2(0,395,353,54),new_game if saved else resume,"35444e",MILK,19)
	secondary.name = "NewGame" if saved else "Continue"
	secondary.disabled = not saved
	btn(p,"Свободная сортировка",Rect2(0,459,353,54),_cmd.bind("new",true),"35444e",MILK,19)
	btn(p,"Настройки",Rect2(0,533,195,48),_cmd.bind("ui","settings"),"26343f",MILK,17)
	btn(p,"Выход",Rect2(204,533,149,48),_cmd.bind("quit"),"26343f",MILK,17)
	label(p,"РЯБИНА    16.2     /     ANDROID   •   ТЕСТ" if mobile else "ВЕРСИЯ    0.2     /     WINDOWS   x64",Rect2(0,602,393,31),13,"a3b2bb")


func _center(w:float,h:float) -> Panel:
	return panel(modal,Rect2(-w/2,-h/2,w,h),PAPER,27,0.5,0.5,16)

func _pause():
	var learning:bool = model.s.stats.has("tutorial")
	var p := _center(476,563 if learning else 499)
	label(p,"Пауза",Rect2(42,25,400,58),35,INK,true)
	label(p,time_text(),Rect2(43,83,400,28),18,DIM)
	for row in [["Вернуться","ui","play"],["Сохранить игру","save",null],["Настройки","ui","settings"],["В главное меню","ui","menu"],["Выйти из игры","quit",null]]:
		var y := 134+68*int((p.get_child_count()-2))
		btn(p,row[0],Rect2(40,y,396,54),_cmd.bind(row[1],row[2]),AQUA if y==134 else LINE)

	if learning:
		var skip := btn(p,"Пропустить обучение",Rect2(40,474,396,54),_cmd.bind("skip_tutorial"),LINE,INK,17)
		skip.name = "SkipTutorial"

func _settings():
	var p := _center(585,643)
	panel(p,Rect2(0,0,585,97),INK,7)
	label(p,"Настройки",Rect2(40,18,505,62),30,MILK,true)
	var fields := [["Громкость","volume",0,100],["Скорость обзора" if mobile else "Чувствительность мыши","sense",1,100],["Графика","quality",0,2]]
	for i in 3:
		var item:Array = fields[i]
		var y := 111+i*107
		label(p,item[0],Rect2(44,y,375,33),20,INK,true)
		var value := label(p,"",Rect2(364,y,175,33),18,SEA,true,2)
		var slider := HSlider.new()
		attach(p,slider,Rect2(44,y+41,494,34))
		slider.mouse_filter = Control.MOUSE_FILTER_STOP
		slider.min_value = item[2]
		slider.max_value = item[3]
		slider.step = 1
		slider.value = preferences[item[1]]
		for key in ["slider","grabber_area","grabber_area_highlight"]:
			var rail := skin("adc0c5" if key=="slider" else SEA,5)
			rail.content_margin_top = 5
			rail.content_margin_bottom = 5
			slider.add_theme_stylebox_override(key,rail)
		var refresh := func(n:float):
			value.text = ["Низкая","Средняя","Высокая"][int(n)] if i==2 else str(int(n))+" %"
		refresh.call(slider.value)
		slider.value_changed.connect(refresh)
		slider.value_changed.connect(func(n:float): _cmd("setting",item[1],int(n)))
	label(p,"Интерфейс в игре",Rect2(44,425,390,34),20,INK,true)
	label(p,"" if mobile else "F2 в игре",Rect2(418,425,119,34),17,DIM,true,2)
	for i in 3:
		var active:bool = preferences.hud==i
		var tab := btn(p,["Сдержанный","Рябина","Погружение"][i],Rect2(44+168*i,470,158,46),_choose_hud.bind(i),SEA if active else LINE,MILK if active else INK,17)
		tab.name = "HudMode%d" % i
	btn(p,"Готово",Rect2(44,553,494,57),_cmd.bind("ui",last_screen),AQUA)

func _choose_hud(i:int):
	_cmd("setting","hud",i)
	display("settings")

func _tab(index:int):
	tablet.go(index)

func _summary(p:Control,y:int,w:int):
	var s:Dictionary = model.s.stats
	var rows := [["Покупателей   %d" % s.visits,"Продано   %d шт." % s.sold],
		["Выручка",Copy.rubles(s.revenue)],["Себестоимость проданного",Copy.rubles(-s.cost)],
		["Реклама и персонал",Copy.rubles(-s.advertising-s.wages)],
		["Аренда, свет и комиссия",Copy.rubles(-Store.Business.extra_costs(s))],
		["Закупки и развитие",Copy.rubles(-s.purchases-s.investment)],
		["Кредит, платежи и продажа мебели",Copy.rubles(Store.Business.financing(s))],
		["Изменение баланса",Copy.rubles(model.delta(s))],["Прибыль за день",Copy.rubles(model.operating_profit(s))]]
	for i in rows.size():
		var line := panel(p,Rect2(34,y+40*i,w-68,37),(MILK if i%2==0 else PAPER) if i!=rows.size()-1 else "cfe4dc",3)
		label(line,rows[i][0],Rect2(19,0,w-104,37),18,INK,i>=7)
		label(line,str(rows[i][1]),Rect2(19,0,w-104,37),19,INK,true,2)
	var note := "Списано на %s    ·    Репутация %d / 100    ·    Завтра %s" % [Copy.rubles(s.get("waste",0)),model.reputation(),model.District.weekday(model.s.day+1).to_lower()]
	if model.tutorial_step()=="report":
		note = "Валовая прибыль   ·   Выручка %s − себестоимость %s = %s" % [
			Copy.rubles(s.revenue),Copy.rubles(s.cost),Copy.rubles(s.revenue-s.cost)]
	label(p,note,Rect2(36,y+363,w-70,33),15,DIM)

func _report():
	var p := _center(722,722)
	panel(p,Rect2(0,0,722,83),INK,7)
	label(p,"Итоги дня  %d" % model.s.day,Rect2(36,11,413,62),29,MILK,true)
	label(p,"%d ₽" % model.s.cash,Rect2(398,11,286,62),27,SUN,true,2)
	_summary(p,95,722)
	var d:Dictionary = model.demand_summary()
	var stats:Dictionary = model.s.stats
	label(p,"Не купили, шт.   ·   Нет на полке %d   ·   Выше бюджета %d" % [d.stock,d.price],Rect2(36,503,650,31),17,INK,true)
	label(p,"Ушли из очереди %d чел.   ·   Оставили корзины на %s" % [stats.get("walkouts",0),Copy.rubles(stats.get("abandoned_value",0))],Rect2(36,539,650,33),17,DIM)
	label(p,"Кассир %d   ·   Самокасса %d   ·   С торца %d шт.   ·   Подарки %d шт." % [stats.staff_sales,stats.get("self_sales",0),stats.promo_sales,stats.get("gifts",0)],Rect2(36,577,650,33),17,DIM)
	if model.tutorial_step()=="report":
		label(p,"Закупки уменьшают баланс. В себестоимость входят проданные товары.",Rect2(36,602,650,25),15,DIM)
		btn(p,"Развитие со следующего дня",Rect2(35,630,322,60),_cmd.bind("next",true),LINE,INK,17).name = "NextWithUpgrades"
		btn(p,"Следующий день   →",Rect2(371,630,314,60),_cmd.bind("next"),AQUA,INK,21)
	else:
		btn(p,"Следующий день   →",Rect2(35,630,650,60),_cmd.bind("next"),AQUA,INK,21)
