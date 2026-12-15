extends RefCounted

const Market = preload("res://src/market.gd")
const Business = preload("res://src/business.gd")
const District = preload("res://src/district.gd")
const Fresh = preload("res://src/freshness.gd")
const Catalog = preload("res://src/catalog.gd")
const Layout = preload("res://src/layout.gd")
const ShiftEconomy = preload("res://src/shift_economy.gd")
const QUEUE_PATIENCE = 28.0
const QUEUE_WARNING = 9.0
const FIRST_SHOPPER_PATIENCE = 48.0
const TUTORIAL_SKU = "corn"
const Equipment = preload("res://src/equipment.gd")
const LEGACY_FILE = "user://retail_v1.sav"
const PREVIOUS_FILE = "user://retail_v3.sav"
const CARE_FILE = "user://retail_v4.sav"
const DISTRICT_FILE = "user://retail_v5.sav"
const SUPPLIES_FILE = "user://retail_v6.sav"
const FILE = "user://retail_v7.sav"
const RACK_PRICE = 160
const AD_FEE = 12
const DOCKS = 12
const MAX_GUESTS = 6
const OPEN_AT = 540.0
const CLOSE_AT = 1200.0
const LOCAL = 1
const VISITOR_STYLES = 12
const WATCH_STYLE = 7
const BREAKFAST = ["milk","corn"]

static func customer_style(id:int) -> int:
	return id%VISITOR_STYLES

signal changed
signal sound(cue:String)
signal report
signal notice(message:String)

var goods := Catalog.create()
var s:Dictionary
var rng := RandomNumberGenerator.new()

func _init(relax:bool=false, teach:bool=false):
	var prices := {}
	for sku in goods:
		prices[sku] = goods[sku].price
	s = {"version":7,"mop_owner":0,"business":Business.initial(),"upgrades":{},"cart_pos":Layout.CART_START,"basket":{},"read":{},"cash":1000,"day":1,"relax":relax,"phase":"prep","minutes":480.0,
		"prices":prices,"groups":[0,1],"racks":[],"floor":{},"hands":{},"next":1,
		"guests":{},"queue":[],"delay":0.0,"stats":_empty_stats(),"history":[],
		"player":Layout.START,"yaw":0.0,"pitch":-0.09}
	if relax:
		s.groups = [0,1,2,3,4]
	elif teach:
		# Optional first-day data. Saves from earlier releases have no tutorial.
		s.stats.tutorial = {"ordered":false,"stocked":false,"shopper":-1,"served":false}
	for r in 10:
		_add_rack()
		for row in Layout.LEVELS:
			var first:int = (r*3+row)%6
			var index:int = first+6 if (r==1 or r==3 or r==6 or r>=8) else first
			var sku:String = Catalog.ITEMS[index][0]
			for col in (3+(r*7+row*5)%4):
				_put(r,row*Layout.LANES+col,sku,0,-1,Fresh.dates([sku],1)[0] if not relax else 0)
	# A starter shipment is part of the starting stock.
	_floor_add(_carton("cola"),true,Layout.dock_point(5),0)

func tutorial_step() -> String:
	var progress:Dictionary = s.stats.get("tutorial",{})
	if progress.is_empty(): return ""
	match s.phase:
		"report": return "report"
		"open","closing":
			if progress.served: return "finish" if s.phase=="open" else ""
			if not front().is_empty():
				return "register_hands" if hand() or s.mop_owner==LOCAL else "checkout"
			return "wait" if s.phase=="open" else ""
	if progress.stocked and progress.ordered: return "open"
	if not progress.ordered: return "order"
	var held := hand()
	if held:
		return "shelf" if held.items[0]==TUTORIAL_SKU else "free_hands"
	return "pickup"

func tutorial_box() -> Dictionary:
	for task in supplies():
		if task.type=="box" and task.sku==TUTORIAL_SKU: return task
	return {}

func _is_tutorial_shopper(guest:Dictionary) -> bool:
	var progress:Dictionary = s.stats.get("tutorial",{})
	return not progress.is_empty() and not progress.served and guest.get("id",-2)==progress.shopper

func _patience(guest:Dictionary) -> float:
	return FIRST_SHOPPER_PATIENCE if _is_tutorial_shopper(guest) else guest.get("patience",QUEUE_PATIENCE)

func _empty_stats() -> Dictionary:
	return {"revenue":0,"purchases":0,"investment":0,"sold":0,"cost":0,"visits":0,"ledger":[],"sales":{},"campaign":"","advertising":0,"walkouts":0,"abandoned_value":0,"wages":0,"staff_until":0,"staff_sales":0,"promo_sales":0}

func _add_rack(site:int=-1):
	var slots := []
	slots.resize(capacity())
	slots.fill("")
	var angles := []
	angles.resize(capacity())
	angles.fill(0)
	var rack := {"slots":slots,"angles":angles,"labels":["","","",""]}
	if site>=0: rack.site = site
	s.racks.append(rack)

func _put(r:int,slot:int,sku:String,_turn:int,cost:int=-1,date:int=0):
	var rack:Dictionary = s.racks[r]
	var row := Layout.row_of(slot)
	if rack.labels[row]=="":
		rack.labels[row] = sku
	rack.slots[slot] = sku
	rack.angles[slot] = 0
	if date>0:
		if not rack.has("dates"): rack.dates = {}
		rack.dates[slot] = date
	if cost>=0 and cost!=goods[sku].cost:
		if not rack.has("costs"): rack.costs = {}
		rack.costs[slot] = cost

func _remove(r:int,slot:int):
	var rack:Dictionary = s.racks[r]
	if rack.has("costs"):
		rack.costs.erase(slot)
		if rack.costs.is_empty(): rack.erase("costs")
	if rack.has("dates"):
		rack.dates.erase(slot)
		if rack.dates.is_empty(): rack.erase("dates")
	rack.slots[slot] = ""
	rack.angles[slot] = 0
	var row := Layout.row_of(slot)
	for i in row_slots(row):
		if rack.slots[i]!="": return
	if not rack.get("pins",{}).has(row): rack.labels[row] = ""

func _floor_add(items:Array,box:bool,at:Vector3,_angle:int,costs:Array=[],dates:Array=[]):
	var id:int = s.next
	s.next += 1
	s.floor[id] = {"items":items, "box":box, "pos":at, "angle":0}

	if costs.any(func(cost): return cost>=0): s.floor[id].costs = costs
	if not s.relax:
		s.floor[id].dates = dates if dates else Fresh.dates(items,s.day)

func _take_unit(source:Dictionary) -> Dictionary:
	var unit := {"items":[source.items.pop_front()],"box":false,"angle":0}
	if source.has("dates"): unit.dates = [source.dates.pop_front()]
	if source.has("costs"):
		var cost:int = source.costs.pop_front()
		if cost>=0: unit.costs = [cost]
	return unit

func hand(actor:int=LOCAL) -> Dictionary:
	return s.hands.get(actor,{})

func _free(at:Vector3, box:bool) -> bool:
	if s.upgrades.has("cart") and Layout.blocked(at,s.cart_pos,0.47,0.41,0.46 if box else 0.19): return false
	for item in s.floor.values():
		var radius := (0.46 if item.box else 0.19)+(0.46 if box else 0.19)
		if at.distance_squared_to(item.pos) < radius*radius:
			return false
	return true

func drop_spot(at:Vector3, box:bool) -> Variant:
	var base := Vector3(at.x,0,at.z)
	for i in 25:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.0) * (ceili(i/8.0)*0.43)
		var point := base+offset
		if Layout.walkable(point,0.5 if box else 0.23,s.upgrades,free_sites(),s.business.grid) and _free(point,box):
			return point
	return null

func dock() -> Variant:
	for i in DOCKS:
		var at := Layout.dock_point(DOCKS-1-i)
		if _free(at,true):
			return at
	return null

func supply_price(sku:String) -> int:
	var shift := Market.supplier_delta(s.business.get("supplier",0),goods[sku].group)
	return maxi(2,goods[sku].cost+District.supply_change(s.day,goods.keys().find(sku))+shift)

func retail(sku:String) -> int:
	var price:int = s.prices[sku]
	return maxi(1,roundi(price*0.8)) if s.stats.get("deals",{}).has(sku) else price

func reputation() -> int:
	return s.get("reputation",50)

