extends SceneTree

const Store = preload("res://src/store.gd")
const Rules = preload("res://src/shift_economy.gd")
const SAVE := "user://economy-save.bin"
var checks := 0
var failures := 0

func check(ok:bool,what:String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",what)

func demo_customer(m:RefCounted, id:int, sku:String, limit:int, messy:bool=false) -> Dictionary:
	var shopper:Dictionary = {"id":id,"pos":Vector3(1,0,6),"mode":"enter","cart":[],"goal":1,
		"scanned":0,"rack":0,"slot":0,"mess":messy,"target":Vector3.ZERO,
		"wants":[{"sku":sku,"limit":limit}],"want_index":0}
	m.s.guests[id] = shopper
	return shopper

func erase_sku(m:RefCounted,sku:String):
	for r in m.s.racks.size():
		for i in m.s.racks[r].slots.size():
			if m.s.racks[r].slots[i]==sku: m._remove(r,i)

func scenario(price:int) -> Dictionary:
	var m := Store.new()
	m.s.prices.corn = price
	for i in [9,11,13,16]:
		var id:int = m.s.next
		m.s.next += 1
		var guest := demo_customer(m,id,"corn",i)
		var frames := 0
		while m.s.guests.has(id) and frames<8:
			m.arrived(id)
			if not m.front().is_empty():
				m.act("scan")
				m.act("pay")
			frames += 1
		check(guest.want_index==1 and not m.s.guests.has(id),"candidate is settled exactly once")
	return {"revenue":m.s.stats.revenue,"margin":m.s.stats.revenue-m.s.stats.cost,"sold":m.s.stats.sold,"demand":m.demand_summary()}

func _initialize():
	var cheap := scenario(9)
	var middle := scenario(11)
	var high := scenario(16)
	check(cheap.sold==4 and middle.sold==3 and high.sold==1,"same group buys fewer units when price rises")
	check(cheap.margin==12 and middle.margin==15 and high.margin==10,"mid-price wins margin in this shift; price extremes trade volume against margin")
	check(high.demand.price==3 and high.demand.stock==0,"high price counted only for stocked SKU")
	var missing := Store.new()
	erase_sku(missing,"corn")
	missing.s.prices.corn = 30
	missing._floor_add(["corn"],true,Vector3(1,0,6),0)
	var empty := demo_customer(missing,400,"corn",11)
	missing.arrived(400)
	check(empty.mode=="leave" and missing.demand_summary().stock==1 and missing.demand_summary().price==0,"warehouse stock is not on the shelf; count only the primary constraint")
	check(missing.demand_summary().top_stock=="corn","top item reported")
	var changed := Store.new()
	var shopper := demo_customer(changed,600,"corn",11)
	changed.arrived(600)
	check(shopper.mode=="shop","happy shopper routes to desired SKU")
	changed._remove(shopper.rack,shopper.slot)
	changed.arrived(600)
	check(shopper.mode=="shop" and shopper.want_index==0 and changed.demand_summary().stock==0,"race for last slot retries existing stock")
	changed.s.prices.corn=13
	changed.arrived(600)
	check(changed.demand_summary().price==1 and shopper.cart.is_empty(),"price is revalidated at pickup")
	var quote := Store.new()
	var g := demo_customer(quote,700,"corn",11)
	quote.arrived(700)
	quote.arrived(700)
	quote.s.prices.corn=30
	check(g.cart.size()==1 and g.cart[0].price==11,"price remains fixed after pickup")
	check(quote.save(SAVE),"save wishlist and counters")
	var recovered := Store.new()
	check(recovered.restore(SAVE) and recovered.s==quote.s,"saved session round trips unchanged")
	DirAccess.remove_absolute(SAVE)
	var old := Store.new()
	var orig:Dictionary = old.s.duplicate(true)
	check(old.save(SAVE) and recovered.restore(SAVE) and recovered.s==orig,"legacy save without any telemetry survives exact read")
	DirAccess.remove_absolute(SAVE)
	check(not recovered.demand_summary().tracked,"legacy report falls back safely")
	var reloaded := demo_customer(recovered,701,"corn",11)
	reloaded.erase("wants")
	reloaded.erase("want_index")
	recovered.arrived(701)
	check(reloaded.has("wants") and reloaded.wants.size()==1,"legacy in-flight visitor gets a plan")
	var rng := RandomNumberGenerator.new()
	rng.seed=42
	var food_day := Rules.make_plan(old.goods,[0,1],2,800,rng)
	rng.seed=42
	var drinks_day := Rules.make_plan(old.goods,[0,1],3,800,rng)
	var food_count := 0
	var drinks_count := 0
	for wish in food_day:
		food_count += int(old.goods[wish.sku].group==0)
	for wish in drinks_day:
		drinks_count += int(old.goods[wish.sku].group==1)
	check(food_count>450 and drinks_count>450,"shift profiles change order mix, not just label")
	check(food_day.size()==800 and drinks_day.size()==800,"every visitor request uses an unlocked SKU")
	print("Shift economy: %d checks, %d failed; prices 9/11/16: %d/%d/%d units, margin %d/%d/%d" % [checks,failures,cheap.sold,middle.sold,high.sold,cheap.margin,middle.margin,high.margin])
	quit(1 if failures>0 else 0)
