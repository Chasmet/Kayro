extends RefCounted

var body: CharacterBody3D
var goal = Vector3.ZERO
var state = "halte"
var plan = 0.0
var cooldown = 0.0
var animation_lock = 0.0
var stuck = 0.0
var heading = Vector3.ZERO
var side = 1.0
var decisions = 0
var target
var strikes = 0
var roam_time = 0.0
var idle_time = 0.0

func init(g):
	body = g.body_at(g.player.position+Vector3(1,.25,1),.2,.62)
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_snap_length = .49
	if not is_instance_valid(g.companion): return
	g.companion.reparent(body)
	g.companion.position = Vector3.UP*g.companion_floor_offset
	goal = body.position

func ray(g,a,b):
	return g.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func visible_between(g, a: Vector3, b: Vector3) -> bool:
	return g.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a+Vector3.UP*.74,b+Vector3.UP*.74,1|16)).is_empty()

# Both companions and quest guards probe at decision time, not on every physics frame.
func steer(g, p: Vector3, direction: Vector3, preference: float, distance: float) -> Vector3:
	var start = p+Vector3.UP*.54
	for turn in [0.0,.62,-.62,1.18,-1.18,1.57,-1.57]:
		var aim = direction.rotated(Vector3.UP,turn*preference)
		var dest = start+aim*distance
		var wall = ray(g,start,dest)
		if not wall.is_empty() and wall.normal.y<.72: continue
		var floor_hit = ray(g,dest+Vector3.UP*.42,dest-Vector3.UP*1.35)
		if floor_hit.is_empty() or floor_hit.normal.y<.7: continue
		return aim
	return Vector3.ZERO

func enemy_heading(g,m,desired: Vector3,dt: float) -> Vector3:
	if desired.is_zero_approx(): return Vector3.ZERO
	var p: Vector3 = m.body.position
	var timer = float(m.get("steer_time",0.0))-dt
	var previous: Vector3 = m.get("intent",Vector3.ZERO)
	if timer<=0 or previous.dot(desired)<.68 or m.get("steer_state","")!=m.state:
		timer = .11+.018*(int(m.slot)%3)
		var spread = Vector3.ZERO
		for other in g.mobs:
			if other.body==m.body or other.hp<=0 or not is_instance_valid(other.body): continue
			var apart: Vector3 = p-other.body.position
			if absf(apart.y)>1.3: continue
			apart.y=0
			var space = apart.length()
			if space<1.10:
				spread += apart.normalized()*(1.10-space)
		var dir = (desired+spread.limit_length(.85)).normalized()
		var sign_turn = 1.0 if int(m.slot)%2==0 else -1.0
		m.intent = desired
		m.steer_state = m.state
		m.course = steer(g,p,dir,sign_turn,.82)
	m.steer_time=timer
	return m.course

func threat(g,p: Vector3,hero: Vector3):
	var best = 99.0
	var chosen = null
	for m in g.mobs:
		if m.hp<=0 or not is_instance_valid(m.body): continue
		var foe: Vector3 = m.body.position
		var d = foe.distance_to(p)
		var near = foe.distance_to(hero)
		if d>8.5 or near>8.5: continue
		var priority = d+.3*near
		if m.get("defend",false) and foe.distance_to(m.ward)<2.7: priority-=3.5
		if m.windup>0 and near<2.1: priority-=2
		if m.hp<=g.rpg.neox_damage(m.boss): priority-=.8
		if priority<best and visible_between(g,p,foe):
			best = priority
			chosen = m
	return chosen

func roam(g,hero: Vector3,p: Vector3):
	if state=="exploration" and roam_time>0 and p.distance_to(goal)>.42: return
	if state=="exploration":
		idle_time = 1.0+.45*(decisions%4)
	if idle_time<=0:
		# Scouting a relic never grants it. Kayro still needs to walk up to it.
		var a = decisions*2.39
		var probe = hero+Vector3(cos(a)*3.2,0,sin(a)*3.2)
		if g.valley:
			for cache in g.valley.caches:
				if cache.visible and cache.position.distance_to(hero)<9:
					probe = hero+hero.direction_to(cache.position)*3.75
					break
		var floor_hit = ray(g,probe+Vector3.UP*2,probe-Vector3.UP*2)
		if not floor_hit.is_empty() and floor_hit.normal.y>.72:
			goal = floor_hit.position
			state = "exploration"
			roam_time = 2.4
			return
		idle_time = .65
	state = "halte"
	goal = p

