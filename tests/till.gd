extends RefCounted

# Simulations without input still pass each item through the public commands.
static func finish(model) -> bool:
	while model.act("scan"): pass
	return model.act("pay")
