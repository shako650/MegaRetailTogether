extends Control
const Housing = preload("res://src/tablet_case.gd")
const District = preload("res://src/district.gd")
const Business = preload("res://src/business.gd")
const Store = preload("res://src/store.gd")
const Copy = preload("res://src/hud_copy.gd")
const Catalog = preload("res://src/catalog.gd")
const Products = preload("res://src/products.gd")
const FONT = preload("res://art/type/OpenSans-Semibold.ttf")
const BOLD = preload("res://art/type/OpenSans-Bold.ttf")
const HOME = -1
enum {WEB, PRICES, BUILD, REPORT, MAIL, BANK, CARE, PAPER}
const ORDER = [WEB,MAIL,BANK,PRICES,CARE,BUILD,REPORT,PAPER]
const NAMES = ["Браузер","Цены","Развитие","Отчёты","Почта","Банк","Порядок","Обои"]
const ICONS = [preload("res://art/tablet/web.svg"),preload("res://art/tablet/price.svg"),
	preload("res://art/tablet/build.svg"),preload("res://art/tablet/reports.svg"),
	preload("res://art/tablet/mail.svg"),preload("res://art/tablet/bank.svg"),
	preload("res://art/tablet/care.svg"),preload("res://art/tablet/paper.svg")]
const WALLS = [preload("res://art/tablet/land0.svg"),preload("res://art/tablet/land1.svg"),preload("res://art/tablet/land2.svg")]
const INK = "192f32"
const MUTED = "516666"
const ACCENT = "18635c"
const JAM = "822f3d"
const SOFT = "e8efec"
const LINE = "dbe4e1"
const PAPER_BG = "f8f9f6"
const WHITE = "ffffff"
const MAIL_KEYS = ["offer","stock","shift","welcome"]

var host
var model
var screen := Panel.new()
var build_section := 0
var page := HOME
var group := 0
var offset := 0
var cart := false
var delivery := {}
var mail := -1
var history_index := 0
var counts:Dictionary
var quote:Dictionary
var bills := false
var trends := false
var local_page := false
var layout_site := -1
var stocking := false
var replenishment := false
var highlighted_sku := ""
var slide:Tween
var layer := Control.new()
var desk := Control.new()
var styles := {}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(desk)
	desk.set_anchors_preset(Control.PRESET_CENTER)
	desk.size = Vector2(1240,772)
	desk.position = (size-desk.size)/2
	desk.pivot_offset = desk.size/2
	var shade := Panel.new()
	desk.add_child(shade)
	shade.position = Vector2(19,23)
	shade.size = Vector2(1202,740)
	shade.add_theme_stylebox_override("panel",_style("000000cf",29,22))
	desk.add_child(Housing.new())
	desk.add_child(screen)
	screen.position = Vector2(44,42)
	screen.size = Vector2(1152,688)
	screen.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	screen.add_theme_stylebox_override("panel",_style(WHITE,13))
	hide()

func reset():
	delivery.clear()
	local_page = false
	layout_site = -1
	page = HOME
	group = 0
	cart = false
	mail = -1
	offset = 0
	history_index = 0

func open(ui,arrive:bool):
	host = ui
	model = host.model
	show()
	if arrive:
		reset()
		if slide: slide.kill()
		layer.position.y = 460
		desk.rotation = -0.048
		desk.scale = Vector2.ONE*0.87
		slide = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		slide.tween_property(layer,"position:y",0.0,0.245)
		slide.tween_property(desk,"rotation",0.0,0.24)
		slide.tween_property(desk,"scale",Vector2.ONE,0.245)
	refresh()

func _style(bg:String,r:int,shadow:=0) -> StyleBoxFlat:
	var id := [bg,r,shadow]
	if not styles.has(id):
		var style := StyleBoxFlat.new()
		style.bg_color = Color(bg)
		style.set_corner_radius_all(r)
		style.shadow_color = Color("06141c50")
		style.shadow_size = shadow
		style.shadow_offset = Vector2(0,shadow/3.0)
		styles[id] = style
	return styles[id]

func _place(n:Control,x:float,y:float,w:float,h:float):
	screen.add_child(n)
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _box(x:float,y:float,w:float,h:float,bg:String,r:=0,sh:=0):
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",_style(bg,r,sh))
	_place(p,x,y,w,h)

func _t(text:String,x:float,y:float,w:float,h:float,px:=18,ink:=INK,bold:=false,align:=0) -> Label:
	var n := Label.new()
	n.text = text
	n.add_theme_font_override("font",BOLD if bold else FONT)
	n.add_theme_font_size_override("font_size",px)
	n.add_theme_color_override("font_color",Color(ink))
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment = align
	n.clip_text = true
	_place(n,x,y,w,h)
	return n

func _b(text:String,x:float,y:float,w:float,h:float,callback:Callable,bg:=SOFT,ink:=INK,px:=17,id:="") -> Button:
	var n := Button.new()
	if id: n.name = id
	n.text = text
	n.focus_mode = Control.FOCUS_NONE
	n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	n.add_theme_font_override("font",FONT)
	n.add_theme_font_size_override("font_size",px)
	var base := Color(bg)
	var hover := base.lightened(0.13) if base.get_luminance()<0.45 else base.darkened(0.08)
	if base.a==0: hover = Color("5672732e")
	for key in ["normal","hover","pressed","disabled"]:
		var col:Color = {"normal":base,"hover":hover,"pressed":hover.darkened(0.12),"disabled":Color("e4e9e7")}[key]
		n.add_theme_stylebox_override(key,_style(col.to_html(),9))
		n.add_theme_color_override("font_"+key+"_color",Color("748080" if key=="disabled" else ink))
	n.add_theme_color_override("font_color",Color(ink))
	n.pressed.connect(callback)
	_place(n,x,y,w,h)
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	return n

func _icon(tex:Texture2D,x:float,y:float,w:float,h:float):
	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(icon,x,y,w,h)

func _money(n:int) -> String:
	return Copy.rubles(n)

func _signed(n:int) -> String:
	return ("+" if n>0 else "")+_money(n)

func go(index:int):
	trends = false
	bills = false
	local_page = false
	layout_site = -1
	replenishment = false
	highlighted_sku = ""
	page = index
	if page==BUILD: build_section = 0
	offset = 0
	cart = false
	history_index = 0
	if page==CARE: stocking = false
	if page==MAIL:
		mail = -1
		for i in MAIL_KEYS.size():
			if MAIL_KEYS[i] not in model.s.read:
				_letter(i)
				return
		mail = 0
	refresh()

func back():
	if page==HOME: host._cmd("ui","play")
	elif page==BANK and bills: _toggle_bills()
	elif local_page and trends: _trends(false)
	elif local_page: go(HOME)
	elif page==BUILD and build_section==3: _section(0)
	elif cart: _cart(false)
	elif page==REPORT and replenishment: _show_replenishment(false)
	else: go(HOME)

func _move(index:int):
	offset = index
	refresh()

func _pages(total:int,limit:int,x:=865,y:=577):
	if total<=limit: return
	_b("‹",x,y,46,40,_move.bind(offset-1),SOFT,INK,26).disabled = offset==0
	_t("%d / %d" % [offset+1,ceili(float(total)/limit)],x+49,y,80,40,16,MUTED,false,1)
	_b("›",x+132,y,46,40,_move.bind(offset+1),SOFT,INK,26).disabled = (offset+1)*limit>=total

func refresh():
	for n in screen.get_children():
		screen.remove_child(n)
		n.queue_free()
	counts = model.inventory_counts()
	quote = model.quote(model.s.basket)
	if page==HOME:
		_home()
	else:
		_box(0,0,1152,688,PAPER_BG)
		_bar()
		match page:
			WEB: _warehouse()
			PRICES: _price()
			BUILD: _build()
			REPORT:
				if local_page: _district()
				else: _report()
			MAIL: _mail()
			BANK: _bank()
			CARE: _care()
			PAPER: _paper()
	_navigation()

