extends RefCounted

const L = preload("res://src/layout.gd")
const ITEMS = {
	"cart":["Грузовая тележка",95,"Три коробки за рейс. Стоянка у разгрузки."],
	"bays":["Складской стеллаж",125,"Девять подписанных мест у правой стены склада."],
	"promo":["Акционный торец",185,"У первого прохода. Выложите один товар для спонтанных покупок."],
	"cooler":["Холодильник у входа",245,"24 места для напитков. Откроет чай, грейпфрут и айс-латте."],
	"door":["Боковая дверь",145,"Прямой проход на склад слева от холодильников."],
	"till":["Вторая касса",320,"Справа в зале. Кассира можно вызвать на четыре часа."],
	"sales":["Соседнее помещение · зал",480,"Два стеллажа и ещё 48 мест. Вход в дальнем левом углу."],
	"wing":["Западное крыло",520,"Ещё два стеллажа за соседним залом. Аренда и свет +7 ₽ в день."],
	"reserve":["Соседнее помещение · склад",390,"18 ячеек для коробок. Вход в дальнем левом углу."],
}
const WAGE = 18
const HOURS = 4
const SITES = {"promo":[12],"cooler":[13],"sales":[14,15],"wing":[16,17]}

static func conflicts(up:Dictionary,key:String) -> bool:
	if key=="wing": return not up.has("sales")
	return (key=="sales" and up.has("reserve")) or (key=="reserve" and up.has("sales"))

static func occupied(key:String,p:Vector3) -> bool:
	for site in SITES.get(key,[]):
		if L.blocked(p,L.RACKS[site],1.43,0.48,0.47): return true
	match key:
		"cart": return L.blocked(p,L.CART_START,0.49,0.4,0.47)
		"bays": return L.blocked(p,L.BAYS[0],0.4,1.44,0.47)
		"till": return L.blocked(p,L.SECOND,1.36,1.36,0.5)
	return false

static func bay_allowed(up:Dictionary,id:int) -> bool:
	return id>=0 and id<27 and up.has("bays" if id<9 else "reserve")

static func address(id:int) -> String:
	return ["А","Б","В"][id/9]+str(id%9+1)
