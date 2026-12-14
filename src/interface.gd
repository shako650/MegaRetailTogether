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
const NIGHT = "111c24e6"
const LOGO = preload("res://art/cart.svg")

signal command(action:String, arg:Variant, extra:Variant)
var model
var screen := ""
var last_screen := ""
var page := 0
var group := 0
var root := Control.new()
var modal := Control.new()
var hud := Control.new()
var toast:Panel
var toast_text:Label
var ttl := 0.0
var money:Label
var clock:Label
var state:Label
var order:Label
var fill:Label
var shelf_meter:Panel
var order_meter:Panel
var objective:Label
var bag:Label
var hint:Label
var prompt:Panel
var till:Panel
var receipt:Label
var queue_warning:Label
var dot:Panel
var preferences:Dictionary

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for item in [hud,modal]:
		root.add_child(item)
		item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for item in [root,hud,modal]:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud()
	toast = panel(root,Rect2(-311,127,622,45),SEA,16,0.5)
	toast_text = label(toast,"",Rect2(0,0,622,45),18,MILK,true,1)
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

func _hud():
	var left := panel(hud,Rect2(24,22,338,68),NIGHT,6,0,0,5)
	panel(left,Rect2(0,0,4,68),SUN,2)
	money = label(left,"",Rect2(20,1,160,40),25,MILK,true)
	clock = label(left,"",Rect2(21,36,184,24),15,"c0cdd3")
	state = label(left,"",Rect2(166,10,153,46),16,SUN,true,2)
	var right := panel(hud,Rect2(-338,22,314,79),NIGHT,6,1,0,5)
	fill = label(right,"",Rect2(17,4,283,26),16,MILK,true)
	order = label(right,"",Rect2(17,45,282,27),15,"d2dbe0")
	for x in [17,164]: panel(right,Rect2(x,34,132,4),"4d585e",2)
	shelf_meter = panel(right,Rect2(17,34,132,4),SUN,2)
	order_meter = panel(right,Rect2(164,34,132,4),"88beac",2)
	var bottom := panel(hud,Rect2(24,-66,446,42),NIGHT,16,0,1)
	objective = label(bottom,"",Rect2(16,0,424,42),15,MILK)
	var keys := panel(hud,Rect2(-333,-66,309,42),NIGHT,16,1,1)
	label(keys,"TAB    Планшет     /     ESC    Пауза",Rect2(0,0,309,42),15,MILK,true,1)
	prompt = panel(hud,Rect2(-333,-198,666,70),NIGHT,17,0.5,1.0,6)
	prompt.hide()
	hint = label(prompt,"",Rect2(0,0,666,70),17,MILK,true,1)
	var hand := panel(hud,Rect2(-329,-151,299,58),NIGHT,16,1,1)
	bag = label(hand,"",Rect2(0,0,299,58),16,AQUA,true,1)
	till = panel(hud,Rect2(-308,109,284,85),NIGHT,13,1)
	receipt = label(till,"",Rect2(16,7,252,31),17,MILK,true)
	queue_warning = label(till,"",Rect2(16,40,252,33),16,MILK,true)
	dot = panel(hud,Rect2(-3,-3,6,6),MILK,5,0.5,0.5,4)

func context(value:String,focus:bool):
	prompt.visible = value!=""
	hint.text = value
	dot.modulate = Color(AQUA if focus else MILK)

func time_text() -> String:
	var minutes := int(model.s.minutes)
	return "День %d    ·    %02d:%02d" % [model.s.day,minutes/60,minutes%60]

func status() -> String:
	if model.s.relax and model.s.phase=="prep": return "Сортировка"
	return {"prep":"Подготовка","open":"Открыто","closing":"Закрытие","report":"Итоги"}[model.s.phase]