func _bar():
	_box(0,0,1152,76,WHITE)
	_box(0,75,1152,1,LINE)
	_icon(ICONS[page],26,17,42,42)
	_t("Район" if local_page else NAMES[page],82,8,212,59,25,INK,true)
	_t("День %d     ·     %s     ·     %s" % [model.s.day,Copy.clock(int(model.s.minutes)),Copy.phase(model.s)],320,10,496,56,17,MUTED,false,1)
	_t(_money(model.s.cash),851,7,271,60,24,INK,true,2)

func _navigation():
	var dark := page==HOME
	var fg := "fcfaf2" if dark else MUTED
	if not dark:
		_box(0,636,1152,52,WHITE)
		_box(0,636,1152,1,LINE)
		_b("‹   Назад",21,643,121,37,back,"00000000",fg,17,"Back")
		_b("Домой",497,643,158,37,go.bind(HOME),"00000000",INK,17,"Home")
	else:
		_box(508,664,136,5,"ffffffa8",3)
	_b("Закрыть" if host.mobile else "Убрать    Tab",973,642,160,40,host._cmd.bind("ui","play"),"00000000",fg,16,"Close")

func _end_button():
	var prep:bool = model.s.phase=="prep" and not model.s.relax
	var closing:bool = model.s.phase=="closing"
	var caption := "Касса работает" if closing else ("Открыть магазин" if prep else "Завершить день")
	_b(caption,886,83,222,51,host._cmd.bind("open" if prep else "close"),ACCENT if prep else JAM,WHITE,19,"Shift").disabled = closing

func _home():
	_icon(WALLS[host.preferences.wall],0,0,1152,688)
	_t(Copy.clock(int(model.s.minutes)),45,30,360,107,79,INK,true)
	_t("День %d   ·   %s" % [model.s.day,Copy.phase(model.s)],51,139,560,35,22,INK)
	_t(_money(model.s.cash),777,19,329,56,32,INK,true,2)
	_end_button()
	if not model.s.relax:
		var due := 0
		for row in Store.Fresh.list_stock(model.s).values(): due += row.due
		var text := "Район   ·   "+District.weekday(model.s.day)+"   ·   "+("Дождь" if District.rainy(model.s.day) else "Ясно")
		if due>0: text += "   ·   До вечера %d шт." % due
		_b(text+"      ›",46,337,550 if due else 355,49,_open_district,"fbfbf6ee",JAM if due else INK,17,"District")
	_tutorial_card()
	var yesterday:Dictionary = model.s.history.back() if model.s.history else {}
	if model.s.phase=="prep" and (yesterday.get("demand",{}).get("stock",{}) or yesterday.get("sales",{})):
		_b("Пополнить полки",886,143,222,45,_morning_replenishment,WHITE,INK,17,"MorningStock")
	for i in ORDER.size():
		var id:int = ORDER[i]
		var mid := 100+136*i
		_b("",mid-64,486,128,139,go.bind(id),"00000000",WHITE,16,"App%d" % id)
		_box(mid-38,501,76,76,"12242e85",19,6)
		_icon(ICONS[id],mid-39,499,78,78)
		var label := _t(NAMES[id],mid-67,584,134,41,18,WHITE,false,1)
		label.add_theme_color_override("font_shadow_color",Color("020e17cb"))
		label.add_theme_constant_override("shadow_offset_y",2)
		var badge := 0
		match id:
			MAIL: badge = MAIL_KEYS.size()-model.s.read.size()
			CARE: badge = model.care_tasks().size()
			WEB: badge = quote.boxes
		if badge>0:
			_box(mid+21,490,30,29,"c74738",14,3)
			_t(str(badge) if badge<100 else "99+",mid+20,489,32,29,14,WHITE,true,1)

func _tutorial_card():
	var title := ""
	var caption := ""
	var callback:Callable
	match model.tutorial_step():
		"order":
			title = "Закажите коробку хлопьев"
			caption = "К поставщику   ·   "+_money(model.box_cost(Store.TUTORIAL_SKU))
			callback = _open_product.bind(WEB,Store.TUTORIAL_SKU)
		"pickup":
			title = "Заберите коробку со склада"
			caption = "Порядок → Выкладка"
			callback = _tutorial_stock
		"shelf":
			title = "Поставьте хлопья на полку"
			caption = "Показать полку"
			callback = host._cmd.bind("locate",{"type":"fill","sku":Store.TUTORIAL_SKU,"tutorial":true})
		_:
			return
	_box(47,207,396,111,"f7f8f6f7",10)
	_t(title,65,215,356,38,19,INK,true)
	_b(caption,65,263,356,40,callback,ACCENT,WHITE,17,"TutorialAction")

func _tutorial_stock():
	go(CARE)
	_stocking(true)

func _category(id:int):
	highlighted_sku = ""
	group = id
	_move(0)

func _cart(yes:bool):
	cart = yes
	_move(0)

func _categories():
	_t("ОТДЕЛЫ",32,164,258,37,14,MUTED,true)
	for i in Catalog.GROUPS.size():
		var active := group==i
		_b(Catalog.GROUPS[i],29,195+30*i,234,30,_category.bind(i),ACCENT if active else "00000000",WHITE if active else INK,16,"Group%d" % i)
	if group not in model.s.groups:
		_t("Отдел ещё закрыт",315,280,755,54,30,INK,true,1)
		_t("Установите холодильник у входа, чтобы заказать холодные напитки." if group==5 else "Лицензия откроет шесть новых товаров.",315,342,755,45,19,MUTED,false,1)
		_b("К оборудованию" if group==5 else "Выбрать лицензию",561,411,265,50,_section.bind(1 if group==5 else (4 if group>=6 else 0)),ACCENT,WHITE)
		return false
	return true

func _items() -> Array:
	var result := []
	for sku in model.goods:
		if model.goods[sku].group==group: result.append(sku)
	return result

func _product(sku:String,y:float,height:int):
	if sku==highlighted_sku: _box(294,y+1,818,height-2,"e1ede6",7)
	_icon(Products.icon(model.goods.keys().find(sku)),301,y+(height-44)/2,33,44)
	_t(model.goods[sku].title,348,y,246,height,18,INK,true)

func _quantity(sku:String,x:float,y:float):
	var n:int = model.s.basket.get(sku,0)
	if n==0:
		_b("В корзину",x,y,150,42,host._cmd.bind("basket",sku,1),SOFT,ACCENT,17,"Add_"+sku).disabled = quote.boxes>=Store.DOCKS
	else:
		_b("−",x,y,44,42,_qty.bind(sku,n-1),SOFT,INK,23,"Less_"+sku)
		_t(str(n),x+45,y,60,42,20,INK,true,1)
		_b("+",x+106,y,44,42,_qty.bind(sku,n+1),SOFT,INK,22,"More_"+sku).disabled = quote.boxes>=Store.DOCKS

func _qty(sku:String,n:int):
	if cart and n==0 and (model.s.basket.size()-1)<=offset*6: offset = maxi(0,offset-1)
	host._cmd("basket",sku,n)

