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

# Néox has his own destinations and attention span, not a fixed spot behind Kayro.
const ROAM_RADIUS = 10.5
const RECALL_RADIUS = 14.0
const REJOIN_RADIUS = 7.0
const RESCUE_RADIUS = 32.0
const PET_OBSTACLES = 1 | 2 | 4 | 8 | 16
var rng = RandomNumberGenerator.new()
var activity = "observation"
var arrival_activity = "observation"
var interest = Vector3.ZERO
var last_interest = Vector3(99999,0,99999)
var look_at_point = Vector3.ZERO
var returning = false
var previous_hero = Vector3.ZERO
var hero_motion = Vector3.ZERO
var travel_speed = 2.8
var rescues = 0

func init(g):
	body = g.body_at(g.player.position+Vector3(1,.25,1),.2,.62)
	body.collision_layer = 0
	body.collision_mask = PET_OBSTACLES
	body.floor_snap_length = .49
	if not is_instance_valid(g.companion): return
	g.companion.reparent(body)
	g.companion.position = Vector3.UP*g.companion_floor_offset
	goal = body.position
	previous_hero = g.player.position
	rng.randomize()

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

func flat(v: Vector3) -> Vector3:
	return Vector3(v.x,0,v.z)

func pet_ray(g,a: Vector3,b: Vector3,mask: int = PET_OBSTACLES) -> Dictionary:
	return g.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

# Only choose destinations on walkable ground. Sample the whole short route,
# not just the end, so an interesting object across a gorge is not a goal.
func ground_at(g,point: Vector3) -> Dictionary:
	var hit = ray(g,point+Vector3.UP*1.6,point-Vector3.UP*1.7)
	if hit.is_empty() or hit.normal.y<.72: return {}
	if not pet_ray(g,hit.position+Vector3.UP*.15,hit.position+Vector3.UP*.78).is_empty(): return {}
	return hit

func walking_goal(g,p: Vector3,probe: Vector3) -> Dictionary:
	var delta = flat(probe-p)
	var length = delta.length()
	if length<1.1 or length>18.: return {}
	var direction = delta.normalized()
	var across = direction.cross(Vector3.UP)*.23
	var previous = p
	var count = maxi(1,ceili(length/1.35))
	for i in range(1,count+1):
		var point = p+delta*float(i)/count
		point.y = previous.y
		var hit = ground_at(g,point)
		if hit.is_empty() or absf(hit.position.y-previous.y)>.82: return {}
		var next: Vector3 = hit.position
		# Two shoulder rays respect walls, parked vehicles and inhabitants.
		for offset in [-across,across]:
			if not pet_ray(g,previous+offset+Vector3.UP*.40,next+offset+Vector3.UP*.40).is_empty(): return {}
		previous = next
	return {"position":previous}

func rest(g,p: Vector3,kind: String,focus: Vector3,duration: float):
	state = "halte"
	activity = kind
	goal = p
	look_at_point = focus
	idle_time = duration
	roam_time = 0.
	heading = Vector3.ZERO

func start_exploration(destination: Vector3,kind: String,focus: Vector3,speed: float):
	goal = destination
	interest = focus
	arrival_activity = kind
	state = "exploration"
	activity = "éclaireur" if kind=="guet" else "curiosité"
	travel_speed = speed
	roam_time = 1.8+flat(goal-body.position).length()/maxf(speed,1.)
	idle_time = 0.

func idle_clip() -> Array:
	match activity:
		"reniflage", "relique": return ["eat","look","idle"]
		"repos": return ["sleep","crouch","idle"]
		"salutation": return ["tail_wag","look","idle"]
		"secousse": return ["shake","idle"]
		"guet": return ["look","idle"]
		_: return ["look","idle"]

