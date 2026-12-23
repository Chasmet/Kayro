extends RefCounted

var rig: Skeleton3D
var legs := []
var cadence := 1.0

func setup(model):
	var nodes = model.find_children("*","Skeleton3D",true,false)
	if nodes.is_empty(): return
	rig = nodes[0]
	for i in range(rig.get_bone_count()):
		var name = rig.get_bone_name(i).to_lower().replace("_","").replace(".","")
		if not (name.ends_with("foot") or name.ends_with("footl") or name.ends_with("footr")): continue
		var knee = rig.get_bone_parent(i)
		if knee<0: continue
		var hip = rig.get_bone_parent(knee)
		if hip<0: continue
		var solver = SkeletonIK3D.new()
		solver.root_bone = rig.get_bone_name(hip)
		solver.tip_bone = rig.get_bone_name(i)
		solver.override_tip_basis = false
		solver.max_iterations = 6
		rig.add_child(solver)
		legs.append([solver,i])
		if legs.size()==2: break

func update(g,dt):
	if not is_instance_valid(rig): return
	var walk: bool = g.player.is_on_floor() and g.attack_timer<=0 and g.dodge_timer<=0 and not g.crouching
	if g.anim:
		var speed: float = g.player.get_position_delta().length()/maxf(dt,.001)
		var gait: bool = walk and g.anim.current_animation in ["run","sprint","walk"]
		cadence = move_toward(cadence,clampf(speed/(g.SPEED*(1.55 if g.sprinting else 1.)),.55,1.3),dt*6) if gait else 1.0
		g.anim.speed_scale = cadence
	for pair in legs:
		var ik: SkeletonIK3D = pair[0]
		var tip = rig.global_transform*rig.get_bone_global_pose(pair[1])
		var foot: Vector3 = tip.origin
		var weight := 0.0
		if walk and not g.economy and foot.y-g.player.global_position.y<.34:
			var ray = PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.27,foot-Vector3.UP*.42,1)
			var hit = rig.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty() and hit.normal.y>.65:
				tip.origin.y = clampf(hit.position.y+.09,foot.y-.15,foot.y+.15)
				ik.target = tip
				weight = .72*(1.-smoothstep(.12,.29,foot.y-hit.position.y))
		if weight>0 and not ik.is_running():
			ik.interpolation = 0
			ik.start()
		if ik.is_running():
			ik.interpolation = move_toward(ik.interpolation,weight,dt*7)
			if ik.interpolation<=0: ik.stop()

# Extract authored translation only from an explicit root, never hip sway.
# In-place clips keep the controller stride. All motion goes through move_and_slide.
func bind_root(player: AnimationPlayer):
	if not is_instance_valid(rig) or not player or not player.has_animation("run"): return
	var clip = player.get_animation("run")
	for track in clip.get_track_count():
		if clip.track_get_type(track)!=Animation.TYPE_POSITION_3D: continue
		var path = clip.track_get_path(track)
		if path.get_subname_count()!=1 or String(path.get_subname(0)).to_lower()!="root": continue
		var distance = clip.position_track_interpolate(track,clip.length)-clip.position_track_interpolate(track,0.)
		if Vector2(distance.x,distance.z).length()>.01:
			player.root_motion_track = path
			return

func stride(g,velocity: Vector3,dt: float) -> Vector3:
	if not g.anim or g.anim.root_motion_track.is_empty() or not g.player.is_on_floor(): return velocity
	if not g.anim.current_animation in ["run","sprint","walk"] or velocity.is_zero_approx(): return velocity
	var displacement: Vector3 = g.visual.global_basis*g.anim.get_root_motion_position()
	var speed = Vector2(displacement.x,displacement.z).length()/maxf(dt,.001)
	if speed<.01: return velocity
	var ratio = clampf(speed/velocity.length(),.85,1.15)
	return velocity*ratio
