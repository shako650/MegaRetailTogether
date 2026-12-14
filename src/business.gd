extends RefCounted

const LOAN = 600
const FEE = 60
const PAYMENT = 220
const ROLES = {
	"cashier":["Кассир",18,"Принимает оплату на второй кассе"],
	"loader":["Грузчик",12,"Переносит коробки в ячейки склада"],
	"stock":["Выкладчик",22,"Пополняет подписанные ряды из коробок"],
	"clean":["Уборщик",10,"Убирает картон и моет пол"]
}
const SHIFTS = [540,960]
const TRAINING = 95
const DECOR = {
	"walls":["Стены",60,["Сливочный","Шалфей","Терракота"]],
	"floor":["Пол",90,["Терраццо","Дуб","Графит"]],
	"lights":["Свет",110,["Штатный","Тёплый","Нейтральный"]]
}
const FITTINGS = ["Корзины для хлеба","Ящики для овощей","Молочная витрина","Морозильные полки","Полки для снеков"]

static func initial() -> Dictionary:
	return {"rent":0,"energy":0,"debt":0,"overdue":0,"trained":{},"decor":{},"grid":{},"deep":false}

static func rent(s:Dictionary) -> int:
	return 10+int(s.upgrades.has("sales") or s.upgrades.has("reserve"))*6+int(s.upgrades.has("wing"))*6

static func power(s:Dictionary) -> int:
	var load := 4+2*int(s.upgrades.has("cooler"))+int(s.upgrades.has("till"))
	load += 2*int(8 in s.groups)+3*int(9 in s.groups)
	return load+int(s.upgrades.has("wing"))+2*int(s.business.decor.get("lights",0)>0)

static func extra_costs(row:Dictionary) -> int:
	return row.get("rent",0)+row.get("energy",0)+row.get("interest",0)

static func financing(row:Dictionary) -> int:
	return row.get("borrowed",0)+row.get("resale",0)-row.get("payments",0)

static func valid(data:Dictionary) -> bool:
	var b = data.get("business")
	if not b is Dictionary or not b.has_all(initial().keys()): return false
	for key in ["rent","energy","debt","overdue"]:
		if not b[key] is int or b[key]<0: return false
	if b.debt>LOAN+FEE or not b.decor is Dictionary or not b.grid is Dictionary: return false
	if not b.deep is bool or not b.trained is Dictionary: return false
	for key in b.trained:
		if not ROLES.has(key) or b.trained[key]!=true: return false
	var shifts = data.stats.get("shifts",{})
	if not shifts is Dictionary: return false
	for key in shifts:
		var shift = shifts[key]
		if not ROLES.has(key) or not shift is Dictionary: return false
		if not shift.has_all(["start","until","pos","pause","work","job"]): return false
		if shift.start not in SHIFTS or shift.until!=shift.start+240 or not shift.pos is Vector3: return false
		if not shift.job is Dictionary or not shift.work is int or shift.work<0: return false
		if shift.job and not shift.job.get("target") is Vector3: return false
		if shift.job.get("carrying",false) and data.floor.get(shift.job.get("id"),{}).get("carrier")!=key: return false
	for id in data.floor:
		var obj:Dictionary = data.floor[id]
		if obj.has("carrier"):
			var job:Dictionary = shifts.get(obj.carrier,{}).get("job",{})
			if not job.get("carrying",false) or job.get("id")!=id: return false
	for key in b.decor:
		if not DECOR.has(key) or b.decor[key] not in [0,1,2]: return false
	return true

static func schedule(s:Dictionary,key:String) -> Dictionary:
	return s.stats.get("shifts",{}).get(key,{})

static func active(s:Dictionary,key:String) -> bool:
	var shift := schedule(s,key)
	return s.phase=="open" and shift and s.minutes>=shift.start and s.minutes<shift.until
