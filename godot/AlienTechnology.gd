extends RefCounted

signal panel_opening

const MenuCard := preload("res://MenuCard.gd")
const ThemeArt := preload("res://CozyTheme.gd")
const Robot := preload("res://RobotBuddy.gd")
const STORM_INTERVAL := 4
const QUESTS_PER_PAGE := 4

var world: Node3D
var panel: MenuCard
var field_button: Button
var title: Label
var description: Label
var actions: VBoxContainer
var body: VBoxContainer
var normal_frame: StyleBox
var robot_frame: StyleBox
var firmware_icon: Control
var firmware_resources: Label
var goals := preload("res://PdaGoals.gd").new()
var robot := Robot.new()
var chart := preload("res://QuestChart.gd").new()

func setup(game: Node3D, root: Control):
	world = game
	goals.setup(world)
	robot.setup(world,root)
	field_button = robot.toggle_button
	chart.setup(world,root)
	panel = MenuCard.new()
	root.add_child(panel)
	body = panel.build_card("PDA",Vector2(570,0))
	panel.closed.connect(close_panel)
	normal_frame = body.get_parent().get_theme_stylebox("panel")
	robot_frame = ThemeArt.surface(Color("#213638"),Color("#77baa7"),16,17)
	var face := Robot.Face.new()
	face.on_dark = true
	firmware_icon = face
	firmware_icon.custom_minimum_size = Vector2(42,42)
	firmware_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header := panel.heading.get_parent()
	header.add_child(firmware_icon)
	header.move_child(firmware_icon,0)
	firmware_icon.hide()
	title = Label.new()
	title.add_theme_font_size_override("font_size",23)
	body.add_child(title)
	description = Label.new()
	description.custom_minimum_size.x = 460
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(description)
	firmware_resources = Label.new()
	firmware_resources.add_theme_font_size_override("font_size",19)
	firmware_resources.add_theme_color_override("font_color",Color("#98dac8"))
	body.add_child(firmware_resources)
	firmware_resources.hide()
	actions = VBoxContainer.new()
	body.add_child(actions)
	panel.hide()

func field_safe() -> bool:
	return (
		not world.world_cutscenes.active() and not world.adventure.launch.visible and not world.disguise.charging() and not world.area51.cutscene.active() and world.area51.emergence<=0.0 and not world.area51.detained and not world.wall_map_open and not world.home_computer_open and not world.sleeping_transition and not world.forced_player_motion()
		and not world.jailed and not world.police_escort and not world.emergency_active
		and not world.water.wet() and not world.water.in_recovery() and world.cliff_fall_elapsed<0.0
		and world.player_stun.stun_left<=0.0
		and not world.bus_picker.visible and world.bus_state not in [world.BusState.BOARDING,world.BusState.RIDING]
		and not world.load_menu.visible and not world.options_menu.visible
		and not world.appearance_menu.visible
		and not is_instance_valid(world.active_officer)
	)

func outdoor_safe() -> bool:
	return field_safe() and not world.escape_pod.inside and not world.at_home_mode and not world.inside_mode and world.active_business<0

func attach_workbench(parent: Node3D, at: Vector3):
	world.adventure.attach_workbench(parent,at)

func use_pod_workstation():
	if panel.visible: return
	world.adventure.show_workstation()

func show_pda_home():
	if not field_safe(): return
	close_panel()
	robot.expanded = true
	robot.sync_view()

func show_quests():
	var story = world.adventure
	open_panel("Pod log","Found quests","Pick a quest you found in town.")
	var main := add_row()
	add_choice("Chapter",story.chapters.show,false,main)
	add_choice("Ship parts",story.show_investigation,false,main)
	add_choice("Side quests",story.show_side_stories,false,main)
	add_choice("Southside jobs",world.southside.show_journal,false,main)
	if world.area51.fog_known or world.neith.connected:
		var stories := add_row()
		if world.area51.fog_known:
			add_choice("Graywater",world.area51.read_fog_account,false,stories)
		if world.neith.connected:
			add_choice("Lost & Found",world.neith.show_board,false,stories)
	var footer := add_row()
	if story.orbit_complete:
		add_choice("Relay Nine message" if story.signals.message_read else "New message from Relay Nine",
			story.show_relay_message,false,footer)
	add_choice("Close log",close_panel,false,footer)

