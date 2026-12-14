extends SceneTree
# Run -- write with the legacy project, copy the test save to this project’s user://, then run without flags.
const Store = preload("res://src/store.gd")
const PATH = "user://test-v01-to-v02.sav"

func _initialize():
	var s := Store.new()
	var writing := "write" in OS.get_cmdline_user_args()
	if writing:
		for command in [["rack"],["unlock",4],["order","bear"],["price","bear",39],["lift",2],["turn"],["slot",10,0]]:
			if not s.callv("act",command):
				printerr("FAIL command ",command)
				quit(1)
				return
		if not s.save(PATH):
			quit(1)
			return
	else:
		if not s.restore(PATH):
			printerr("FAIL load")
			quit(1)
			return
		DirAccess.remove_absolute(PATH)
	# The old digest covers only the v1 fields. Discard v2 bookkeeping on a copy.
	var state:Dictionary = s.s.duplicate(true)
	if state.version in [3,4]:
		state.version = 2
		state.erase("cart_pos")
		state.erase("upgrades")
		for sku in ["tea","pink","latte"]: state.prices.erase(sku)
		for rack in state.racks: rack.erase("site")
		for key in ["staff_until","staff_sales","wages","promo_sales"]: state.stats.erase(key)
	if state.version==2:
		if state.basket or state.read or state.stats.campaign or state.stats.advertising:
			quit(1)
			return
		state.version = 1
		state.erase("basket")
		state.erase("read")
		for field in ["ledger","sales","advertising","campaign","legacy","walkouts","abandoned_value"]:
			state.stats.erase(field)
	var digest := var_to_bytes(state).hex_encode().sha256_text()
	print("Transfer ",digest," cash ",s.s.cash," racks ",s.s.racks.size(),
		" first SKU ",s.s.racks[10].slots[0]," rot ",s.s.racks[10].angles[0],
		" price ",s.s.prices.bear," remaining ",s.hand().items.size())
	# Expected state recorded on 06a3283 using the pinned Godot build.
	var expected := "1ce7fafbf866fdf07c151499fbb6482d3b83a78a41504a4ba54a515054fd6044"
	quit(0 if digest==expected else 1)