func update_hud():
	var s:Dictionary = model.s
	var stats:Dictionary = model.metrics()
	money.text = "%d ₽" % s.cash
	state.text = status()
	clock.text = time_text()
	shelf_meter.size.x = 1.32*stats.fill
	order_meter.size.x = 1.32*stats.order
	fill.text = "Полки  %d%%           Порядок  %d%%" % [stats.fill,stats.order]
	order.text = "Не на месте  %d     ·     На полу  %d" % [stats.wrong,stats.loose]
	var h:Dictionary = model.hand()
	bag.get_parent().visible = not h.is_empty()
	if h:
		bag.text = ("Коробка  ×%d" % h.items.size() if h.box else "В руках")+"\n"+model.goods[h.items[0]].title
	var g:Dictionary = model.front()
	_update_queue()
	if s.relax:
		objective.text = "Свободная сортировка   ·   Бесплатные поставки"
	elif s.phase=="prep":
		objective.text = "Закажите товар или откройте магазин через TAB"
	elif g:
		objective.text = "Обслужите покупателя на кассе справа от входа"
	else:
		objective.text = "В магазине  %d    ·    В очереди  %d    ·    Продано  %d" % [s.guests.size(),s.queue.size(),s.stats.sold]

func _update_queue():
	var count:int = model.s.queue.size()
	till.visible = count>0
	if count==0: return
	var g:Dictionary = model.front()
	receipt.text = "Очередь: %d%s" % [count, "   ·   %d ₽" % model.cart_total(g) if g else ""]
	var seconds := ceili(model.queue_remaining())
	var urgent := seconds<=int(Store.QUEUE_WARNING)
	queue_warning.text = "Кто-то уйдёт через %d с" % seconds if urgent else ("Можно обслужить" if g else "Покупатели подходят")
	queue_warning.modulate = Color(SUN if urgent else "cad8d5")

func show_notice(value:String):
	toast_text.text = value
	toast.show()
	ttl = 3.2

func _process(dt:float):
	if ttl>0:
		ttl -= dt
		toast.modulate.a = clampf(ttl*3.0,0,1)
		if ttl<=0: toast.hide()
	if model!=null and screen=="play":
		clock.text = time_text()
		_update_queue()

func display(next:String):
	if next=="settings" and next!=screen: last_screen = screen
	screen = next
	toast.position.y = 121 if next=="play" else 4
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
		"tablet": _tablet()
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
	var saved := FileAccess.file_exists(Store.FILE)
	var first := "Продолжить" if saved else "Новая игра"
	var second := "Новая игра" if saved else "Продолжить"
	btn(p,first,Rect2(0,327,353,58),_cmd.bind("continue" if saved else "new",false),SUN,INK,21)
	btn(p,second,Rect2(0,395,353,54),_cmd.bind("new" if saved else "continue",false),"35444e",MILK,19).disabled = not saved
	btn(p,"Свободная сортировка",Rect2(0,459,353,54),_cmd.bind("new",true),"35444e",MILK,19)
	btn(p,"Настройки",Rect2(0,533,195,48),_cmd.bind("ui","settings"),"26343f",MILK,17)
	btn(p,"Выход",Rect2(204,533,149,48),_cmd.bind("quit"),"26343f",MILK,17)
	label(p,"ВЕРСИЯ    0.2     /     WINDOWS   x64",Rect2(0,602,393,31),13,"a3b2bb")


func _center(w:float,h:float) -> Panel:
	return panel(modal,Rect2(-w/2,-h/2,w,h),PAPER,27,0.5,0.5,16)

func _pause():
	var p := _center(476,499)
	label(p,"Пауза",Rect2(42,25,400,58),35,INK,true)
	label(p,time_text(),Rect2(43,83,400,28),18,DIM)
	for row in [["Вернуться","ui","play"],["Сохранить игру","save",null],["Настройки","ui","settings"],["В главное меню","ui","menu"],["Выйти из игры","quit",null]]:
		var y := 134+68*int((p.get_child_count()-2))
		btn(p,row[0],Rect2(40,y,396,54),_cmd.bind(row[1],row[2]),AQUA if y==134 else LINE)

func _settings():
	var p := _center(585,532)
	panel(p,Rect2(0,0,585,97),INK,7)
	label(p,"Настройки",Rect2(40,18,505,62),30,MILK,true)
	var fields := [["Громкость","volume",0,100],["Чувствительность мыши","sense",1,100],["Графика","quality",0,2]]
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
	btn(p,"Готово",Rect2(44,439,494,57),_cmd.bind("ui",last_screen),AQUA)