static func _carton(sku:String) -> Array:
	var items := []
	items.resize(Catalog.pack_size(sku))
	items.fill(sku)
	return items

func box_cost(sku:String) -> int:
	if s.relax or not goods.has(sku): return 0
	return supply_price(sku)*Catalog.pack_size(sku)

func available(sku:String) -> bool:
	return goods.has(sku) and goods[sku].group in s.groups

func free_docks() -> Array:
	var result := []
	for i in DOCKS:
		var point := Layout.dock_point(DOCKS-1-i)
		if _free(point,true): result.append(point)
	return result

func order_line_total(sku:String,qty:int) -> int:
	return qty*(box_cost(sku)-Catalog.pack_size(sku)) if not s.relax and goods.has(sku) and qty>=3 else qty*box_cost(sku)

func quote(draft:Dictionary) -> Dictionary:
	var total := 0
	var boxes := 0
	for sku in draft:
		var qty = draft[sku]
		if not sku is String or not available(sku) or not qty is int or qty<1 or qty>DOCKS: return {}
		boxes += qty
		if boxes>DOCKS: return {}
		total += order_line_total(sku,qty)
	return {"boxes":boxes,"total":total}

func _post(title:String,value:int,lines:Dictionary={}):
	if s.relax: return
	s.stats.ledger.append({"minute":int(s.minutes),"title":title,"value":value,"balance":s.cash,"lines":lines.duplicate(true)})

# Assemble and validate the entire order before charging or spawning anything.
func _deliver(draft:Dictionary) -> bool:
	var q := quote(draft)
	if not q or not q.boxes: return false
	var points := free_docks()
	if q.boxes>points.size():
		notice.emit("На разгрузке свободно мест: %d" % points.size())
		return false
	if q.total>s.cash:
		notice.emit("Не хватает %d ₽" % (q.total-s.cash))
		return false
	if not _spend(q.total,"purchases"): return false
	var index := 0
	for sku in draft:
		var qty:int = draft[sku]
		var costs := []
		if not s.relax:
			var paid:int = order_line_total(sku,qty)/(Catalog.pack_size(sku)*qty)
			if paid!=goods[sku].cost:
				costs.resize(Catalog.pack_size(sku))
				costs.fill(paid)
		for n in qty:
			_floor_add(_carton(sku),true,points[index],0,costs.duplicate())
			index += 1
	if s.stats.has("tutorial") and draft.has(TUTORIAL_SKU):
		s.stats.tutorial.ordered = true
	_post("Поставка · %d кор." % q.boxes,-q.total,draft)
	notice.emit("На складе  ·  %d кор." % q.boxes + ("     −%d ₽" % q.total if q.total else ""))
	return true

func featured() -> String:
	# Advertisers alternate by day. Opening another department cannot change
	# a quotation the player has already seen that morning.
	return ["corn","milk","rice","lime","pasta","berry","honey","orange","cocoa","beans","water","cola"][(s.day-1)%12]

func operating_profit(stats:Dictionary) -> int:
	return stats.revenue-Business.extra_costs(stats)-stats.cost-stats.get("waste",0)-stats.get("advertising",0)-stats.get("wages",0)

func delta(stats:Dictionary) -> int:
	return stats.revenue+Business.financing(stats)-stats.purchases-stats.investment-stats.get("advertising",0)-stats.get("wages",0)

func inventory_counts() -> Dictionary:
	var counts := {}
	for sku in goods: counts[sku] = {"shelf":0,"reserve":0,"correct":0}
	for rack in s.racks:
		for j in capacity():
			var sku:String = rack.slots[j]
			if sku=="" : continue
			counts[sku].shelf += 1
			if rack.labels[Layout.row_of(j)]==sku: counts[sku].correct += 1
	for obj in s.floor.values()+s.hands.values():
		for sku in obj.items: counts[sku].reserve += 1
	return counts

func chores() -> Array:
	var tasks := []
	for id in s.floor:
		var item:Dictionary = s.floor[id]
		if item.box: continue
		tasks.append({"type":"floor","id":id,"sku":item.items[0],"point":item.pos+Vector3.UP*0.23})
	for r in s.racks.size():
		var rack:Dictionary = s.racks[r]
		for slot in capacity():
			var sku:String = rack.slots[slot]
			if sku!="" and rack.labels[Layout.row_of(slot)]!=sku:
				tasks.append({"type":"rack","id":r,"slot":slot,"sku":sku,"point":slot_pos(r,slot)+Vector3.UP*0.18})
	return tasks

func care_tasks() -> Array:
	var tasks := chores()
	for id in s.get("mud",{}):
		tasks.append({"type":"mud","id":id,"point":s.mud[id]+Vector3.UP*0.04})
	for id in s.get("cardboard",{}):
		tasks.append({"type":"cardboard","id":id,"point":s.cardboard[id]+Vector3.UP*0.19})
	if can_wipe():
		tasks.append({"type":"wipe","point":Layout.COUNTER+Vector3.UP*1.14})
	return tasks

func can_wipe() -> bool:
	return s.phase=="prep" and s.get("dirty_till",false)

func _empty_carton(near:Vector3):
	# A folded box is light debris. It does not reserve a delivery slot.
	if not s.has("cardboard"): s.cardboard = {}
	var points:Dictionary = s.cardboard
	for i in 12:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6.0)*(0.55+0.5*floorf(i/6.0))
		var at := Vector3(near.x,0,near.z)+offset
		if not Layout.walkable(at,0.35,s.upgrades,free_sites(),s.business.grid): continue
		if points.values().any(func(other): return at.distance_squared_to(other)<0.42): continue
		if not _free(at,false): continue
		var id:int = s.get("cardboard_next",0)
		points[id] = at
		s.cardboard_next = id+1
		return

func supplies() -> Array:
	var result := []
	if hand():
		result.append({"type":"fill","id":LOCAL,"sku":hand().items[0],"units":hand().items.size()})
	for id in s.floor:
		var obj:Dictionary = s.floor[id]
		if obj.box and not obj.has("carrier"):
			result.append({"type":"box","id":id,"sku":obj.items[0],"units":obj.items.size(),"point":obj.pos+Vector3.UP*0.52})
	return result

func replenishment_task(sku:String) -> Dictionary:
	if hand():
		if hand().items[0]==sku:
			return {"type":"fill","sku":sku}
		return {}
	for task in supplies():
		if task.sku==sku: return task
	for task in chores():
		if task.sku==sku: return task
	return {}

# Prefer the nearest matching row. An unlabelled row is a last resort.
# Never move a unit, accept a wrong label or reserve a slot for the player.
func facing(sku:String,from:Vector3) -> Dictionary:
	var best := {}
	var score := INF
	for r in s.racks.size():
		if not accepts(r,sku): continue
		var rack:Dictionary = s.racks[r]
		for row in Layout.LEVELS:
			var label:String = rack.labels[row]
			if label!="" and label!=sku: continue
			for slot in row_slots(row):
				if not fits(r,slot,sku): continue
				var at := slot_pos(r,slot)
				var d := from.distance_squared_to(at)+(10000.0 if label=="" else 0.0)
				if d<score:
					best = {"type":"fill","sku":sku,"id":r,"slot":slot,"point":at+Vector3.UP*0.19}
					score = d
				break
	return best

func task_active(task:Dictionary) -> bool:
	if task.is_empty(): return false
	if task.type=="mop_stand": return not s.mop_owner
	if task.type=="mud": return s.get("mud",{}).has(task.id)
	if task.type=="cardboard": return s.get("cardboard",{}).has(task.id)
	if task.type=="wipe": return can_wipe()
	if task.type in ["floor","box"]: return s.floor.has(task.id) and not s.floor[task.id].has("carrier")
	if task.type=="fill":
		return hand() and hand().items[0]==task.sku and task.has("slot") and fits(task.id,task.slot,task.sku) and s.racks[task.id].labels[Layout.row_of(task.slot)] in ["",task.sku]
	if task.id>=s.racks.size(): return false
	var rack:Dictionary = s.racks[task.id]
	return rack.slots[task.slot]==task.sku and rack.labels[Layout.row_of(task.slot)]!=task.sku

func site_of(index:int) -> int:
	return s.racks[index].get("site",index)

func regular_count() -> int:
	return s.racks.size()-int(s.upgrades.has("promo"))-int(s.upgrades.has("cooler"))-2*int(s.upgrades.has("sales"))-2*int(s.upgrades.has("wing"))

