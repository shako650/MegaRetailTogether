extends "res://src/mesh_kit.gd"

const WHITE = "fffae5"
const INK = "243344"
const FACE = Vector3(PI/2,0,0)
var meshes := {}

func build(goods:Dictionary):
	for key in goods:
		_product(goods[key])
		meshes[key] = bake()
	_crate()
	meshes.crate = bake()

func _badge(y:float,z:float,ink:String):
	cyl(Vector3(0,y,z),0.137,0.008,WHITE,FACE)
	cyl(Vector3(0,y,z+0.006),0.093,0.008,ink,FACE)
	box(Vector3(0,y,z+0.013),Vector3(0.055,0.024,0.008),WHITE,Vector3(0,0,0.4))

func _product(data:Dictionary):
	var a:String = data.main
	var b:String = data.accent
	var kind:String = data.shape
	match kind:
		"carton","bag","juice":
			var h := 0.32 if kind=="juice" else 0.365
			box(Vector3(0,h/2,0),Vector3(0.266,h,0.18),a)
			box(Vector3(0,h*0.78,0),Vector3(0.269,0.046,0.184),b)
			box(Vector3(0,h*0.13,0),Vector3(0.269,0.029,0.183),b)
			box(Vector3(-0.02,h*0.78,0.093),Vector3(0.16,0.013,0.005),WHITE)
			_badge(h*0.455,0.093,b)
			if kind=="juice":
				cyl(Vector3(0.063,h+0.018,0),0.078,0.036,b)
			if kind=="bag":
				box(Vector3(0,h,0),Vector3(0.28,0.032,0.05),b)
		"can","tin","jar","flask":
			var d:float = {"can":0.165,"tin":0.23,"jar":0.216,"flask":0.18}[kind]
			var h:float = {"can":0.299,"tin":0.245,"jar":0.225,"flask":0.33}[kind]
			cyl(Vector3(0,h/2,0),d,h,a)
			cyl(Vector3(0,h*0.49,0),d+0.004,h*0.46,b)
			cyl(Vector3(0,0.012,0),d+0.006,0.024,"d8ded9")
			cyl(Vector3(0,h,0),d+0.008,0.07 if kind in ["jar","flask"] else 0.018,b if kind in ["jar","flask"] else "dadee2")
			_badge(h*0.5,d/2,a)
		"bottle","spray","jug","pump":
			var d := 0.181 if kind=="bottle" else 0.225
			cyl(Vector3(0,0.117,0),d,0.234,a)
			part("taper",Vector3(0,0.262,0),Vector3(d,0.065,d),a)
			cyl(Vector3(0,0.31,0),0.094,0.053,a)
			cyl(Vector3(0,0.345,0),0.109,0.05,b)
			cyl(Vector3(0,0.135,0),d+0.003,0.134,b)
			_badge(0.136,d/2,a)
			if kind=="jug":
				box(Vector3(0.116,0.235,0),Vector3(0.072,0.12,0.055),b)
			if kind in ["spray","pump"]:
				box(Vector3(-0.034,0.378,0),Vector3(0.17,0.045,0.06),b)
			if kind=="spray":
				box(Vector3(-0.086,0.329,0),Vector3(0.028,0.085,0.04),a,Vector3(0,0,-0.5))
		"mug","pot","bowl","candle":
			var d := 0.318 if kind=="bowl" else 0.246
			var h := 0.155 if kind=="bowl" else 0.216
			part("taper",Vector3(0,h/2,0),Vector3(d,h,d),a,Vector3(PI,0,0))
			cyl(Vector3(0,h,0),d*0.91,0.005,b)
			if kind=="mug":
				for y in [0.075,0.19]:
					box(Vector3(0.133,y,0),Vector3(0.092,0.028,0.035),a)
				box(Vector3(0.17,0.133,0),Vector3(0.03,0.131,0.035),a)
			if kind=="candle":
				cyl(Vector3(0,h+0.023,0),0.014,0.043,INK)
		"stack":
			for i in 4:
				box(Vector3(0,0.033+0.066*i,0),Vector3(0.31,0.064,0.208),a if i%2 else b)
			box(Vector3.ZERO+Vector3.UP*0.135,Vector3(0.042,0.27,0.21),WHITE)
		"ball":
			ball(Vector3(0,0.152,0),Vector3.ONE*0.308,a)
			cyl(Vector3(0,0.152,0),0.31,0.051,b,Vector3(0,0,0.51))
		"rings":
			for i in 5:
				cyl(Vector3(0,0.031+0.061*i,0),0.31-0.045*i,0.062,[a,b,"dd5263","378abd",b][i])
		"car":
			box(Vector3(0,0.093,0),Vector3(0.33,0.094,0.178),a)
			box(Vector3(-0.015,0.166,0),Vector3(0.178,0.086,0.166),b)
			for x in [-0.109,0.109]:
				cyl(Vector3(x,0.06,0),0.119,0.199,INK,FACE)
				cyl(Vector3(x,0.06,0),0.056,0.203,WHITE,FACE)
		"bear","robot","duck":
			var shape := "box" if kind=="robot" else "sphere"
			part(shape,Vector3(0,0.125,0),Vector3(0.219,0.204,0.183),a)
			part(shape,Vector3(0,0.274,0),Vector3(0.241,0.17,0.18),a)
			for sign_x in [-1,1]:
				if kind=="bear":
					ball(Vector3(sign_x*0.089,0.347,0),Vector3.ONE*0.096,a)
				ball(Vector3(sign_x*0.051,0.286,0.086),Vector3.ONE*0.033,INK)
				part(shape,Vector3(sign_x*0.067,0.045,0.044),Vector3(0.105,0.09,0.14),b)
				part(shape,Vector3(sign_x*0.129,0.145,0),Vector3(0.062,0.132,0.103),a)
			box(Vector3(0,0.243,0.099),Vector3(0.107,0.033,0.065),b)

func _crate():
	box(Vector3(0,0.22,0),Vector3(0.75,0.44,0.56),"c88b55")
	box(Vector3(0,0.446,0),Vector3(0.76,0.018,0.57),"e3ad71")
	box(Vector3(0,0.346,0),Vector3(0.134,0.226,0.577),"f1cb85")
	box(Vector3(0,0.456,0),Vector3(0.134,0.014,0.577),"f1cb85")
	for dir in [-1,1]:
		box(Vector3(0.194,0.21,dir*0.284),Vector3(0.24,0.158,0.01),WHITE)
		for i in 7:
			box(Vector3(0.112+0.024*i,0.211,dir*0.292),Vector3(0.008+i%2*0.008,0.089,0.01),INK)
		for x in [-0.27,-0.16]:
			box(Vector3(x,0.203,dir*0.286),Vector3(0.022,0.13,0.01),"71432d")
			part("cone",Vector3(x,0.289,dir*0.286),Vector3(0.086,0.069,0.016),"71432d")
