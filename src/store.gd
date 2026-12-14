extends RefCounted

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
const FILE = "user://retail_v5.sav"
const RACK_PRICE = 160
const MIX_PRICE = 56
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
	s = {"version":5,"upgrades":{},"cart_pos":Layout.CART_START,"basket":{},"read":{},"cash":1000,"day":1,"relax":relax,"phase":"prep","minutes":480.0,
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
	_floor_add(["lime","corn","pasta","milk","beans","water"],true,Layout.dock_point(5),0)

func tutorial_step() -> String:
	var progress:Dictionary = s.stats.get("tutorial",{})
	if progress.is_empty(): return ""
	match s.phase:
		"report": return "report"
		"open","closing":
			if progress.served: return "finish" if s.phase=="open" else ""
			if not front().is_empty():
				return "register_hands" if hand() else "checkout"
			return "wait" if s.phase=="open" else ""
	if progress.stocked and progress.ordered: return "open"
	if not progress.ordered: return "order"
	var held := hand()
	if held:
		return "shelf" if held.items[0]==TUTORIAL_SKU else "free_hands"
	return "pickup"

func tutorial_box() -> Dictionary:
	for task in supplies():
		if task.type=="box" and not task.mixed and task.sku==TUTORIAL_SKU: return task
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
	slots.resize(Layout.CAPACITY)
	slots.fill("")
	var angles := []
	angles.resize(Layout.CAPACITY)
	angles.fill(0)
	var rack := {"slots":slots,"angles":angles,"labels":["","","",""]}
	if site>=0: rack.site = site
	s.racks.append(rack)

func _put(r:int,slot:int,sku:String,turn:int,cost:int=-1,date:int=0):
	var rack:Dictionary = s.racks[r]
	var row := floori(slot/float(Layout.LANES))
	if rack.labels[row]=="":
		rack.labels[row] = sku
	rack.slots[slot] = sku
	rack.angles[slot] = turn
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
	var row := floori(slot/float(Layout.LANES))
	for col in Layout.LANES:
		if rack.slots[row*Layout.LANES+col]!="":
			return
	rack.labels[row] = ""

func _floor_add(items:Array,box:bool,at:Vector3,angle:int,costs:Array=[],dates:Array=[]):
	var id:int = s.next
	s.next += 1
	s.floor[id] = {"items":items, "box":box, "pos":at, "angle":angle}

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
		if Layout.walkable(point,0.5 if box else 0.23,s.upgrades,free_sites()) and _free(point,box):
			return point
	return null

func dock() -> Variant:
	for i in DOCKS:
		var at := Layout.dock_point(DOCKS-1-i)
		if _free(at,true):
			return at
	return null

# Every mixed order is worth exactly MIX_PRICE at catalog cost. Reachable subtotals
# prevent a random choice from leaving an impossible remainder for the last items.
func _mixed_items(pool:Array) -> Array:
	var reachable := [{0:true}]
	for count in 7:
		var sums := {}
		for subtotal in reachable[count]:
			for id in pool:
				var amount:int = subtotal+goods[id].cost
				if amount<=MIX_PRICE:
					sums[amount] = true
		reachable.append(sums)
	var result := []
	var remaining := MIX_PRICE
	for i in 8:
		var options := []
		for id in pool:
			if i==1 and result[0]==id: continue
			if reachable[7-i].has(remaining-goods[id].cost):
				options.append(id)
		if options.is_empty(): return []
		var unit:String = options[rng.randi_range(0,options.size()-1)]
		result.append(unit)
		remaining -= goods[unit].cost
	return result

func supply_price(sku:String) -> int:
	return goods[sku].cost+District.supply_change(s.day,goods.keys().find(sku))

func retail(sku:String) -> int:
	var price:int = s.prices[sku]
	return maxi(1,roundi(price*0.8)) if s.stats.get("deals",{}).has(sku) else price

func reputation() -> int:
	return s.get("reputation",50)

func box_cost(sku:String) -> int:
	if s.relax: return 0
	return MIX_PRICE if sku=="mix" else supply_price(sku)*6

func available(sku:String) -> bool:
	return sku=="mix" or (goods.has(sku) and goods[sku].group in s.groups)

func free_docks() -> Array:
	var result := []
	for i in DOCKS:
		var point := Layout.dock_point(DOCKS-1-i)
		if _free(point,true): result.append(point)
	return result

func order_line_total(sku:String,qty:int) -> int:
	return qty*(box_cost(sku)-6) if not s.relax and sku!="mix" and qty>=3 else qty*box_cost(sku)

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
	var pool := []
	for sku in goods:
		if available(sku): pool.append(sku)
	var contents := []
	for sku in draft:
		for i in draft[sku]:
			var units := _mixed_items(pool) if sku=="mix" else [sku,sku,sku,sku,sku,sku]
			if units.is_empty(): return false
			contents.append(units)
	if not _spend(q.total,"purchases"): return false
	var index := 0
	for sku in draft:
		var qty:int = draft[sku]
		var costs := []
		if sku!="mix" and not s.relax:
			var paid:int = order_line_total(sku,qty)/(6*qty)
			if paid!=goods[sku].cost:
				costs.resize(6)
				costs.fill(paid)
		for n in qty:
			_floor_add(contents[index],true,points[index],0,costs.duplicate())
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
	return stats.revenue-stats.cost-stats.get("waste",0)-stats.get("advertising",0)-stats.get("wages",0)

func delta(stats:Dictionary) -> int:
	return stats.revenue-stats.purchases-stats.investment-stats.get("advertising",0)-stats.get("wages",0)

func inventory_counts() -> Dictionary:
	var counts := {}
	for sku in goods: counts[sku] = {"shelf":0,"reserve":0,"correct":0}
	for rack in s.racks:
		for j in Layout.CAPACITY:
			var sku:String = rack.slots[j]
			if sku=="" : continue
			counts[sku].shelf += 1
			if rack.labels[j/Layout.LANES]==sku: counts[sku].correct += 1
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
		for slot in Layout.CAPACITY:
			var sku:String = rack.slots[slot]
			if sku!="" and rack.labels[slot/Layout.LANES]!=sku:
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
		if not Layout.walkable(at,0.35,s.upgrades,free_sites()): continue
		if points.values().any(func(other): return at.distance_squared_to(other)<0.42): continue
		if not _free(at,false): continue
		var id:int = s.get("cardboard_next",0)
		points[id] = at
		s.cardboard_next = id+1
		return

func supplies() -> Array:
	var result := []
	if hand():
		result.append({"type":"fill","id":LOCAL,"sku":hand().items[0],"units":hand().items.size(),"mixed":hand().items.count(hand().items[0])!=hand().items.size()})
	for id in s.floor:
		var obj:Dictionary = s.floor[id]
		if obj.box:
			result.append({"type":"box","id":id,"sku":obj.items[0],"units":obj.items.size(),"mixed":obj.items.count(obj.items[0])!=obj.items.size(),"point":obj.pos+Vector3.UP*0.52})
	return result

# Choose a stock task without moving any inventory. Prefer items ready to place
# over mixed boxes where the player would have to sort other items first.
func replenishment_task(sku:String) -> Dictionary:
	if hand():
		if hand().items[0]==sku:
			return {"type":"fill","sku":sku}
		return {}
	var best := {}
	var best_depth := 2147483647
	for task in supplies():
		var depth:int = s.floor[task.id].items.find(sku)
		if depth>=0 and depth<best_depth:
			best = task
			best_depth = depth
	if best_depth==0: return best
	for task in chores():
		if task.sku==sku: return task
	return best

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
			for i in Layout.LANES:
				var slot:int = row*Layout.LANES+i
				if rack.slots[slot]!="": continue
				var at := slot_pos(r,slot)
				var d := from.distance_squared_to(at)+(10000.0 if label=="" else 0.0)
				if d<score:
					best = {"type":"fill","sku":sku,"id":r,"slot":slot,"point":at+Vector3.UP*0.19}
					score = d
				break
	return best

func task_active(task:Dictionary) -> bool:
	if task.is_empty(): return false
	if task.type=="mud": return s.get("mud",{}).has(task.id)
	if task.type=="cardboard": return s.get("cardboard",{}).has(task.id)
	if task.type=="wipe": return can_wipe()
	if task.type in ["floor","box"]: return s.floor.has(task.id)
	if task.type=="fill":
		return hand() and hand().items[0]==task.sku and task.has("slot") and s.racks[task.id].slots[task.slot]=="" and s.racks[task.id].labels[task.slot/Layout.LANES] in ["",task.sku]
	if task.id>=s.racks.size(): return false
	var rack:Dictionary = s.racks[task.id]
	return rack.slots[task.slot]==task.sku and rack.labels[task.slot/Layout.LANES]!=task.sku

func site_of(index:int) -> int:
	return s.racks[index].get("site",index)

func regular_count() -> int:
	return s.racks.size()-int(s.upgrades.has("promo"))-int(s.upgrades.has("cooler"))-2*int(s.upgrades.has("sales"))

func rack_index(site:int) -> int:
	for i in s.racks.size():
		if site_of(i)==site: return i
	return -1

func accepts(r:int,sku:String) -> bool:
	match site_of(r):
		Layout.COOLER: return goods[sku].group in [1,5]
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
	_floor_add(box.items,true,at,3 if kind=="bay" and index<9 else 0,box.get("costs",[]),box.get("dates",[]))
	s.floor[s.next-1][kind] = index
	s.hands.erase(actor)
	return true

func roll_cart(at:Vector3) -> bool:
	if not s.upgrades.has("cart") or hand(): return false
	at.y = 0
	if not Layout.walkable(at,0.54,s.upgrades,free_sites()): return false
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

func staffed() -> bool:
	return s.phase=="open" and s.minutes<s.stats.staff_until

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
	match op:
		"relocate":
			if not a is int or not b is int or not _relocate(a,b): return false
		"straighten":
			if held or not a is int or not b is int or not _straighten(a,b): return false
		"mop":
			if held or not s.get("mud",{}).erase(a): return false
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
			if not s.upgrades.has("till") or s.phase!="open" or staffed() or s.minutes>=CLOSE_AT: return false
			var until := minf(CLOSE_AT,s.minutes+Equipment.HOURS*60)
			var fee := hire_cost()
			if not _spend(fee,"wages"): return false
			s.stats.staff_until = until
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
		"price":
			if not goods.has(a) or goods[a].group not in s.groups or not b is int or b<1 or b>goods[a].price*3:
				return false
			s.prices[a] = b
			if b==1: s.stats.get("deals",{}).erase(a)
		"unlock":
			if not a is int or a<0 or a>=Catalog.UNLOCK.size() or a in s.groups:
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
			if site<0 or not _space_clear(site) or not _spend(RACK_PRICE,"investment"):
				return false
			_add_rack(site)
			_post("Стеллаж № %d" % s.racks.size(),-RACK_PRICE)
		"lift","unpack":
			if not held.is_empty() or not s.floor.has(a):
				return false
			var obj:Dictionary = s.floor[a]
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
		"turn":
			if held.is_empty():
				return false
			held.angle = (held.angle+1)%4
		"slot":
			if not a is int or a<0 or a>=s.racks.size() or not b is int or b<0 or b>=Layout.CAPACITY:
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
				if sku!="" or not accepts(a,held.items[0]):
					return false
				var unit := _take_unit(held)
				var placed:String = unit.items[0]
				_put(a,b,placed,held.angle,unit.get("costs",[-1])[0],unit.get("dates",[0])[0])
				if s.stats.has("tutorial") and placed==TUTORIAL_SKU and rack.labels[b/Layout.LANES]==placed:
					s.stats.tutorial.stocked = true
				if held.items.is_empty():
					s.hands.erase(actor)
					if held.box:
						_empty_carton(Layout.slot_point(site_of(a),b)+Vector3(0,0,1.05))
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
		"scan","pay","serve":
			var guest := front()
			if guest.is_empty() or guest.cart.is_empty() or not held.is_empty():
				return false
			if op=="scan":
				if guest.scanned>=guest.cart.size():
					return false
				guest.scanned += 1
			else:
				if op=="serve": guest.scanned = guest.cart.size()
				if guest.scanned!=guest.cart.size():
					return false
				_settle(guest,false)
		_:
			return false
	changed.emit()
	sound.emit("pay" if op=="serve" else op)
	return true

func _settle(guest:Dictionary,automatic:bool):
	var total := cart_total(guest)
	s.cash += total
	s.stats.revenue += total
	s.stats.visits += 1
	s.stats.sold += guest.cart.size()
	for line in guest.cart:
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
	if automatic: s.stats.staff_sales += 1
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
			for i in Layout.CAPACITY:
				if rack.slots[i]=="" and rack.labels[floori(i/float(Layout.LANES))]==line.sku:
					_put(r,i,line.sku,0,line.get("cost",-1),line.get("date",0))
					placed = true
					break
			if placed: break
		if not placed:
			overflow.append(line.sku)
			dates.append(line.get("date",0))
			costs.append(line.get("cost",-1))
	if overflow.is_empty(): return
	var at = dock()
	if at==null:
		# A full loading area already has a nearby item blocking a dock.
		# Add returns to that item (or pack the loose unit with them).
		for item in s.floor.values():
			for i in DOCKS:
				var radius := 0.46+(0.46 if item.box else 0.19)
				if item.pos.distance_squared_to(Layout.dock_point(i))<radius*radius:
					if item.has("costs") or costs.any(func(cost): return cost>=0):
						if not item.has("costs"):
							item.costs = []
							item.costs.resize(item.items.size())
							item.costs.fill(-1)
						item.costs.append_array(costs)
					if not item.has("dates"): item.dates = Fresh.dates(item.items,s.day)
					item.dates.append_array(dates)
					item.items.append_array(overflow)
					item.box = true
					return
	_floor_add(overflow,true,at,0,costs,dates)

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
		for i in Layout.CAPACITY:
			var sku:String = rack.slots[i]
			if sku!="":
				count += 1
				if sku!=rack.labels[floori(i/float(Layout.LANES))]:
					wrong += 1
	for obj in s.floor.values():
		if not obj.box:
			loose += 1
	return {"count":count,"wrong":wrong,"loose":loose,
		"fill":roundi(100.0*count/(s.racks.size()*Layout.CAPACITY)),
		"order":maxi(0,100-4*wrong-3*loose-2*s.get("mud",{}).size())}

func _finish():
	s.phase = "report"
	if not s.relax:
		Fresh.close_day(self)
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
	if s.queue.size()<2 or not staffed(): return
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
			elif guest.mode=="staff" and not staffed():
				guest.mode = "queue"
				s.queue.append(guest.id)
				changed.emit()
	if s.phase=="open":
		var active := staffed()
		s.minutes = minf(CLOSE_AT,s.minutes+dt*4.0)
		if active and not staffed(): changed.emit()
		if s.minutes>=CLOSE_AT:
			act("close")
		else:
			s.delay -= dt
			if s.delay<=0 and s.guests.size()<MAX_GUESTS:
				s.delay = rng.randf_range(8,14)/District.traffic(s.day,reputation())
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

		if g.wants and s.stats.get("deals",{}) and not g.wants[0].get("advertised",false) and rng.randf()<0.4:
			var choices:Array = s.stats.deals.keys()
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
			for slot in Layout.CAPACITY:
				if slots[slot]==sku and (not request.get("advertised",false) or s.racks[r].labels[slot/Layout.LANES]==sku):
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
		var point := Layout.slot_point(site_of(g.rack),g.slot)
		g.target = Vector3(point.x,0,point.z+1.12)
		return
	if g.cart.is_empty():
		g.mode = "leave"
	elif staffed() and not _is_tutorial_shopper(g) and not s.guests.values().any(func(v): return v.mode in ["staff","paying"]):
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
				if sku==request.sku and (not request.get("advertised",false) or s.racks[g.rack].labels[g.slot/Layout.LANES]==sku):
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
							_retire_request(g,sku,"picked")
			_choose(g)
		"staff":
			g.mode = "paying"
			g.service = 1.8
		"queue":
			if not g.has("queue_wait"): g.queue_wait = 0.0
			if s.queue.front()==id:
				g.mode = "ready"
			else:
				return
		"leave":
			s.guests.erase(id)
	changed.emit()

func _misplace(g:Dictionary,sku:String,cost:int,date:int) -> bool:
	var rack:Dictionary = s.racks[g.rack]
	if rng.randf()<0.55:
		for i in Layout.CAPACITY:
			var label:String = rack.labels[floori(i/float(Layout.LANES))]
			if accepts(g.rack,sku) and label!="" and label!=sku and rack.slots[i]=="":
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
	for path in [FILE,CARE_FILE,PREVIOUS_FILE,LEGACY_FILE]:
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
	var required := s.keys().filter(func(key): return key not in ["cardboard","cardboard_next","dirty_till","mud","neighbors","reputation"])
	if data.get("version") not in [4,5] or not data.has_all(required):
		return false
	if data.cash<0 or data.racks.size()<10 or data.racks.size()>Layout.RACKS.size():
		return false
	if not data.basket is Dictionary or not data.read is Dictionary or not data.stats is Dictionary: return false
	data.stats.merge({"walkouts":0,"abandoned_value":0,"wages":0,"staff_until":0,"staff_sales":0,"promo_sales":0})
	if not data.stats.has_all(_empty_stats().keys()) or not _valid_equipment(data): return false
	if data.version==4:
		Fresh.stamp_legacy(data)
		data.version = 5
	var previous := s
	s = data
	if not quote(s.basket):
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
		if rack_index(i)<0: return i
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
	notice.emit("Стеллажи поменялись местами" if dest>=0 else "Стеллаж перенесён")
	return true

func _space_clear(site:int) -> bool:
	var at:Vector3 = Layout.RACKS[site]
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
	if r<0 or r>=s.racks.size() or slot<0 or slot>=Layout.CAPACITY: return false
	var rack:Dictionary = s.racks[r]
	var row:int = slot/Layout.LANES
	var start:int = row*Layout.LANES
	var units := []
	var label:String = rack.labels[row]
	for i in range(start,start+Layout.LANES):
		if rack.slots[i]=="": continue
		units.append([rack.slots[i],rack.get("costs",{}).get(i,-1),rack.get("dates",{}).get(i,0)])
		_remove(r,i)
	if not units: return false
	rack.labels[row] = label
	if not rack.has("faced"): rack.faced = {}
	rack.faced[row] = true
	for i in units.size():
		_put(r,start+i,units[i][0],0,units[i][1],units[i][2])
	notice.emit("Ряд выровнен")
	return true

func slot_pos(r:int,slot:int) -> Vector3:
	return Layout.display_point(s.racks[r],site_of(r),slot)
