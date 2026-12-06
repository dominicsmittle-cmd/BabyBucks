extends ColorRect

signal closed

const Design := preload("res://CozyTheme.gd")
const Catalog := preload("res://HouseCatalog.gd")
const HomeLot := preload("res://HomeLot.gd")
const DARK := Color("#233c37")
const MUTED := Color("#654e40")
const SECTIONS := ["Inside","Outside","New gear","Salvage"]

var world: Node3D
var active_section := 0
var group := 0
var page_content: VBoxContainer
var funds: Label
var feedback: Label

func build(game: Node3D):
	world = game
	color = Color("#222a2196")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 36
	theme = Design.make()
	var canvas := CenterContainer.new()
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var window := PanelContainer.new()
	window.custom_minimum_size = Vector2(800,470)
	window.add_theme_stylebox_override("panel",Design.surface(Color("#fff3d7"),Color("#9e7954"),22,16))
	canvas.add_child(window)
	var desktop := VBoxContainer.new()
	desktop.add_theme_constant_override("separation",9)
	window.add_child(desktop)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",8)
	desktop.add_child(header)
	var brand := label(header,"House Co  •  Tent catalog",26,DARK)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	funds = label(header,"",17,DARK)
	funds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action(header,"×",46).pressed.connect(func(): closed.emit())

	page_content = VBoxContainer.new()
	page_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_content.add_theme_constant_override("separation",9)
	desktop.add_child(page_content)
	hide()

func open():
	rebuild()
	show()

func label(parent: Control, text: String, size: int, tint: Color = DARK) -> Label:
	var entry := Label.new()
	entry.text = text
	entry.add_theme_font_size_override("font_size",size)
	entry.add_theme_color_override("font_color",tint)
	parent.add_child(entry)
	return entry

func action(parent: Control, text: String, height: float = 45.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = height
	parent.add_child(button)
	return button

func rebuild():
	for child in page_content.get_children():
		page_content.remove_child(child)
		child.queue_free()
	refresh_funds()
	build_store()

func refresh_funds():
	funds.text = "Cash  $%.2f" % (world.cash_cents()/100.0)

func build_store():
	if not world.starter_home:
		label(page_content,"Starter tent and computer",22)
		label(page_content,"House Co will set up both at your lot for free.",17,MUTED)
		action(page_content,"Claim starter package").pressed.connect(claim_starter_package)
		return
	if world.active_business==world.ShopLife.Venue.HOUSE_CO:
		if world.first_day.available():
			action(page_content,"Help Ellis stack three boxes  ·  $4.00",38).pressed.connect(world.first_day.begin)
		elif world.first_day.active():
			label(page_content,"Ellis’s boxes  %d/3  ·  $4.00 when finished" % world.first_day.boxes_stacked(),16,MUTED)
		elif world.first_day.suggest_doormat():
			var id: int = world.FirstDay.DOORMAT
			var price: int = Catalog.PRODUCTS[id][1]
			var doormat := action(page_content,"Buy striped doormat  ·  $%.2f" % (price/100.0),38)
			doormat.disabled = world.cash_cents()<price
			doormat.pressed.connect(choose_product.bind(id))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation",7)
	page_content.add_child(head)
	for i in range(SECTIONS.size()):
		var choice := action(head,SECTIONS[i],43)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.disabled = i==active_section
		choice.pressed.connect(section.bind(i))
	if active_section==3:
		build_salvage()
		return
	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation",6)
	page_content.add_child(selectors)
	for i in range(Catalog.CHOICES_PER_GROUP):
		var id := active_section*Catalog.CHOICES_PER_GROUP+i
		var chip := action(selectors,Catalog.GROUPS[id],40)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.disabled = id==group
		chip.pressed.connect(category.bind(id))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",8)
	page_content.add_child(grid)
	for slot in range(Catalog.CHOICES_PER_GROUP):
		var id := group*Catalog.CHOICES_PER_GROUP+slot
		var entry: Array = Catalog.PRODUCTS[id]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(240,121)
		card.add_theme_stylebox_override("panel",Design.surface(Color("#fff9e9"),Color("#d4b487"),14,9))
		grid.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation",6)
		card.add_child(body)
		var paint := ColorRect.new()
		paint.custom_minimum_size.y = 12
		paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paint.color = Color(entry[2])
		body.add_child(paint)
		label(body,entry[0],17)
		label(body,Catalog.DETAILS[id],14,MUTED)
		var installed: bool = int(world.house_installed.get(Catalog.slot(id),-1))==id
		var owned: bool = world.house_owned.has(id)
		var msg := "Installed" if installed else "Install" if owned else "Buy  $%.2f" % (int(entry[1])/100.0)
		var button := action(body,msg,38)
		button.disabled = installed or not owned and world.cash_cents()<int(entry[1])
		button.pressed.connect(choose_product.bind(id))
	feedback = label(page_content,"Buying installs the item. You can reinstall purchases for free.",15,MUTED)

func claim_starter_package():
	if not world.claim_starter_home(): return
	active_section = 0
	group = 0
	rebuild()
	feedback.text = "Your tent is set up. Ellis has a quick job if you want it." if world.first_day.available() \
		else "Tent and computer set up at your lot."

func section(index: int):
	active_section = index
	group = index*Catalog.CHOICES_PER_GROUP
	rebuild()

func category(index: int):
	group = index
	rebuild()

func choose_product(id: int):
	if world.buy_house_product(id):
		rebuild()
		feedback.text = Catalog.PRODUCTS[id][0]+" installed."
		if id==world.FirstDay.DOORMAT and world.first_day.progress==world.FirstDay.ALL_BOXES:
			feedback.text += " Say hi when a neighbor waves."

func build_salvage():
	var home: HomeLot = world.lot
	label(page_content,"Tent yard projects",23)
	var path := action(page_content,"Stepping stones · Installed" if home.fixtures&home.PATH else
		"Lay stepping stones   $%.2f or 3 cardboard" % HomeLot.PATH_COST)
	path.disabled = bool(home.fixtures&home.PATH) or world.cash_cents()<roundi(HomeLot.PATH_COST*100) and world.collected_litter[2]<3
	path.pressed.connect(fixture.bind(home.PATH))
	var lamp := action(page_content,"Porch lantern · Installed" if home.fixtures&home.LANTERN else
		"Mount a porch lantern   $%.2f or 2 scrap" % HomeLot.LAMP_COST)
	lamp.disabled = bool(home.fixtures&home.LANTERN) or world.cash_cents()<roundi(HomeLot.LAMP_COST*100) and world.collected_litter[3]<2
	lamp.pressed.connect(fixture.bind(home.LANTERN))
	label(page_content,"%d cardboard  •  %d scrap metal" % [world.collected_litter[2],world.collected_litter[3]],17,MUTED)

func fixture(kind: int):
	if kind==world.lot.PATH: world.lot.add_path()
	else: world.lot.add_lamp()
	rebuild()
