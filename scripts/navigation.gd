extends Control

# The compass is independent of the camera pitch. Its arrow follows the joystick
# axes even when the target is off screen, behind the player or behind a hill.
const GOLD = Color("ffcf68")
const MINT = Color("65f2cf")
const DANGER = Color("ffa083")
const INK = Color("091722")
var heading = 0.0
var metres = 0
var caption = ""
var order = ""
var tint = GOLD
var beam: MeshInstance3D
var base: MeshInstance3D
var pointer: MeshInstance3D
var ink: StandardMaterial3D
var panel := StyleBoxFlat.new()

func mount(game):
	name = "Navigation"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.get_child(0).add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 212
	offset_bottom = 315
	panel.bg_color = Color(.022,.061,.092,.93)
	panel.border_color = Color(.52,.75,.86,.54)
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(17)
	ink = StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rod = CylinderMesh.new()
	rod.radial_segments = 8
	rod.top_radius = .014
	rod.bottom_radius = .048
	rod.height = 1
	beam = game.mesh(game.world,rod,Vector3.ZERO,ink)
	var ring = TorusMesh.new()
	ring.inner_radius = .74
	ring.outer_radius = .82
	ring.rings = 24
	ring.ring_segments = 6
	base = game.mesh(game.world,ring,Vector3.ZERO,ink)
	var marker = CylinderMesh.new()
	marker.radial_segments = 5
	marker.bottom_radius = 0
	marker.top_radius = .27
	marker.height = .46
	pointer = game.mesh(game.world,marker,Vector3.ZERO,ink)
	for geometry in [beam,base,pointer]:
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		geometry.hide()

func aim(game,point:Vector3,title:String,command:String,hostile=false,ready=false):
	var direction = (point-game.player.position).rotated(Vector3.UP,-game.orbit)
	direction.y = 0.0
	var distance = direction.length()
	metres = ceili(distance) if distance>.6 else 0
	heading = atan2(direction.x,-direction.z) if distance>.15 else 0.0
	caption = title
	order = command
	tint = DANGER if hostile else (MINT if ready else GOLD)
	ink.albedo_color = tint
	base.position = point+Vector3.UP*.096
	base.visible = distance<34.0 and distance>1.3
	var lift = 4.7 if hostile and game.wave==4 else 2.64
	var h = clampf(distance*.116,1.8,27.0)
	var pulse = sin(game.elapsed*3.4)*.105
	pointer.position = point+Vector3.UP*(lift+pulse)
	pointer.scale = Vector3.ONE*clampf(distance*.064,.68,4.0)
	pointer.visible = distance>2.2 and distance<170.0
	beam.position = point+Vector3.UP*(lift+.3+h*.5+pulse)
	beam.scale = Vector3(1.0+h*.21,h,1.0+h*.21)
	beam.visible = distance>7.5 and distance<320.0
	queue_redraw()

func write_line(text:String,x:float,y:float,limit:float,pt:int,color:Color):
	var font = get_theme_default_font()
	var width = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	var actual = clampi(floori(pt*limit/maxf(1.0,width)),1,pt)
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,limit,actual,color)

func _draw():
	if order.is_empty() or size.x<440.0: return
	var edge = size.x-141
	draw_style_box(panel,Rect2(14,5,size.x-28,93))
	var center = Vector2(68,51)
	draw_circle(center,36,tint.darkened(.81))
	draw_arc(center,36,0,TAU,48,tint,2.0,true)
	for j in range(8):
		var ray=Vector2.UP.rotated(j*PI/4.)
		draw_line(center+ray*30,center+ray*35,tint,.9,true)
	var arrow = PackedVector2Array()
	for vertex in [Vector2(0,-26),Vector2(19,18),Vector2(0,10),Vector2(-19,18)]:
		arrow.append(center+vertex.rotated(heading))
	draw_colored_polygon(arrow,tint)
	write_line(caption.to_upper(),120,39,edge-130,20,tint)
	write_line(order,120,77,edge-130,29,Color.WHITE)
	draw_line(Vector2(edge,21),Vector2(edge,82),Color("32596b"),1.5)
	var label = str(metres)+" m"
	draw_string(get_theme_default_font(),Vector2(edge+3,63),label,HORIZONTAL_ALIGNMENT_CENTER,118,26 if metres>999 else 30,tint)
