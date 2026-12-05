extends RefCounted
## Shared procedural poses for the existing humanoid rigs and mesh characters.

enum Pose { IDLE, WAVE, TALK, LISTEN, WORK, REST, EAT, STARTLED, ARGUE, HUDDLE, RADIO, LAUGH, READ, BROWSE, AGREE,
	TEND, REPAIR }

static func head(pose: int, time: float) -> Vector3:
	match pose:
		Pose.TEND: return Vector3(.28,.24*sin(time*3.1),.05)
		Pose.REPAIR: return Vector3(.18+.08*sin(time*6.1),-.09,.12)
		Pose.LAUGH: return Vector3(-.17+.11*sin(time*10.0),.06,sin(time*5.3)*.1)
		Pose.READ: return Vector3(-.08+.15*sin(time*1.6),.23*sin(time*2.0),.07)
		Pose.BROWSE: return Vector3(.27,.38*sin(time*2.1),-.07)
		Pose.AGREE: return Vector3(.22*sin(time*5.1),0,.035)
		Pose.TALK: return Vector3(.10*sin(time*6.0),.10*sin(time*2.0),.04)
		Pose.LISTEN: return Vector3(.12*sin(time*3.6),0,.11)
		Pose.WORK: return Vector3(.25,.16*sin(time*4.0),0)
		Pose.REST: return Vector3(.19,.32*sin(time*1.5),.10)
		Pose.EAT: return Vector3(.20+.09*sin(time*3.5),0,-.05)
		Pose.STARTLED: return Vector3(-.22,.32*sin(time*5.0),-.10)
		Pose.ARGUE: return Vector3(-.08,.14*sin(time*3.5),.12)
		Pose.HUDDLE: return Vector3(.21,.16*sin(time*2.8),.10)
		Pose.RADIO: return Vector3(.13,-.30+.12*sin(time*3.4),.08)
	return Vector3.ZERO

static func arm(pose: int, time: float, side: int) -> Vector3:
	var beat := sin(time*5.5)
	match pose:
		Pose.TEND: return Vector3(-.63-.34*sin(time*3.4+side*.8),0,.15)
		Pose.REPAIR: return Vector3(-.78-.29*sin(time*6.1)*float(side),0,.10)
		Pose.LAUGH: return Vector3(-.53+.12*sin(time*9.7+side),0,.16)
		Pose.READ: return Vector3(-.18,0,.04)
		Pose.BROWSE:
			if side==1: return Vector3(-.47-.32*sin(time*2.1),0,.11)
		Pose.AGREE: return Vector3(-.16,0,.08)
		Pose.WAVE:
			if side==1: return Vector3(-1.30,.0,.46+.32*beat)
		Pose.TALK: return Vector3(-.52-.27*sin(time*4.7+side*1.8),0,.14)
		Pose.LISTEN: return Vector3(-.20,0,.08)
		Pose.WORK: return Vector3(-.73-.25*sin(time*4.8+side*PI),0,.08)
		Pose.REST: return Vector3(-.12,0,.13)
		Pose.EAT:
			if side==1: return Vector3(-.75-.43*sin(time*3.5),0,.20)
		Pose.STARTLED: return Vector3(-.92+.12*beat,0,.32)
		Pose.ARGUE: return Vector3(-.80-.34*sin(time*5.5+side*PI),0,.22)
		Pose.HUDDLE: return Vector3(-.36,0,.10)
		Pose.RADIO:
			if side==0: return Vector3(-.87,0,.19)
	return Vector3.ZERO

static func forearm(pose: int, time: float, side: int) -> float:
	match pose:
		Pose.TEND: return .31+.19*sin(time*3.4+side*.8)
		Pose.REPAIR: return .5+.52*sin(time*6.1+side*.6)
		Pose.LAUGH: return .68 if side==0 else .42
		Pose.READ: return .3
		Pose.BROWSE: return .44 if side==1 else .17
		Pose.AGREE: return .20
		Pose.WAVE: return 1.28 if side==1 else 0.0
		Pose.TALK: return .45+.24*sin(time*4.7+side*1.8)
		Pose.WORK: return .66
		Pose.EAT: return 1.12+.38*sin(time*3.5) if side==1 else .12
		Pose.STARTLED: return .90
		Pose.ARGUE: return .42+.27*sin(time*5.5+side*PI)
		Pose.HUDDLE: return .95
		Pose.RADIO: return 1.48 if side==0 else .0
	return 0.0

static func set_pose(actor: Node3D, pose: int):
	if int(actor.get_meta("resident_pose",Pose.IDLE))!=pose:
		actor.set_meta("resident_pose",pose)

static func animate_mesh(actor: Node3D, time: float, amount: float):
	if actor.has_meta("gobkit_character"): return
	var pose: int = actor.get_meta("resident_pose",Pose.IDLE)
	var skull := actor.get_node_or_null("StoryHead") as Node3D
	if skull:
		if not skull.has_meta("idle_rotation"): skull.set_meta("idle_rotation",skull.rotation)
		var idle: Vector3 = skull.get_meta("idle_rotation")
		skull.rotation = idle+head(pose,time)*amount
	for side in range(2):
		var joint := actor.get_node_or_null("LeftArm" if side==0 else "RightArm") as Node3D
		if joint:
			var swing := arm(pose,time,side)*amount
			joint.rotation.x += swing.x
			joint.rotation.z = swing.z*(-1 if side==0 else 1)
