extends RefCounted

const Layout = preload("res://src/layout.gd")
# Read-only descriptions of the current ray hit. An action is a pair of a
# physical input and a verb. The game still validates every command itself.
static func rubles(cash:int) -> String:
	var n := str(absi(cash))
	var i := n.length()-3
	while i>0:
		n = n.insert(i," ")
		i -= 3
	return ("−" if cash<0 else "")+n+" ₽"

static func clock(minutes:int) -> String:
	return "%02d:%02d" % [minutes/60,minutes%60]

static func phase(s:Dictionary) -> String:
	if s.relax and s.phase=="prep": return "Сортировка"
	return {"prep":"До открытия","open":"Открыто","closing":"Закрываемся","report":"Итоги"}[s.phase]

static func package(items:Array) -> String:
	return "В коробке %d шт." % items.size()

static func describe(model,hit:Dictionary) -> Dictionary:
	var h:Dictionary = model.hand()
	var box:bool = h.get("box",false)
	var title := ""
	var meta := ""
	var alert := ""
	var actions := []
	var kind:String = hit.get("type","")
	if h:
		title = model.goods[h.items[0]].title
		meta = package(h.items) if box else ""
	if model.s.mop_owner==model.LOCAL:
		title = "Швабра"
		if kind=="mud": actions.append(["ЛКМ / E","Вымыть следы"])
		if kind=="mop_stand": actions.append(["ЛКМ / E","Повесить"])
		actions.append(["ПКМ","Вернуть на склад"])
		return {"title":title,"meta":meta,"alert":alert,"actions":actions,"focus":kind!=""}
	match kind:
		"mop_stand":
			title = "Швабра"
			if h: alert = "Освободите руки"
			else: actions = [["ЛКМ / E","Взять"]]
		"move_grid":
			title = "Перестановка"
			if not hit.ok: alert = "Оставьте место для прохода"
			else: actions.append(["ЛКМ","Поставить"])
			actions.append(["ПКМ","Отмена"])
		"empty_rack":
			title = "Стеллаж № %d" % (hit.id+1)
			actions = [["G","Перенести"]]
		"mud":
			title = "Следы на полу"
			actions = [["ЛКМ / E","Найти швабру на складе"]]
		"cardboard":
			title = "Пустая коробка"
			actions = [["ЛКМ / E","Убрать картон"]]
		"second":
			if not h:
				title = "Касса 2"
				meta = "Кассир до "+clock(model.s.stats.staff_until) if model.staffed() else ("Самообслуживание" if model.auxiliary() else "Наём через планшет · Развитие")
		"pushing":
			title = "Грузовая тележка"
			actions = [["E","Оставить здесь"]]
		"bay":
			var address:String = model.Equipment.address(hit.id)
			if not h: title = "Свободная ячейка "+address
			elif box: actions = [["ЛКМ","В ячейку "+address]]
			else: alert = "Здесь хранятся коробки"
		"cart":
			if not h:
				title = "Грузовая тележка · %d / 3" % hit.count
				if hit.count:
					meta = model.goods[model.s.floor[hit.id].items[0]].title
					actions.append(["ЛКМ","Снять верхнюю"])
				actions.append(["E","Везти"])
			elif hit.count>=3: alert = "Тележка заполнена"
			elif box: actions = [["ЛКМ","На тележку"]]
			else: alert = "Поставьте коробку"
		"floor":
			var item:Dictionary = model.s.floor[hit.id]
			title = model.goods[item.items[0]].title
			if item.box:
				meta = package(item.items)
				actions = [["ЛКМ","Взять коробку"],["E","Достать товар"]]
			else:
				actions = [["ЛКМ","Поднять"]]
		"pinned":
			title = model.goods[model.s.racks[hit.id].labels[Layout.row_of(hit.slot)]].title
			meta = "Закреплённый ценник"
			actions = [["F","Открепить"]]
		"rack":
			var rack:Dictionary = model.s.racks[hit.id]
			var sku:String = h.items[0] if h else rack.slots[hit.slot]
			var label:String = rack.labels[Layout.row_of(hit.slot)]
			title = model.goods[sku].title
			meta = rubles(model.retail(sku)) + ("   ·   "+meta if box else "")
			if model.s.stats.get("pairs",{}).has(sku): meta = "Два по цене одного   ·   "+meta
			if model.s.stats.get("deals",{}).has(sku): meta = "Акция   ·   "+meta
			if label!="" and label!=sku:
				alert = "На этой полке — "+model.goods[label].title.to_lower()
			actions = [["ЛКМ",("Удерживать для ряда" if box else "Выложить") if h else "Взять"]]
			if not h:
				actions.append(["R","Выровнять ряд"])
				actions.append(["F","Открепить" if rack.get("pins",{}).has(Layout.row_of(hit.slot)) else "Ценник"])
				if model.s.phase=="prep" and model.site_of(hit.id) in Layout.MOVABLE: actions.append(["G","Перенести"])
				var date:int = rack.get("dates",{}).get(hit.slot,0)
				if date: meta += "   ·   "+("Последний день" if date==model.s.day else "До конца дня %d" % date)
		"till":
			var guest:Dictionary = model.front()
			if h:
				alert = "Для расчёта освободите руки"
			elif model.can_wipe():
				title = "Касса"
				actions = [["ЛКМ / E","Протереть"]]
			elif not guest:
				title = "Покупатель подходит" if model.s.queue else "Касса свободна"
			elif guest.scanned<guest.cart.size():
				var line:Dictionary = guest.cart[guest.scanned]
				title = model.goods[line.sku].title
				meta = "%s   ·   %d из %d" % ["В подарок" if line.get("gift",false) else rubles(line.price),guest.scanned+1,guest.cart.size()]
				actions = [["ЛКМ / E","Пробить товар"]]
			else:
				title = "К оплате"
				meta = "%d шт.   ·   %s" % [guest.cart.size(),rubles(model.receipt(guest))]
				actions = [["ЛКМ / E","Принять оплату"]]
		"sign":
			if not box: actions = [["E","Открыть планшет"]]
		_:
			match hit.get("reason",""):
				"one": alert = "На торце можно выставить только один вид товара"
				"drinks": alert = "Для напитков и молочных продуктов"
				"back": alert = "Подойдите с другой стороны"
				"row_full": alert = "В этом ряду нет места для товара"
	if h:
		if box: actions.append(["E","Достать" if kind=="rack" else "Достать товар"])
		actions.append(["ПКМ","На пол" if kind=="rack" else ("Поставить коробку" if box else "Положить")])
	return {"title":title,"meta":meta,"alert":alert,"actions":actions,"focus":kind!=""}
