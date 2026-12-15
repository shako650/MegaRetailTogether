extends RefCounted

const SEASONS = ["Весна","Лето","Осень","Зима"]
const SUPPLIERS = ["Оптовая база","Садовая","Север"]
const TERMS = ["Базовые цены","Свежие товары −1 ₽, прочие +1 ₽","Напитки и заморозка −1 ₽, прочие +1 ₽"]
const SPECIAL = [[],[6,7,8],[1,5,9]]

static func season(day:int) -> int:
	return ((day-1)/7)%4

static func rush(day:int,minute:float) -> float:
	if day==1: return 1.0
	if minute>=540 and minute<630: return 1.35
	if minute>=1020 and minute<1140: return 1.65 if day%7 in [5,6] else 1.4
	return 1.0

static func favorite(day:int,minute:float) -> String:
	if day%7==0: return "chocolate"
	if minute<630: return "baton"
	if minute>=1020: return "pizza"
	return ["apple","ice","croissant","mandarin"][season(day)]

static func rival(day:int,sku:String,price:int) -> int:
	return maxi(1,price+posmod(sku.hash()+day*7,5)-2)

static func supplier_delta(index:int,group:int) -> int:
	if not index: return 0
	return -1 if group in SPECIAL[index] else 1