func tick(g,dt):
	if not is_instance_valid(body) or not is_instance_valid(g.companion): return
	plan -= dt
	cooldown -= dt
	animation_lock -= dt
	idle_time -= dt
	roam_time -= dt
	var p = body.position
	var hero: Vector3 = g.player.position
	var dist = hero.distance_to(p)
	if (dist>23 or p.y < -6 or stuck>3.5) and g.player.is_on_floor():
		body.position = hero+Vector3.UP*.35
		body.velocity = Vector3.ZERO
		heading = Vector3.ZERO
		stuck = 0
		state = "retour"
		plan = 0
		return
	if plan<=0:
		decisions += 1
		plan = .14 if not g.mobs.is_empty() else .20
		target = null
		if g.neox_recovery<=0 and g.car_mode=="" and dist<9:
			target = threat(g,p,hero)
		if target!=null:
			state = "défense"
			goal = target.body.position
			var d = p.distance_to(goal)
			var away = goal.direction_to(p)
			away.y = 0
			var warned = target.windup>0 and target.strike_direction.dot(away)>.3
			if d<2.1 and warned and (g.rpg.level>=12 or g.neox_life<g.rpg.neox_hp()*.35):
				state = "esquive"
				goal = p+away.cross(Vector3.UP)*side*1.6+away*.85
			elif d<1.85 and cooldown<=0 and ray(g,p+Vector3.UP*.46,goal+Vector3.UP*.5).is_empty():
				target.hp -= g.rpg.neox_damage(target.boss)
				cooldown = 2.30-minf(.55,g.rpg.level*.0055)
				animation_lock = .55
				strikes += 1
				g.companion.rotation.y = atan2(goal.x-p.x,goal.z-p.z)
				g.play_first_clip(g.companion_anim,["bite","attack_melee","claw"])
				g.score.play(4,6,-18)
			elif d<2.05 and cooldown>.5 and g.neox_life<g.rpg.neox_hp()*.35:
				state = "repli"
				goal = p+away*1.25
			elif d>2.2 and g.rpg.level>=10:
				goal += away.cross(Vector3.UP)*side*.83
		elif dist>4.7 or g.car_mode!="" or g.neox_recovery>0:
			state = "retour"
			goal = hero-g.facing*1.5+Vector3(-g.facing.z,0,g.facing.x)*side*1.45
		else:
			roam(g,hero,p)
		var step = goal-p
		step.y = 0
		heading = Vector3.ZERO
		if step.length()>(1.05 if state=="défense" else .28):
			var straight = step.normalized()
			if body.is_on_floor():
				var ahead = p+straight*.85+Vector3.UP*.5
				var gap = ray(g,ahead,ahead-Vector3.UP*1.45).is_empty()
				if gap and state=="retour" and dist>4 and visible_between(g,p,hero):
					var landing = p+straight*clampf(step.length(),1.7,4.2)
					if not ray(g,landing+Vector3.UP,landing-Vector3.UP*1.4).is_empty():
						body.velocity.y = 8.3
						heading = straight
				if heading.is_zero_approx(): heading = steer(g,p,straight,side,.98)
			else:
				heading = straight
	var speed = 2.15 if state=="exploration" else clampf(dist*1.47,4.2,12.0)
	if state=="esquive": speed=6.2
	var remaining = Vector2(goal.x-p.x,goal.z-p.z).length()
	if remaining<(.97 if state=="défense" else .2) and body.is_on_floor(): heading = Vector3.ZERO
	body.velocity.x = heading.x*speed
	body.velocity.z = heading.z*speed
	body.velocity.y -= 22*dt
	body.move_and_slide()
	if heading.length()>.1 and animation_lock<=0:
		g.companion.rotation.y = lerp_angle(g.companion.rotation.y,atan2(heading.x,heading.z),minf(1,dt*9))
	if body.position.distance_to(p)<.4*dt and remaining>1.3 and state!="halte":
		stuck+=dt
		if stuck>1 and stuck-dt<=1: side = -side
	else: stuck = 0
	if animation_lock<=0:
		var wait = ["look","idle"] if idle_time>.8 else ["idle"]
		g.play_first_clip(g.companion_anim,["jump","run"] if not body.is_on_floor() else (wait if heading==Vector3.ZERO else (["walk","run"] if speed<3 else ["run","walk"])))