func _warehouse():
	_box(27,91,1098,53,"e5eeef",12)
	var provider:int = model.s.business.get("supplier",0)
	_t(Store.Market.SUPPLIERS[provider],48,91,234,53,21,INK,true)
	if not cart and not model.s.relax:
		var lock:bool = model.s.phase!="prep" or model.s.stats.purchases>0
		_b("До завтра" if lock else "Сменить поставщика",290,95,243,45,host._cmd.bind("supplier",(provider+1)%3),WHITE,ACCENT,17,"Supplier").disabled = lock
	if not cart:
		_b("Собрать по остаткам",551,95,267,45,_suggest,WHITE,ACCENT,17,"Suggest")
	else:
		_t("Проверьте заказ перед оплатой",300,99,500,35,16,MUTED)
	_b("Каталог" if cart else "Корзина   %d   ·   %s" % [quote.boxes,_money(quote.total)],839,95,281,45,_cart.bind(not cart),ACCENT,WHITE,17,"Cart")
	if cart:
		_checkout()
		return
	if _categories():
		_t("Товар",300,162,200,40,16,MUTED)
		_t("Полка / запас",587,162,132,40,16,MUTED,false,1)
		_t("В коробке",722,162,98,40,16,MUTED,false,1)
		_t("Цена",829,162,104,40,16,MUTED,false,2)
		var i := 0
		var items := _items()
		for sku in items:
			var height := 55 if items.size()>6 else 64
			var y := 202+height*i
			_box(294,y,818,1,LINE)
			_product(sku,y,height)
			_t("%d  /  %d" % [counts[sku].shelf,counts[sku].reserve],588,y,130,height,18,INK,false,1)
			var units := Catalog.pack_size(sku)
			_t("%d шт." % units,722,y,98,height,18,INK,false,1)
			var change:int = (model.supply_price(sku)-model.goods[sku].cost)*units
			var diff:bool = change!=0 and not model.s.relax
			if diff:
				_t(_signed(change),824,y+height/2,109,23,14,ACCENT if change<0 else JAM,true,2)
			_t(_money(model.box_cost(sku)),824,y,109,height-19 if diff else height,19,INK,true,2)
			_quantity(sku,961,y+(height-42)/2)
			i += 1
		if delivery and model.task_active(delivery):
			_t("Доставлено на склад   ·   %d кор.   ·   %d шт." % [delivery.boxes,delivery.units],298,588,515,41,17,ACCENT,true)
			_b("Найти на складе   ·   "+delivery.dock,815,588,295,41,host._cmd.bind("locate",delivery),ACCENT,WHITE,17,"FindDelivery")
		else:
			_t("В свободной сортировке все поставки бесплатны." if model.s.relax else Store.Market.TERMS[provider]+" за шт.   ·   От трёх одинаковых коробок ещё −1 ₽ за шт.",296,587,820,40,16,MUTED)
	_box(28,543,235,74,SOFT,12)
	_t("Разгрузка",39,547,212,29,16,MUTED,false,1)
	_t("Свободно %d из %d" % [model.free_docks().size(),Store.DOCKS],39,576,212,34,18,INK,true,1)

func _checkout():
	_t("Заказ на склад",34,158,590,54,26,INK,true)
	if not quote.boxes:
		_t("Корзина пуста",46,297,1060,61,29,INK,true,1)
		_b("За покупками",464,386,224,51,_cart.bind(false),ACCENT,WHITE)
		return
	var keys:Array = model.s.basket.keys()
	for i in range(offset*6,mini(keys.size(),offset*6+6)):
		var sku:String = keys[i]
		var y := 226+(i%6)*56
		_box(33,y,689,1,LINE)
		var qty:int = model.s.basket[sku]
		_t(model.goods[sku].title,37,y,250,56,18,INK,true)
		_t("%d шт." % (Catalog.pack_size(sku)*qty),292,y,86,56,17,MUTED)
		_quantity(sku,393,y+7)
		_t(_money(model.order_line_total(sku,qty)),555,y,155,56,19,INK,true,2)
	_pages(keys.size(),6,267,576)
	_b("Очистить",31,574,140,41,host._cmd.bind("clear_basket"),"00000000",JAM)
	_box(752,182,367,396,WHITE,15)
	var free:int = model.free_docks().size()
	var left:int = model.s.cash-quote.total
	_t("Доставка сразу",776,199,314,50,23,INK,true)
	_t("Коробок в заказе     %d" % quote.boxes,778,255,318,37,18)
	_t("Свободных мест     %d" % free,778,293,318,37,18)
	_box(777,347,314,1,LINE)
	_t("Итого",777,358,125,49,21,INK,true)
	_t(_money(quote.total),906,358,184,49,23,INK,true,2)
	var savings := 0
	for sku in keys:
		var qty:int = model.s.basket[sku]
		savings += qty*model.box_cost(sku)-model.order_line_total(sku,qty)
	if not model.s.relax:
		var offer := "От 3 коробок одного товара — скидка" if savings==0 else "Скидка за объём   "+_money(savings)
		_t(offer,777,447,324,31,15,ACCENT)
	var detail := "Останется "+_money(left)
	if left<0: detail = "Не хватает "+_money(-left)
	if free<quote.boxes: detail = "На разгрузке мало места"
	var valid:bool = left>=0 and free>=quote.boxes
	_t(detail,777,411,318,43,17,MUTED if valid else JAM)
	_b("Оформить заказ",777,486,315,57,_buy,ACCENT,WHITE,19,"Checkout").disabled = not valid

func _buy():
	var first:int = model.s.next
	var boxes:int = quote.boxes
	host._cmd("checkout")
	if model.s.basket or not model.s.floor.has(first): return
	var obj:Dictionary = model.s.floor[first]
	var units := 0
	for id in range(first,first+boxes): units += model.s.floor[id].items.size()
	delivery = {"type":"box","id":first,"sku":obj.items[0],"point":obj.pos+Vector3.UP*0.52,
		"dock":Store.Layout.dock_name(obj.pos),"boxes":boxes,"units":units}
	_cart(false)

func _price():
	_t("Розничные цены",32,87,440,64,28,INK,true)
	_t("Цена «У дома» указана рядом с закупочной. Акции действуют до закрытия.",392,88,720,64,17,MUTED,false,2)
	if not _categories(): return
	for col in [["Товар",295,173],["Закупка / сосед",549,150],["Обычная цена",712,173],["Маржа",904,80],["Акции",985,128]]:
		_t(col[0],col[1],162,col[2],40,16,MUTED,false,0 if col[1]==295 else 1)
	var i := 0
	var items := _items()
	for sku in items:
		var height := 55 if items.size()>6 else 64
		var y := 202+height*i
		_box(294,y,818,1,LINE)
		_product(sku,y,height)
		var price:int = model.s.prices[sku]
		var cost:int = model.supply_price(sku)
		var sale:int = model.retail(sku)
		var rival := Store.Market.rival(model.s.day,sku,model.goods[sku].price)
		_t(_money(cost)+"  /  "+_money(rival),552,y,146,height,17,INK,false,1)
		var pair:bool = model.s.stats.get("pairs",{}).has(sku)
		var margin:int = sale-cost*(2 if pair else 1)
		_b("−",705,y+(height-42)/2,43,42,host._cmd.bind("price",sku,price-1),SOFT,INK,23,"Down_"+sku).disabled = price<=1
		_t(_money(price),749,y,100,height,19,INK,true,1)
		_b("+",850,y+(height-42)/2,43,42,host._cmd.bind("price",sku,price+1),SOFT,INK,22,"Up_"+sku).disabled = price>=model.goods[sku].price*3
		_t(_signed(margin),900,y,86,height,17,ACCENT if margin>0 else JAM,true,1)
		var active:bool = model.s.stats.get("deals",{}).has(sku)
		_b(_money(sale) if active else "−20%",986,y+(height-42)/2,65,42,host._cmd.bind("deal",sku),JAM if active else SOFT,WHITE if active else INK,17,"Deal_"+sku).disabled = price<=1 or model.s.relax or model.s.phase=="closing"
		_b("1+1",1056,y+(height-42)/2,58,42,host._cmd.bind("pair",sku),JAM if pair else SOFT,WHITE if pair else INK,17,"Pair_"+sku).disabled = model.s.relax or model.s.phase=="closing"
		i += 1
	_t("1+1   ·   Вторая упаковка из того же ряда в подарок. Маржа показана за пару.",294,586,820,40,16,MUTED)

