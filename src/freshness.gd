extends RefCounted
const District = preload("res://src/district.gd")
const L = preload("res://src/layout.gd")

# A date is the last sale day, inclusive. Zero denotes a shelf-stable item.
static func dates(items:Array,day:int) -> Array:
	var result := []
	for sku in items:
		result.append(day+District.LIFE[sku]-1 if District.LIFE.has(sku) else 0)
	return result

static func stamp_legacy(s:Dictionary):
	if s.relax: return
	for rack in s.racks:
		for i in rack.slots.size():
			var sku:String = rack.slots[i]
			if District.LIFE.has(sku):
				if not rack.has("dates"): rack.dates = {}
				rack.dates[i] = s.day+District.LIFE[sku]-1
	for obj in s.floor.values()+s.hands.values():
		obj.dates = dates(obj.items,s.day)
	for guest in s.guests.values():
		for line in guest.cart:
			line.date = dates([line.sku],s.day)[0]

static func list_stock(s:Dictionary) -> Dictionary:
	var stock := {}
	for rack in s.racks:
		for slot in rack.get("dates",{}):
			_count(stock,rack.slots[slot],rack.dates[slot],s.day)
	for obj in s.floor.values()+s.hands.values():
		for i in obj.get("dates",[]).size():
			_count(stock,obj.items[i],obj.dates[i],s.day)
	return stock

static func _count(stock:Dictionary,sku:String,date:int,day:int):
	if date<=0: return
	if not stock.has(sku): stock[sku] = {"last":date,"due":0,"total":0}
	var row:Dictionary = stock[sku]
	row.last = mini(row.last,date)
	row.due += int(date<=day)
	row.total += 1

static func _loss(stats:Dictionary,sku:String,cost:int):
	stats.waste += cost
	stats.discarded[sku] = stats.discarded.get(sku,0)+1

static func close_day(store):
	var s:Dictionary = store.s
	s.stats.waste = 0
	s.stats.discarded = {}
	for r in s.racks.size():
		var rack:Dictionary = s.racks[r]
		for slot in rack.get("dates",{}).keys():
			if rack.dates[slot]>s.day: continue
			var sku:String = rack.slots[slot]
			_loss(s.stats,sku,rack.get("costs",{}).get(slot,store.goods[sku].cost))
			store._remove(r,slot)
	for container in [s.floor,s.hands]:
		for id in container.keys():
			var obj:Dictionary = container[id]
			for i in range(obj.get("dates",[]).size()-1,-1,-1):
				if obj.dates[i]==0 or obj.dates[i]>s.day: continue
				var cost:int = obj.costs.pop_at(i) if obj.has("costs") else -1
				var sku:String = obj.items.pop_at(i)
				obj.dates.remove_at(i)
				_loss(s.stats,sku,cost if cost>=0 else store.goods[sku].cost)
			if not obj.items: container.erase(id)
	# If a lower carton expired, close the gap on the trolley.
	var level := 0
	for i in 3:
		var id:int = store.storage_at("cart",i)
		if id<0: continue
		s.floor[id].cart = level
		s.floor[id].pos = L.cart_point(s.cart_pos,level)
		level += 1
