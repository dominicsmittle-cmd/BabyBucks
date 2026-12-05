extends RefCounted

const MenuCard := preload("res://MenuCard.gd")
const STORM_INTERVAL := 4

var world: Node3D
var panel: MenuCard
var field_button: Button
var title: Label
var description: Label
var actions: VBoxContainer

func setup(game: Node3D, root: Control):
	world = game
	field_button = Button.new()
	root.add_child(field_button)
	field_button.text = "PDA"
	field_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	field_button.offset_left = -71
	field_button.offset_right = 71
	field_button.offset_top = 16
	field_button.offset_bottom = 63
	field_button.pressed.connect(show_pda)
	field_button.hide()
	panel = MenuCard.new()
	root.add_child(panel)
	var body := panel.build_card("PDA",Vector2(500,0))
	panel.closed.connect(close_panel)
	title = Label.new()
	title.add_theme_font_size_override("font_size",23)
	body.add_child(title)
	description = Label.new()
	description.custom_minimum_size.x = 460
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(description)
	actions = VBoxContainer.new()
	body.add_child(actions)
	panel.hide()

func field_safe() -> bool:
	return (
		not world.adventure.launch.visible and not world.disguise.charging() and not world.area51.cutscene.active() and world.area51.emergence<=0.0 and not world.area51.detained and not world.wall_map_open and not world.home_computer_open and not world.sleeping_transition and not world.forced_player_motion()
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

func tick():
	field_button.visible = field_safe() and not panel.visible and not world.shop_life.panel.visible

func attach_workbench(parent: Node3D, at: Vector3):
	world.adventure.attach_workbench(parent,at)

func use_pod_workstation():
	if panel.visible: return
	world.adventure.show_workstation()

func show_pda():
	if not field_safe() or panel.visible: return
	show_pda_home()

func show_pda_home():
	if not field_safe(): return
	var story = world.adventure
	open_panel("PDA","Ship investigation • %d/4 installed" % story.seen_count(story.installed),"")
	for part in range(story.PARTS.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		actions.add_child(row)
		var bit: int = story.bit(part)
		var details := panel.button(row,story.PARTS[part])
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.pressed.connect(story.show_lead.bind(part))
		var installed: bool = (story.installed&bit)!=0
		var recovered: bool = (story.recovered&bit)!=0
		var site: int = story.casebook.next_station(part)
		var caption := "Installed" if installed else ("Install at pod" if recovered else ("Map next clue" if site>=0 else "Map recovery"))
		var guide := panel.button(row,caption)
		guide.custom_minimum_size.x = 141.0
		guide.disabled = installed or (not recovered and world.active_business>=0)
		if recovered:
			guide.pressed.connect(story.show_lead.bind(part))
		elif site>=0:
			guide.pressed.connect(story.casebook.pin_station.bind(site))
		else:
			guide.pressed.connect(story.show_on_map.bind(part))
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation",8)
	actions.add_child(links)
	for link in [["Side stories",story.show_side_stories],["Supplies",show_supplies]]:
		var button := panel.button(links,link[0])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(link[1])
	if world.area51.fog_known:
		add_choice("Operation Graywater",world.area51.read_fog_account)
	if story.orbit_complete:
		add_choice("Relay Nine message" if story.signals.message_read else "New message from Relay Nine",story.show_relay_message)

func show_supplies():
	open_panel("PDA","Supplies","Cash $%.2f\nFish %d  •  Bait %d\nTrash %d/30\nSuspicion %d/3\n\nSell your catch at a tackle shop. Take litter to the Recycling Center." %
		[world.recycling_cash,world.fish_catch.size(),world.fishing_bait,world.litter_count(),world.adventure.attention])
	if world.town_economy.outfits>0: add_choice("Owned outfits",world.town_economy.show_wardrobe)
	add_choice("Back to PDA",show_pda_home)

func open_panel(heading: String, subtitle: String, words: String):
	world.stop_player_input()
	world.close_fishing()
	world.settings_panel.hide()
	world.stick_base.hide()
	field_button.hide()
	world.adventure.hide_action()
	for button in actions.get_children():
		actions.remove_child(button)
		button.queue_free()
	panel.heading.text = heading
	title.text = subtitle
	description.text = words
	description.visible = not words.is_empty()
	panel.show()

func add_choice(label: String, callback: Callable, disabled: bool = false):
	var button := panel.button(actions,label)
	button.add_theme_font_size_override("font_size",17)
	button.disabled = disabled
	button.pressed.connect(callback)

func close_panel():
	panel.hide()
	world.stop_player_input()
	if not world.water.in_recovery() and not world.emergency_active and not world.jailed:
		world.stick_base.show()