func rack_index(site:int) -> int:
	for i in s.racks.size():
		if site_of(i)==site: return i
	return -1

func accepts(r:int,sku:String) -> bool:
	match site_of(r):
		Layout.COOLER: return goods[sku].group in [1,5,8]
		Layout.PROMO:
			for label in s.racks[r].labels:
				if label!="" and label!=sku: return false
	return true

func storage_at(kind:String,index:int) -> int:
	for id in s.floor:
		if s.floor[id].get(kind,-1)==index: return id
	return -1

func _stow(kind:String,index:int,actor:int) -> bool:
	var box := hand(actor)
	if not box.get("box",false) or storage_at(kind,index)!=-1: return false
	var at:Vector3
	if kind=="bay":
		if not Equipment.bay_allowed(s.upgrades,index): return false
		at = Layout.bay_point(index)
	elif kind=="cart" and s.upgrades.has("cart") and index>=0 and index<3:
		if index>0 and storage_at(kind,index-1)==-1: return false
		at = Layout.cart_point(s.cart_pos,index)
	else: return false
	_floor_add(box.items,true,at,0,box.get("costs",[]),box.get("dates",[]))
	s.floor[s.next-1][kind] = index
	s.hands.erase(actor)
	return true

func roll_cart(at:Vector3) -> bool:
	if not s.upgrades.has("cart") or hand(): return false
	at.y = 0
	if not Layout.walkable(at,0.54,s.upgrades,free_sites(),s.business.grid): return false
	for item in s.floor.values():
		if not item.has("cart") and Layout.blocked(at,item.pos,0.48,0.4,0.45 if item.box else 0.17):
			return false
	s.cart_pos = at
	for item in s.floor.values():
		if item.has("cart"): item.pos = Layout.cart_point(at,item.cart)
	return true

func _install(key:String) -> bool:
	if not Equipment.ITEMS.has(key) or s.upgrades.has(key) or Equipment.conflicts(s.upgrades,key): return false
	if s.phase!="prep":
		notice.emit("Оборудование устанавливаем до открытия")
		return false
	for item in s.floor.values():
		if Equipment.occupied(key,item.pos):
			notice.emit("Освободите место установки от коробок и товаров")
			return false
	if s.upgrades.has("cart") and Equipment.occupied(key,s.cart_pos):
		notice.emit("Отодвиньте тележку от места установки")
		return false
	var spec:Array = Equipment.ITEMS[key]
	if not _spend(spec[1],"investment"): return false
	s.upgrades[key] = true
	for site in Equipment.SITES.get(key,[]): _add_rack(site)
	if key=="cooler": s.groups.append(5)
	_post(spec[0],-spec[1])
	notice.emit("Установлено · "+spec[0])
	return true

func hire_cost() -> int:
	var minutes := minf(Equipment.HOURS*60,CLOSE_AT-s.minutes)
	return ceili(minutes*Equipment.WAGE/(Equipment.HOURS*60.0))

func auxiliary() -> bool:
	return staffed() or (s.phase=="open" and s.business.get("selfpay",false) and s.upgrades.has("till"))

func staffed() -> bool:
	return s.phase=="open" and s.minutes>=s.stats.get("staff_start",0) and s.minutes<s.stats.staff_until

func _spend(price:int, bucket:String) -> bool:
	if s.relax: return true
	if price>s.cash:
		notice.emit("Недостаточно средств")
		return false
	s.cash -= price
	s.stats[bucket] += price
	return true

