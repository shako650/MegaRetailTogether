extends RefCounted

# A request is generated before looking at shelves. Change these tables to tune
# willingness to pay or the mix between days, without changing scene logic.
const PROFILE_NAMES := ["Обычный спрос", "День продуктов", "День напитков"]
const WEIGHTS := [[52,43,20,16,16,15,28,23,26,17,18],[74,28,17,14,13,10,37,29,25,24,17],[27,74,16,13,16,28,18,24,23,15,26]]
const SKU_WEIGHTS := [5,4,4,3,2,2]
const PRICE_TOLERANCE := [97,105,114,128,147,165]

static func profile_index(day:int) -> int:
	return [0,1,2,0,2,1,0][posmod(day-1,7)]

static func forecast(day:int) -> String:
	return PROFILE_NAMES[profile_index(day)]

static func _roll(weights:Array, rng:RandomNumberGenerator) -> int:
	var total := 0
	for weight in weights:
		total += int(weight)
	var pick := rng.randi_range(1,maxi(total,1))
	for i in weights.size():
		pick -= int(weights[i])
		if pick<=0:
			return i
	return 0

static func make_plan(goods:Dictionary, groups:Array, day:int, count:int, rng:RandomNumberGenerator) -> Array:
	var result := []
	var rows: Array = WEIGHTS[profile_index(day)]
	var enabled := []
	var weights := []
	for group in groups:
		if int(group)>=0 and int(group)<rows.size():
			enabled.append(int(group))
			weights.append(rows[group])
	if enabled.is_empty():
		return result
	for i in count:
		var group:int = enabled[_roll(weights,rng)]
		var candidates := []
		var rank := []
		for sku in goods:
			if int(goods[sku].group)==group:
				rank.append(SKU_WEIGHTS[candidates.size()%SKU_WEIGHTS.size()])
				candidates.append(sku)
		if candidates.is_empty():
			continue
		var sku:String = candidates[_roll(rank,rng)]
		var tolerance:int = PRICE_TOLERANCE[rng.randi_range(0,PRICE_TOLERANCE.size()-1)]
		var limit := maxi(1, roundi(float(goods[sku].price*tolerance)/100.0))
		result.append({"sku":sku,"limit":limit})
	return result

static func register(stats:Dictionary, sku:String, result:String):
	# Attach lazily: old v1 saves and earlier reports are unchanged when read.
	if not stats.has("demand"):
		stats.demand = {"stock":{},"price":{},"picked":{}}
	var bucket:Dictionary = stats.demand[result]
	bucket[sku] = int(bucket.get(sku,0))+1

static func _total(values:Dictionary) -> int:
	var n := 0
	for value in values.values():
		n += int(value)
	return n

static func _top(values:Dictionary) -> String:
	var keys := values.keys()
	keys.sort()
	var winner := ""
	var count := 0
	for sku in keys:
		if int(values[sku])>count:
			winner = sku
			count = int(values[sku])
	return winner

static func summary(stats:Dictionary) -> Dictionary:
	var demand:Dictionary = stats.get("demand",{})
	var stock:Dictionary = demand.get("stock",{})
	var price:Dictionary = demand.get("price",{})
	var picked:Dictionary = demand.get("picked",{})
	return {"stock":_total(stock),"price":_total(price),"picked":_total(picked),
		"top_stock":_top(stock),"top_price":_top(price),"tracked":not demand.is_empty()}
