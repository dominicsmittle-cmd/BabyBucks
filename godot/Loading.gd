extends CanvasLayer

const WORLD_SCENE := "res://Main.tscn"

@onready var status: Label = $Backdrop/Center/Card/Status
@onready var progress: ProgressBar = $Backdrop/Center/Card/Progress

func _ready():
	if ResourceLoader.load_threaded_request(WORLD_SCENE,"PackedScene") != OK:
		show_load_error()

func _process(_delta: float):
	var resource_progress := []
	match ResourceLoader.load_threaded_get_status(WORLD_SCENE,resource_progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			progress.value = float(resource_progress[0])*12.0
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			var scene := ResourceLoader.load_threaded_get(WORLD_SCENE) as PackedScene
			if scene == null:
				show_load_error()
				return
			set_progress(12,"Building the neighborhood")
			var world := scene.instantiate()
			if not world.has_signal("startup_finished"):
				world.free()
				show_load_error()
				return
			world.process_mode = Node.PROCESS_MODE_DISABLED
			world.startup_progress.connect(set_progress)
			world.startup_finished.connect(finish_loading.bind(world), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
			get_viewport().disable_3d = true
			get_tree().root.add_child(world)
		_:
			show_load_error()

func set_progress(percent: int, stage: String):
	progress.value = percent
	status.text = stage

func finish_loading(world: Node):
	set_progress(100,"Ready")
	get_viewport().disable_3d = false
	# Keep the loading screen up for the first frame of 3D rendering.
	await get_tree().process_frame
	get_tree().current_scene = world
	world.process_mode = Node.PROCESS_MODE_INHERIT
	queue_free()

func show_load_error():
	set_process(false)
	progress.hide()
	status.text = "Couldn’t open Baby Bucks. Close and reopen the app."
