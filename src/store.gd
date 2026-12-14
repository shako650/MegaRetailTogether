extends RefCounted

const Catalog = preload("res://src/catalog.gd")
const Layout = preload("res://src/layout.gd")
const ShiftEconomy = preload("res://src/shift_economy.gd")
const FILE = "user://retail_v1.sav"
const RACK_PRICE = 160
const MIX_PRICE = 56
const DOCKS = 12
const MAX_GUESTS = 6
const OPEN_AT = 540.0
const CLOSE_AT = 1200.0
const LOCAL = 1
const QUEUE_PATIENCE = 28.0
const QUEUE_WARNING = 9.0

signal changed
signal sound(cue:String)
signal report
signal notice(message:String)

var goods := Catalog.create()
var s:Dictionary
var rng := RandomNumberGenerator.new()

func _init(relax:bool=false):
	var prices := {}
	for sku in goods:
		prices[sku] = goods[sku].price
	s = {"version":1,"cash":1000,"day":1,"relax":relax,"phase":"prep","minutes":480.0,
		"prices":prices,"groups":[0,1],"racks":[],"floor":{},"hands":{},"next":1,
		"guests":{},"queue":[],"delay":0.0,"stats":_empty_stats(),"history":[],
		"player":Layout.START,"yaw":0.0,"pitch":-0.09}
	if relax:
		s.groups = [0,1,2,3,4]
	for r in 10:
		_add_rack()
		for row in Layout.LEVELS:
			var first:int = (r*3+row)%6
			var index:int = first+6 if (r==1 or r==3 or r==6 or r>=8) else first
			var sku:String = Catalog.ITEMS[index][0]
			for col in (3+(r*7+row*5)%4):
				_put(r,row*Layout.LANES+col,sku,0)
	# A starter shipment is part of the starting stock.
	_floor_add(["lime","corn","pasta","milk","beans","water"],true,Layout.dock_point(5),0)

func _empty_stats() -> Dictionary:
	return {"revenue":0,"purchases":0,"investment":0,"sold":0,"cost":0,"visits":0,
		"walkouts":0,"abandoned_value":0}

func _add_rack():
	var slots := []
	slots.resize(Layout.CAPACITY)
	slots.fill("")
	var angles := []
	angles.resize(Layout.CAPACITY)
	angles.fill(0)
	s.racks.append({"slots":slots,"angles":angles,"labels":["","","",""]})

func _put(r:int,slot:int,sku:String,turn:int):
	var rack:Dictionary = s.racks[r]
	var row := floori(slot/float(Layout.LANES))
	if rack.labels[row]=="":
		rack.labels[row] = sku
	rack.slots[slot] = sku
	rack.angles[slot] = turn

func _remove(r:int,slot:int):
	var rack:Dictionary = s.racks[r]
	rack.slots[slot] = ""
	rack.angles[slot] = 0
	var row := floori(slot/float(Layout.LANES))
	for col in Layout.LANES:
		if rack.slots[row*Layout.LANES+col]!="":
			return
	rack.labels[row] = ""

func _floor_add(items:Array,box:bool,at:Vector3,angle:int):
	var id:int = s.next
	s.next += 1
	s.floor[id] = {"items":items, "box":box, "pos":at, "angle":angle}

func hand(actor:int=LOCAL) -> Dictionary:
	return s.hands.get(actor,{})

func _free(at:Vector3, box:bool) -> bool:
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
		if Layout.walkable(point,0.5 if box else 0.23) and _free(point,box):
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

