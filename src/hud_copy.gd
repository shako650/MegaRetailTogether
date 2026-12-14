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
	if items.count(items[0])!=items.size(): return "Сборная коробка · %d шт." % items.size()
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
	match kind:
		"floor":
			var item:Dictionary = model.s.floor[hit.id]
			title = model.goods[item.items[0]].title
			if item.box:
				meta = package(item.items)
				actions = [["ЛКМ","Взять коробку"],["E","Достать товар"]]
			else:
				actions = [["ЛКМ","Поднять"]]
		"rack":
			var rack:Dictionary = model.s.racks[hit.id]
			var sku:String = h.items[0] if h else rack.slots[hit.slot]
			var label:String = rack.labels[hit.slot/Layout.LANES]
			title = model.goods[sku].title
			meta = rubles(model.s.prices[sku]) + ("   ·   "+meta if box else "")
			if label!="" and label!=sku:
				alert = "На этой полке — "+model.goods[label].title.to_lower()
			actions = [["ЛКМ","Выложить" if h else "Взять"]]
		"till":
			var guest:Dictionary = model.front()
			if h:
				alert = "Для расчёта освободите руки"
			elif not guest:
				title = "Покупатель подходит" if model.s.queue else "Касса свободна"
			else:
				title = "К оплате"
				meta = "%d шт.   ·   %s" % [guest.cart.size(),rubles(model.cart_total(guest))]
				actions = [["ЛКМ / E","Обслужить"]]
		"sign":
			if not box: actions = [["E","Открыть планшет"]]
		_:
			match hit.get("reason",""):
				"back": alert = "Подойдите с другой стороны"
				"full": alert = "Стеллаж заполнен"
	if h:
		if box: actions.append(["E","Достать" if kind=="rack" else "Достать товар"])
		actions.append(["ПКМ","На пол" if kind=="rack" else ("Поставить коробку" if box else "Положить")])
		if kind!="till": actions.append(["R","Повернуть"])
	return {"title":title,"meta":meta,"alert":alert,"actions":actions,"focus":kind!=""}