func _section(section:int):
	layout_site = -1
	page = BUILD
	build_section = section
	refresh()

func _equipment():
	var up:Dictionary = model.s.upgrades
	var keys := ["cart","bays","promo","cooler"] if build_section==1 else ["door","till","sales","wing" if up.has("sales") else "reserve"]
	for i in 4:
		var key:String = keys[i]
		var item:Array = Store.Equipment.ITEMS[key]
		var y := 164+113*i
		var done := up.has(key)
		var caption := "Установить" if model.s.relax else "Купить   ·   "+_money(item[1])
		var detail:String = item[2]
		var callback:Callable = host._cmd.bind("install",key)
		var locked:bool = done or model.s.phase!="prep"
		if done:
			caption = "Установлено"
		elif Store.Equipment.conflicts(up,key):
			caption = "Площадь занята"
			locked = true
		elif model.s.phase!="prep":
			caption = "До открытия"
		elif key in ["sales","reserve"]:
			detail += " Выбор навсегда."
		if key=="till" and done and not model.s.relax:
			callback = host._cmd.bind("hire")
			detail = "Кассир обслуживает покупателей сам. Оплата при вызове."
			locked = model.s.phase!="open" or model.staffed()
			caption = "После открытия"
			if model.s.minutes<model.s.stats.get("staff_start",0):
				caption = "Смена с "+Copy.clock(model.s.stats.staff_start)
				locked = true
			elif model.staffed(): caption = "На смене до "+Copy.clock(model.s.stats.staff_until)
			elif not locked: caption = "Вызвать   ·   "+_money(model.hire_cost())
		_box(32,y,1088,100,WHITE,11)
		_box(32,y+16,5,68,ACCENT if done else "d6aa59",2)
		_t(item[0],60,y+9,765,39,22,INK,true)
		_t(detail,60,y+48,777,37,17,MUTED)
		_b(caption,854,y+23,241,54,callback,ACCENT,WHITE,18,"Install_"+key).disabled = locked

func _build():
	var sections := ["Лицензии","Оборудование","Зал и касса","План зала","Отделы","Команда","Интерьер"]
	for j in sections.size():
		var selected := j==build_section
		_b(sections[j],29+j*157,97,150,46,_section.bind(j),ACCENT if selected else SOFT,WHITE if selected else INK,16,"Plan" if j==3 else "Section%d" % j)
	if build_section==4:
		_departments()
		return
	if build_section==5:
		_staff()
		return
	if build_section==6:
		_interior()
		return
	if build_section==3:
		_floorplan()
		return
	if build_section>0:
		_equipment()
		return
	for i in 4:
		var y := 164+113*i
		var rack := i==0
		var group_id := i+1
		var done:bool = model.regular_count()>=12 if rack else group_id in model.s.groups
		var value:int = Store.RACK_PRICE if rack else Catalog.UNLOCK[group_id]
		var detail := "Мест на стеллаже — %d. Установлено %d из 2." % [model.capacity(),model.regular_count()-10] if rack else "Лицензия на шесть товаров. Поставки через браузер."
		_box(32,y,1088,100,WHITE,11)
		if rack:
			_icon(ICONS[CARE],55,y+20,60,60)
		else:
			for n in 3: _icon(Products.icon(group_id*6+n),48+21*n,y+21+n*4,35,48)
		_t("Дополнительный стеллаж" if rack else Catalog.GROUPS[group_id],155,y+9,632,39,22,INK,true)
		_t(detail,155,y+48,640,37,17,MUTED)
		if rack and model.s.phase!="prep": done = true
		var caption := ("Установлено" if rack else "Открыто") if done else ("Установить" if model.s.relax else "Купить   ·   "+_money(value))
		if rack and model.s.phase!="prep": caption = "До открытия"
		_b(caption,854,y+23,241,54,host._cmd.bind("rack" if rack else "unlock",group_id),ACCENT,WHITE,18,"Upgrade%d" % i).disabled = done

func _period():
	var s:Dictionary = model.s
	_b("‹",746,101,47,44,_period_go.bind(1),SOFT,INK,25).disabled = history_index>=s.history.size()
	_t(("Сегодня" if history_index==0 else "День %d" % (s.day-history_index)),805,101,252,44,19,INK,true,1)
	_b("›",1070,101,47,44,_period_go.bind(-1),SOFT,INK,25).disabled = history_index==0
	return s.stats if history_index==0 else s.history[-history_index]

func _period_go(dir:int):
	history_index += dir
	_move(0)

func _bank():
	if bills:
		_bills()
		return
	_b("Счета и кредит",409,101,278,44,_toggle_bills,SOFT,ACCENT,17,"Bills")
	var row:Dictionary = _period()
	_t("Расчётный счёт",35,88,593,66,29,INK,true)
	var end:int = row.get("cash",model.s.cash)
	_box(32,169,362,406,"164d4c",16)
	_t("На начало дня",57,190,295,41,17,"d4e4dd")
	_t(_money(end-model.delta(row)),57,225,314,64,32,WHITE,true)
	var parts := [["Продажи",row.revenue],["Закупки",-row.purchases],["Развитие",-row.investment],["Реклама",-row.get("advertising",0)],["Персонал",-row.get("wages",0)],["Прочее",Business.financing(row)]]
	for i in parts.size():
		_t(parts[i][0],57,281+31*i,149,33,18,WHITE)
		_t(_signed(parts[i][1]),180,281+31*i,186,33,18,WHITE,true,2)
	_box(58,476,310,1,"65908b")
	_t("Остаток",57,495,140,48,20,WHITE)
	_t(_money(end),174,495,192,48,23,WHITE,true,2)
	_t("Операции за день",444,166,584,50,21,INK,true)
	var entries:Array = row.get("ledger",[])
	if not entries:
		_t("Детализация недоступна для прежнего сохранения." if row.get("legacy",false) or not row.has("ledger") else "За этот день операций пока нет.",445,235,657,64,18,MUTED)
	for n in range(offset*7,mini(entries.size(),offset*7+7)):
		var entry:Dictionary = entries[-1-n]
		var y := 219+n%7*49
		_box(445,y,668,1,LINE)
		_t(Copy.clock(entry.minute),445,y,81,48,16,MUTED)
		_t(entry.title,530,y,432,48,18,INK)
		_t(_signed(entry.value),961,y,150,48,18,ACCENT if entry.value>0 else INK,true,2)
	_pages(entries.size(),7,938)

func _morning_replenishment():
	go(REPORT)
	_show_replenishment(true)

func _show_replenishment(enabled:bool):
	replenishment = enabled
	if enabled and history_index==0 and model.s.phase=="prep" and model.s.history:
		history_index = 1
	_move(0)

func _open_product(app:int,sku:String):
	page = app
	group = model.goods[sku].group
	highlighted_sku = sku
	cart = false
	_move(0)

