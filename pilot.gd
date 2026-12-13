extends CharacterBody3D

var rig=preload("res://src/character/mechanic.gd").new()
var phase=0.
var breath=0.
var stride=0.
var reach=0.

func _ready():
	var collider=CollisionShape3D.new()
	collider.shape=CapsuleShape3D.new()
	collider.shape.radius=.29
	collider.shape.height=1.81
	add_child(collider)
	collider.position.y=.91
	floor_snap_length=.35
	add_child(rig)
	animate(0.,0.)

func gesture():
	reach=.55

func walk(v,dt):
	velocity=velocity.move_toward(Vector3(v.x,velocity.y,v.z),dt*29)
	velocity.y-=dt*18
	move_and_slide()
	var turn=0.
	if v.length()>.1:
		var target=atan2(-v.x,-v.z)
		turn=clampf(angle_difference(rotation.y,target),-.45,.45)
		rotation.y=lerp_angle(rotation.y,target,minf(dt*14,1))
	animate(dt,turn)

func animate(dt:float,turn:float):
	var speed=Vector2(velocity.x,velocity.z).length()
	stride=move_toward(stride,minf(1.,speed/3.),dt*7.)
	var sprint=smoothstep(3.,5.8,speed)
	phase=wrapf(phase+dt*speed*lerpf(2.78,1.98,sprint),0.,TAU)
	breath=wrapf(breath+dt*2.,0.,TAU)
	reach=maxf(0.,reach-dt)
	var pick=sin(PI*reach/.55)
	var wave=sin(phase)*stride
	var stance=0.
	rig.set_bone_pose_rotation(rig.hips,Quaternion(Vector3.UP,wave*.085))
	rig.set_bone_pose_rotation(rig.spine,Quaternion.from_euler(Vector3(-.06*stride-.12*sprint-.61*pick+.014*sin(breath),-.18*wave,-turn*.18)))
	rig.set_bone_pose_rotation(rig.head,Quaternion.from_euler(Vector3(.07*stride-.18*pick,turn*.65+.1*wave+.07*sin(breath*.6),0)))
	for i in 2:
		var side=1. if i==0 else -1.
		var swing=side*wave
		var knee=.12+stride*(.21+.1*sprint)+maxf(0.,cos(phase)*side)*stride*(.58+.79*sprint)+pick*.74
		var hip=swing*(.43+.16*sprint)+knee*.48
		# Project the thigh, shin and pitched sole into the vertical axis.
		# The lower foot sets the skin height independently of the capsule.
		var shin=hip-knee
		var sole=shin*.15
		var extension=.43*cos(hip)-.018*sin(hip)+.407*cos(shin)+.018*sin(shin)
		extension+=.097*cos(sole)-.06*sin(sole)+.155*absf(sin(sole))
		stance=maxf(stance,extension)
		rig.set_bone_pose_rotation(rig.thighs[i],Quaternion(Vector3.RIGHT,hip))
		rig.set_bone_pose_rotation(rig.legs[i],Quaternion(Vector3.RIGHT,-knee))
		rig.set_bone_pose_rotation(rig.boots[i],Quaternion(Vector3.RIGHT,(knee-hip)*.85))
		rig.set_bone_pose_rotation(rig.arms[i],Quaternion(Vector3.RIGHT,-swing*(.42+.18*sprint)-.08-.34*sprint+pick*(1.15 if i else .24)))
		rig.set_bone_pose_rotation(rig.elbows[i],Quaternion(Vector3.RIGHT,.29+.23*stride+.73*sprint+.38*pick))
	# Both feet leave the ground briefly at running speed.
	var lift=.065*sprint*wave*wave
	rig.set_bone_pose_position(rig.hips,Vector3(.022*wave,stance+.009+lift,0))
