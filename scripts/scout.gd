extends RefCounted
var body: CharacterBody3D
var goal = Vector3.ZERO
var state = "halte"
var plan = 0.0
var cooldown = 0.0
var stuck = 0.0
var heading = Vector3.ZERO
var side = 1.0
var decisions = 0
var target
var strikes = 0

func init(g):
	body = g.body_at(g.player.position+Vector3(1,.25,1),.2,.62)
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_snap_length = .49
	g.companion.reparent(body)
	g.companion.position = Vector3.UP*g.companion_floor_offset
	goal = body.position

func ray(g,a,b):
	return g.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func tick(g,dt):
	if not is_instance_valid(body): return
	plan -= dt
	cooldown -= dt
	var p = body.position
	var hero = g.player.position
	var dist = hero.distance_to(p)
	if (dist>23 or p.y < -6 or stuck>3.5) and g.player.is_on_floor():
		body.position = hero+Vector3.UP*.35
		body.velocity = Vector3.ZERO
		stuck = 0
		plan = 0
		return
	if plan<=0:
		decisions += 1
		plan = .24
		target = null
		var best = 7.5
		for m in g.mobs:
			var d = m.body.position.distance_to(p)
			if d<best and m.body.position.distance_to(hero)<6.5 and m.hp>0:
				best = d
				target = m
		if target!=null and dist<9 and g.neox_recovery<=0:
			state = "défense"
			goal = target.body.position
			if best<1.85 and cooldown<=0 and ray(g,p+Vector3.UP*.46,goal+Vector3.UP*.5).is_empty():
				target.hp -= g.rpg.neox_damage(target.boss)
				cooldown = 2.3
				strikes += 1
				g.play_first_clip(g.companion_anim,["bite","attack_melee","claw"])
				g.score.play(4,6,-18)
		elif dist>4.7 or g.car_mode!="" or g.neox_recovery>0:
			state = "retour"
			goal = hero-g.facing*1.25+Vector3(-g.facing.z,0,g.facing.x)*side
		elif decisions%3==0 and dist<4:
			var a = decisions*2.39
			var probe = hero+Vector3(cos(a)*3.1,0,sin(a)*3.1)
			var floor_hit = ray(g,probe+Vector3.UP*2,probe-Vector3.UP*2)
			if not floor_hit.is_empty():
				goal = floor_hit.position
				state = "exploration"
				plan = 1.25
		elif goal.distance_to(p)<.95 or state!="exploration":
			state = "halte"
			goal = p
			plan = .65
		var step = goal-p
		step.y = 0
		heading = step.normalized()
		if step.length()<(.95 if state=="défense" else .28): heading = Vector3.ZERO
		if heading!=Vector3.ZERO:
			var origin = p+Vector3.UP*.38
			for turn in [0,.62,-.62,1.25,-1.25,1.63,-1.63]:
				var test = step.normalized().rotated(Vector3.UP,turn*side)
				if ray(g,origin,origin+test*1.1).is_empty():
					heading = test
					break
			if body.is_on_floor() and ray(g,origin+heading*.7,origin+heading*.7-Vector3.UP*1.3).is_empty():
				if state=="retour" and dist>4.0: body.velocity.y = 8.3
				else: heading = Vector3.ZERO
	if (goal-p).dot(heading)<.19 and body.is_on_floor(): heading = Vector3.ZERO
	var speed = 2.15 if state=="exploration" else clampf(dist*1.47,4.2,12.0)
	body.velocity.x = heading.x*speed
	body.velocity.z = heading.z*speed
	body.velocity.y -= 22*dt
	body.move_and_slide()
	if heading.length()>.1:
		g.companion.rotation.y = lerp_angle(g.companion.rotation.y,atan2(heading.x,heading.z),minf(1,dt*9))
	if body.position.distance_to(p)<.4*dt and heading!=Vector3.ZERO:
		stuck+=dt
		if stuck>1: side = -1
	else: stuck = 0
	if cooldown<1.73:
		g.play_first_clip(g.companion_anim,["jump","run"] if not body.is_on_floor() else (["idle"] if heading==Vector3.ZERO else (["walk","run"] if speed<3 else ["run","walk"])))