func _replenishment(row:Dictionary):
	_t("Пополнение",33,88,380,66,29,INK,true)
	_b("К продажам",428,101,236,44,_show_replenishment.bind(false),SOFT,INK,17,"Sales")
	var missing:Dictionary = row.get("demand",{}).get("stock",{})
	var expensive:Dictionary = row.get("demand",{}).get("price",{})
	var sales:Dictionary = row.get("sales",{})
	var keys: Array = model.goods.keys().filter(func(sku): return missing.has(sku) or expensive.has(sku) or sales.has(sku))
	keys.sort_custom(func(a,b):
		var total_a:int = missing.get(a,0)+expensive.get(a,0)
		var total_b:int = missing.get(b,0)+expensive.get(b,0)
		return a<b if total_a==total_b else total_a>total_b
	)
	if keys.is_empty():
		_t("За этот день нет записанных отказов",34,241,1083,92,25,MUTED,false,1)
		return
	_t("Товар",36,164,258,37,17,MUTED)
	_t("Продано",300,164,84,37,16,MUTED,false,1)
	_t("Не было",389,164,90,37,16,MUTED,false,1)
	_t("Дорого",485,164,90,37,17,MUTED,false,1)
	_t("Полка / запас сейчас",586,164,223,37,17,MUTED,false,1)
	for i in range(offset*6,mini(keys.size(),offset*6+6)):
		var sku:String = keys[i]
		var y := 202+(i%6)*59
		_box(34,y,1084,1,LINE)
		_t(model.goods[sku].title,36,y,262,59,18,INK,true)
		_t(str(sales.get(sku,{}).get("qty",0)),300,y,84,59,18,INK,false,1)
		_t(str(missing.get(sku,0)),389,y,90,59,18,INK,false,1)
		_t(str(expensive.get(sku,0)),485,y,90,59,18,INK,false,1)
		_t("%d  /  %d" % [counts[sku].shelf,counts[sku].reserve],586,y,223,59,18,INK,false,1)
		var sold:int = sales.get(sku,{}).get("qty",0)
		var needs_stock:bool = missing.get(sku,0)>0 or sold>counts[sku].correct
		var task:Dictionary = model.replenishment_task(sku) if needs_stock else {}
		if task:
			var caption := "Найти коробку" if task.type=="box" else ("Показать полку" if task.type=="fill" else "Найти товар")
			if task.type=="box":
				var box:Dictionary = model.s.floor[task.id]
				if box.has("bay"): caption = "Ячейка "+Store.Equipment.address(box.bay)
				elif box.has("cart"): caption = "Найти тележку"
			_b(caption,843,y+8,273,43,host._cmd.bind("locate",task),ACCENT,WHITE,17,"Restock_"+sku)
		else:
			var needs_order:bool = needs_stock and counts[sku].reserve==0 and (counts[sku].shelf==0 or sold>counts[sku].correct)
			if needs_order or expensive.get(sku,0)>0:
				var app := WEB if needs_order else PRICES
				_b("К поставщику" if needs_order else "Проверить цену",843,y+8,273,43,_open_product.bind(app,sku),SOFT,ACCENT,17,"Restock_"+sku)
			else:
				var status := "Есть на полке" if counts[sku].shelf>0 else "Запас уже есть"
				_t(status,843,y,273,59,17,MUTED,false,1)
	_t("Отказы — за выбранный день. Остатки обновляются после каждой выкладки.",36,571,815,43,16,MUTED)
	_pages(keys.size(),6,939,572)

func _report():
	var row:Dictionary = _period()
	if replenishment:
		_replenishment(row)
		return
	_b("Пополнение",428,101,236,44,_show_replenishment.bind(true),SOFT,ACCENT,17,"Replenishment")
	_t("Результаты продаж",33,88,384,66,29,INK,true)
	var sums := [["Выручка",row.revenue],["Себестоимость",row.cost],["Валовая прибыль",row.revenue-row.cost],["Прочие расходы",row.get("advertising",0)+row.get("wages",0)+Business.extra_costs(row)+row.get("waste",0)],["Прибыль за день",model.operating_profit(row)],["Изменение счёта",model.delta(row)]]
	_box(32,167,408,380,WHITE,14)
	for i in sums.size():
		var y := 178+i*59
		var ink := ACCENT if i==4 else INK
		_t(sums[i][0],52,y,219,57,18,ink,i==4)
		_t(_money(sums[i][1]),267,y,150,57,19,ink,true,2)
		if i<5: _box(54,y+57,360,1,LINE)
	_t("Товар",475,165,305,47,17,MUTED)
	_t("Шт.",781,165,79,47,17,MUTED,false,1)
	_t("Выручка",875,165,113,47,17,MUTED,false,2)
	_t("Маржа",992,165,119,47,17,MUTED,false,2)
	var sales:Dictionary = row.get("sales",{})
	var keys := sales.keys()
	keys.sort_custom(func(a,b): return sales[a].qty>sales[b].qty)
	for i in range(offset*6,mini(keys.size(),offset*6+6)):
		var sku:String = keys[i]
		var unit:Dictionary = sales[sku]
		var y := 214+(i%6)*54
		_box(475,y,641,1,LINE)
		_t(model.goods[sku].title,475,y,299,54,18,INK,true)
		_t(str(unit.qty),781,y,79,54,18,INK,false,1)
		_t(_money(unit.revenue),865,y,123,54,18,INK,false,2)
		_t(_signed(unit.revenue-unit.cost),991,y,120,54,18,INK,false,2)
	if not keys: _t("По товарам пока нет данных.",475,235,606,46,19,MUTED)
	_t("Списано на "+_money(row.get("waste",0))+"     ·     Репутация %d / 100" % row.get("rating",model.reputation()),42,546,421,32,16,JAM)
	_t("Покупателей   %d       Продано   %d шт." % [row.visits,row.sold],474,543,450,50,17,MUTED)
	_pages(keys.size(),6,939,551)
	var d:Dictionary = model.demand_summary(row)
	_t("Нет на полке %d шт.   ·   Выше бюджета %d шт.   ·   Ушли из очереди %d чел." % [d.stock,d.price,row.get("walkouts",0)],35,576,830,28,17,MUTED)
	var sku:String = d.top_stock if d.stock>=d.price else d.top_price
	var detail:String = ("Чаще не хватало: " if d.stock>=d.price else "Чаще отказывались из-за цены: ")+model.goods[sku].title if sku!="" else "Оставлено корзин на "+_money(row.get("abandoned_value",0))
	detail += "    ·    Касса 2 — %d чеков    ·    Персонал %s    ·    С торца — %d шт." % [row.get("staff_sales",0),_money(row.get("wages",0)),row.get("promo_sales",0)]
	_t(detail,35,605,1070,27,15,MUTED)

func _stocking(enabled:bool):
	stocking = enabled
	_move(0)

func _care():
	var tasks:Array = model.supplies() if stocking else model.care_tasks()
	if stocking and model.tutorial_step()=="pickup":
		var shipment:Dictionary = model.tutorial_box()
		if shipment:
			for i in tasks.size():
				if tasks[i].id==shipment.id:
					shipment.tutorial = true
					tasks.remove_at(i)
					tasks.push_front(shipment)
					break
	var status:Dictionary = model.metrics()
	_t("Торговый зал",34,88,400,66,29,INK,true)
	if host.locator.item: _b("Снять метку",504,100,202,45,host._cmd.bind("unmark"),"00000000",JAM,17,"Unmark")
	_b("Уборка",742,101,176,45,_stocking.bind(false),SOFT if stocking else ACCENT,INK if stocking else WHITE,18,"Tidy")
	_b("Выкладка",929,101,187,45,_stocking.bind(true),ACCENT if stocking else SOFT,WHITE if stocking else INK,18,"Stock")
	_box(33,164,1086,93,"e1ede6",12)
	var info := [["На полках","%d / %d" % [status.count,model.s.racks.size()*model.capacity()]],["Заполненность","%d %%" % status.fill],["Порядок товаров","%d %%" % status.order],["Товары на полу",str(status.loose)],["Чужая полка",str(status.wrong)]]
	for i in info.size():
		_t(info[i][0],42+i*214,173,210,29,16,MUTED,false,1)
		_t(info[i][1],42+i*214,199,210,47,24,INK,true,1)
	if stocking:
		_supplies(tasks)
		return
	if not tasks:
		_t("В зале порядок",50,323,1052,52,29,ACCENT,true,1)
		_t("Все товары на своих полках, на полу ничего нет.",55,381,1042,41,19,MUTED,false,1)
		_b("Посмотреть остатки",440,468,272,49,go.bind(WEB),ACCENT,WHITE)
	for i in range(offset*4,mini(tasks.size(),offset*4+4)):
		var task:Dictionary = tasks[i]
		var y := 273+i%4*72
		_box(35,y+70,1073,1,LINE)
		var title:String
		var place:String
		match task.type:
			"mud":
				title = "Вымыть пол"
				place = "Следы у входа" if model.s.mop_owner else "Сначала возьмите швабру на складе"
			"cardboard":
				title = "Пустая коробка"
				place = "Склад" if task.point.z < -7.82 else "Торговый зал"
			"wipe":
				title = "Протереть кассу"
				place = "Касса у входа"
			_:
				_icon(Products.icon(model.goods.keys().find(task.sku)),46,y+10,36,49)
				title = model.goods[task.sku].title
				place = "На полу" if task.type=="floor" else "Стеллаж %d, ряд %d снизу" % [task.id+1,1+Store.Layout.row_of(task.slot)]
		_t(title,104,y,290,70,19,INK,true)
		_t(place,425,y,396,70,18,MUTED)
		var need_mop:bool = task.type=="mud" and not model.s.mop_owner
		if need_mop: task = {"type":"mop_stand","point":Store.Layout.MOP_STAND+Vector3.UP}
		_b("Найти швабру" if need_mop else "Показать в зале",873,y+11,222,47,host._cmd.bind("locate",task),ACCENT,WHITE,17,"Find%d" % i)
	if tasks:
		_t("Метка исчезнет, когда задание выполнено.",38,572,705,49,17,MUTED)
		_pages(tasks.size(),4,930)

