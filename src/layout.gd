extends RefCounted

const LANES = 6
const LEVELS = 4
const CAPACITY = LANES * LEVELS
const STEP = 0.41
const BASE = 0.28
const PITCH = 0.465
const RACKS = [
	Vector3(-7.45,0,1.35), Vector3(-4.55,0,1.35), Vector3(-0.75,0,1.35), Vector3(2.15,0,1.35),
	Vector3(-7.45,0,-3.15), Vector3(-4.55,0,-3.15), Vector3(-0.75,0,-3.15), Vector3(2.15,0,-3.15),
	Vector3(-0.15,0,-7.12), Vector3(2.75,0,-7.12), Vector3(-7.45,0,-7.12), Vector3(-4.55,0,-7.12),
	Vector3(-3.7,0,4.76), Vector3(-7.3,0,5.55),
	Vector3(-8.52,0,-12.65), Vector3(-5.4,0,-12.65),
	Vector3(-15.08,0,-12.65), Vector3(-12.16,0,-12.65)
]
const PROMO = 12
const COOLER = 13
const SECOND = Vector3(7.0,0,-3.3)
const MOP_STAND = Vector3(6.56,0,-13.21)
const CART_START = Vector3(7.0,0,-10.0)
const BAYS = [Vector3(9.44,0,-9.76),Vector3(-8.52,0,-12.65),Vector3(-5.4,0,-12.65)]

static func bay_offset(id:int) -> Vector3:
	return Vector3((id%3-1)*0.92,0.2+(id%9/3)*0.67,0)

static func bay_point(id:int) -> Vector3:
	var offset := bay_offset(id)
	return BAYS[id/9]+(offset.rotated(Vector3.UP,-PI/2) if id<9 else offset)

static func cart_point(p:Vector3,id:int) -> Vector3:
	return p+Vector3.UP*(0.17+id*0.49)

static func blocked(p:Vector3,at:Vector3,half_x:float,half_z:float,margin:float) -> bool:
	return absf(p.x-at.x)<half_x+margin and absf(p.z-at.z)<half_z+margin
const COUNTER = Vector3(6.95,0,4.35)
const ENTRANCE = Vector3(2,0,10.6)
const SIGN = Vector3(3.75,1.45,8.65)
const START = Vector3(-2.2,0.05,6.7)

static func queue_point(rank: int) -> Vector3:
	return Vector3(5.4,0,4.35-rank*1.04)

static func slot_point(rack:int, slot:int) -> Vector3:
	return RACKS[rack]+Vector3((slot%LANES-2.5)*STEP, BASE+row_of(slot)*PITCH, 0.1)

static func dock_point(i:int) -> Vector3:
	return Vector3(-0.5+(i%6)*1.12,0,-9.6-floori(i/6.0)*1.7)

static func dock_name(point:Vector3) -> String:
	for i in 12:
		if point.is_equal_approx(dock_point(i)): return "Р%02d" % (12-i)
	return ""

static func walkable(p:Vector3, margin:float=0.46,up:Dictionary={},free_sites:Array=[],grid:Dictionary={}) -> bool:
	var west := -16.7 if up.has("wing") and p.z<=-8.0-margin else -10.5
	if p.x<west+margin or p.x>10.5-margin or p.z < -13.45+margin or p.z>8.85-margin:
		return false
	if absf(p.z+7.82)<margin+0.12:
		var entry := absf(p.x-6.7)<=1.52-margin
		var shortcut := up.has("door") and absf(p.x+2.35)<=0.74-margin
		var annex := (up.has("sales") or up.has("reserve")) and absf(p.x+9.65)<=0.8-margin
		if not entry and not shortcut and not annex: return false
	if p.z < -8.0:
		if absf(p.x+3.46)<0.14+margin or p.x>9.9-margin: return false
		if p.x< -3.46 and not (up.has("sales") or up.has("reserve")): return false
	if blocked(p,MOP_STAND,0.42,0.19,margin): return false
	if up.has("till") and blocked(p,SECOND,0.7,1.33,margin): return false
	if up.has("bays") and blocked(p,BAYS[0],0.4,1.45,margin): return false
	if p.z < -11.85+margin and absf(p.x-8.35)<1.18+margin:
		return false
	if absf(p.x-COUNTER.x)<0.68+margin and absf(p.z-COUNTER.z)<1.76+margin:
		return false
	for i in RACKS.size():
		if i>=16 and not up.has("wing"): continue
		if i in free_sites: continue
		if i==PROMO and not up.has("promo"): continue
		if i==COOLER and not up.has("cooler"): continue
		if i>=14 and not (up.has("sales") or up.has("reserve")): continue
		var rack:Vector3 = grid.get(i,RACKS[i])
		if absf(p.z-rack.z)<0.48+margin and absf(p.x-rack.x)<1.43+margin:
			return false
	if p.x< -9.0 and p.z>6.25:
		return false
	return true

const MOVABLE = [0,1,2,3,4,5,6,7,10,11]

static func row_of(slot:int) -> int:
	return (slot%CAPACITY)/LANES

static func display_point(rack:Dictionary,site:int,slot:int) -> Vector3:
	var at := slot_point(site,slot)
	if rack.slots.size()>CAPACITY: at.z += 0.154 if slot<CAPACITY else -0.224
	elif rack.get("faced",{}).has(row_of(slot)): at.z += 0.145
	return at
