extends RefCounted

# State belongs to a single chapter. Network duels retain their own hit rules.
var guard := 0.0
var guard_lock := 0.0
var counter := 0.0
var chain := 0
var chain_time := 0.0
var freeze := 0.0
var recoil := Vector3.ZERO
var reaction := 0.0
var previous := ""
var repeats := 0

func tick(dt: float):
	guard = maxf(0,guard-dt)
	guard_lock = maxf(0,guard_lock-dt)
	counter = maxf(0,counter-dt)
	reaction = maxf(0,reaction-dt)
	chain_time = maxf(0,chain_time-dt)
	if chain_time == 0: chain = 0

func block(g):
	if guard_lock>0 or g.attack_timer>0 or g.dodge_timer>0 or g.stamina<9 or not g.player.is_on_floor(): return
	guard = .22
	guard_lock = .72
	g.stamina -= 9

func receive(g,m,dir: Vector3):
	var melee: bool = not m.boss or m.guardian.move in ["poing","griffes","lame"]
	if guard>0 and melee and g.facing.dot(-dir)>.25:
		guard = 0
		counter = 1.1
		m.stun = .55 if m.boss else .78
		g.score.play(4,7,-5)
		g.notify("Parade ! Riposte",.85)
		freeze = .055
		return
	g.hp -= g.rpg.damage_taken(m.damage)
	g.invuln = .45
	g.score.play(4,-3)
	recoil = dir*(6.4 if m.boss else 3.8)
	reaction = .14
	chain = 0
	if g.anim and g.anim.has_animation("hit") and g.attack_timer<=0: g.anim.play("hit",.045)
	if OS.has_feature("android"): Input.vibrate_handheld(38)

func attack(action: String):
	repeats = mini(4,repeats+1) if previous==action else 0
	previous = action
	guard = 0

func overlaps(g,m,reach: float) -> bool:
	var p: Vector3 = g.player.global_position
	var q: Vector3 = m.body.global_position
	var hull: CapsuleShape3D = m.body.get_child(0).shape
	var delta := Vector3(q.x-p.x,0,q.z-p.z)
	var radius := hull.radius
	if delta.length()>reach+radius-.30 or q.y>p.y+1.48 or q.y+hull.height<p.y+.20: return false
	if delta.length()>.45 and g.facing.dot(delta.normalized())<.24: return false
	return g.scout.visible_between(g,p,q)

func connect_hit(g,m,amount: int,heavy: bool,first: bool):
	if first:
		chain = (chain%3)+1
		chain_time = g.attack_timer+.69
		freeze = .048 if heavy else .031
		if OS.has_feature("android"): Input.vibrate_handheld(24 if heavy else 13)
	var finisher := chain==3 or counter>0
	m.hp -= roundi(amount*(1.55 if counter>0 else (1.25 if finisher else 1.0)))
	if not m.boss and m.windup<=0 and m.get("poise",0.0)<=0:
		m.stun = .33 if finisher else (.17 if heavy else .09)
		m.poise = 1.05
		m.push = g.facing*(5.2 if finisher else (2.9 if heavy else 1.3))
		if finisher: m.body.velocity.y = 1.65

func stagger(m,dt: float) -> bool:
	m.poise = maxf(0,m.get("poise",0.0)-dt)
	if m.get("stun",0.0)<=0: return false
	m.stun -= dt
	var b: CharacterBody3D = m.body
	var push: Vector3 = m.get("push",Vector3.ZERO)
	b.velocity.x = push.x
	b.velocity.z = push.z
	m.push = push.move_toward(Vector3.ZERO,dt*22)
	b.move_and_slide()
	return true