# Commands are applied synchronously. An authoritative host can assign each peer an actor ID.
func act(op:String, a:Variant=null, b:Variant=null, actor:int=LOCAL) -> bool:
	if actor<1 or actor>4:
		return false
	var held := hand(actor)
	if s.mop_owner==actor and op in ["lift","unpack","slot","pin","straighten","wipe","tidy_cardboard","scan","pay"]:
		return false
	match op:
		"take_mop":
			if held or s.mop_owner: return false
			s.mop_owner = actor
		"return_mop":
			if s.mop_owner!=actor: return false
			s.mop_owner = 0
			notice.emit("Швабра на складе")
		"pin":
			if held or not a is int or not b is int or a<0 or a>=s.racks.size() or b<0 or b>=4: return false
			var rack:Dictionary = s.racks[a]
			if rack.labels[b]=="": return false
			if not rack.has("pins"): rack.pins = {}
			if rack.pins.erase(b):
				if row_slots(b).all(func(i): return rack.slots[i]==""): rack.labels[b] = ""
				notice.emit("Ценник откреплён")
			else:
				rack.pins[b] = true
				notice.emit("Ценник закреплён")
		"selfpay":
			if s.phase!="prep" or not s.upgrades.has("till") or s.business.get("selfpay",false): return false
			if not _spend(380,"investment"): return false
			s.business.selfpay = true
			_post("Модуль самообслуживания",-380)
		"supplier":
			if not a is int or a not in [0,1,2] or s.relax or s.phase!="prep" or s.stats.purchases>0: return false
			s.business.supplier = a
		"pair":
			if not a is String or not goods.has(a) or not available(a) or s.relax or s.phase not in ["prep","open"]: return false
			if not s.stats.has("pairs"): s.stats.pairs = {}
			if not s.stats.pairs.erase(a):
				s.stats.pairs[a] = true
				s.stats.get("deals",{}).erase(a)
		"restock":
			var suggested := restock_draft()
			if suggested==s.basket:
				notice.emit("Нет доступных позиций для пополнения")
				return false
			s.basket = suggested
		"borrow":
			if s.relax or s.phase!="prep" or s.business.debt>0: return false
			s.business.debt = Business.LOAN+Business.FEE
			s.cash += Business.LOAN
			s.stats.borrowed = s.stats.get("borrowed",0)+Business.LOAN
			s.stats.interest = s.stats.get("interest",0)+Business.FEE
			_post("Кредит на развитие",Business.LOAN)
		"repay":
			if s.relax or s.phase=="report" or a not in ["overdue","debt"]: return false
			if not _collect(a,s.cash,"Досрочное погашение" if a=="debt" else "Оплата счёта"): return false
		"book":
			if not a is String or not b is int or not _staff_order(a,b): return false
		"train":
			if s.relax or s.phase!="prep" or not Business.ROLES.has(a) or s.business.trained.has(a): return false
			if not _spend(Business.TRAINING,"investment"): return false
			s.business.trained[a] = true
			_post("Обучение · "+Business.ROLES[a][0],-Business.TRAINING)
		"decor":
			if not a is String or not b is int or not _renovate(a,b): return false
		"move_grid":
			if not a is int or not b is Vector3 or not can_move(a,b): return false
			s.business.grid[a] = b
			notice.emit("Стеллаж перенесён")
		"sell_rack":
			if not a is int or not _sell_rack(a): return false
		"deep":
			if s.phase!="prep" or s.business.deep or not _spend(185,"investment"): return false
			s.business.deep = true
			for rack in s.racks:
				for i in Layout.CAPACITY:
					rack.slots.append("")
					rack.angles.append(0)
			_post("Двойная выкладка",-185)
		"relocate":
			if not a is int or not b is int or not _relocate(a,b): return false
		"straighten":
			if held or not a is int or not b is int or not _straighten(a,b): return false
		"mop":
			if s.mop_owner!=actor or not s.get("mud",{}).erase(a): return false
			notice.emit("Следы смыты")
		"tidy_cardboard":
			if held or not s.get("cardboard",{}).erase(a): return false
			notice.emit("Картон убран")
		"wipe":
			if held or not can_wipe(): return false
			s.dirty_till = false
			notice.emit("Касса чистая")
		"skip_tutorial":
			if not s.stats.erase("tutorial"): return false
		"install":
			if not a is String or not _install(a): return false
		"stow":
			if not a is String or not b is int or not _stow(a,b,actor): return false
		"hire":
			if not s.upgrades.has("till") or s.phase!="open" or s.minutes<s.stats.staff_until or s.minutes>=CLOSE_AT: return false
			var until := minf(CLOSE_AT,s.minutes+Equipment.HOURS*60)
			var fee := hire_cost()
			if not _spend(fee,"wages"): return false
			s.stats.staff_until = until
			s.stats.staff_start = s.minutes
			_post("Смена кассира",-fee)
		"order":
			if not a is String or not _deliver({a:1}):
				return false
		"basket":
			if not a is String or not available(a) or not b is int or b<0 or b>DOCKS: return false
			var draft:Dictionary = s.basket.duplicate()
			if b==0: draft.erase(a)
			else: draft[a] = b
			if not quote(draft):
				notice.emit("В одном заказе до 12 коробок")
				return false
			s.basket = draft
		"checkout":
			if not _deliver(s.basket): return false
			s.basket = {}
		"clear_basket":
			s.basket = {}
		"read":
			if not a is String or a not in ["offer","stock","shift","welcome"]: return false
			s.read[a] = true
		"advertise":
			if s.phase!="prep" or s.relax or s.stats.campaign!="" or a!=featured(): return false
			if not _spend(AD_FEE,"advertising"): return false
			s.stats.campaign = a
			_post("Объявление · "+goods[a].title,-AD_FEE)
			notice.emit("Объявление выйдет к открытию")
		"deal":
			if s.relax or s.phase not in ["prep","open"] or not a is String or not goods.has(a) or not available(a): return false
			if s.prices[a]<=1: return false
			if not s.stats.has("deals"): s.stats.deals = {}
			if not s.stats.deals.erase(a):
				s.stats.deals[a] = true
				s.stats.get("pairs",{}).erase(a)
		"price":
			if not goods.has(a) or goods[a].group not in s.groups or not b is int or b<1 or b>goods[a].price*3:
				return false
			s.prices[a] = b
			if b==1: s.stats.get("deals",{}).erase(a)
		"unlock":
			if not a is int or a<0 or a>=Catalog.UNLOCK.size() or a==5 or a in s.groups or (a>=6 and s.phase!="prep"):
				return false
			if not _spend(Catalog.UNLOCK[a],"investment"):
				return false
			s.groups.append(a)
			_post("Отдел · "+Catalog.GROUPS[a],-Catalog.UNLOCK[a])
		"rack":
			if s.phase!="prep":
				notice.emit("Установите стеллаж до открытия")
				return false
			var site := next_site()
			if site<0:
				notice.emit("Нет свободного места. Передвиньте стеллажи.")
				return false
			if not _space_clear(site) or not _spend(RACK_PRICE,"investment"):
				return false
			_add_rack(site)
			_post("Стеллаж № %d" % s.racks.size(),-RACK_PRICE)
		"lift","unpack":
			if not held.is_empty() or not s.floor.has(a):
				return false
			var obj:Dictionary = s.floor[a]
			if obj.has("carrier"): return false
			if obj.has("cart") and storage_at("cart",obj.cart+1)!=-1: return false
			if op=="unpack" and obj.box:
				s.hands[actor] = _take_unit(obj)
				if obj.items.is_empty():
					s.floor.erase(a)
					_empty_carton(obj.pos)
			else:
				obj.erase("cart")
				obj.erase("bay")
				s.hands[actor] = obj
				s.floor.erase(a)
		"drop","split":
			if held.is_empty() or not a is Vector3 or (op=="split" and not held.box):
				return false
			var point = drop_spot(a,held.box)
			if point==null:
				notice.emit("Найдите свободное место на полу")
				return false
			if op=="split":
				s.hands[actor] = _take_unit(held)
			else:
				s.hands.erase(actor)
			if not held.items.is_empty():
				_floor_add(held.items,held.box,point,held.angle,held.get("costs",[]),held.get("dates",[]))
			elif held.box:
				_empty_carton(point)
		"slot":
			if not a is int or a<0 or a>=s.racks.size() or not b is int or b<0 or b>=capacity():
				return false
			var rack:Dictionary = s.racks[a]
			var sku:String = rack.slots[b]
			if held.is_empty():
				if sku=="":
					return false
				s.hands[actor] = {"box":false,"items":[sku],"angle":rack.angles[b]}
				var cost:int = rack.get("costs",{}).get(b,-1)
				if cost>=0: s.hands[actor].costs = [cost]
				s.hands[actor].dates = [rack.get("dates",{}).get(b,0)]
				_remove(a,b)
			else:
				if not fits(a,b,held.items[0]):
					return false
				var unit := _take_unit(held)
				var placed:String = unit.items[0]
				_put(a,b,placed,held.angle,unit.get("costs",[-1])[0],unit.get("dates",[0])[0])
				if s.stats.has("tutorial") and placed==TUTORIAL_SKU and rack.labels[Layout.row_of(b)]==placed:
					s.stats.tutorial.stocked = true
				if held.items.is_empty():
					s.hands.erase(actor)
					if held.box:
						_empty_carton(slot_pos(a,b)+Vector3(0,0,1.05))
		"open":
			if s.phase!="prep" or s.relax:
				return false
			s.phase = "open"
			s.minutes = OPEN_AT
			s.delay = 0.0
		"close":
			if s.phase!="open" and not (s.phase=="prep" and s.relax):
				return false
			s.phase = "closing"
			_release_crew()
			if s.guests.is_empty():
				_finish()
		"next":
			if s.phase!="report":
				return false
			s.stats = _empty_stats()
			s.phase = "prep"
			s.minutes = 480.0
			s.day += 1
			s.read = {}
		"scan","pay":
			var guest := front()
			if guest.is_empty() or guest.cart.is_empty() or not held.is_empty():
				return false
			if op=="scan":
				if guest.scanned>=guest.cart.size():
					return false
				guest.scanned += 1
			else:
				if guest.scanned!=guest.cart.size():
					return false
				_settle(guest,false)
		_:
			return false
	changed.emit()
	sound.emit(op)
	return true

func _settle(guest:Dictionary,automatic:bool):
	var total := cart_total(guest)
	s.cash += total
	s.stats.revenue += total
	s.stats.visits += 1
	s.stats.sold += guest.cart.size()
	for line in guest.cart:
		if line.get("gift",false): s.stats.gifts = s.stats.get("gifts",0)+1
		if line.get("promo",false): s.stats.promo_sales += 1
		var cost:int = line.get("cost",goods[line.sku].cost)
		s.stats.cost += cost
		var sales:Dictionary = s.stats.sales
		if not sales.has(line.sku): sales[line.sku] = {"qty":0,"revenue":0,"cost":0}
		sales[line.sku].qty += 1
		sales[line.sku].revenue += line.price
		sales[line.sku].cost += cost
	_post("Чек № %d" % s.stats.visits,total)
	guest.cart.clear()
	if automatic:
		if guest.get("selfpay",false): s.stats.self_sales = s.stats.get("self_sales",0)+1
		else: s.stats.staff_sales += 1
	else:
		s.queue.pop_front()
		s.dirty_till = true
		if s.stats.has("tutorial"): s.stats.tutorial.served = true
	guest.mode = "leave"
	if not automatic: notice.emit("Оплачено   +%d ₽" % total)

func front() -> Dictionary:
	if s.queue.is_empty():
		return {}
	var g:Dictionary = s.guests[s.queue[0]]
	return g if g.mode=="ready" else {}

func receipt(g:Dictionary) -> int:
	var total := 0
	for i in g.scanned:
		total += g.cart[i].price
	return total

func cart_total(g:Dictionary) -> int:
	var total := 0
	for line in g.cart:
		total += int(line.price)
	return total

func queue_remaining() -> float:
	var remaining := QUEUE_PATIENCE if s.queue.is_empty() else INF
	for id in s.queue:
		var g:Dictionary = s.guests[id]
		remaining = minf(remaining, _patience(g)-float(g.get("queue_wait",0.0)))
	return maxf(0.0,remaining)

# A shopper owns its basket until payment or abandonment. Return each unit
# exactly once to a matching shelf or to a recoverable warehouse box.
func _return_basket(cart:Array):
	var overflow := []
	var dates := []
	var costs := []
	for line in cart:
		var placed := false
		for r in s.racks.size():
			var rack:Dictionary = s.racks[r]
			for i in capacity():
				if fits(r,i,line.sku) and rack.labels[Layout.row_of(i)]==line.sku:
					_put(r,i,line.sku,0,line.get("cost",-1),line.get("date",0))
					placed = true
					break
			if placed: break
		if not placed:
			overflow.append(line.sku)
			dates.append(line.get("date",0))
			costs.append(line.get("cost",-1))
	if overflow: _sort_cartons(overflow,costs,dates)