func show_quest_routes(page: int = 0):
	if not field_safe(): return
	var available := goals.active_quests()
	var current := goals.current_objective()
	var last_page := maxi(0,ceili(float(available.size())/QUESTS_PER_PAGE)-1)
	var index := clampi(page,0,last_page)
	var first := index*QUESTS_PER_PAGE
	open_panel("Quest routes","","Choose a quest to follow." if not available.is_empty() else "No active quests.",true)
	for id in available.slice(first,first+QUESTS_PER_PAGE):
		var label := goals.quest_name(id)
		if id==current: label = "Following  •  "+label
		add_choice(label,goals.follow_quest.bind(id))
	var options := add_row()
	if last_page>0:
		add_choice("Previous",show_quest_routes.bind(index-1),index==0,options)
		add_choice("Next",show_quest_routes.bind(index+1),index==last_page,options)
	add_choice("Back to robot",show_pda_home,false,options)

func add_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	actions.add_child(row)
	return row

func widen_note():
	body.get_parent().custom_minimum_size.x = 570
	description.add_theme_font_size_override("font_size",18)

func show_firmware():
	if not field_safe(): return
	var version: Dictionary = world.neith.FIRMWARE[world.neith.firmware]
	open_panel("Firmware",version.name,version.effect,true)
	firmware_resources.show()
	refresh_firmware_resources()
	if world.neith.firmware>=world.neith.SIGNAL_BUFFER:
		add_choice("Replay last message",robot.replay,robot.last_message.is_empty())
	if world.neith.has_gear(world.neith.HOLO_VEIL) and outdoor_safe():
		add_choice("Use holo veil",world.neith.activate_veil,world.neith.veil_day==world.day)
	var footer := add_row()
	add_choice("Pack",show_pack,false,footer)
	add_choice("Back to robot",show_pda_home,false,footer)

func refresh_firmware_resources():
	if not is_instance_valid(firmware_resources) or not firmware_resources.is_visible_in_tree(): return
	firmware_resources.text = "Cash  $%.2f   •   Trash  %d/30" % [world.recycling_cash,world.litter_count()]

func show_pack():
	open_panel("Pack","","Fishing rod  %s\nFish  %d  •  Bait  %d\nPeanut butter bait  %d" %
		["Packed" if world.fishing_pole else "None",world.fish_catch.size(),world.fishing_bait,world.peanut_butter_bait],true)
	if world.pod_link.linked(): description.text += "\n"+world.pod_link.KEY_NAME
	var relic: String = world.old_town.pack_item()
	if not relic.is_empty(): description.text += "\n"+relic
	if world.town_economy.outfits>0: add_choice("Owned outfits",world.town_economy.show_wardrobe)
	add_choice("Back to Firmware",show_firmware)

func open_panel(heading: String, subtitle: String, words: String, robot_style: bool = false):
	panel_opening.emit()
	world.stop_player_input()
	world.close_fishing()
	world.settings_panel.hide()
	world.stick_base.hide()
	field_button.hide()
	robot.clear()
	world.adventure.hide_action()
	for button in actions.get_children():
		actions.remove_child(button)
		button.queue_free()
	firmware_resources.hide()
	firmware_icon.visible = robot_style
	body.get_parent().add_theme_stylebox_override("panel",robot_frame if robot_style else normal_frame)
	panel.heading.add_theme_color_override("font_color",Color("#f7efdb") if robot_style else ThemeArt.INK)
	title.add_theme_color_override("font_color",Color("#9edac8") if robot_style else ThemeArt.INK)
	description.add_theme_color_override("font_color",Color("#e6f3e6") if robot_style else ThemeArt.INK)
	panel.heading.text = heading
	title.text = subtitle
	title.visible = not subtitle.is_empty()
	body.get_parent().custom_minimum_size.x = 570
	description.remove_theme_font_size_override("font_size")
	description.text = words
	description.visible = not words.is_empty()
	panel.show()

func add_choice(label: String, callback: Callable, disabled: bool = false, row: HBoxContainer = null):
	var button := panel.button(actions if row==null else row,label)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",17)
	button.disabled = disabled
	button.pressed.connect(callback)

func close_panel():
	panel.hide()
	world.stop_player_input()
	if not world.water.in_recovery() and not world.emergency_active and not world.jailed:
		world.stick_base.show()