func notice_interest(g,hero: Vector3,p: Vector3) -> bool:
	if not g.valley: return false
	# He investigates relics but never collects them or advances Kayro's quests.
	for cache in g.valley.caches:
		if not cache.visible or flat(cache.position-hero).length()>ROAM_RADIUS: continue
		if flat(last_interest-cache.position).length()<2.5: continue
		var approach = flat(p-cache.position).normalized()
		if approach.is_zero_approx(): approach = Vector3.RIGHT
		var probe = cache.position+approach*1.8
		var dest = walking_goal(g,p,probe)
		if dest.is_empty(): continue
		last_interest = cache.position
		start_exploration(dest.position,"relique",cache.position,2.8)
		return true
	# Briefly approach a nearby inhabitant, leaving space instead of bumping it.
	if g.valley.population and rng.randf()<.35:
		for actor in g.valley.population.actors:
			if not actor.human or not is_instance_valid(actor.node) or not actor.node.visible: continue
			var person: Vector3 = actor.node.position
			if flat(person-hero).length()>ROAM_RADIUS or flat(person-last_interest).length()<3.: continue
			var offset = flat(p-person).normalized()*2.2
			var dest = walking_goal(g,p,person+offset)
			if not dest.is_empty():
				last_interest = person
				start_exploration(dest.position,"salutation",person,2.6)
				return true
	return false

func roam(g,hero: Vector3,p: Vector3):
	var moving = hero_motion.length()>1.2
	var distance = flat(hero-p).length()
	if state=="exploration":
		var remaining = flat(goal-p).length()
		if roam_time>0 and remaining>.55 and flat(goal-hero).length()<RECALL_RADIUS and stuck<1.:
			return
		var kind = arrival_activity if remaining<=.55 else "observation"
		var duration = rng.randf_range(.8,2.3) if moving else rng.randf_range(1.7,3.8)
		if kind=="repos": duration = 4.5
		rest(g,p,kind,interest,duration)
		return
	if state=="halte" and idle_time>0 and (not moving or distance<9.): return
	if not moving and notice_interest(g,hero,p): return
	# On the move, a scout can go ahead or off to either side. When Kayro
	# stops, targets instead form a loose circle around him.
	var forward = hero_motion.normalized() if moving else flat(g.facing).normalized()
	if forward.is_zero_approx(): forward = Vector3.FORWARD
	var first_angle = rng.randf_range(-PI,PI) if not moving else rng.randf_range(-1.25,1.25)
	var first_outing = state!="halte"
	for i in range(7):
		var angle = first_angle+i*2.39996
		var reach = rng.randf_range(4.5,6.2 if first_outing else ROAM_RADIUS)
		var probe = hero+forward.rotated(Vector3.UP,angle)*reach
		if moving: probe += hero_motion.limit_length(5.)*.45
		if flat(probe-hero).length()>RECALL_RADIUS-1.: continue
		var dest = walking_goal(g,p,probe)
		if dest.is_empty() or flat(dest.position-last_interest).length()<2.2: continue
		var kind = "guet" if moving else ["reniflage","observation","repos","salutation","secousse"][rng.randi_range(0,4)]
		last_interest = dest.position
		var focus = dest.position+forward.rotated(Vector3.UP,angle)*2.
		start_exploration(dest.position,kind,focus,clampf(hero_motion.length()+.6,2.4,8.2) if moving else rng.randf_range(3.,3.6) if first_outing else rng.randf_range(2.4,3.6))
		return
	rest(g,p,"observation",hero,.7)

func rejoin(g,hero: Vector3,p: Vector3):
	state = "retour"
	activity = "ralliement"
	idle_time = 0.
	roam_time = 0.
	var forward = hero_motion.normalized() if hero_motion.length()>1. else flat(g.facing).normalized()
	if forward.is_zero_approx(): forward = Vector3.FORWARD
	var lateral = forward.cross(Vector3.UP)*side
	var probe = hero+lateral*3.1+forward*1.5
	var hit = ground_at(g,probe)
	goal = hit.position if not hit.is_empty() else hero

func rescue(g,hero: Vector3) -> bool:
	if not g.player.is_on_floor(): return false
	# Reposition only as a last resort, and never directly inside the player.
	for turn in [PI*.5,-PI*.5,PI,0.]:
		var forward = flat(g.facing).normalized()
		if forward.is_zero_approx(): forward = Vector3.FORWARD
		var probe = hero+forward.rotated(Vector3.UP,turn)*3.
		var hit = ground_at(g,probe)
		if hit.is_empty(): continue
		body.position = hit.position+Vector3.UP*.12
		body.velocity = Vector3.ZERO
		heading = Vector3.ZERO
		stuck = 0.
		returning = false
		rescues += 1
		rest(g,body.position,"observation",hero,.5)
		plan = 0.
		if g.effects: g.effects.reset_emitter("neox")
		return true
	return false

