extends RefCounted

const WEEK = ["Понедельник","Вторник","Среда","Четверг","Пятница","Суббота","Воскресенье"]
const LIFE = {"milk":3,"latte":2,"orange":4,"berry":5,
	"baton":2,"rye":3,"bun":2,"roll":2,"bagel":3,"croissant":2,
	"apple":5,"pear":4,"mandarin":6,"tomato":4,"cucumber":4,"carrot":6,
	"kefir":4,"yogurt":5,"cream":5,"butter":9,"cheese":8,"curd":3,
	"dumplings":14,"peas":12,"fries":12,"pizza":10,"ice":10,"cherry":12}
# Each regular gets a single time window. Other visitors use the remaining outfits.
const LOCALS = {
	"watch":{"style":7,"time":540,"title":"Мужчина с часами","list":["milk","corn"],"budget":26,"wait":26.0},
	"bag":{"style":6,"time":600,"title":"Соседка с сумкой","list":["rice","milk"],"budget":21,"wait":36.0},
	"family":{"style":3,"time":780,"title":"За покупками для семьи","list":["pasta","orange","beans","milk"],"budget":48,"wait":32.0},
	"evening":{"style":9,"time":1030,"title":"После работы","list":["cola","pasta"],"budget":24,"wait":20.0}
}
const OUTFITS = [0,1,2,4,5,8,10,11]

static func weekday(day:int) -> String:
	return WEEK[(day-1)%7]

static func rainy(day:int) -> bool:
	return (day*13+day/3)%11 in [1,4,8]

static func traffic(day:int,reputation:int) -> float:
	var weekday_rate:float = [1.0,0.94,0.97,1.0,1.1,1.27,1.15][(day-1)%7]
	return weekday_rate*(0.75+0.005*reputation)

static func supply_change(day:int,index:int) -> int:
	if day==1: return 0
	var rate := (day*3+index*5+day/7)%11
	return -1 if rate<=2 else (1 if rate>=9 else 0)

static func assign(s:Dictionary,g:Dictionary):
	g.style = OUTFITS[g.id%OUTFITS.size()]
	if not s.stats.has("seen"): s.stats.seen = {}
	for key in LOCALS:
		var profile:Dictionary = LOCALS[key]
		if s.stats.seen.has(key) or s.minutes<profile.time: continue
		s.stats.seen[key] = true
		var memory:Dictionary = s.get("neighbors",{}).get(key,{})
		# Disappointed customers skip a day after repeated misses.
		if memory.get("skip",0)==s.day: continue
		g.regular = key
		g.goal = profile.list.size()
		g.style = profile.style
		g.budget = profile.budget
		g.patience = profile.wait
		g.mess = false
		return

static func remember(s:Dictionary,g:Dictionary,sku:String,result:String):
	if not g.has("regular") or sku not in LOCALS[g.regular].list: return
	if not s.has("neighbors"): s.neighbors = {}
	var memory:Dictionary = s.neighbors.get(g.regular,{"misses":0})
	s.neighbors[g.regular] = memory
	if result=="picked":
		if memory.get("sku","")==sku:
			memory.clear()
			memory.misses = 0
	elif not g.has("disappointed"):
		g.disappointed = true
		memory.sku = sku
		memory.reason = result
		memory.misses += 1
		if memory.misses>=2:
			memory.skip = s.day+1
			memory.misses = 0

static func rating_change(stats:Dictionary,demand:Dictionary,marks:int) -> int:
	var served:int = stats.visits
	var lost:int = stats.walkouts
	if served+lost+demand.stock+demand.price==0: return 0
	return clampi(ceili(served/4.0)-lost*2-ceili((demand.stock+demand.price)/3.0)-mini(2,marks/2),-6,5)