func _tab(index:int):
	page = index
	display("tablet")

func _filter(index:int):
	group = index
	display("tablet")

func _tablet():
	var p := _center(1150,734)
	panel(p,Rect2(0,0,1150,97),INK,6)
	_logo(p,30,22,58)
	label(p,"Управление магазином",Rect2(104,9,429,51),26,MILK,true)
	label(p,time_text()+"    /    "+status(),Rect2(105,54,440,23),15,"bbc8cf")
	label(p,"%d ₽" % model.s.cash,Rect2(509,21,271,61),27,MILK,true,2)
	var prep:bool = model.s.phase=="prep" and not model.s.relax
	var closing:bool = model.s.phase=="closing"
	var caption := "Открыть магазин" if prep else ("Обслужите очередь" if closing else "Завершить день")
	btn(p,caption,Rect2(808,26,235,52),_cmd.bind("open" if prep else "close"),AQUA if prep else SUN,INK,18).disabled = closing
	btn(p,"×",Rect2(1055,26,61,52),_cmd.bind("ui","play"),"35424d",MILK,30)
	for i in 4:
		btn(p,["Закупки","Цены","Развитие","Статистика"][i],Rect2(28+i*275,112,268,46),_tab.bind(i),SEA if page==i else LINE,MILK if page==i else DIM)
	if page<2:
		_catalog(p)
	elif page==2:
		_upgrades(p)
	else:
		_stats(p)

func _catalog(p:Control):
	for i in 5:
		var title:String = C.GROUPS[i]
		if i not in model.s.groups: title += "  ⁺"
		btn(p,title,Rect2(30+i*219,171,211,44),_filter.bind(i),PAPER,INK if group==i else DIM,17)
		if i==group: panel(p,Rect2(56+i*219,215,161,3),SEA,1)
	if group not in model.s.groups:
		label(p,"Категория закрыта",Rect2(31,319,1088,69),33,INK,true,1)
		btn(p,"Перейти к развитию",Rect2(386,426,376,58),_tab.bind(2),AQUA)
		return
	var n := 0
	for sku in model.goods:
		var item:Dictionary = model.goods[sku]
		if item.group!=group: continue
		var cell := panel(p,Rect2(31+n%2*549,233+floori(n/2.0)*122,539,112),MILK,17)
		var img := TextureRect.new()
		img.texture = preload("res://src/products.gd").icon(model.goods.keys().find(sku))
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		attach(cell,img,Rect2(16,16,60,80))
		label(cell,item.title,Rect2(92,15,268,38),18,INK,true)
		label(cell,"Закупка  %d ₽    /    Цена  %d ₽" % [item.cost,model.s.prices[sku]],Rect2(93,49,274,42),15,DIM)
		if page==0:
			btn(cell,"Взять  6 шт." if model.s.relax else "6 шт.  ·  %d ₽" % (6*item.cost),Rect2(371,32,151,49),_cmd.bind("order",sku),LINE,INK,17)
		else:
			var price:int = model.s.prices[sku]
			btn(cell,"−",Rect2(344,31,48,50),_cmd.bind("price",sku,price-1),LINE,INK,24).disabled = price<=1
			label(cell,str(price),Rect2(395,30,69,51),21,SEA,true,1)
			btn(cell,"+",Rect2(468,31,48,50),_cmd.bind("price",sku,price+1),LINE,INK,24).disabled = price>=item.price*3
		n += 1
	if page==0:
		label(p,"Сегодня: "+model.shift_forecast()+".",Rect2(35,618,648,30),18,SEA,true)
		label(p,"Заказы сразу привозят на склад у дальней стены.",Rect2(35,650,648,30),16,DIM)
		btn(p,"Микс   /   8 случайных" if model.s.relax else "Микс   /   8 случайных   ·   %d ₽" % Store.MIX_PRICE,Rect2(710,626,401,57),_cmd.bind("order","mix"),SUN)
	else:
		label(p,"Цена выше бюджета покупателя приводит к отказу. Цена в корзине не меняется.",Rect2(35,623,1076,62),18,DIM)