# The first group keeps its original owner (hand, bay, cart or carrier).
# Other groups are new physical cartons, with per-unit data in the same order.
func _sort_cartons(items:Array,costs:Array,dates:Array,owner:Dictionary={}):
	var batches := {}
	for i in items.size():
		var sku:String = items[i]
		if not batches.has(sku): batches[sku] = {"items":[],"costs":[],"dates":[]}
		var part:Dictionary = batches[sku]
		part.items.append(sku)
		if costs: part.costs.append(costs[i])
		if dates: part.dates.append(dates[i])
	for sku in batches:
		var part:Dictionary = batches[sku]
		if owner and sku==items[0]:
			owner.items = part.items
			if costs: owner.costs = part.costs
			if dates: owner.dates = part.dates
		else:
			_floor_add(part.items,true,_return_point(),0,part.costs,part.dates)

func _return_point() -> Vector3:
	var at = dock()
	if at!=null: return at
	# All delivery bays are blocked. Prefer the warehouse, then the sales floor.
	for z in range(-12,8):
		for x in range(-9,10):
			var point := Vector3(x,0,z)
			if not Layout.walkable(point,0.5,s.upgrades,free_sites(),s.business.grid): continue
			if _free(point,true) and point.distance_to(s.player)>0.85: return point
	# Extreme case with a fully occupied floor. Stack on the delivery pad.
	var top := Layout.dock_point(0)
	for obj in s.floor.values():
		if Vector2(obj.pos.x-top.x,obj.pos.z-top.z).length()<0.93:
			top.y = maxf(top.y,obj.pos.y+0.49)
	return top

func _normalize_cartons() -> bool:
	s.basket.erase("mix")
	for rack in s.racks: rack.angles.fill(0)
	for obj in s.floor.values()+s.hands.values():
		if not obj.items or (obj.has("dates") and obj.dates.size()!=obj.items.size()) or (obj.has("costs") and obj.costs.size()!=obj.items.size()): return false
		obj.angle = 0
		if obj.box and obj.items.count(obj.items[0])!=obj.items.size():
			_sort_cartons(obj.items,obj.get("costs",[]),obj.get("dates",[]),obj)
	return true

func _advance_queue(dt:float):
	var lost := 0
	for id in s.queue.duplicate():
		var g:Dictionary = s.guests[id]
		if not g.has("queue_wait") and g.mode!="ready": continue
		g.queue_wait = float(g.get("queue_wait",0.0)) + dt
		if g.queue_wait<_patience(g): continue
		s.stats.walkouts = int(s.stats.get("walkouts",0))+1
		s.stats.abandoned_value = int(s.stats.get("abandoned_value",0))+cart_total(g)
		_return_basket(g.cart)
		g.cart.clear()
		g.scanned = 0
		g.mode = "leave"
		s.queue.erase(id)
		lost += 1
	if lost>0:
		notice.emit("Ушли из очереди: %d" % lost)
		changed.emit()

func metrics() -> Dictionary:
	var count := 0
	var wrong := 0
	var loose := 0
	for rack in s.racks:
		for i in capacity():
			var sku:String = rack.slots[i]
			if sku!="":
				count += 1
				if sku!=rack.labels[Layout.row_of(i)]:
					wrong += 1
	for obj in s.floor.values():
		if not obj.box:
			loose += 1
	return {"count":count,"wrong":wrong,"loose":loose,
		"fill":roundi(100.0*count/(s.racks.size()*capacity())),
		"order":maxi(0,100-4*wrong-3*loose-2*s.get("mud",{}).size())}

func _finish():
	s.phase = "report"
	if not s.relax:
		Fresh.close_day(self)
		_bill()
		var before := reputation()
		s.reputation = clampi(before+District.rating_change(s.stats,demand_summary(),s.get("mud",{}).size()),0,100)
		s.stats.rating = s.reputation
		s.stats.rating_delta = s.reputation-before
	var row:Dictionary = s.stats.duplicate(true)
	row.day = s.day
	row.cash = s.cash
	s.history.append(row)
	report.emit()

func _assist_queue():
	# Keep the customer's current transaction at till 1 intact.
	if s.queue.size()<2 or not auxiliary(): return
	for g in s.guests.values():
		if g.mode in ["staff","paying"]: return
	for i in range(1,s.queue.size()):
		var id:int = s.queue[i]
		if _is_tutorial_shopper(s.guests[id]): continue
		s.queue.remove_at(i)
		s.guests[id].mode = "staff"
		changed.emit()
		return

func tick(dt:float):
	if s.phase in ["open","closing"]:
		_assist_queue()
		if s.queue: _advance_queue(dt)
		for guest in s.guests.values():
			if guest.mode=="paying":
				guest.service -= dt
				if guest.service<=0:
					_settle(guest,true)
					changed.emit()
			elif guest.mode=="staff" and not auxiliary():
				guest.mode = "queue"
				s.queue.append(guest.id)
				changed.emit()
	if s.phase=="open":
		var active := staffed()
		s.minutes = minf(CLOSE_AT,s.minutes+dt*4.0)
		if s.stats.has("shifts"): _release_crew()
		if active!=staffed(): changed.emit()
		if s.minutes>=CLOSE_AT:
			act("close")
		else:
			s.delay -= dt
			if s.delay<=0 and s.guests.size()<MAX_GUESTS:
				s.delay = rng.randf_range(8,14)/District.traffic(s.day,reputation())/Market.rush(s.day,s.minutes)
				var id:int = s.next
				s.next += 1
				s.guests[id] = {"id":id,"pos":Layout.ENTRANCE,"mode":"enter","cart":[],
					"goal":rng.randi_range(1,3),"scanned":0,"rack":0,"slot":0,
					"mess":rng.randf()<0.31,"target":Vector3(2,0,7.3)}
				if s.stats.has("tutorial") and s.stats.tutorial.shopper==-1:
					s.stats.tutorial.shopper = id
				else:
					District.assign(s,s.guests[id])
				_footprints()
				changed.emit()
	elif s.phase=="closing" and s.guests.is_empty():
		_finish()
		changed.emit()

# Assign a shopping list independently of displayed stock. In-progress saves
# from v0.2 have no plan and receive one for the remaining items on next choice.
func _ensure_plan(g:Dictionary):
	if not g.has("wants"):
		# Offer one predictable transaction using the ordinary shelf and price rules.
		if _is_tutorial_shopper(g) and retail(TUTORIAL_SKU)<=goods[TUTORIAL_SKU].price:
			if inventory_counts()[TUTORIAL_SKU].correct>0:
				g.wants = [{"sku":TUTORIAL_SKU,"limit":goods[TUTORIAL_SKU].price}]
				g.want_index = 0
				g.mess = false
				return
		g.wants = ShiftEconomy.make_plan(goods,s.groups,int(s.day),maxi(0,int(g.goal)-g.cart.size()),rng)
		g.want_index = 0
		if g.has("regular"):
			var profile:Dictionary = District.LOCALS[g.regular]
			g.wants = []
			for sku in profile.list:
				g.wants.append({"sku":sku,"limit":roundi(goods[sku].price*1.2)})
			return
		elif not g.has("style") and customer_style(g.id)==WATCH_STYLE:
			for i in g.wants.size():
				var sku:String = BREAKFAST[i % BREAKFAST.size()]
				g.wants[i] = {"sku":sku,"limit":roundi(goods[sku].price*1.28)}
		elif g.wants and g.cart.is_empty() and s.stats.campaign!="":
			var sku:String = s.stats.campaign
			if inventory_counts()[sku].correct>0 and rng.randf()<0.45:
				g.wants[0] = {"sku":sku,"limit":roundi(goods[sku].price*1.28),"advertised":true}

		if s.day>1 and g.wants and g.has("style"):
			var favorite := Market.favorite(s.day,s.minutes)
			if not g.wants[0].get("advertised",false) and available(favorite) and rng.randf()<0.42:
				g.wants[0] = {"sku":favorite,"limit":goods[favorite].price+2}
			if g.id%3==0:
				for wish in g.wants:
					var other := Market.rival(s.day,wish.sku,goods[wish.sku].price)
					wish.limit = mini(wish.limit,other+1)
		var choices:Array = s.stats.get("deals",{}).keys()+s.stats.get("pairs",{}).keys()
		if g.wants and choices and not g.wants[0].get("advertised",false) and rng.randf()<0.4:
			var offer:String = choices[rng.randi_range(0,choices.size()-1)]
			if inventory_counts()[offer].correct>0:
				g.wants[0] = {"sku":offer,"limit":goods[offer].price}

		# One impulse purchase at most, always drawn from a stocked display.
		var display := rack_index(Layout.PROMO)
		if display>=0 and g.wants.size()+g.cart.size()<3 and rng.randf()<0.32:
			for sku in s.racks[display].slots:
				if sku!="":
					if not g.wants.any(func(w): return w.sku==sku):
						g.wants.append({"sku":sku,"limit":goods[sku].price,"promo":true})
					break