func _supplies(tasks:Array):
	if not tasks:
		_t("Все коробки разобраны",50,323,1052,52,29,ACCENT,true,1)
		_b("Заказать товары",440,428,272,49,go.bind(WEB),ACCENT,WHITE)
		return
	for i in range(offset*4,mini(tasks.size(),offset*4+4)):
		var task:Dictionary = tasks[i]
		var y := 273+i%4*72
		var held:bool = task.type=="fill"
		var title:String = model.goods[task.sku].title
		_box(35,y+70,1073,1,LINE)
		_icon(Products.icon(model.goods.keys().find(task.sku)),46,y+10,36,49)
		_t(title,104,y,280,70,19,INK,true)
		var place := "В руках" if held else ("На складе" if task.point.z < -7.82 else "В зале")
		if not held:
			var obj:Dictionary = model.s.floor[task.id]
			if obj.has("bay"): place = "Ячейка "+Store.Equipment.address(obj.bay)
			elif obj.has("cart"): place = "На тележке"
			elif Store.Layout.dock_name(obj.pos): place = "Разгрузка "+Store.Layout.dock_name(obj.pos)
		_t(place+"   ·   %d шт." % task.units,386,y,420,70,17,MUTED)
		var b := _b("Показать полку" if held else "Найти коробку",873,y+11,222,47,host._cmd.bind("locate",task),ACCENT,WHITE,17,"Supply%d" % i)
		b.disabled = not held and not model.hand().is_empty()
	_t("Возьмите коробку. Метка укажет место на полке." if host.mobile else "Возьмите коробку. Метка укажет место на полке. Снять метку — X.",38,572,839,49,17,MUTED)
	_pages(tasks.size(),4,930)

func _letter(i:int):
	mail = i
	if MAIL_KEYS[i] in model.s.read: refresh()
	else: host._cmd("read",MAIL_KEYS[i])

func _mail():
	var s:Dictionary = model.s
	var sku:String = model.featured()
	var item:Dictionary = model.goods[sku]
	var margin:int = model.retail(sku)-model.supply_price(sku)
	var titles := ["Товар дня","Поставка на склад","По итогам смены","Первые шаги"]
	var senders := ["Районная газета","Оптовая база","Бухгалтерия","Управляющая"]
	_t("Входящие",32,94,550,60,28,INK,true)
	for i in titles.size():
		var y := 171+i*103
		_b("",30,y,320,94,_letter.bind(i),"dceae6" if mail==i else WHITE,INK,19,"Letter%d" % i)
		if not s.read.has(MAIL_KEYS[i]): _box(42,y+23,9,9,JAM,5)
		_t(senders[i],65,y+10,277,35,18,INK,true)
		_t(titles[i],65,y+47,277,33,16,MUTED)
	_box(375,165,745,437,WHITE,13)
	_t(senders[mail],406,185,550,35,17,ACCENT,true)
	_t(titles[mail],406,228,640,49,27,INK,true)
	var body := ""
	var caption := ""
	var action := Callable()
	match mail:
		0:
			body = "В сегодняшнем номере есть место для рекламы. Товар дня — %s. За %d ₽ выделим его в рубрике «Покупки рядом». Проверьте цену и поставьте товар на свою полку." % [item.title.to_lower(),Store.AD_FEE]
			body += "\n\nНа своей полке — %d шт. " % counts[sku].correct
			body += ("При марже %d ₽ реклама окупится, если продать на %d шт. больше." % [margin,ceili(float(Store.AD_FEE)/margin)]) if margin>0 else "Сейчас товар не приносит прибыли."
			if s.relax: body = "В режиме сортировки объявлений нет. Можно бесплатно заказывать товары и тренироваться с выкладкой."
			elif s.stats.campaign!="": body += "\n\nОбъявление оплачено."
			elif s.phase=="prep":
				caption = "Разместить за "+_money(Store.AD_FEE)
				action = host._cmd.bind("advertise",sku)
			else: body += "\n\nПриём объявлений закончился к открытию."
		1:
			var deliveries := []
			for entry in s.stats.ledger:
				if entry.lines: deliveries.append(entry)
			body = "Доставляем коробки сразу после оформления. На разгрузке сейчас свободно мест — %d." % model.free_docks().size()
			if deliveries:
				var entry:Dictionary = deliveries.back()
				var list := []
				for code in entry.lines: list.append(("Старая поставка" if code=="mix" else model.goods[code].title)+" × "+str(entry.lines[code]))
				body = "Последний заказ на складе. Сумма "+_money(-entry.value)+".\n\n"+"   ·   ".join(list)
			caption = "К поставщику"
			action = go.bind(WEB)
		2:
			if not s.history: body = "Здесь будет сводка за вчера. Пока можно посмотреть результаты сегодняшней смены.\n\nЗатраты на запас видны в банке. При расчёте прибыли учтём проданные и списанные товары."
			else:
				var row:Dictionary = s.history.back()
				body = "Вчера у нас было покупателей — %d. Продано %d шт. на сумму %s.\n\nПрибыль за смену — %s. Изменение счёта — %s." % [row.visits,row.sold,_money(row.revenue),_money(model.operating_profit(row)),_signed(model.delta(row))]
			caption = "Смотреть отчёт"
			action = go.bind(REPORT)
		3:
			body = "Добро пожаловать в «Рябину»!\n\nПоставки оставляют на складе, за дверью справа от вывески. Перед открытием проверьте цены и полки. Если кто-то оставит товар не на месте, загляните в «Порядок». Там можно отметить его прямо в зале."
			caption = "Осмотреть зал"
			action = go.bind(CARE)
	var message := _t(body,406,292,680,223,18,INK)
	message.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if caption: _b(caption,407,529,286,50,action,ACCENT,WHITE,17,"MailAction")

func _paper():
	_t("Обои рабочего стола",34,92,1042,60,29,INK,true)
	for i in 3:
		var x := 38+364*i
		var active:bool = host.preferences.wall==i
		_box(x,214,348,288,WHITE,12,4)
		_icon(WALLS[i],x+10,224,328,196)
		_t(["У реки","Тёплый вечер","Север"][i],x+16,429,178,61,19,INK,true)
		_b("Выбрано" if active else "Применить",x+200,441,133,40,_wallpaper.bind(i),ACCENT if active else SOFT,WHITE if active else INK,16,"Wall%d" % i)

