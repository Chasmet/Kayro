extends RefCounted

# A sighting is a position, not a reference to Kayro. Only guards with
# direct sight can pass it on, so a group cannot refresh its own rumour.
static func sense(g, m: Dictionary, dt: float, distance: float, in_zone: bool):
	m.memory = maxf(0.0,float(m.memory)-dt)
	m.sense_timer -= dt
	m.recovering = maxf(0.0,float(m.recovering)-dt)
	var mission: bool = m.get("quest",false)
	var radius = 12.0 if mission else float(m.detect)+(4.0 if m.alerted else 0.0)
	if not in_zone or (not mission and distance>radius+4):
		m.alerted = false
		m.memory = 0.0
		m.sense_timer = 0.0
		m.support = false
		return
	# Immediately recheck a sudden close approach, but not every tick behind cover.
	var near = distance < 1.65
	var check = m.sense_timer<=0 or (near and not m.was_near)
	m.was_near = near
	if not check: return
	m.sense_timer = .14+.022*(int(m.slot)%4)
	var p: Vector3 = m.body.position
	m.alerted = (mission or distance<=radius) and g.scout.visible_between(g,p,g.player.position)
	m.support = false
	if m.alerted:
		m.last_seen = g.player.position
		m.memory = 1.55 if m.level<100 else 2.25
		# A front fighter draws attention. The rest make room for a sidestep
		# or a change of lead when the first fighter is in recovery.
		if distance<6.0:
			for ally in g.mobs:
				if not teammate(m,ally) or ally.recovering>0: continue
				var d = ally.body.position.distance_to(g.player.position)
				if d<3.0 and (ally.windup>0 or d<distance-.2):
					m.support = true
					break
	elif not m.get("defend",false):
		for ally in g.mobs:
			if not teammate(m,ally) or p.distance_squared_to(ally.body.position)>49.0: continue
			if g.scout.visible_between(g,p,ally.body.position):
				m.last_seen = ally.last_seen
				m.memory = 1.1
				break

static func teammate(m: Dictionary, ally: Dictionary) -> bool:
	return ally.body!=m.body and not ally.boss and ally.hp>0 and ally.alerted and ally.get("quest",false)==m.get("quest",false)

# Let a second fighter pressure a different target, but do not stack
# telegraphs or a wave of hits on top of a single dodge window.
static func occupied(g, m: Dictionary, target: String) -> bool:
	for ally in g.mobs:
		if ally.body==m.body or ally.boss or ally.hp<=0 or ally.focus!=target: continue
		if ally.windup>0 or ally.recovering>0: return true
	return false

static func flank(g, m: Dictionary, toward: Vector3) -> Vector3:
	var across = toward.normalized().cross(Vector3.UP)
	var sign_x = 1.0 if int(m.slot)%2 else -1.0
	var p: Vector3 = g.player.position
	var goal = p + across*sign_x*1.72 - toward.normalized()*.58
	if not m.get("quest",false) and not m.bounds.has_point(Vector2(goal.x,goal.z)):
		goal = p - across*sign_x*1.72 - toward.normalized()*.58
	return goal