func shift_forecast() -> String:
	return ShiftEconomy.forecast(int(s.day))

func demand_summary(stats:Dictionary={}) -> Dictionary:
	return ShiftEconomy.summary(s.stats if stats.is_empty() else stats)

func _retire_request(g:Dictionary, sku:String, outcome:String):
	ShiftEconomy.register(s.stats,sku,outcome)
	District.remember(s,g,sku,outcome)
	g.want_index += 1

func _choose(g:Dictionary):
	_ensure_plan(g)
	while int(g.want_index)<g.wants.size():
		var request:Dictionary = g.wants[g.want_index]
		var sku:String = request.sku
		var candidates:Array[Vector2i] = []
		for r in s.racks.size():
			if request.get("promo",false) and site_of(r)!=Layout.PROMO: continue
			var slots:Array = s.racks[r].slots
			for slot in capacity():
				if slots[slot]==sku and (not request.get("advertised",false) or s.racks[r].labels[Layout.row_of(slot)]==sku):
					candidates.append(Vector2i(r,slot))
		if candidates.is_empty():
			_retire_request(g,sku,"stock")
			continue
		if retail(sku)>int(request.limit) or cart_total(g)+retail(sku)>g.get("budget",1000000):
			_retire_request(g,sku,"price")
			continue
		var choice:Vector2i = candidates[rng.randi_range(0,candidates.size()-1)]
		if District.LIFE.has(sku):
			for point in candidates:
				if s.racks[point.x].get("dates",{}).get(point.y,INF)<s.racks[choice.x].get("dates",{}).get(choice.y,INF):
					choice = point
		g.rack = choice.x
		g.slot = choice.y
		g.mode = "shop"
		var point := Layout.slot_point(site_of(g.rack),g.slot)+offset(site_of(g.rack))
		g.target = Vector3(point.x,0,point.z+1.12)
		return
	if g.cart.is_empty():
		g.mode = "leave"
	elif auxiliary() and not _is_tutorial_shopper(g) and not s.guests.values().any(func(v): return v.mode in ["staff","paying"]):
		g.mode = "staff"
	else:
		s.queue.append(g.id)
		g.mode = "queue"

func destination(g:Dictionary) -> Vector3:
	match g.mode:
		"leave": return Layout.ENTRANCE+Vector3(0.52,0,0)
		"staff","paying": return Layout.SECOND+Vector3(-1.35,0,0)
		"queue","ready": return Layout.queue_point(s.queue.find(g.id))
	return g.target

func arrived(id:int):
	if not s.guests.has(id):
		return
	var g:Dictionary = s.guests[id]
	match g.mode:
		"enter":
			_choose(g)
		"shop":
			var sku:String = s.racks[g.rack].slots[g.slot]
			var date:int = s.racks[g.rack].get("dates",{}).get(g.slot,0)
			var costs:Dictionary = s.racks[g.rack].get("costs",{})
			var cost:int = costs.get(g.slot,goods[sku].cost if sku!="" else 0)
			if not g.has("wants"):
				# Finish the leg already stored in legacy v1 saves; then make a new plan.
				if sku!="":
					_remove(g.rack,g.slot)
					var legacy_misplaced := false
					if g.mess:
						g.mess = false
						legacy_misplaced = _misplace(g,sku,cost,date)
					if not legacy_misplaced:
						g.cart.append({"sku":sku,"price":retail(sku),"cost":cost,"date":date})
			elif int(g.want_index)<g.wants.size():
				var request:Dictionary = g.wants[g.want_index]
				if sku==request.sku and (not request.get("advertised",false) or s.racks[g.rack].labels[Layout.row_of(g.slot)]==sku):
					if retail(sku)>int(request.limit) or cart_total(g)+retail(sku)>g.get("budget",1000000):
						_retire_request(g,sku,"price")
					else:
						_remove(g.rack,g.slot)
						var misplaced := false
						if g.mess:
							g.mess = false
							misplaced = _misplace(g,sku,cost,date)
						# When misplaced, retry the same wish with mess already cleared.
						if not misplaced:
							g.cart.append({"sku":sku,"price":retail(sku),"cost":cost,"date":date,"promo":site_of(g.rack)==Layout.PROMO})
							_pair_gift(g,sku)
							_pull_forward(g.rack,Layout.row_of(g.slot))
							_retire_request(g,sku,"picked")
			_choose(g)
		"staff":
			g.mode = "paying"
			g.selfpay = not staffed()
			g.service = 3.0+g.cart.size()*0.9 if g.selfpay else (1.1 if s.business.trained.has("cashier") else 1.8)
		"queue":
			if not g.has("queue_wait"): g.queue_wait = 0.0
			if s.queue.front()==id:
				g.mode = "ready"
			else:
				return
		"leave":
			s.guests.erase(id)
	changed.emit()

func _pull_forward(r:int,row:int):
	if not s.business.deep: return
	var rack:Dictionary = s.racks[r]
	for i in range(row*6,row*6+6):
		var back := i+Layout.CAPACITY
		if rack.slots[i]!="" or rack.slots[back]=="": continue
		_put(r,i,rack.slots[back],rack.angles[back],rack.get("costs",{}).get(back,-1),rack.get("dates",{}).get(back,0))
		_remove(r,back)

func _pair_gift(g:Dictionary,sku:String):
	if not s.stats.get("pairs",{}).has(sku): return
	var rack:Dictionary = s.racks[g.rack]
	var pick := -1
	for slot in row_slots(Layout.row_of(g.slot)):
		if rack.slots[slot]!=sku: continue
		var dates:Dictionary = rack.get("dates",{})
		if pick<0 or dates.get(slot,0)<dates.get(pick,0): pick = slot
	if pick<0: return
	g.cart.append({"sku":sku,"price":0,"gift":true,"date":rack.get("dates",{}).get(pick,0),
		"cost":rack.get("costs",{}).get(pick,goods[sku].cost)})
	_remove(g.rack,pick)

func _misplace(g:Dictionary,sku:String,cost:int,date:int) -> bool:
	var rack:Dictionary = s.racks[g.rack]
	if rng.randf()<0.55:
		for i in capacity():
			var label:String = rack.labels[Layout.row_of(i)]
			if accepts(g.rack,sku) and label!="" and label!=sku and fits(g.rack,i,sku):
				_put(g.rack,i,sku,0,cost,date)
				return true
	var point = drop_spot(g.pos+Vector3(0.44,0,0.2),false)
	if point==null:
		return false
	_floor_add([sku],false,point,0,[cost] if cost!=goods[sku].cost else [],[date])
	return true

func save(path:String=FILE) -> bool:
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return false
	var bytes := var_to_bytes(s)
	file.store_line(bytes.hex_encode().sha256_text())
	file.store_buffer(bytes)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(path+".tmp",path)==OK

func _valid_equipment(data:Dictionary) -> bool:
	if not data.upgrades is Dictionary or not data.cart_pos is Vector3: return false
	var up:Dictionary = data.upgrades
	if up.has("cooler")!=(5 in data.groups): return false
	var sites := {}
	for key in up:
		if not Equipment.ITEMS.has(key) or Equipment.conflicts(up,key): return false
		for site in Equipment.SITES.get(key,[]): sites[site] = true
	var normal:int = data.racks.size()-sites.size()
	if normal<10 or normal>12: return false
	for i in data.racks.size():
		var site:int = data.racks[i].get("site",i)
		if site>=12: continue
		if site<0 or sites.has(site): return false
		sites[site] = true
	if not sites.has_all([8,9]) or sites.size()!=data.racks.size(): return false
	for i in data.racks.size():
		if not sites.erase(data.racks[i].get("site",i)): return false
	var occupied := {}
	var cart := {}
	for obj in data.floor.values():
		if obj.has("bay"):
			if not obj.box or obj.has("cart") or not Equipment.bay_allowed(up,obj.bay) or occupied.has(obj.bay): return false
			occupied[obj.bay] = true
		if obj.has("cart"):
			if not obj.box or not up.has("cart") or obj.cart not in [0,1,2] or cart.has(obj.cart): return false
			cart[obj.cart] = true
	for i in cart.size():
		if not cart.has(i): return false
	return true

