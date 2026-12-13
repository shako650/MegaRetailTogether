extends SceneTree
# Run this file once with -- write from the v0.1 project and once from v0.2.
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
	var digest := var_to_bytes(s.s).hex_encode().sha256_text()
	print("Transfer ",digest," cash ",s.s.cash," racks ",s.s.racks.size(),
		" first SKU ",s.s.racks[10].slots[0]," rot ",s.s.racks[10].angles[0],
		" price ",s.s.prices.bear," remaining ",s.hand().items.size())
	# Expected state recorded on 06a3283 using the pinned Godot build.
	var expected := "1ce7fafbf866fdf07c151499fbb6482d3b83a78a41504a4ba54a515054fd6044"
	quit(0 if digest==expected else 1)
