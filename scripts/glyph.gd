extends Control

var symbol := ""
var ink := Color.WHITE

func _draw() -> void:
	var c := size*0.5
	match symbol:
		"logo", "target":
			var r := 8.0 if symbol == "target" else 12.0
			draw_arc(c,r,0,TAU,40,ink,1.7,true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c+d*(r-3), c+d*(r+4),ink,1.8,true)
			draw_circle(c,2.4,ink)
		"cube":
			var a := c+Vector2(0,-10)
			var b := c+Vector2(9,-5)
			var d := c+Vector2(-9,-5)
			draw_polyline(PackedVector2Array([a,b,b+Vector2(0,10),c+Vector2(0,10),d+Vector2(0,10),d,a]),ink,1.6,true)
			draw_polyline(PackedVector2Array([b,c,d]),ink,1.6,true)
			draw_line(c,c+Vector2(0,10),ink,1.6,true)
		"sliders":
			for i in 3:
				var y := c.y-7+7*i
				draw_line(Vector2(c.x-9,y),Vector2(c.x+9,y),ink,1.6,true)
				draw_circle(Vector2(c.x+[-3,4,-1][i],y),2.7,ink)
		"coords":
			for d in [Vector2(0,-10), Vector2(9,5),Vector2(-9,5)]:
				draw_line(c,c+d,ink,2,true)
				draw_circle(c+d,2.1,ink)
			draw_circle(c,2.4,ink)