static func continue_path() -> String:
	for path in [FILE,SUPPLIES_FILE,CARE_FILE,PREVIOUS_FILE,LEGACY_FILE]:
		if FileAccess.file_exists(path): return path
	return FILE

func restore(path:String=FILE) -> bool:
	if path==FILE: path = continue_path()
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>16000000:
		return false
	var checksum := file.get_line()
	var bytes := file.get_buffer(file.get_length()-file.get_position())
	if bytes.hex_encode().sha256_text()!=checksum:
		return false
	var data = bytes_to_var(bytes)
	if not data is Dictionary: return false
	if data.get("version")==1 and data.get("stats") is Dictionary:
		data.version = 2
		data.basket = {}
		data.read = {}
		data.stats.merge(_empty_stats())
		data.stats.legacy = true
	if not data.get("prices") is Dictionary: return false
	if data.get("version")==2:
		data.version = 3
		data.upgrades = {}
		data.cart_pos = Layout.CART_START
		for sku in ["tea","pink","latte"]: data.prices[sku] = goods[sku].price
	if data.get("version")==3: data.version = 4
	# A live store may already have cleaning data, while an older save has none.
	var required := s.keys().filter(func(key): return key not in ["mop_owner","cardboard","cardboard_next","dirty_till","mud","neighbors","reputation","business"])
	if data.get("version") not in [4,5,6,7] or not data.has_all(required):
		return false
	if data.cash<0 or data.racks.size()<10 or data.racks.size()>Layout.RACKS.size():
		return false
	if not data.basket is Dictionary or not data.read is Dictionary or not data.stats is Dictionary: return false
	data.stats.merge({"walkouts":0,"abandoned_value":0,"wages":0,"staff_until":0,"staff_sales":0,"promo_sales":0})
	if not data.stats.has_all(_empty_stats().keys()) or not _valid_equipment(data): return false
	if data.version==4:
		Fresh.stamp_legacy(data)
		data.version = 5
	if data.version==5:
		data.business = Business.initial()
		for sku in goods:
			if not data.prices.has(sku): data.prices[sku] = goods[sku].price
		data.version = 6
	if data.version==6:
		data.version = 7
		data.mop_owner = 0
		if not data.prices.has("wheat"): data.prices.wheat = goods.wheat.price
	if data.get("mop_owner") not in [0,1,2,3,4] or data.hands.has(data.mop_owner): return false
	if not Business.valid(data): return false
	if data.business.get("supplier",0) not in [0,1,2]: return false
	if data.business.get("selfpay",false) and not data.upgrades.has("till"): return false
	for rack in data.racks:
		var expected := Layout.CAPACITY*(2 if data.business.deep else 1)
		if rack.slots.size()!=expected or rack.angles.size()!=expected: return false
	for site in data.business.grid:
		if site not in Layout.MOVABLE or not data.business.grid[site] is Vector3: return false
	var previous := s
	s = data
	if not _normalize_cartons() or not quote(s.basket):
		s = previous
		return false
	changed.emit()
	return true

func _footprints():
	var rain := District.rainy(s.day)
	var entries:int = s.stats.get("entries",0)+1
	s.stats.entries = entries
	if entries%(3 if rain else 6)!=0: return
	if not s.has("mud"): s.mud = {}
	var points := [Vector3(1.85,0,6.58),Vector3(2.23,0,5.92),Vector3(1.68,0,5.17),Vector3(2.45,0,4.59),Vector3(3.19,0,4.12)]
	for i in points.size():
		if not s.mud.has(i) and _free(points[i],false):
			s.mud[i] = points[i]
			return

func next_site() -> int:
	for i in Layout.MOVABLE:
		if rack_index(i)<0 and grid_clear(i,site_at(i)): return i
	return -1

func free_sites() -> Array:
	return Layout.MOVABLE.filter(func(i): return rack_index(i)<0)

func _relocate(a:int,b:int) -> bool:
	if a==b or a not in Layout.MOVABLE or b not in Layout.MOVABLE or s.phase!="prep": return false
	var source := rack_index(a)
	var dest := rack_index(b)
	if source<0: return false
	if dest<0:
		if not _space_clear(b): return false
	else:
		s.racks[dest].site = a
	s.racks[source].site = b
	if dest<0: s.business.grid.erase(a)
	notice.emit("Стеллажи поменялись местами" if dest>=0 else "Стеллаж перенесён")
	return true

func _space_clear(site:int) -> bool:
	var at := site_at(site)
	if not grid_clear(site,at): return false
	for obj in s.floor.values():
		if Layout.blocked(at,obj.pos,1.43,0.48,0.5):
			notice.emit("Уберите товар с места установки")
			return false
	if s.upgrades.has("cart") and Layout.blocked(at,s.cart_pos,1.43,0.48,0.55):
		notice.emit("Отодвиньте тележку")
		return false
	for point in s.get("cardboard",{}).values():
		if Layout.blocked(at,point,1.43,0.48,0.45):
			notice.emit("Уберите картон с места установки")
			return false
	return true

func _straighten(r:int,slot:int) -> bool:
	if r<0 or r>=s.racks.size() or slot<0 or slot>=capacity(): return false
	var rack:Dictionary = s.racks[r]
	var row := Layout.row_of(slot)
	var positions := row_slots(row)
	# Fill front slots first, keeping a matching front for every rear unit.
	var front := []
	var rear := {}
	var label:String = rack.labels[row]
	for col in Layout.LANES:
		var first := front.size()
		for i in range(col,positions.size(),Layout.LANES):
			var source:int = positions[i]
			if rack.slots[source]=="": continue
			var unit := [rack.slots[source],rack.get("costs",{}).get(source,-1),rack.get("dates",{}).get(source,0)]
			if front.size()==first: front.append(unit)
			else: rear[first] = unit
	if not front: return false
	while rear and front.size()<Layout.LANES:
		var key:int = rear.keys().back()
		front.append(rear[key])
		rear.erase(key)
	for i in positions: _remove(r,i)
	rack.labels[row] = label
	if not rack.has("faced"): rack.faced = {}
	rack.faced[row] = true
	for col in front.size():
		var unit:Array = front[col]
		_put(r,positions[col],unit[0],0,unit[1],unit[2])
		if rear.has(col):
			unit = rear[col]
			_put(r,positions[col]+Layout.CAPACITY,unit[0],0,unit[1],unit[2])
	notice.emit("Ряд выровнен")
	return true

func slot_pos(r:int,slot:int) -> Vector3:
	return Layout.display_point(s.racks[r],site_of(r),slot)+offset(site_of(r))

# Accrue operating expenses once. Cash leaves the account on the weekly due date.
func _bill():
	var b:Dictionary = s.business
	s.stats.rent = Business.rent(s)
	s.stats.energy = Business.power(s)
	b.rent += s.stats.rent
	b.energy += s.stats.energy
	if s.day%7==0:
		b.overdue += b.rent+b.energy
		b.rent = 0
		b.energy = 0
		_collect("overdue",b.overdue,"Аренда и свет")
		_collect("debt",Business.PAYMENT,"Платёж по кредиту")
	s.stats.outstanding = b.overdue
	s.stats.debt = b.debt

func _collect(key:String,limit:int,title:String) -> bool:
	var amount := mini(s.cash,mini(limit,s.business[key]))
	if amount<=0: return false
	s.business[key] -= amount
	s.cash -= amount
	s.stats.payments = s.stats.get("payments",0)+amount
	_post(title,-amount)
	return true

func _staff_order(key:String,start:int) -> bool:
	if not Business.ROLES.has(key) or s.relax or s.phase!="prep" or start not in Business.SHIFTS: return false
	if Business.schedule(s,key): return false
	if key=="cashier" and not s.upgrades.has("till"): return false
	if key=="loader" and not (s.upgrades.has("bays") or s.upgrades.has("reserve")): return false
	var role:Array = Business.ROLES[key]
	if not _spend(role[1],"wages"): return false
	if not s.stats.has("shifts"): s.stats.shifts = {}
	s.stats.shifts[key] = {"start":start,"until":start+240,"work":0,
		"pause":0.0,"job":{},"pos":{"stock":Vector3(6,0,-8.6),"loader":Vector3(7,0,-9),"clean":Vector3(4.5,0,6),"cashier":Layout.SECOND}[key]}
	if key=="cashier":
		s.stats.staff_until = start+240
		s.stats.staff_start = start
	_post(role[0]+" · 4 ч",-role[1])
	return true