func _wallpaper(index:int):
	host._cmd("setting","wall",index)
	go(HOME)

func _open_district():
	trends = false
	offset = 0
	page = REPORT
	local_page = true
	refresh()

func _district():
	var s:Dictionary = model.s
	if trends:
		_market()
		return
	_t("Сегодня в районе",35,88,397,62,28,INK,true)
	_b("Спрос и прибыль",437,96,274,45,_trends.bind(true),ACCENT,WHITE,17,"Trends")
	_t("Репутация   %d / 100" % model.reputation(),793,94,320,46,20,ACCENT,true,2)
	for i in 2:
		var day:int = s.day+i
		var x := 34+i*548
		_box(x,155,536,98,"e3eeea" if i==0 else "eceae3",12)
		var weather := "дождь" if District.rainy(day) else "ясно"
		_t(District.weekday(day)+"   ·   "+weather,x+20,162,454,40,21,INK,true)
		var trend := roundi(100*District.traffic(day,model.reputation()))
		_t("%s    ·    Поток %d %% от обычного" % [Store.ShiftEconomy.forecast(day),trend],x+20,204,503,34,17,MUTED)
	_t("Постоянные покупатели",38,266,499,53,21,INK,true)
	_t("Срок годности",591,266,499,53,21,INK,true)
	var y := 319
	for key in District.LOCALS:
		var local:Dictionary = District.LOCALS[key]
		var memory:Dictionary = s.get("neighbors",{}).get(key,{})
		_box(38,y,508,1,LINE)
		_t(Copy.clock(local.time)+"    "+local.title,39,y+3,504,31,17,INK,true)
		var titles := []
		for sku in local.list: titles.append(model.goods[sku].title)
		var subtitle := ", ".join(titles)
		if memory.has("sku"):
			subtitle = model.goods[memory.sku].title+(" — дорого" if memory.reason=="price" else " — не было")
			if memory.get("skip",0)>=s.day: subtitle += "   ·   Пропустит день %d" % memory.skip
		_t(subtitle,39,y+33,507,34,15,JAM if memory.has("sku") else MUTED)
		y += 70
	y = 319
	var stock := Store.Fresh.list_stock(s)
	var keys := stock.keys()
	keys.sort_custom(func(a,b): return stock[a].last<stock[b].last)
	_pages(keys.size(),4,938,273)
	for sku in keys.slice(offset*4,offset*4+4):
		var row:Dictionary = stock[sku]
		_box(590,y,523,1,LINE)
		_t(model.goods[sku].title,591,y+3,317,31,18,INK,true)
		var date := "Сегодня истекает срок у %d шт." % row.due if row.due else "Ближайшее списание в конце дня %d" % row.last
		_t(date,591,y+33,344,32,16,JAM if row.due else MUTED)
		var active:bool = s.stats.get("deals",{}).has(sku)
		_b("Снять · "+_money(model.retail(sku)) if active else "Уценить на 20 %",946,y+13,166,43,host._cmd.bind("deal",sku),JAM if active else SOFT,WHITE if active else ACCENT,16,"Mark_"+sku).disabled = s.prices[sku]<=1 or s.phase=="closing"
		y += 70
	if not stock: _t("Скоропортящихся товаров нет.",591,y,510,48,18,MUTED)
	_t("Уценка действует на все партии выбранного товара до закрытия.",591,596,533,33,14,MUTED)

func _choose_site(site:int):
	if layout_site<0 or layout_site==site:
		layout_site = -1 if layout_site==site else site
		refresh()
		return
	var from := layout_site
	layout_site = -1
	host._cmd("relocate",from,site)
	refresh()

func _floorplan():
	var prep:bool = model.s.phase=="prep"
	var hint := "Выберите стеллаж, затем место для него. Занятые стеллажи поменяются местами."
	if not prep: hint = "Переставлять стеллажи можно до открытия."
	elif layout_site>=0: hint = "Выберите новое место. Чтобы отменить выбор, нажмите на выделенный стеллаж ещё раз."
	_t(hint,35,163,1080,46,18,MUTED)
	_box(35,221,1082,385,WHITE,12)
	_t("СКЛАД",44,229,1054,36,14,MUTED,true,1)
	for i in 12:
		var site:int = [10,11,8,9,4,5,6,7,0,1,2,3][i]
		var index:int = model.rack_index(site)
		var x := 57+i%4*264
		var y := 274+i/4*94
		var text := "Свободно"
		if index>=0:
			var rack:Dictionary = model.s.racks[index]
			var label := ""
			for sku in rack.labels:
				if sku:
					label = model.goods[sku].title
					break
			text = "№ %d    %s" % [index+1,label if label else "Пусто"]
		if site in [8,9]: text = "Холодильник" if site==8 else "Морозильник"
		var selected := layout_site==site
		var button := _b(text,x,y,244,72,_choose_site.bind(site),ACCENT if selected else ("f2ede1" if index<0 else SOFT),WHITE if selected else INK,16,"Site%d" % site)
		button.disabled = not prep or site in [8,9] or (index<0 and layout_site<0)
	_t("ВХОД",44,558,1054,35,14,MUTED,true,1)
	_t("G в зале — перенос по сетке",55,558,434,35,15,MUTED)
	if layout_site>=0 and model.regular_count()>10:
		var r:int = model.rack_index(layout_site)
		var empty:bool = model.s.racks[r].slots.count("")==model.capacity()
		_b(("Продать   ·   96 ₽" if not model.s.relax else "Убрать стеллаж") if empty else "Освободите стеллаж",795,553,289,43,_sell.bind(r),SOFT,JAM,16,"Sell").disabled = not empty

func _sell(r:int):
	layout_site = -1
	host._cmd("sell_rack",r)

func _suggest():
	host._cmd("restock")
	if model.s.basket: _cart(true)

func _toggle_bills():
	bills = not bills
	_move(0)

func _bills():
	var s:Dictionary = model.s
	var b:Dictionary = s.business
	_t("Счета и кредит",33,85,492,68,28,INK,true)
	_b("К операциям",887,98,231,45,_toggle_bills,SOFT,ACCENT)
	if s.relax:
		_t("В свободной сортировке нет счетов и кредитов.",45,270,1058,79,22,MUTED,false,1)
		return
	_box(34,171,525,415,WHITE,14)
	_box(578,171,539,415,WHITE,14)
	_t("Содержание магазина",59,184,461,56,23,INK,true)
	_t("Оплата в конце дня %d" % (s.day+(7-s.day%7)%7),59,239,450,42,18,MUTED)
	var values := [["Аренда за сегодня",Business.rent(s)],["Электричество за сегодня",Business.power(s)],["Начислено до сегодня",b.rent+b.energy],["Просрочено",b.overdue]]
	for i in values.size():
		_t(values[i][0],59,290+i*47,324,44,17,INK)
		_t(_money(values[i][1]),372,290+i*47,156,44,19,INK,true,2)
	_b("Погасить долг по счетам",59,507,472,51,host._cmd.bind("repay","overdue"),ACCENT,WHITE,18,"PayBill").disabled = b.overdue<=0 or s.cash==0
	_t("Кредит на развитие",606,184,470,56,23,INK,true)
	_t("Осталось вернуть",606,236,468,40,17,MUTED)
	_t(_money(b.debt),606,275,465,65,35,INK,true)
	_t("Получите 600 ₽. Комиссия за весь срок — 60 ₽.",606,352,493,38,17,INK)
	_t("По воскресеньям списываем до 220 ₽.",606,392,493,38,17,INK)
	_t("При нехватке денег долг перейдёт на следующую неделю.",606,437,494,38,15,MUTED)
	if b.debt:
		_b("Вернуть   ·   "+_money(mini(b.debt,s.cash)),605,507,482,51,host._cmd.bind("repay","debt"),ACCENT,WHITE,18,"Repay").disabled = s.cash==0
	else:
		_b("Взять 600 ₽" if s.phase=="prep" else "Доступно до открытия",605,507,482,51,host._cmd.bind("borrow"),ACCENT,WHITE,18,"Borrow").disabled = s.phase!="prep"