func _upgrades(p:Control):
	for i in 4:
		var id := i+2
		var cell := panel(p,Rect2(32,185+i*126,1086,112),MILK)
		var done:bool = id in model.s.groups if i<3 else model.s.racks.size()>=12
		var title:String = C.GROUPS[id] if i<3 else "Дополнительный стеллаж"
		var subtitle := "Открывает 6 новых товаров" if i<3 else "24 места у дальней стены   ·   %d из 2" % (model.s.racks.size()-10)
		panel(cell,Rect2(16,17,11,78),SEA if i<3 else SUN,5)
		label(cell,title,Rect2(49,17,695,40),23,INK,true)
		label(cell,subtitle,Rect2(49,59,698,36),17,DIM)
		var price:int = C.UNLOCK[id] if i<3 else Store.RACK_PRICE
		btn(cell,"Доступно" if done else ("Установить" if model.s.relax else "Купить   ·   %d ₽" % price),Rect2(818,28,239,57),_cmd.bind("unlock" if i<3 else "rack",id),AQUA).disabled = done

func _summary(p:Control,y:int,w:int):
	var s:Dictionary = model.s.stats
	var rows := [["Обслужено покупателей",s.visits],["Продано товаров",s.sold],
		["Выручка","%d ₽" % s.revenue],["Закупки","%d ₽" % (-s.purchases)],["Развитие","%d ₽" % (-s.investment)],
		["Изменение баланса","%+d ₽" % (s.revenue-s.purchases-s.investment)],
		["Валовая прибыль*","%+d ₽" % (s.revenue-s.cost)]]
	for i in rows.size():
		var line := panel(p,Rect2(34,y+51*i,w-68,46),(MILK if i%2==0 else PAPER) if i!=6 else "cfe4dc",3)
		label(line,rows[i][0],Rect2(19,0,w-104,46),18,INK,i>=5)
		label(line,str(rows[i][1]),Rect2(19,0,w-104,46),19,INK,true,2)
	label(p,"* Выручка минус каталожная себестоимость проданных товаров.",Rect2(36,y+363,w-70,33),15,DIM)

func _demand_panel(p:Control,y:int,w:int):
	var d:Dictionary = model.demand_summary()
	var box := panel(p,Rect2(35,y,w-70,94),LINE,5)
	label(box,"Не купили: нет товара на полке — %d   ·   выше бюджета — %d" % [d.stock,d.price],Rect2(14,3,w-98,30),16,INK,true)
	var advice := "Прогноз: "+String(model.shift_forecast())+"."
	if d.stock>0 and d.stock>=d.price:
		advice = "Чаще не хватало: "+str(model.goods[d.top_stock].title)+"."
	elif d.price>0:
		advice = "Чаще отказывались из-за цены: "+str(model.goods[d.top_price].title)+"."
	label(box,advice,Rect2(14,32,w-98,27),15,SEA)
	var stats:Dictionary = model.s.stats
	label(box,"Ушли из очереди: %d   ·   На сумму %d ₽" % [stats.get("walkouts",0),stats.get("abandoned_value",0)],Rect2(14,60,w-98,26),16,INK,true)

func _stats(p:Control):
	_summary(p,180,1150)
	_demand_panel(p,578,1150)
	var info:Dictionary = model.metrics()
	var s:Dictionary = model.s
	var prev := "Первый день" if s.history.is_empty() else "Вчера  %d ₽" % s.history.back().revenue
	label(p,"На полках   %d / %d      ·      На полу   %d      ·      В очереди   %d      ·      %s" % [info.count,s.racks.size()*24,info.loose,s.queue.size(),prev],Rect2(37,676,1078,34),20,SEA,true)

func _report():
	var p := _center(722,698)
	panel(p,Rect2(0,0,722,83),INK,7)
	label(p,"Итоги дня  %d" % model.s.day,Rect2(36,11,413,62),29,MILK,true)
	label(p,"%d ₽" % model.s.cash,Rect2(398,11,286,62),27,SUN,true,2)
	_summary(p,95,722)
	_demand_panel(p,502,722)
	btn(p,"Следующий день   →",Rect2(35,611,650,60),_cmd.bind("next"),AQUA,INK,21)
