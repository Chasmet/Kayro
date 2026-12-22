extends Node3D
## Tiny, world-space health bar; no SubViewport or per-enemy UI render target.
var title: Label3D
var fill: MeshInstance3D
var meter_height: float = .055
var width: float = .94

func _init(enemy_name: String, rank: int, boss: bool, elite: bool):
	width = 1.65 if boss else 1.02
	title = Label3D.new()
	title.text = "%s · NIV %d" % [enemy_name,rank]
	title.position = Vector3(0,.15,0)
	title.font_size = 30
	title.pixel_size = .006
	title.outline_size = 7
	title.modulate = Color("#ffc46e") if elite or boss else Color.WHITE
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(title)
	var back = tile(width,meter_height,Color("#1a2030"))
	add_child(back)
	fill = tile(width,meter_height*.88,Color("#ef6161") if not elite else Color("#ffb35a"))
	fill.position.z = -.005
	add_child(fill)
	visible = false

func tile(w: float, h: float, color: Color) -> MeshInstance3D:
	var i = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(w,h)
	i.mesh = q
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

func refresh(view: Camera3D, health: int, maximum: int, near: bool):
	visible = near and health > 0
	if not visible or not is_instance_valid(view): return
	var target = view.global_position
	if global_position.distance_squared_to(target)>.001:
		look_at(target,Vector3.UP)
	var ratio = clampf(float(health)/maxi(1,maximum),0.0,1.0)
	fill.scale.x = maxf(.001,ratio)
	fill.position.x = -width*(1.0-ratio)*.5