# Companion steering has a wider obstacle mask than enemy steering. Never
# alter the latter: quest guards and enemy coordination use it as well.
func pet_steer(g,p: Vector3,direction: Vector3) -> Vector3:
	for turn in [0.,.62,-.62,1.18,-1.18,1.57,-1.57]:
		var aim = direction.rotated(Vector3.UP,turn*side)
		var ahead = p+aim*.95
		var hit = ground_at(g,ahead)
		if hit.is_empty() or absf(hit.position.y-p.y)>.65: continue
		if not pet_ray(g,p+Vector3.UP*.40,hit.position+Vector3.UP*.40).is_empty(): continue
		return aim
	return Vector3.ZERO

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
	var observed_motion = flat(hero-previous_hero)/maxf(dt,.001)
	previous_hero = hero
	hero_motion = hero_motion.lerp(observed_motion.limit_length(18.),minf(1.,dt*5.))
	var urgent = g.car_mode!="" or g.neox_recovery>0
	if dist>RECALL_RADIUS or urgent: returning = true
	elif dist<REJOIN_RADIUS: returning = false
	if (dist>RESCUE_RADIUS or p.y<hero.y-12. or (stuck>7. and dist>RECALL_RADIUS)) and rescue(g,hero): return
	if plan<=0:
		decisions += 1
		plan = .14 if not g.mobs.is_empty() else .20
		target = null
		if g.neox_recovery<=0 and g.car_mode=="" and dist<RECALL_RADIUS:
			target = threat(g,p,hero)
		if target!=null:
			state = "défense"
			activity = "combat"
			idle_time = 0.
			roam_time = 0.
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
		elif returning:
			rejoin(g,hero,p)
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
					if not ground_at(g,landing).is_empty() and pet_ray(g,p+Vector3.UP*.7,landing+Vector3.UP*.7).is_empty():
						body.velocity.y = 8.3
						heading = straight
				if heading.is_zero_approx(): heading = pet_steer(g,p,straight)
			else:
				heading = straight
	var speed = travel_speed if state=="exploration" else clampf(dist*1.15,3.0,12.0)
	if state=="esquive": speed=6.2
	var remaining = Vector2(goal.x-p.x,goal.z-p.z).length()
	if remaining<(.97 if state=="défense" else .2) and body.is_on_floor(): heading = Vector3.ZERO
	var acceleration = 22. if state in ["défense","esquive","retour","repli"] else 9.
	body.velocity.x = move_toward(body.velocity.x,heading.x*speed,acceleration*dt)
	body.velocity.z = move_toward(body.velocity.z,heading.z*speed,acceleration*dt)
	body.velocity.y -= 22*dt
	body.move_and_slide()
	var motion = flat(body.velocity)
	if animation_lock<=0:
		var facing_direction = motion.normalized() if motion.length()>.25 else (flat(look_at_point-p).normalized() if state=="halte" else flat(goal-p).normalized())
		if not facing_direction.is_zero_approx():
			g.companion.rotation.y = lerp_angle(g.companion.rotation.y,atan2(facing_direction.x,facing_direction.z),minf(1.,dt*6.))
	if flat(body.position-p).length()<.4*dt and remaining>1.3 and state!="halte":
		stuck+=dt
		if stuck>1 and stuck-dt<=1:
			side = -side
			if state=="exploration": roam_time = 0.
	else: stuck = 0
	if animation_lock<=0:
		var clips = ["idle"]
		if not body.is_on_floor(): clips = ["jump","run"]
		elif motion.length()>.35:
			clips = ["sprint","run"] if motion.length()>8. else (["run","walk"] if motion.length()>3.5 else ["walk","run"])
		elif state=="halte":
			clips = idle_clip()
			# These are real clips in neox.glb. Loop sustained activities only.
			if g.companion_anim and activity!="secousse" and g.companion_anim.has_animation(clips[0]):
				g.companion_anim.get_animation(clips[0]).loop_mode = Animation.LOOP_LINEAR
		g.play_first_clip(g.companion_anim,clips)
		if g.companion_anim:
			var pace = clampf(motion.length()/(9. if motion.length()>8. else (5. if motion.length()>3.5 else 2.)),.65,1.45) if motion.length()>.35 else 1.
			g.companion_anim.speed_scale = move_toward(g.companion_anim.speed_scale,pace,dt*5)
