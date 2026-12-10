extends Node3D

const G = preload("res://lessons/resection/scripts/geometry.gd")
const WALL := "dddcd2"
const TRIM := "84978d"
const OAK := "c19866"
const METAL := "596b66"
const BOARD_Z := -2.87

func build() -> void:
	# An open front and roof keep the measuring rig visible from above.
	G.box(self, Vector3(0,-0.145,0), Vector3(7.64,0.27,6.36), "65786d")
	G.box(self, Vector3(0,-0.035,0), Vector3(7.62,0.07,6.34), "b9ac91")
	var planks := ["d5c7a8", "d1c2a4", "ccbea2", "d9c9aa"]
	for row in 16:
		for col in 5:
			var left := maxf(-3.8, -3.8 + 1.9*col - (row%2)*0.95)
			var right := minf(3.8, -3.8 + 1.9*(col+1) - (row%2)*0.95)
			if right > left:
				G.box(self, Vector3((left+right)/2,0, -3.15+(row+0.5)*0.394), Vector3(right-left-0.009,0.02,0.386), planks[(row*7+col*3)%4])
	G.box(self, Vector3(0,1.67,-3.085),Vector3(7.6,3.34,0.13), WALL)
	G.box(self, Vector3(0,0.43,-3.01),Vector3(7.59,0.86,0.05),"b0bfb0")
	G.box(self, Vector3(0,0.86,-2.985),Vector3(7.59,0.045,0.065),TRIM)
	G.box(self, Vector3(0,0.085,-2.97),Vector3(7.59,0.16,0.09),TRIM)
	G.box(self, Vector3(-3.73,0.53,0.04),Vector3(0.14,1.06,6.23),"b0bfb0")
	G.box(self, Vector3(-3.70,3.15,0.04),Vector3(0.18,0.38,6.24), WALL)
	for z in [-2.98,-1.04,0.91,3.03]:
		G.box(self,Vector3(-3.72,2.02,z),Vector3(0.16,2.0,0.16), WALL)
	for z in [-2.01,-0.06,1.97]:
		window(z)
	blackboard()
	clock_face()
	# The cutaway retains the section of ceiling carrying the mounting bracket.
	G.box(self,Vector3(-2.35,3.37,0.32),Vector3(2.84,0.12,0.69),"c3c9bb")
	G.box(self,Vector3(-2.35,3.285,0.32),Vector3(2.84,0.06,0.095),"8b9a90")
	G.box(self,Vector3(-1.34,3.235,0.32),Vector3(0.28,0.05,0.23),METAL)
	G.cylinder(self,Vector3(-1.34,3.22,0.32),Vector3(-1.34,3.11,0.32),0.044,"52615d")
	G.cylinder(self,Vector3(-1.34,3.12,0.32),Vector3(-1.34,3.05,0.32),0.029,"98a7a0")
	for x in [-1.47,-1.21]:
		G.box(self,Vector3(x,2.995,0.32),Vector3(0.025,0.15,0.042),METAL)
	G.box(self,Vector3(-1.34,3.06,0.32),Vector3(0.284,0.035,0.05),METAL)
	for x in [-2.45,-0.42,1.70]:
		for z in [1.25,2.47]:
			desk(x,z)
	lectern()
	G.box(self,Vector3(2.97,1.84,-2.99),Vector3(0.54,0.73,0.04),"b49d77")
	for i in 2:
		G.box(self,Vector3(2.97,1.72+i*0.25,-2.962),Vector3(0.39,0.18,0.012),"f2e8c9")
		for j in 2:
			G.box(self,Vector3(2.94,1.70+i*0.25+j*0.04,-2.952),Vector3(0.25,0.012,0.007),TRIM)

func window(z: float) -> void:
	var w := 1.87
	var glass := G.box(self,Vector3(-3.75,2.01,z),Vector3(0.045,1.87,w),"bdd5d3")
	glass.material_override = G.material("b2ccce",true)
	for y in [1.06,2.34,2.97]:
		G.box(self,Vector3(-3.68,y,z),Vector3(0.105,0.055,w), "f1ead9")
	for offset in [-w/2,0.0,w/2]:
		G.box(self,Vector3(-3.68,2.02,z+offset),Vector3(0.10,1.87,0.05),"f1ead9")
	G.box(self,Vector3(-3.62,1.045,z),Vector3(0.29,0.07,w+0.08), OAK)