func _renovate(key:String,index:int) -> bool:
	if s.phase!="prep" or not Business.DECOR.has(key) or index<0 or index>2: return false
	var current:int = s.business.decor.get(key,0)
	if current==index: return false
	var amount:int = Business.DECOR[key][1] if index else 0
	if key=="lights" and current>0: amount = 0
	if not _spend(amount,"investment"): return false
	s.business.decor[key] = index
	if amount: _post(Business.DECOR[key][0]+" · "+Business.DECOR[key][2][index],-amount)
	return true

func restock_draft() -> Dictionary:
	var counts := inventory_counts()
	var candidates := []
	var yesterday:Dictionary = s.history.back() if s.history else {}
	var sales:Dictionary = yesterday.get("sales",{})
	var misses:Dictionary = yesterday.get("demand",{}).get("stock",{})
	for sku in goods:
		if not available(sku): continue
		var stock:int = counts[sku].reserve+counts[sku].shelf
		var target := clampi(sales.get(sku,{}).get("qty",0)+misses.get(sku,0),3,12)
		var shortfall:int = target-stock-Catalog.pack_size(sku)*s.basket.get(sku,0)
		if shortfall>0: candidates.append([sku,shortfall])
	candidates.sort_custom(func(a,b): return a[1]>b[1])
	var draft:Dictionary = s.basket.duplicate()
	var slots := free_docks().size()
	for pair in candidates:
		var sku:String = pair[0]
		for i in ceili(float(pair[1])/Catalog.pack_size(sku)):
			var next := draft.duplicate()
			next[sku] = next.get(sku,0)+1
			var q := quote(next)
			if not q or q.boxes>slots or q.total>s.cash: break
			draft = next
	return draft

func capacity() -> int:
	return Layout.CAPACITY*(2 if s.business.deep else 1)

func row_slots(row:int) -> Array:
	var start := row*Layout.LANES
	var slots := range(start,start+Layout.LANES)
	if s.business.deep:
		for i in Layout.LANES: slots.append(start+i+Layout.CAPACITY)
	return slots

func fits(r:int,slot:int,sku:String) -> bool:
	var rack:Dictionary = s.racks[r]
	if rack.slots[slot]!="" or not accepts(r,sku): return false
	if slot>=Layout.CAPACITY: return rack.slots[slot-Layout.CAPACITY]==sku
	return not s.business.deep or rack.slots[slot+Layout.CAPACITY] in ["",sku]

func offset(site:int) -> Vector3:
	return site_at(site)-Layout.RACKS[site]

func site_at(site:int) -> Vector3:
	return s.business.grid.get(site,Layout.RACKS[site])

func grid_clear(site:int,at:Vector3) -> bool:
	# Leave the east corridor, both optional displays and the annex doorway clear.
	for other in 14:
		if other==site or (other in Layout.MOVABLE and rack_index(other)<0): continue
		if Layout.blocked(at,site_at(other),2.87,2.25,0): return false
	return true

func can_move(site:int,at:Vector3) -> bool:
	if s.phase!="prep" or site not in Layout.MOVABLE or rack_index(site)<0: return false
	if at.y!=0 or at.x< -7.5 or at.x>2.5 or at.z< -6.75 or at.z>4.5: return false
	if at!=at.snapped(Vector3.ONE*0.25) or not grid_clear(site,at): return false
	if s.upgrades.has("cart") and Layout.blocked(at,s.cart_pos,1.43,0.48,0.6): return false
	for obj in s.floor.values():
		if Layout.blocked(at,obj.pos,1.43,0.48,0.52): return false
	for point in s.get("cardboard",{}).values()+s.get("mud",{}).values():
		if Layout.blocked(at,point,1.43,0.48,0.45): return false
	return true

func _sell_rack(r:int) -> bool:
	if s.phase!="prep" or regular_count()<=10 or r<0 or r>=s.racks.size(): return false
	var site := site_of(r)
	if site not in Layout.MOVABLE or s.racks[r].slots.count("")!=capacity(): return false
	# Materialize implicit addresses before removing a middle element.
	for i in s.racks.size(): s.racks[i].site = site_of(i)
	s.racks.remove_at(r)
	s.business.grid.erase(site)
	if not s.relax:
		var price := RACK_PRICE*3/5
		s.cash += price
		s.stats.resale = s.stats.get("resale",0)+price
		_post("Продажа стеллажа",price)
	return true

func _bay_destination(id:int) -> Vector3:
	var p := Layout.bay_point(id)
	return Vector3(p.x,0,p.z)+(Vector3.LEFT if id<9 else Vector3.BACK)*1.12

func _empty_bay() -> int:
	for i in 27:
		if Equipment.bay_allowed(s.upgrades,i) and storage_at("bay",i)<0: return i
	return -1

func find_job(key:String) -> Dictionary:
	if key=="clean":
		for task in care_tasks():
			if task.type in ["cardboard","mud"]:
				return {"type":task.type,"id":task.id,"target":Vector3(task.point.x,0,task.point.z)}
		return {}
	var bay := _empty_bay() if key=="loader" else -1
	if key=="loader" and bay<0: return {}
	for id in s.floor:
		var obj:Dictionary = s.floor[id]
		if not obj.box or obj.has("cart") or obj.has("carrier"): continue
		var pickup:Vector3 = obj.pos
		if obj.has("bay"): pickup = _bay_destination(obj.bay)
		if key=="loader":
			if obj.has("bay") or obj.pos.z> -8.5 or obj.pos.x< -3: continue
			return {"id":id,"bay":bay,"target":pickup,"dest":_bay_destination(bay)}
		var sku:String = obj.items[0]
		var target := facing(sku,pickup)
		if not target or s.racks[target.id].labels[Layout.row_of(target.slot)]!=sku: continue
		var p := site_at(site_of(target.id))
		return {"id":id,"sku":sku,"rack":target.id,"target":pickup,"dest":p+Vector3.BACK*1.22}
	return {}

# While walking, the carton keeps its reserved origin in floor. The carrier
# owns it exclusively. Interrupting a shift releases that reservation in place.
func complete_leg(key:String,reached:bool):
	var shift := Business.schedule(s,key)
	if not Business.active(s,key) or not shift.job: return
	var job:Dictionary = shift.job
	shift.job = {}
	if key=="clean":
		var debris:Dictionary = s.get(job.type,{})
		if reached and debris.erase(job.id):
			shift.work += 1
			changed.emit()
		return
	var box:Dictionary = s.floor.get(job.id,{})
	if not box or not box.box or box.get("carrier",key)!=key: return
	if not reached:
		if box.erase("carrier"): changed.emit()
		return
	if not job.get("carrying",false):
		if key=="stock" and box.items[0]!=job.sku: return
		box.carrier = key
		job.carrying = true
		job.target = job.dest
		shift.job = job
		changed.emit()
		return
	if not box.erase("carrier"): return
	if key=="loader":
		if storage_at("bay",job.bay)==-1:
			box.bay = job.bay
			box.angle = 0
			box.pos = Layout.bay_point(job.bay)
			shift.work += 1
	else:
		var r:int = job.rack
		var rack:Dictionary = s.racks[r]
		for row in Layout.LEVELS:
			if rack.labels[row]!=job.sku: continue
			for i in row_slots(row):
				if not box.items or box.items[0]!=job.sku: break
				if not fits(r,i,job.sku): continue
				var unit := _take_unit(box)
				_put(r,i,job.sku,0,unit.get("costs",[-1])[0],unit.dates[0])
				shift.work += 1
		if box.items.is_empty():
			s.floor.erase(job.id)
			_empty_carton(job.dest)
	changed.emit()

func _release_crew():
	var released := false
	for key in s.stats.get("shifts",{}):
		if Business.active(s,key): continue
		var shift := Business.schedule(s,key)
		if shift.job:
			if shift.job.get("carrying",false):
				s.floor.get(shift.job.id,{}).erase("carrier")
				released = true
			shift.job = {}
	if released: changed.emit()
