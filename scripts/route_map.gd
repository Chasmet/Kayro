extends Control
# Horizontal field chart. The horizontal axis follows progress towards the arenas.
var valley
var progress: int
var hero: Vector3
var vehicle: Vector3
var destination: Vector3
var legend = ["Village","Forêt","Grotte","Ruines","Sanctuaire"]

func project_point(p: Vector3) -> Vector2:
	return Vector2(26+(size.x-52)*clampf(1.0-p.z/valley.length,0,1),120+clampf(p.x,-70,70)*1.39)

func _draw():
	if not valley: return
	var gold = Color("f6c26c")
	var mint = Color("78e6d4")
	var navy = Color("0d2032")
	draw_rect(Rect2(Vector2.ZERO,size),navy)
	for i in range(1,10):
		var x = 26+(size.x-52)*i/10.0
		draw_line(Vector2(x,8),Vector2(x,226),Color("183349"),1)
	for y in range(40,222,40): draw_line(Vector2(15,y),Vector2(size.x-15,y),Color("183349"))
	var basin = project_point(Vector3(0,0,valley.span))
	if valley.flooded: draw_rect(Rect2(basin-Vector2(size.x*.116,14),Vector2(size.x*.232,28)),Color("155771"))
	for side in [-1,1]:
		var points = PackedVector2Array()
		for i in range(101):
			var z = valley.length*i*.01
			points.append(project_point(Vector3(valley.path_x(z,side),0,z)))
		draw_polyline(points,Color("598597"),3.0,true)
	if valley.flooded: draw_line(basin-Vector2(0,39),basin+Vector2(0,39),Color("afe0d6"),3.0)
	var font = get_theme_default_font()
	for id in range(5):
		var p = valley.site(id)
		var pin = project_point(p)
		var ink = gold if id==progress else (mint if id<progress else Color("94adba"))
		if p.x!=0:
			var start = project_point(Vector3(valley.path_x(p.z,signf(p.x)),0,p.z))
			draw_line(start,pin,ink,2.0,true)
		draw_circle(pin,13,ink)
		draw_string(font,pin+Vector2(-6,6),str(id+1),HORIZONTAL_ALIGNMENT_LEFT,-1,17,navy)
		var baseline = pin.y+34 if p.x>0 else pin.y-20
		draw_string(font,Vector2(clampf(pin.x-53,0,size.x-106),baseline),legend[id],HORIZONTAL_ALIGNMENT_CENTER,106,17,ink)
	var car = project_point(vehicle)
	draw_rect(Rect2(car-Vector2(6,6),Vector2(12,12)),Color("85c6ff"))
	var actor = project_point(hero)
	var active = project_point(destination)
	draw_dashed_line(actor,active,gold,2.0,6.0)
	draw_arc(active,17,0,TAU,32,gold,2,true)
	draw_circle(actor,9,navy)
	draw_circle(actor,6,Color.WHITE)
	draw_string(font,Vector2(12,254),"● Kayro     ■ Véhicule     ◎ Objectif     → Arènes",HORIZONTAL_ALIGNMENT_CENTER,size.x-24,20,Color("d4e5ef"))
