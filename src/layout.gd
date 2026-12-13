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
	Vector3(-0.75,0,-7.12), Vector3(2.15,0,-7.12), Vector3(-7.45,0,-7.12), Vector3(-4.55,0,-7.12)
]
const COUNTER = Vector3(6.95,0,4.35)
const ENTRANCE = Vector3(2,0,10.6)
const SIGN = Vector3(3.75,1.45,8.65)
const START = Vector3(-2.2,0.05,6.7)

static func queue_point(rank: int) -> Vector3:
	return Vector3(5.4,0,4.35-rank*1.04)

static func slot_point(rack:int, slot:int) -> Vector3:
	return RACKS[rack]+Vector3((slot%LANES-2.5)*STEP, BASE+floori(float(slot)/LANES)*PITCH, 0.1)

static func dock_point(i:int) -> Vector3:
	return Vector3(-0.5+(i%6)*1.12,0,-9.6-floori(i/6.0)*1.7)

static func walkable(p:Vector3, margin:float=0.46) -> bool:
	if absf(p.x)>10.5-margin or p.z < -13.45+margin or p.z>8.85-margin:
		return false
	if absf(p.z+7.82) < margin+0.12 and absf(p.x-6.7)>1.52-margin:
		return false
	if p.z < -8.0 and (p.x < -1.65+margin or p.x>9.9-margin):
		return false
	if p.z < -11.85+margin and absf(p.x-8.35)<1.18+margin:
		return false
	if absf(p.x-COUNTER.x)<0.68+margin and absf(p.z-COUNTER.z)<1.76+margin:
		return false
	for rack in RACKS:
		if absf(p.z-rack.z)<0.48+margin and absf(p.x-rack.x)<1.43+margin:
			return false
	if p.x< -9.0 and (p.z>6.25 or p.z< -5.8):
		return false
	return true
