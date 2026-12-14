extends RefCounted

const GROUPS = ["Продукты", "Напитки", "Бытовая химия", "Для дома", "Игрушки", "Холодные напитки"]
const COLORS = ["ef7949","159db2","8871d9","d59646","e45a8e","508460"]
const UNLOCK = [0,0,180,240,310]

# Stable SKU, name, department, wholesale, recommended retail, silhouette, packaging, accent.
const ITEMS = [
	["corn","Кукурузные хлопья",0,6,11,"carton","ffb62e","e94b29"],
	["rice","Рис жасмин",0,5,9,"bag","42b58c","f5e4bd"],
	["pasta","Паста фузилли",0,7,12,"carton","294cb1","ffbd30"],
	["beans","Красная фасоль",0,4,8,"tin","c53046","fff09f"],
	["honey","Липовый мёд",0,10,18,"jar","ee8a21","6f402a"],
	["cocoa","Какао",0,8,14,"tin","874636","59cdec"],
	["cola","Кола",1,5,9,"bottle","522931","f53141"],
	["lime","Лимонад лайм",1,4,8,"can","71bf33","fff68d"],
	["orange","Апельсиновый сок",1,7,13,"juice","ff8625","329a52"],
	["water","Родниковая вода",1,3,6,"bottle","68d2fc","026ac9"],
	["milk","Молоко 3,2%",1,6,11,"juice","f1f5ee","4481d5"],
	["berry","Ягодный морс",1,6,12,"can","af3974","ffc7da"],
	["wash","Гель для стирки",2,12,22,"jug","3662d8","ffb537"],
	["glass","Для стёкол",2,8,16,"spray","66c9ef","4b4bbb"],
	["soap","Жидкое мыло",2,6,13,"pump","f8a6c1","d23b78"],
	["soft","Кондиционер",2,10,19,"jug","a68de1","f8ecff"],
	["foam","Чистящая пена",2,7,14,"spray","62bc95","ffe798"],
	["powder","Стиральный порошок",2,13,22,"carton","f0f3f8","38a5cd"],
	["cup","Кружка",3,6,14,"mug","39b3a5","fcf5de"],
	["pot","Кашпо",3,7,15,"pot","e88358","844738"],
	["light","Свеча",3,5,12,"candle","f6dbc0","f59876"],
	["towel","Полотенца",3,8,15,"stack","62bbd3","f9efd8"],
	["bowl","Салатник",3,7,14,"bowl","fec34f","d5542f"],
	["flask","Термос",3,14,26,"flask","3c6579","f2b834"],
	["ball","Мяч",4,9,17,"ball","e85c49","fff4d8"],
	["robot","Робот",4,15,29,"robot","5198e5","faaa32"],
	["bear","Мишка",4,12,24,"bear","bc7045","ffdcb1"],
	["duck","Утёнок",4,6,13,"duck","ffcb32","ee6423"],
	["car","Машинка",4,10,19,"car","d83153","60d1d9"],
	["pyramid","Пирамидка",4,7,15,"rings","57bca1","f9b743"],
	["tea","Чай с грушей",5,7,14,"bottle","508460","f4d276"],
	["pink","Грейпфрут",5,6,12,"can","9a3946","ffd5bc"],
	["latte","Айс-латте",5,9,18,"can","643829","cce3e5"]
]

static func create() -> Dictionary:
	var result := {}
	for row in ITEMS:
		result[row[0]] = {"id":row[0], "title":row[1], "group":row[2], "cost":row[3],
			"price":row[4], "shape":row[5], "main":row[6], "accent":row[7]}
	return result