func _order(sku:String) -> bool:
	var mixed := sku=="mix"
	var pool := []
	for id in goods:
		if goods[id].group in s.groups:
			pool.append(id)
	if not mixed and sku not in pool:
		return false
	var at = dock()
	if at==null:
		notice.emit("Освободите место в зоне разгрузки")
		return false
	var units := _mixed_items(pool) if mixed else [sku,sku,sku,sku,sku,sku]
	if units.is_empty(): return false
	var total:int = MIX_PRICE if mixed else goods[sku].cost*6
	if s.relax: total = 0
	if not _spend(total,"purchases"):
		return false
	_floor_add(units,true,at,0)
	notice.emit("Доставлено на склад  ·  %d шт." % units.size() + ("   −%d ₽" % total if total else ""))
	return true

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
		"order":
			if not a is String or not _order(a):
				return false
		"price":
			if not goods.has(a) or goods[a].group not in s.groups or not b is int or b<1 or b>goods[a].price*3:
				return false
			s.prices[a] = b
		"unlock":
			if not a is int or a<0 or a>=Catalog.GROUPS.size() or a in s.groups:
				return false
			if not _spend(Catalog.UNLOCK[a],"investment"):
				return false
			s.groups.append(a)
		"rack":
			if s.racks.size()>=Layout.RACKS.size() or not _spend(RACK_PRICE,"investment"):
				return false
			_add_rack()
		"lift","unpack":
			if not held.is_empty() or not s.floor.has(a):
				return false
			var obj:Dictionary = s.floor[a]
			if op=="unpack" and obj.box:
				s.hands[actor] = {"box":false,"items":[obj.items.pop_front()],"angle":0}
				if obj.items.is_empty():
					s.floor.erase(a)
			else:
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
				s.hands[actor] = {"box":false,"items":[held.items.pop_front()],"angle":0}
			else:
				s.hands.erase(actor)
			if not held.items.is_empty():
				_floor_add(held.items,held.box,point,held.angle)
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
				_remove(a,b)
			else:
				if sku!="":
					return false
				_put(a,b,held.items.pop_front(),held.angle)
				if held.items.is_empty():
					s.hands.erase(actor)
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
		"scan","pay","checkout":
			var guest := front()
			if guest.is_empty() or guest.cart.is_empty() or not held.is_empty():
				return false
			if op=="scan":
				if guest.scanned>=guest.cart.size():
					return false
				guest.scanned += 1
			else:
				if op=="checkout":
					guest.scanned = guest.cart.size()
				if guest.scanned!=guest.cart.size():
					return false
				var total := receipt(guest)
				s.cash += total
				s.stats.revenue += total
				s.stats.visits += 1
				s.stats.sold += guest.cart.size()
				for line in guest.cart:
					s.stats.cost += goods[line.sku].cost
				guest.cart.clear()
				s.queue.pop_front()
				guest.mode = "leave"
				notice.emit("Оплачено   +%d ₽" % total)
		_:
			return false
	changed.emit()
	sound.emit("pay" if op=="checkout" else op)
	return true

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
	var remaining := QUEUE_PATIENCE
	for id in s.queue:
		var g:Dictionary = s.guests[id]
		remaining = minf(remaining, QUEUE_PATIENCE-float(g.get("queue_wait",0.0)))
	return maxf(0.0,remaining)

# A shopper owns its basket until payment or abandonment. Return each unit
# exactly once to a matching shelf or to a recoverable warehouse box.
func _return_basket(cart:Array):
	var overflow := []
	for line in cart:
		var placed := false
		for r in s.racks.size():
			var rack:Dictionary = s.racks[r]
			for i in Layout.CAPACITY:
				if rack.slots[i]=="" and rack.labels[floori(i/float(Layout.LANES))]==line.sku:
					_put(r,i,line.sku,0)
					placed = true
					break
			if placed: break
		if not placed: overflow.append(line.sku)
	if overflow.is_empty(): return
	var at = dock()
	if at==null:
		# A full loading area already has a nearby item blocking a dock.
		# Add returns to that item (or pack the loose unit with them).
		for item in s.floor.values():
			for i in DOCKS:
				var radius := 0.46+(0.46 if item.box else 0.19)
				if item.pos.distance_squared_to(Layout.dock_point(i))<radius*radius:
					item.items.append_array(overflow)
					item.box = true
					return
	_floor_add(overflow,true,at,0)

func _advance_queue(dt:float):
	var lost := 0
	for id in s.queue.duplicate():
		var g:Dictionary = s.guests[id]
		if not g.has("queue_wait") and g.mode!="ready": continue
		g.queue_wait = float(g.get("queue_wait",0.0)) + dt
		if g.queue_wait<QUEUE_PATIENCE: continue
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
		"order":maxi(0,100-4*wrong-3*loose)}

func _finish():
	s.phase = "report"
	var row:Dictionary = s.stats.duplicate(true)
	row.day = s.day
	row.cash = s.cash
	s.history.append(row)
	report.emit()

func tick(dt:float):
	if s.phase in ["open","closing"] and not s.queue.is_empty():
		_advance_queue(dt)
	if s.phase=="open":
		s.minutes = minf(CLOSE_AT,s.minutes+dt*4.0)
		if s.minutes>=CLOSE_AT:
			act("close")
		else:
			s.delay -= dt
			if s.delay<=0 and s.guests.size()<MAX_GUESTS:
				s.delay = rng.randf_range(8,14)
				var id:int = s.next
				s.next += 1
				s.guests[id] = {"id":id,"pos":Layout.ENTRANCE,"mode":"enter","cart":[],
					"goal":rng.randi_range(1,3),"scanned":0,"rack":0,"slot":0,
					"mess":rng.randf()<0.31,"target":Vector3(2,0,7.3)}
				changed.emit()
	elif s.phase=="closing" and s.guests.is_empty():
		_finish()
		changed.emit()