func _staff():
	var s:Dictionary = model.s
	_t("Смены на сегодня",36,155,412,55,24,INK,true)
	_t("Оплата при записи. Обучение ускоряет работу во все следующие смены.",402,158,712,49,16,MUTED,false,2)
	for i in 4:
		var key:String = Business.ROLES.keys()[i]
		var role:Array = Business.ROLES[key]
		var shift := Business.schedule(s,key)
		var y := 217+98*i
		_box(31,y,1090,89,WHITE,12)
		_t(role[0]+"   ·   "+_money(role[1]),53,y+6,408,37,20,INK,true)
		_t(role[2],53,y+42,475,36,16,MUTED)
		var locked:String = ""
		if s.relax: locked = "Свободная сортировка"
		elif key=="cashier" and not s.upgrades.has("till"): locked = "Нужна вторая касса"
		elif key=="loader" and not (s.upgrades.has("bays") or s.upgrades.has("reserve")): locked = "Нужны ячейки на складе"
		elif shift: locked = "%s – %s    ·    Готово %d" % [Copy.clock(shift.start),Copy.clock(shift.until),s.stats.staff_sales if key=="cashier" else shift.work]
		elif s.phase!="prep": locked = "Запись до открытия"
		if locked: _t(locked,516,y+16,349,56,17,ACCENT,true,1)
		else:
			for n in 2:
				_b(["09 – 13","16 – 20"][n],527+169*n,y+21,159,47,host._cmd.bind("book",key,Business.SHIFTS[n]),ACCENT,WHITE,17,"Book_%s_%d" % [key,n])
		var done:bool = s.business.trained.has(key)
		_b("Обучен" if done else "Обучить  ·  95 ₽",886,y+21,211,47,host._cmd.bind("train",key),SOFT,INK,17,"Train_"+key).disabled = done or s.relax or s.phase!="prep"

func _departments():
	_t("Оснащение для шести товаров каждого отдела устанавливается при выкладке.",35,151,1080,46,17,MUTED)
	for i in 5:
		var y := 199+i*86
		var id := i+6
		_box(31,y,1090,78,WHITE,10)
		for n in 3: _icon(Products.icon(33+i*6+n),46+48*n,y+11,41,55)
		_t(Catalog.GROUPS[id],218,y+4,380,39,20,INK,true)
		_t(Business.FITTINGS[i],218,y+39,382,32,16,MUTED)
		_t(["Срок 2–3 дня","Срок 4–6 дней","Срок 3–9 дней","Срок 10–14 дней","Без списаний"][i],602,y+9,215,59,17,MUTED)
		var done:bool = id in model.s.groups
		var text := "Открыто" if done else ("Открыть" if model.s.relax else "Открыть   ·   "+_money(Catalog.UNLOCK[id]))
		_b(text,856,y+15,238,47,host._cmd.bind("unlock",id),ACCENT,WHITE,17,"Dept%d" % id).disabled = done or model.s.phase!="prep"

func _interior():
	var b:Dictionary = model.s.business
	_t("Отделка и освещение",36,155,452,55,24,INK,true)
	_t("Работы доступны до открытия. Возврат к исходной отделке бесплатный.",451,156,662,47,16,MUTED,false,2)
	for i in 3:
		var key:String = Business.DECOR.keys()[i]
		var row:Array = Business.DECOR[key]
		var y := 223+97*i
		var current:int = b.decor.get(key,0)
		_box(31,y,1090,84,WHITE,12)
		_t(row[0],54,y+6,319,37,21,INK,true)
		_t("Смена оттенка бесплатно" if key=="lights" and current>0 else ("Бесплатно" if model.s.relax else "Замена   ·   "+_money(row[1])),54,y+42,315,32,16,MUTED)
		for n in 3:
			var selected := current==n
			_b(row[2][n],398+n*235,y+19,224,46,host._cmd.bind("decor",key,n),ACCENT if selected else SOFT,WHITE if selected else INK,17,"Finish_%s_%d" % [key,n]).disabled = model.s.phase!="prep"
	_box(31,516,1090,94,WHITE,12)
	_t("Второй ряд",54,519,570,41,20,INK,true)
	_t("Вдвое больше мест. За каждой упаковкой можно поставить такую же.",54,561,766,38,16,MUTED)
	_b("Установлен" if b.deep else ("Установить" if model.s.relax else "Установить   ·   185 ₽"),810,540,281,47,host._cmd.bind("deep"),ACCENT,WHITE,17,"Deep").disabled = b.deep or model.s.phase!="prep"

func _trends(value:bool):
	trends = value
	refresh()

func _market():
	var s:Dictionary = model.s
	_t("Спрос и прибыль",35,88,434,62,27,INK,true)
	_b("К району",905,98,208,42,_trends.bind(false),SOFT,ACCENT,17,"ToDistrict")
	_box(34,156,515,452,WHITE,13)
	_box(564,156,550,452,WHITE,13)
	_t(Store.Market.SEASONS[Store.Market.season(s.day)]+"   ·   "+District.weekday(s.day),57,169,468,49,22,INK,true)
	_t("Поток относительно обычного для этого дня",57,217,465,35,16,MUTED)
	for i in 3:
		var minute:int = [540,630,1020][i]
		var y := 260+i*49
		var sku := Store.Market.favorite(s.day,minute)
		_t(["09:00 – 10:30","10:30 – 17:00","17:00 – 19:00"][i],57,y,151,46,16,INK)
		_t("%d %%" % roundi(Store.Market.rush(s.day,minute)*100),203,y,80,46,17,ACCENT,true)
		_t(model.goods[sku].title if s.day>1 else "Обычный спрос",279,y,253,46,16,INK)
	_t("С другого конца улицы",57,425,464,48,20,INK,true)
	_t("Со второго дня часть гостей сравнивает цены",57,476,470,34,16,MUTED)
	_t("с магазином «У дома». Разницу в 1 ₽ прощают.",57,507,470,33,16,MUTED)
	_b("Сравнить цены",57,550,462,40,go.bind(PRICES),SOFT,ACCENT,17,"Compare")
	_t("Прибыль за последние 7 смен",588,169,487,49,22,INK,true)
	var rows:Array = s.history.slice(maxi(0,s.history.size()-7))
	var peak := 1
	for row in rows: peak = maxi(peak,absi(model.operating_profit(row)))
	_box(592,319,489,2,LINE)
	if not rows: _t("После первой смены здесь появится график.",585,245,506,46,17,MUTED,false,1)
	for i in rows.size():
		var p:int = model.operating_profit(rows[i])
		var h := roundi(69.0*absf(p)/peak)
		var x := 594+i*70
		_box(x+15,319-h if p>0 else 321,34,maxi(1,h),ACCENT if p>=0 else JAM,4)
		_t(str(p),x-1,286-h if p>0 else 322+h,66,33,15,INK,true,1)
		_t("Д"+str(rows[i].day),x,419,62,32,14,MUTED,false,1)
	_t("Самообслуживание",590,460,470,43,20,INK,true)
	_t("Касса 2 работает и без сотрудника. Кассир быстрее.",590,505,502,33,16,MUTED)
	var owned:bool = s.business.get("selfpay",false)
	var title := "Установлено" if owned else ("Нужна вторая касса" if not s.upgrades.has("till") else ("Установить бесплатно" if s.relax else "Установить   ·   380 ₽"))
	_b(title,590,550,496,40,host._cmd.bind("selfpay"),ACCENT,WHITE,17,"SelfPay").disabled = owned or not s.upgrades.has("till") or s.phase!="prep"