func blackboard() -> void:
	G.box(self,Vector3(-0.25,1.8,BOARD_Z-0.075),Vector3(4.75,1.64,0.12), "7a6953")
	G.box(self,Vector3(-0.25,1.8,BOARD_Z-0.016),Vector3(4.62,1.51,0.032), "315a51")
	G.box(self,Vector3(-0.25,0.967,BOARD_Z+0.025),Vector3(4.88,0.065,0.17), OAK)
	for i in 3:
		G.box(self,Vector3(0.96+i*0.12,1.015,BOARD_Z+0.07),Vector3(0.088,0.016,0.023),"f2e8cf")
	G.box(self,Vector3(-1.54,1.035,BOARD_Z+0.056),Vector3(0.23,0.066,0.08),"b19467")
	# A small chalk coordinate sketch in the far-left corner.
	var origin := Vector3(-2.33,1.31,BOARD_Z+0.005)
	for end in [Vector3(0.43,0,0),Vector3(0.0,0.35,0),Vector3(0.32,0.22,0)]:
		G.cylinder(self,origin,origin+end,0.007,"8caaa0")
	G.label(self,"O",origin+Vector3(-0.047,-0.037,0),0.075,"b0c5b9")

func clock_face() -> void:
	var p := Vector3(2.94,2.65,-2.985)
	G.cylinder(self,p,p+Vector3.BACK*0.058,0.237,METAL)
	p.z += 0.062
	G.cylinder(self,p,p+Vector3.BACK*0.01,0.207,"f5eedb")
	p.z += 0.018
	for i in 12:
		var d := Vector3(sin(i*TAU/12),cos(i*TAU/12),0)
		G.cylinder(self,p+0.163*d,p+0.187*d,0.007,METAL)
	G.cylinder(self,p,p+Vector3(-0.08,0.084,0),0.012,METAL)
	G.cylinder(self,p,p+Vector3(0.052,0.145,0),0.008,METAL)

func desk(x: float,z: float) -> void:
	var p := Vector3(x,0,z)
	G.box(self,p+Vector3(0,0.75,0),Vector3(1.15,0.067,0.52),OAK)
	G.box(self,p+Vector3(0,0.61,0),Vector3(1.03,0.21,0.42),"b49d78")
	for dx in [-0.47,0.47]:
		for dz in [-0.16,0.16]:
			G.box(self,p+Vector3(dx,0.29,dz),Vector3(0.036,0.57,0.036),METAL)
		G.box(self,p+Vector3(dx,0.22,0),Vector3(0.028,0.036,0.35),METAL)
	var chair := p+Vector3(0,0,0.42)
	G.box(self,chair+Vector3(0,0.43,0),Vector3(0.48,0.048,0.38),"ba9061")
	G.box(self,chair+Vector3(0,0.69,0.162),Vector3(0.49,0.17,0.044),"bb9263")
	for dx in [-0.184,0.184]:
		for dz in [-0.14,0.14]:
			var h := 0.70 if dz > 0 else 0.416
			G.box(self,chair+Vector3(dx,h/2,dz),Vector3(0.031,h,0.031),METAL)

	if (x < 0 and z < 2) or (x > 0 and z > 2):
		var book := Node3D.new()
		add_child(book)
		book.position = p+Vector3(0.24,0.787,0.01)
		book.rotation.y = -0.11 if x < 0 else 0.18
		var cover := "739485" if x < 0 else "a77f62"
		G.box(book,Vector3(0,0.013,0),Vector3(0.24,0.018,0.168),"e5dcc4")
		G.box(book,Vector3(0,0.025,0),Vector3(0.25,0.008,0.175),cover)
		G.box(book,Vector3(0.045,0.03,-0.032),Vector3(0.09,0.002,0.044),"d6d1b9")

func lectern() -> void:
	var p := Vector3(-2.75,0,-1.81)
	G.box(self,p+Vector3(0,0.51,0),Vector3(0.84,0.99,0.50),"a98b66")
	G.box(self,p+Vector3(0,0.08,0),Vector3(0.89,0.15,0.55),METAL)
	G.box(self,p+Vector3(0,1.035,0),Vector3(0.99,0.075,0.63),OAK)
	G.box(self,p+Vector3(0,0.67,0.253),Vector3(0.69,0.49,0.02),"c2ac87")
	G.box(self,p+Vector3(0.12,1.085,0),Vector3(0.30,0.025,0.20),"6e9184")