# Assign a shopping list independently of displayed stock. In-progress saves
# from v0.2 have no plan and receive one for the remaining items on next choice.
func _ensure_plan(g:Dictionary):
	if not g.has("wants"):
		g.wants = ShiftEconomy.make_plan(goods,s.groups,int(s.day),maxi(0,int(g.goal)-g.cart.size()),rng)
		g.want_index = 0

func shift_forecast() -> String:
	return ShiftEconomy.forecast(int(s.day))

func demand_summary() -> Dictionary:
	return ShiftEconomy.summary(s.stats)

func _retire_request(g:Dictionary, sku:String, outcome:String):
	ShiftEconomy.register(s.stats,sku,outcome)
	g.want_index += 1

func _choose(g:Dictionary):
	_ensure_plan(g)
	while int(g.want_index)<g.wants.size():
		var request:Dictionary = g.wants[g.want_index]
		var sku:String = request.sku
		var candidates:Array[Vector2i] = []
		for r in s.racks.size():
			var slots:Array = s.racks[r].slots
			for slot in Layout.CAPACITY:
				if slots[slot]==sku:
					candidates.append(Vector2i(r,slot))
		if candidates.is_empty():
			_retire_request(g,sku,"stock")
			continue
		if int(s.prices[sku])>int(request.limit):
			_retire_request(g,sku,"price")
			continue
		var choice:Vector2i = candidates[rng.randi_range(0,candidates.size()-1)]
		g.rack = choice.x
		g.slot = choice.y
		g.mode = "shop"
		var point := Layout.slot_point(g.rack,g.slot)
		g.target = Vector3(point.x,0,point.z+1.12)
		return
	if g.cart.is_empty():
		g.mode = "leave"
	else:
		s.queue.append(g.id)
		g.mode = "queue"

func destination(g:Dictionary) -> Vector3:
	match g.mode:
		"leave": return Layout.ENTRANCE+Vector3(0.52,0,0)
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
			if not g.has("wants"):
				# Finish the leg already stored in legacy v1 saves; then make a new plan.
				if sku!="":
					_remove(g.rack,g.slot)
					var legacy_misplaced := false
					if g.mess:
						g.mess = false
						legacy_misplaced = _misplace(g,sku)
					if not legacy_misplaced:
						g.cart.append({"sku":sku,"price":s.prices[sku]})
			elif int(g.want_index)<g.wants.size():
				var request:Dictionary = g.wants[g.want_index]
				if sku==request.sku:
					if int(s.prices[sku])>int(request.limit):
						_retire_request(g,sku,"price")
					else:
						_remove(g.rack,g.slot)
						var misplaced := false
						if g.mess:
							g.mess = false
							misplaced = _misplace(g,sku)
						# When misplaced, retry the same wish with mess already cleared.
						if not misplaced:
							g.cart.append({"sku":sku,"price":s.prices[sku]})
							_retire_request(g,sku,"picked")
			_choose(g)
		"queue":
			if not g.has("queue_wait"): g.queue_wait = 0.0
			if s.queue.front()==id:
				g.mode = "ready"
			else:
				return
		"leave":
			s.guests.erase(id)
	changed.emit()

func _misplace(g:Dictionary,sku:String) -> bool:
	var rack:Dictionary = s.racks[g.rack]
	if rng.randf()<0.55:
		for i in Layout.CAPACITY:
			var label:String = rack.labels[floori(i/float(Layout.LANES))]
			if label!="" and label!=sku and rack.slots[i]=="":
				_put(g.rack,i,sku,0)
				return true
	var point = drop_spot(g.pos+Vector3(0.44,0,0.2),false)
	if point==null:
		return false
	_floor_add([sku],false,point,0)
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

func restore(path:String=FILE) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>16000000:
		return false
	var checksum := file.get_line()
	var bytes := file.get_buffer(file.get_length()-file.get_position())
	if bytes.hex_encode().sha256_text()!=checksum:
		return false
	var data = bytes_to_var(bytes)
	if not data is Dictionary or data.get("version")!=1 or not data.has_all(s.keys()):
		return false
	if data.cash<0 or data.racks.size()<10 or data.racks.size()>Layout.RACKS.size():
		return false
	s = data
	changed.emit()
	return true
